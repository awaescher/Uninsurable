extends RefCounted
## Surface-bound feedback. A Decal projects only onto geometry inside its
## thin volume, so it cannot leave a floating quad over a new opening.
static var prints=[]
var rng=RandomNumberGenerator.new()
var walls=0
var debris_marks=0
var floors=0
var last_size=.0
var pools=0
var glass_marks=0
var clouds=0
var response=preload("res://src/response.gd").new()
static var liquid

func _init():
	rng.seed=12316
	if prints.is_empty():
		for i in 3:
			prints.append(make_pattern())
			spray.append(make_pattern(SPRAY_LAYERS))
	rng.seed=6341

const DROPS=96
const SPRAY_LAYERS=6
static var spray=[]
# Cluster six directional imprints in a single texture so dense sprays
# neither multiply real-time queries nor create stacks of overlapping decals.
func make_pattern(layers=1):
	var dense=layers>1
	var res=512 if dense else 256
	var image=Image.create(res,res,false,Image.FORMAT_RGBA8)
	var mid=Vector2.ONE*res*.5
	for group in layers:
		var theta=group*2.399963+rng.randf_range(-.19,.19)
		var offset=Vector2.from_angle(theta)*rng.randf_range(79.,132.) if group else Vector2.ZERO
		for i in DROPS:
			var angle=rng.randf()*TAU
			var distance=pow(rng.randf(),1.7)
			var center=mid+offset+Vector2.from_angle(angle)*distance*111.
			var r=rng.randf_range(1.2,4.7)+(1.-smoothstep(.0,.48,distance))*rng.randf_range(3.,21.)
			var red=Color("34080f").lerp(Color("1c0408"),rng.randf())
			for y in range(maxi(0,int(center.y-r-1.)),mini(res,int(center.y+r+2.))):
				for x in range(maxi(0,int(center.x-r-1.)),mini(res,int(center.x+r+2.))):
					var coverage=1.-smoothstep(r-.82,r+.61,center.distance_to(Vector2(x,y)))
					if coverage<=0.: continue
					red.a=.94*coverage
					image.set_pixel(x,y,image.get_pixel(x,y).blend(red))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func pool(fx,center,trauma,monster):
	var h=fx.game.ray(center+Vector3.UP*.13,center+Vector3.DOWN*.86,1)
	if h.is_empty() or h.normal.y<.76: return false
	if not liquid:
		var image=Image.create(192,192,false,Image.FORMAT_RGBA8)
		for y in 192:
			for x in 192:
				var p=(Vector2(x,y)-Vector2.ONE*96.)/96.
				var a=p.angle()
				var r=.757+.078*sin(3.*a)+.071*cos(5.*a)+.043*sin(8.*a)+.027*cos(13.*a)+.012*sin(33.*a)
				var d=p.length()/r
				var color=Color("210208").lerp(Color("3a070d"),smoothstep(.59,.99,d))
				color.a=.966*(1.-smoothstep(.956,1.,d))
				image.set_pixel(x,y,color)
		image.generate_mipmaps()
		liquid=ImageTexture.create_from_image(image)
	var decal=Decal.new()
	decal.texture_albedo=liquid
	decal.set_meta(&"pool",true)
	decal.set_meta(&"growing",true)
	decal.cull_mask=preload("res://src/render_layers.gd").SURFACES
	decal.normal_fade=.81
	decal.size=Vector3(.09,.17,.14)
	h.collider.add_child(decal)
	var n=h.normal.normalized()
	decal.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,n)).rotated(n,rng.randf()*TAU),h.position)
	var radius=(.65+trauma*.68)*(1.12 if monster else 1.)
	var fill=decal.create_tween()
	fill.tween_property(decal,"size",Vector3(radius*.78,.17,radius*1.14),2.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fill.finished.connect(decal.remove_meta.bind(&"growing"))
	fx.keep_mark(decal)
	pools+=1
	return true

func imprint(fx,hit,size,dense=false,stamp=null):
	var bank=spray if dense else prints
	var texture=stamp if stamp else bank[rng.randi_range(0,bank.size()-1)]
	if dense: size*=2.
	# Let droplets catch loose fragments without projecting a full wall
	# print through a small moving shard onto everything behind it.
	var loose=hit.collider.collision_layer & 64
	if loose: size=minf(.25,size)
	var hall=fx.game.hall
	var section=hall.sections.get(hit.collider.get_meta("section",-1))
	# A glancing arc can touch the buried side of an intact floor seam.
	# Never project a wall mark sideways through the neighbouring tile.
	if section and section.kind=="floor" and absf(hit.normal.y)<.68: return
	if section and section.has("pane"):
		hall.glazing.stain(fx,section,hit,texture,size,stamp!=null)
		glass_marks+=1
		walls+=1
		last_size=size
		return
	var tile=Decal.new()
	tile.texture_albedo=texture
	tile.size=Vector3(size*.86,.156,size)
	if stamp:
		# The lobby's visible cladding can sit 71 mm proud of its box.
		tile.size=Vector3(size,.224,size*.93)
		tile.upper_fade=.16
		tile.lower_fade=.22
	tile.cull_mask=preload("res://src/render_layers.gd").SURFACES
	tile.normal_fade=.63
	var n=hit.normal.normalized()
	hit.collider.add_child(tile)
	if stamp:
		var right=Vector3.UP.cross(n).normalized()
		tile.global_transform=Transform3D(Basis(right,n,right.cross(n)),hit.position+n*.028)
	else:
		tile.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,n)).rotated(n,rng.randf()*TAU),hit.position)
	fx.keep_mark(tile)
	last_size=size
	if loose: debris_marks+=1
	elif absf(n.y)>.68: floors+=1
	else: walls+=1

