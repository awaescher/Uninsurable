extends RefCounted
## Human contacts in Strong mode. The wall spray and the short-lived
## volume are independent of the existing floor pools and creature cues.
static var stains=[]
var rng=RandomNumberGenerator.new()
var mist=ShaderMaterial.new()
var spray=ShaderMaterial.new()
var cloud_box=BoxMesh.new()
var drops=MultiMesh.new()
var active=[]
var idle=[]
var wall_hits=0
var satellites=0
var last_width=0.
const LIMIT=[4,6,9,12]

func _init():
	rng.seed=417
	if stains.is_empty():
		for i in 4: stains.append(pattern())
	rng.seed=818
	mist.shader=preload("res://shaders/contact_mist.gdshader")
	mist.set_shader_parameter("field",preload("res://art/pumice.tres"))
	spray.shader=preload("res://shaders/contact_drops.gdshader")
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.mesh=QuadMesh.new()
	drops.instance_count=112
	for i in drops.instance_count: drops.set_instance_transform(i,Transform3D.IDENTITY)
	drops.custom_aabb=AABB(Vector3(-1,-1,-.7),Vector3(2,2,2.4))

# Draw into a single atlas per variant. Coalescing drops, smaller radial
# streaks and a few thin runs, all in the local plane of the surface.
func spot(image,center,r,angle,aspect):
	var along=Vector2.from_angle(angle)
	var side=along.orthogonal()
	var edge=along.abs()*r*aspect+side.abs()*r+Vector2.ONE
	var red=Color("3e050e").lerp(Color("640a16"),rng.randf())
	for y in range(maxi(0,int(center.y-edge.y)),mini(512,ceili(center.y+edge.y))):
		for x in range(maxi(0,int(center.x-edge.x)),mini(512,ceili(center.x+edge.x))):
			var d=Vector2(x,y)-center
			var radius=Vector2(d.dot(along)/aspect,d.dot(side)).length()
			if radius>=r+.55: continue
			red.a=.97*(1.-smoothstep(r-.55,r+.55,radius))
			image.set_pixel(x,y,image.get_pixel(x,y).blend(red))

func pattern():
	var image=Image.create(512,512,false,Image.FORMAT_RGBA8)
	var center=Vector2(256,256)
	for i in 60:
		var angle=rng.randf()*TAU
		var distance=rng.randf_range(3.,43.)
		spot(image,center+Vector2.from_angle(angle)*distance,rng.randf_range(5.,19.),angle,rng.randf_range(.8,1.52))
	for i in 32:
		var angle=i*2.39996+rng.randfn(0.,.09)
		var reach=rng.randf_range(73.,228.)
		var weight=rng.randf_range(.54,1.34)
		for j in 24:
			var a=angle+rng.randfn(0.,.079)
			var f=pow(rng.randf(),1.42)
			var r=(1.03+pow(rng.randf(),3.)*6.)*weight*(1.-f*.48)
			var p=center+Vector2.from_angle(a)*lerpf(29.,reach,f)
			spot(image,p,r,a,rng.randf_range(1.,2.85))
			if j==0 and i%3==0:
				var run=rng.randf_range(17.,62.)
				var end=p+Vector2.DOWN*run
				if end.y>495.: continue
				spot(image,(p+end)*.5,1.25,PI*.5,run/2.5)
				spot(image,end,2.34,PI*.5,1.36)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func wall(fx,contacts,hit,source,axis,force,nearby):
	var n=hit.normal.normalized()
	var width=1.58+nearby*1.04+force*1.26
	var pattern_id=rng.randi_range(0,stains.size()-1)
	contacts.imprint(fx,hit,width,false,stains[pattern_id])
	wall_hits+=1
	last_width=width
	# Trace the satellite clusters separately. Never copy a mark across
	# open space, around an edge or onto a surface that faces away.
	var right=n.cross(Vector3.UP).normalized()
	var up=right.cross(n)
	var phase=rng.randf()*TAU
	var drift=axis.slide(n)*.26
	# Two radii keep a dense inner group on narrow panels while the
	# longer traces reach nearby furniture and neighbouring wall panels.
	for i in 10:
		var turn=i*2.39996+phase
		var offset=right*cos(turn)+up*(.86*sin(turn))
		var radius=rng.randf_range(.16,.29) if i%2 else rng.randf_range(.32,.49)
		var at=hit.position+(offset*radius+drift)*width
		var other=fx.game.ray(source,at-n*.16,1)
		if other.is_empty() or n.dot(other.normal)<.72 or other.position.distance_to(at)>.2: continue
		contacts.imprint(fx,other,width*rng.randf_range(.113,.31),false,stains[(i+pattern_id+1)%stains.size()])
		satellites+=1

func pair(parent):
	var cloud=MeshInstance3D.new()
	cloud.mesh=cloud_box
	cloud.material_override=mist
	cloud.custom_aabb=drops.custom_aabb
	var flecks=MultiMeshInstance3D.new()
	flecks.multimesh=drops
	flecks.material_override=spray
	for node in [cloud,flecks]:
		node.layers=preload("res://src/render_layers.gd").MIST
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	return {"nodes":[cloud,flecks],"age":0.,"life":.4}

func burst(fx,p,axis,force,length):
	var cap=LIMIT[fx.game.quality]
	while active.size()>=cap: recycle(0)
	var item=idle.pop_back() if not idle.is_empty() else pair(fx)
	var basis=Basis.looking_at(axis,Vector3.UP if absf(axis.y)<.98 else Vector3.RIGHT,true)
	var seed_value=rng.randf_range(.0,12.)
	item.life=.33+.115*force
	item.age=0.
	for node in item.nodes:
		node.global_transform=Transform3D(basis,p)
		node.visible=true
		node.set_instance_shader_parameter("progress",.0)
		node.set_instance_shader_parameter("reach",length)
		node.set_instance_shader_parameter("weight",force)
		node.set_instance_shader_parameter("variation",seed_value)
		node.set_instance_shader_parameter("up",basis.inverse()*Vector3.UP)
	item.nodes[0].set_instance_shader_parameter("steps",6+fx.game.quality*2)
	active.append(item)

func recycle(index):
	var item=active.pop_at(index)
	for node in item.nodes: node.visible=false
	idle.append(item)

func tick(dt):
	for i in range(active.size()-1,-1,-1):
		var item=active[i]
		item.age+=dt
		if item.age>=item.life:
			recycle(i)
			continue
		for node in item.nodes: node.set_instance_shader_parameter("progress",item.age/item.life)
