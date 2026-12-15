extends "res://src/venue.gd"
var dropped
var ball_broken=false
var leds=[]
var panels
var bottles=[]
var heads=[]
var mirrors=[]
var broken=0
var dark_tiles=0
var dance_time=0.
var pulse=0.
var flow=0.
var stage={}
var controller=[]
var playback=-1.
const GEL=["ff1a68","34e2ff","ae57ff","ffa034"]
const GLASS=["17be8f","ec9524","8c466e","2287cc","89ab62","da5647"]

func configure(h):
	super.configure(h)
	ceiling_height=8.
	focus=Vector3(0.,3.91,-13.1)
	h.wall_color=Color("f55087")
	h.stone("night","282136",.24,.39,.18)
	h.surface("lip","41263e",.23,.25)
	h.surface("vinyl","130f1b",.4,.22)
	h.surface("speaker","100f18",.014,.68)
	h.surface("satin","741436",.07,.42)
	h.surface("paper","f9d99d",.16,.41)
	h.surface("rack","202033",.63,.19)
	h.surface("grill","292535",.42,.45)
	h.surface("disc","141321",.47,.33)
	meshes.disc=meshes.pipe
	meshes.grill=meshes.pipe
	meshes.paper=meshes.pipe
	meshes.vinyl=meshes.pipe
	for i in GEL.size():
		var key="gel"+str(i)
		h.surface(key,GEL[i],.24,.2,4.27)
		var beam=material(h,"cone"+str(i),preload("res://shaders/stage_haze.gdshader"))
		beam.set_shader_parameter("tint",Color(GEL[i]))
	for i in GLASS.size():
		var key="glass"+str(i)
		h.surface(key,GLASS[i],.32,.092,.146,.87)
		meshes[key]=bottle_shape(.95 if i%2 else .81)
	meshes.disco=meshes.globe
	material(h,"disco",preload("res://shaders/disco.gdshader"))
	panels=material(h,"display",preload("res://shaders/neon_wall.gdshader"))
	material(h,"pane",preload("res://shaders/mirror_tiles.gdshader"))

func atmosphere(h,env):
	env.ambient_light_color=[Color("9993d1"),Color("e29ca1"),Color("704c96"),Color("4b94e1")][h.theme]
	env.fog_light_color=Color("553a86")
	env.fog_density=.0073
	env.volumetric_fog_density=.029
	env.volumetric_fog_albedo=Color("b1acca")
	env.volumetric_fog_ambient_inject=.043
	env.tonemap_exposure=1.28
	env.glow_intensity=.76
	env.glow_hdr_threshold=1.13
	env.glow_bloom=.048

func bottle_shape(shoulder):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(0.,0.),Vector2(.412,0.),Vector2(.5,.041),Vector2(.5,.612*shoulder),Vector2(.458,.686*shoulder),Vector2(.237,.773*shoulder),Vector2(.174,.94),Vector2(.219,.959),Vector2(.219,.993),Vector2(0.,1.)]
	for i in range(profile.size()-1):
		for j in 14:
			for k in [0,1,2,2,1,3]:
				var ring=profile[i+(k>>1)]
				var radial=Basis(UP,(j+(k%2))*TAU/14.).x
				mesh.set_normal(radial)
				mesh.add_vertex(radial*ring.x+UP*(ring.y-.5))
	mesh.index()
	return mesh.commit()

func bottle(h,p,host):
	var kind=rng.randi_range(0,5)
	var height=rng.randf_range(.27,.443)
	var width=rng.randf_range(.081,.128)
	var b=item(h,p+UP*height*.5,Vector3(width,height,width),"glass"+str(kind),"flask",0.,host)
	b.shade=kind
	h.part(b,-UP*.176*height,Vector3(width*1.017,height*.196,width*1.017),"paper" if kind%2 else "vinyl")
	h.part(b,-UP*.093*height,Vector3(width*1.037,.007,width*1.037),"pipe")
	h.part(b,UP*.482*height,Vector3(width*.46,.033,width*.46),"pipe")
	bottles.append(b.id)