# Trace a short fan to the environment, with a gravity arc on the
# droplets. Keep the final marks attached to the struck surface.
func sweep(fx,p,direction,monster):
	for i in (11 if monster else 8):
		var pos=p
		var velocity=direction*rng.randf_range(1.8,5.1)+Vector3(rng.randfn(0.,1.4),rng.randf_range(-.6,2.),rng.randfn(0.,1.4))
		for step in 7:
			var dest=pos+velocity*.135+Vector3.DOWN*.09
			var hit=fx.game.ray(pos,dest,1|32|64)
			if not hit.is_empty():
				imprint(fx,hit,rng.randf_range(.16,.43)*(1.17 if monster else 1.),true)
				break
			pos=dest
			velocity.y-=1.324

func apply(fx,p,direction,power,full,monster=false):
	var g=fx.game
	var force=smoothstep(.72,5.25,power)
	var scale=(.76+1.16*force)*(1.28 if monster else 1.) if full else .42
	var axis=direction.normalized()
	var reach=3.85+force*4.25 if full else 1.63+force*1.74
	var human=full and not monster
	if human: reach+=.96
	# Trace the supporting face. A thin decorative rail can sit well
	# in front of it and should not swallow the whole surrounding stain.
	var behind=g.ray(p,p+axis*reach,1)
	var on_ground=false
	if not behind.is_empty():
		var proximity=1.-clampf(p.distance_to(behind.position)/reach,0.,1.)
		on_ground=absf(behind.normal.y)>.68
		if human and not on_ground:
			response.wall(fx,self,behind,p,axis,force,proximity)
		else: imprint(fx,behind,scale*(.34+.68*proximity),full)
	if not on_ground:
		var below=g.ray(p,p+Vector3.DOWN*2.7,1)
		# A ray on the shared edge of two floor shapes can miss both. Probe
		# just inside either neighbour, without bridging an actual hole.
		if (below.is_empty() or below.normal.y<=.65) and g.hall.floor_below(p)>=0:
			for sign_value in [-1.,1.]:
				var start=p+Vector3(.009,0.,.009)*sign_value
				below=g.ray(start,start+Vector3.DOWN*1.98,1)
				if not below.is_empty() and below.normal.y>.65: break
		if not below.is_empty() and below.normal.y>.65:
			var close=1.-smoothstep(.04,1.87,p.distance_to(below.position))
			imprint(fx,below,scale*(.21+.53*close) if full else scale*(.16+.48*close),full)
	var primary_size=last_size
	if full:
		var length=1.06 if behind.is_empty() else minf(1.06,p.distance_to(behind.position))
		clouds+=1
		if human:
			response.burst(fx,p,axis,force,maxf(.012,length-.018))
		else:
			for i in 3:
				var drift=Vector3(rng.randfn(.0,.32),rng.randfn(.12,.25),rng.randfn(.0,.32))
				var life=.17+.055*i+.07*force
				var start=p+axis*minf(length*.34,.095+i*.057)
				var vel=axis*(length*.65/life)+drift
				fx.puff(start,vel,(.53+i*.13)*scale,Color(.135,.006,.013,.66-i*.08),life)
		sweep(fx,p,axis,monster)
		# A few different, surface-bound secondary prints along the fan.
		for i in (10 if monster else 7):
			var v=(axis+Vector3(rng.randfn(0.,.17),rng.randfn(-.15,.22),rng.randfn(0.,.17))).normalized()
			if i%2: v=(v-Vector3.UP*1.44).normalized()
			var spot=g.ray(p,p+v*(reach+.5),1|32|64)
			if not spot.is_empty():
				var weight=1.-clampf(p.distance_to(spot.position)/(reach+.51),.0,.95)
				imprint(fx,spot,scale*(.2+.8*weight)*rng.randf_range(.19,.42),true)
	last_size=primary_size
	for i in int(17.*scale):
		var v=(axis*.67+Vector3(rng.randfn(0.,.42),rng.randfn(0.,.47),rng.randfn(0.,.42)))*rng.randf_range(.66,2.1)
		fx.chunk(p,v,Vector3(.009,.005,.014)*scale*rng.randf_range(.47,1.2),"red",.25)
	if not human: fx.puff(p,-axis*.31,.34*scale,Color(.095,.005,.009,.4),.15+.09*force)