func feet(h,s):
	var weights={}
	for x in [-.45,.45]:
		for z in [-.45,.45]:
			var tile=h.floor_below(s.p+Vector3(x*s.size.x,0.,z*s.size.z))
			weights[tile]=weights.get(tile,0.)+1.
	h.structure_model.anchor(h,s.id,weights,.5)

func counter(h,side,z):
	# Each bay carries its own slab, shelves, glassware and light strips.
	var slabs=[]
	var racks=[]
	for bay in 3:
		var mid=z+(bay-1)*1.84
		var barbase=item(h,Vector3(6.54*side,.488,mid),Vector3(.854,.976,1.834),"lip","timber",0.,-1,2.52)
		feet(h,barbase)
		var slab=item(h,barbase.p+UP*.562,Vector3(1.057,.162,1.838),"night","timber",0.,barbase.id,2.42)
		slabs.append(slab)
		var flutes=12 if bay==1 else 13
		for k in flutes:
			h.part(barbase,Vector3(-side*.443,0.,(k-(flutes-1)*.5)*.142),Vector3(.038,.939,.028),"brass")
		strip_light(h,barbase.p+Vector3(-side*.469,.398,0.),Vector3(.036,.073,1.804),barbase.id,0 if side<0 else 1,3.4/3.)
		var rack=item(h,Vector3(side*9.013,1.52,mid),Vector3(.127,3.04,1.837),"rack","frame",0.,-1,2.43)
		feet(h,rack)
		racks.append(rack)
	for y in 3:
		for bay in 3:
			var rack=racks[bay]
			var shelf=item(h,Vector3(side*8.766,1.095+.582*y,rack.p.z),Vector3(.531,.084,1.825),"enamel","frame",0.,rack.id,1.8)
			var count=9 if bay==1 else 8
			for k in count:
				var offset=(k-(count-1)*.5)*1.82/count
				bottle(h,shelf.p+Vector3(rng.randf_range(-.121,.121),.054,offset+rng.randf_range(-.018,.018)),shelf.id)
			strip_light(h,shelf.p+Vector3(-side*.254,-.047,0.),Vector3(.037,.038,1.799),shelf.id,(y+1)%3,2.26/3.)
	for k in 6:
		var stool=item(h,Vector3(side*5.287,.703,z+(k-2.5)*.883),Vector3(.429,.132,.429),"vinyl","chair")
		h.part(stool,-UP*.327,Vector3(.082,.677,.082),"pipe")
		h.part(stool,-UP*.662,Vector3(.391,.071,.391),"post")
		secondary_shape(stool,-UP*.327,Vector3(.082,.677,.082))
		if k%2==0:
			var slab=slabs[k>>1]
			bottle(h,Vector3(slab.p.x,slab.p.y+.08,z+(k-2.5)*.881),slab.id)

func strip_light(h,p,size,host,num,power):
	var s=h.section("light",p,size,.36)
	s.cover="opal"
	s.mount=host
	s.thin=true
	h.depend(s,[host])
	h.part(s,Z,size,"gel"+str(num))
	h.lamp(s,-X*signf(p.x)*.088,Color(GEL[num]),power,5.54)
	lamps.append(s.id)
	return s

func lounge(h,side,z):
	var p=Vector3(side*7.33,.39,z)
	var base=item(h,p,Vector3(1.53,.61,4.52),"lip","timber",0.,-1,2.4)
	for k in 5:
		var q=p+D*(k-2)*.887
		var soft=item(h,q+UP*.355,Vector3(1.319,.182,.868),"satin","chair",0.,base.id)
		var back=item(h,q+UP*.804+X*side*.685,Vector3(.229,.971,.865),"satin","chair",0.,base.id)
		for a in 3:
			h.part(back,X*(-side*.118)+D*(a-1)*.233,Vector3(.016,.907,.014),"lip")
		h.part(soft,X*(-side*.664),Vector3(.016,.02,.858),"brass")
	var table=item(h,p-X*side*1.517+UP*.087,Vector3(1.037,.12,2.28),"night","timber")
	h.part(table,-UP*.23,Vector3(.164,.46,.164),"pipe")
	for k in 3: bottle(h,table.p+UP*.061+D*(k-1)*.58,table.id)
	strip_light(h,base.p-X*side*.774-UP*.218,Vector3(.08,.063,4.46),base.id,2,2.2)

func booth(h):
	for col in 10:
		var top=roofs[Vector2i(clampi(floori((col-4.5)/3.+3),0,5),0)]
		var x=(col-4.5)*1.12
		var bus=item(h,Vector3(x,5.39,-18.54),Vector3(.11,4.79,.138),"rack","frame",0.,top,1.82)
		controller.append(bus.id)
		for row in 4:
			var pos=Vector3(x,3.811+row*1.103,-18.398)
			var panel=item(h,pos,Vector3(1.098,1.092,.131),"display","pixels",0.,bus.id)
			leds.append(panel.id)
			var color=Color(GEL[(row+col)%3])
			h.lamp(panel,D*.39,color,2.2,6.32)
			stage[panel.id]=h.fixtures[-1][0]
	for side in [-1,1]:
		for z in [-14.,-10.7]:
			var stack=item(h,Vector3(side*3.71,1.349,z),Vector3(.919,2.698,.753),"speaker","terminal",0.,-1,2.56)
			for k in 3:
				var p=Vector3(0.,(k-1)*.81,.393)
				h.part(stack,p,Vector3(.723,.072,.723),"grill",X*PI*.5)
				h.part(stack,p+D*.021,Vector3(.641,.086,.641),"disc",X*PI*.5)
				h.part(stack,p+D*.066,Vector3(.219,.045,.219),"grill",X*PI*.5)
		var part=item(h,Vector3(side*1.18,.586,-14.5),Vector3(2.352,1.172,1.097),"rack","terminal")
		h.part(part,UP*.56,Vector3(2.383,.074,1.14),"brass")
		var deck=item(h,part.p+UP*.663,Vector3(1.591,.141,.812),"enamel","terminal",0.,part.id)
		h.part(deck,UP*.073,Vector3(.736,.037,.736),"disc")
		for knob in 24:
			var offset=Vector3((knob%4)*.068-.661,.106,(knob>>2)*.088-.21)
			h.part(deck,offset,Vector3(.042,.05,.042),"gel1" if knob%6==0 else "post")
		strip_light(h,part.p+UP*.394+D*.57,Vector3(2.303,.042,.04),part.id,side+1,2.44)

func rig(h,p,host,num):
	var s=h.section("light",p,Vector3(.581,.62,.553),.47)
	s.mount=host
	s.cover="opal"
	h.depend(s,[host])
	h.part(s,UP*.24,Vector3(.56,.14,.56),"rack")
	h.part(s,Z,Vector3(.44,.442,.44),"post")
	h.part(s,-UP*.231,Vector3(.363,.024,.363),"gel"+str(num))
	h.lamp(s,Z,Color(GEL[num]),32.,18.,false,16.)
	var spot=h.fixtures[-1][0]
	spot.light_volumetric_fog_energy=2.53
	spot.spot_attenuation=1.46
	var fan=MeshInstance3D.new()
	fan.mesh=QuadMesh.new()
	fan.material_override=h.materials["cone"+str(num)]
	fan.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	fan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.body.add_child(fan)
	var beams=[]
	for j in 3:
		var ray=MeshInstance3D.new()
		ray.mesh=h.cube
		ray.material_override=h.materials["gel"+str(num)]
		ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.body.add_child(ray)
		beams.append(ray)
	heads.append({"unit":s,"spot":spot,"fan":fan,"beams":beams,"phase":num*1.1+p.z*.15})
	lamps.append(s.id)

func mirrorball(h):
	var mount=bar(h,Vector3(0.,5.72,2.52),Vector3(0.,7.98,2.52),.067,"pipe",roofs[Vector2i(3,6)],1.)
	var ball=item(h,Vector3(0.,5.051,2.52),Vector3.ONE*1.41,"disco","disco",0.,mount.id)
	var sphere=SphereShape3D.new()
	sphere.radius=.705
	ball.body.get_child(0).shape=sphere
	hero.ball=ball.id
	hero.pin=mount.id
	h.part(ball,UP*.702,Vector3(.32,.08,.32),"post")

func drop_ball(h,p):
	var rb=RigidBody3D.new()
	rb.mass=17.
	rb.collision_layer=4
	rb.collision_mask=1|4
	rb.continuous_cd=true
	rb.contact_monitor=true
	rb.max_contacts_reported=3
	var shape=CollisionShape3D.new()
	shape.shape=SphereShape3D.new()
	shape.shape.radius=.705
	rb.add_child(shape)
	var ball=MeshInstance3D.new()
	ball.mesh=meshes.disco
	ball.material_override=h.materials.disco
	ball.scale=Vector3.ONE*1.41
	rb.add_child(ball)
	rb.position=p
	rb.linear_velocity=Vector3(.4,-.78,.53)
	rb.angular_velocity=Vector3(.32,1.83,.47)
	h.add_child(rb)
	rb.body_entered.connect(ball_contact.bind(h,rb),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	dropped=rb
	h.game.sound.at("flex1",p,-2.,.75,true)

func ball_contact(_other,h,rb):
	if not is_instance_valid(h) or not is_instance_valid(rb) or rb.is_queued_for_deletion(): return
	burst_ball(h,rb.position)
	rb.queue_free()

func burst_ball(h,p):
	ball_broken=true
	h.game.effects.splinter(p,UP,68,true,false)
	h.game.effects.metal_contact(p,UP,47)
	h.game.sound.at("shatter",p,1.,.72,true)
	h.game.sound.at("impact_low",p,-1.,.71,true)
	h.game.thump(.38,.49,.18)
	var floor_id=h.floor_below(p)
	if p.y<1.17 and h.sections.has(floor_id): h.hit(floor_id,p*Vector3(1.,0.,1.),UP,4.6)

func build(h):
	ends(h,"N E O N","night","enamel",5)
	columns(h,5,"night","steel")
	deck_roof(h)
	for side in [-1,1]:
		for i in 24:
			var z=(i-11.5)*1.6
			var prev=-1
			for j in 5:
				var p=Vector3(side*9.51,1.6*j+.8,z)
				var yaw=-PI*.5*side
				var w=wall(h,p,yaw,"night",prev)
				prev=w.id
				if j in [2,3] or (j<2 and absf(z)>6.4 and absf(z)<14.4):
					var pane=pane_at(h,p-X*side*.298,Vector2(1.574,1.574),Basis(UP,yaw),prev)
					pane.opaque=true
					mirrors.append(pane.id)
				if j==4:
					h.part(w,D*.284,Vector3(.133,1.58,.081),"brass")
					if i%2==0: strip_light(h,p-X*side*.36,Vector3(.08,1.576,.055),prev,0 if side==1 else 1,1.7)
		for z in [-3.23,3.23]: counter(h,side,z)
		for z in [-10.11,10.11]: lounge(h,side,z)
		for j in ROWS.size():
			var post=h.columns[Vector2i(side,j)]
			for k in range(5):
				var s=h.sections[post-k]
				var key=0 if side==-1 else 1
				strip_light(h,s.p-X*.536*side+D*.421,Vector3(.062,1.57,.053),s.id,key,1.56)
			var pos=Vector3(side*3.47,6.65,ROWS[j])
			var roof=roofs[Vector2i(1 if side<0 else 4,j*2+2)]
			var pin=bar(h,pos+UP*.27,pos+UP*1.4,.083,"pipe",roof)
			rig(h,pos,pin.id,(j+(1 if side==1 else 0))%3)
	for j in 5:
		var z=ROWS[j]
		for k in range(4):
			var a=Vector3((k-2)*1.71,6.96,z)
			var host=roofs[Vector2i(2 if k<2 else 3,j*2+2)]
			var rail=bar(h,a,a+X*1.71,.13,"rack",host)
			strip_light(h,a+X*.855-UP*.081,Vector3(1.65,.051,.056),rail.id,(k+j)%3,1.19)
	booth(h)
	mirrorball(h)
	hero.flask=bottles[38]
	hero.mirror=mirrors[14]
	hero.rig=heads[2].unit.id
	hero.bank=controller[4]
	hero.screen=leds[27]

func lost_section(h,s):
	super.lost_section(h,s)
	if stage.erase(s.id): dark_tiles+=1
	if s.kind=="light":
		for j in range(heads.size()-1,-1,-1):
			if heads[j].unit.id==s.id: heads.remove_at(j)

func release(h,s,p,n,chain):
	var f=h.game.effects
	if s.finish=="disco":
		if chain: drop_ball(h,s.p)
		else: burst_ball(h,s.p)
		return
	if s.finish=="flask":
		broken+=1
		var point=s.p
		var tint=Color(GLASS[s.shade])
		tint.a=.48
		f.puff(point,UP*.94+n*.58,.284,tint,.32)
		for k in (6 if chain else 16):
			var v=Vector3(rng.randf()-.5,rng.randf()*.84,rng.randf()-.5)*3.14+n*.73
			f.chunk(point,v,Vector3(.024,.012,rng.randf_range(.017,.094)),"gold" if k==1 else "ice")
		if not chain or broken%4==0: h.game.sound.at("chinks",point,-2.,rng.randf_range(.77,1.32),true)
		return
	if s.finish=="pixels":
		f.outage(p,n,true)
		sparks+=1
		f.drop_part(s,["rack",-1,s.parts[0][2]],n)
		h.game.sound.at("short",p,-1.,.88,true)
		return
	super.release(h,s,p,n,chain)

func tick(h,dt):
	super.tick(h,dt)
	var music=h.game.sound.rhythm
	dance_time+=dt if not "--reel" in OS.get_cmdline_user_args() else dt*music.pitch_scale
	if music.playing and not music.stream_paused and not h.game.sound.quiet and not "--reel" in OS.get_cmdline_user_args():
		var stamp=music.get_playback_position()+AudioServer.get_time_since_last_mix()*music.pitch_scale
		if stamp!=playback:
			dance_time=stamp
			playback=stamp
	pulse=exp(-6.3*fposmod(dance_time*2.,1.))
	flow=1.-float(dark_tiles)/leds.size()
	var glints=clampf(heads.size()*.1,0.,1.)*flow if h.sections.has(hero.ball) else 0.
	floors.set_shader_parameter("glints",glints)
	h.materials.disco.set_shader_parameter("time",dance_time)
	h.materials.disco.set_shader_parameter("power",glints)
	if is_instance_valid(dropped) and dropped.position.y< -6.: dropped.queue_free()
	floors.set_shader_parameter("rhythm",pulse*flow)
	floors.set_shader_parameter("story_time",dance_time)
	panels.set_shader_parameter("time",dance_time)
	panels.set_shader_parameter("beat",pulse)
	for j in 4: h.materials["cone"+str(j)].set_shader_parameter("pulse",pulse)
	for id in stage: stage[id].light_energy=1.46+2.67*pulse
	for head in heads:
		var s=head.unit
		var angle=dance_time*PI*.5+head.phase
		var dest=Vector3(-s.p.x*.54+cos(angle)*2.12,.03,s.p.z+5.33*sin(angle))
		var dir=s.p.direction_to(dest)
		head.spot.look_at(dest)
		head.spot.light_energy=(14.+21.*pulse)*(.51+.49*flow)
		var rot=Basis(Quaternion(UP,-dir))
		for a in [s.parts[1],s.parts[2]]:
			h.batches[a[0]].set_instance_transform(a[1],Transform3D(rot,s.p-rot*s.p)*a[2])
		var start=s.p+dir*.43
		for k in 3:
			var beam=head.beams[k]
			var axis=dir.rotated(D,(k-1)*.067)
			var hit=h.game.ray(start,start+axis*16.,1)
			var tip=hit.get("position",start+axis*16.)
			var dist=start.distance_to(tip)
			var diameter=.006+.009*pulse
			beam.global_transform=Transform3D(Basis(Quaternion(UP,axis)).scaled_local(Vector3(diameter,dist,diameter)),(start+tip)*.5)
			if k==1:
				var side=axis.cross(h.game.camera.global_position-start).normalized()
				if side.length_squared()<.2: side=X
				var frame=Basis(side,-axis,axis.cross(side)).scaled_local(Vector3(dist*.241,dist,1.))
				head.fan.global_transform=Transform3D(frame,(start+tip)*.5)
