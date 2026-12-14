extends Node3D
## Short local dust and large-scale collapse clouds share the simulation clock.
## Neither system owns the persistent chips, broken panels or surface scars.
const PUFF_LIFE=.54
const CLOUD_LIFE=4.4
const METALS=["iron","slate","smoked","bronze","ribbed","alloy"]
var game
var clouds=[]
var jets=[]
var ejecta=preload("res://src/ejecta.gd").new()
var volume_box=BoxMesh.new()
var volume_material=ShaderMaterial.new()
var grains=MultiMesh.new()
var grain_material=ShaderMaterial.new()
var sequence=0
var rolls=[]
var roll_material=ShaderMaterial.new()
var unit_box=BoxMesh.new()

func setup(owner_game,chip):
	game=owner_game
	add_child(ejecta)
	ejecta.setup()
	roll_material.shader=preload("res://shaders/rolling_dust.gdshader")
	roll_material.set_shader_parameter("field",preload("res://art/pumice.tres"))
	volume_box.size=Vector3(.82,.82,.44)
	volume_material.shader=preload("res://shaders/powder.gdshader")
	grains.transform_format=MultiMesh.TRANSFORM_3D
	grains.mesh=chip
	grains.instance_count=43
	for i in grains.instance_count: grains.set_instance_transform(i,Transform3D.IDENTITY)
	grains.custom_aabb=AABB(Vector3(-.44,-.44,-.38),Vector3(.88,.88,.84))
	grain_material.shader=preload("res://shaders/powder_grains.gdshader")

func make_jet(parent):
	var box=MeshInstance3D.new()
	box.mesh=volume_box
	box.custom_aabb=AABB(Vector3(-.41,-.41,-.02),volume_box.size)
	box.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.material_override=volume_material
	box.layers=preload("res://src/render_layers.gd").MIST
	parent.add_child(box)
	var grit=MultiMeshInstance3D.new()
	grit.multimesh=grains
	grit.material_override=grain_material
	grit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.add_child(grit)
	return {"box":box,"grit":grit,"age":.0}

func impact(p,n,source,strength):
	if n.is_zero_approx(): return
	n=n.normalized()
	var facing=Basis.looking_at(-n,Vector3.RIGHT if absf(n.y)>.94 else Vector3.UP)
	var toward=source.normalized()
	if toward.dot(n)<=0.: toward=n
	var axis=(toward*.88+n*.12).normalized()
	# Split the spray in local surface space. At normal incidence the two
	# plumes coincide, so fold them together instead of doubling opacity.
	var glancing=smoothstep(.03,.78,1.-toward.dot(n)*toward.dot(n))
	var outflow=((-toward).bounce(n)+n*.16).normalized()
	var limit=[12,18,26,36][game.quality]
	var jet=jets.pop_front() if jets.size()>=limit else make_jet(self)
	jet.box.global_transform=Transform3D(facing,p+n*.004)
	jet.axis=axis
	jet.outflow=outflow
	jet.split=glancing
	jet.age=.0
	sequence+=1
	var tone=ejecta.TONES[game.theme]
	jet.box.set_instance_shader_parameter("light_tint",tone)
	for node in [jet.box,jet.grit]:
		node.set_instance_shader_parameter("strength",clampf(strength,.48,1.24))
		node.set_instance_shader_parameter("kick",facing.transposed()*axis)
		node.set_instance_shader_parameter("outflow",facing.transposed()*outflow)
		node.set_instance_shader_parameter("split",glancing)
		node.set_instance_shader_parameter("phase",fmod(sequence*2.236068,79.))
		node.set_instance_shader_parameter("age",.006)
	jets.append(jet)
	ejecta.release(p,n,axis,outflow,glancing,strength,sequence,tone,game.quality)

func make_roll(parent):
	var box=MeshInstance3D.new()
	box.mesh=unit_box
	box.layers=preload("res://src/render_layers.gd").MIST
	box.material_override=roll_material
	box.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(box)
	return box

func collapse(a,b,r):
	var span=a.distance_to(b)
	var count=clampi(ceili(span/1.6),2,6)
	var side=(b-a).cross(Vector3.UP).normalized()
	for i in count:
		var center=a.lerp(b,(i+.5)/count)
		var drift=side*(.66 if i%2==0 else -.66)
		lobe(center,drift,r,false,.026*i)
		if i%2==0: lobe(center,-drift,r,true,.012*i)
	if rolls.size()>=3: rolls.pop_front().node.queue_free()
	var box=make_roll(self)
	box.transform=Transform3D(Basis((b-a).normalized(),Vector3.UP,side),(a+b)*.5)
	box.custom_aabb=AABB(Vector3(-span*.5-6.,0.,-6.),Vector3(span+12.,6.4,12.))
	var tone=[Vector3(.51,.55,.47),Vector3(.63,.49,.34),Vector3(.16,.18,.23),Vector3(.37,.45,.51)][game.theme]
	box.set_instance_shader_parameter("span",span*.5)
	box.set_instance_shader_parameter("tint",tone)
	box.set_instance_shader_parameter("phase",fmod(a.x*.33+a.z*.61,1.))
	box.set_instance_shader_parameter("samples",[10,14,19,26][game.quality])
	rolls.append({"node":box,"span":span,"age":.0})
	game.set_volumes(true)

func lobe(center,drift,r,low,delay):
	if clouds.size()>=18: clouds.pop_front().node.queue_free()
	var fog=FogVolume.new()
	fog.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	fog.material=ShaderMaterial.new()
	fog.material.shader=preload("res://shaders/stone_haze.gdshader")
	fog.material.set_shader_parameter("low_roll",float(low))
	fog.material.set_shader_parameter("variation",fmod(13.71*clouds.size(),43.))
	add_child(fog)
	var c={"node":fog,"origin":center,"age":-delay,"low":low,"drift":drift,"radius":r}
	clouds.append(c)
	update_cloud(c)

func update_cloud(c):
	var t=maxf(0.,c.age)
	var rush=1.-exp(-t*(4.8 if c.low else 2.71))
	var swell=1.-exp(-t*1.03)
	var diameter=2.*c.radius+(6.5 if c.low else 3.65)*rush+1.97*swell
	var height=.48+(1.02 if c.low else 2.16)*rush+(.5 if c.low else 2.62)*swell
	c.node.size=Vector3(diameter,height,diameter)
	c.node.position=c.origin+Vector3.UP*height*.38+c.drift*(rush+.43*t)
	var fade=1.-smoothstep(.41,2.38,t) if c.low else 1.-smoothstep(.92,CLOUD_LIFE,t)
	if c.has("plaster"):
		c.node.size=Vector3(1.+2.67*rush,.46+1.57*swell,1.+2.67*rush)*c.plaster
		c.node.position=c.origin+Vector3.UP*(.16+.44*swell)+c.drift*rush
		fade=(1.-smoothstep(.19,1.74,t))*.96
	var opacity=(.46 if c.low else .26)*fade*smoothstep(-.02,.08,c.age)
	c.node.material.set_shader_parameter("age",t)
	c.node.material.set_shader_parameter("amount",opacity)

func tick(dt):
	ejecta.tick(dt)
	for i in range(jets.size()-1,-1,-1):
		var jet=jets[i]
		jet.age+=dt
		if jet.age>=PUFF_LIFE:
			jet.box.queue_free()
			jets.remove_at(i)
		else:
			jet.box.set_instance_shader_parameter("age",jet.age)
			jet.grit.set_instance_shader_parameter("age",jet.age)
	for i in range(rolls.size()-1,-1,-1):
		var roll=rolls[i]
		roll.age+=dt
		var t=roll.age
		if t>=CLOUD_LIFE:
			roll.node.queue_free()
			rolls.remove_at(i)
		else:
			var width=minf(11.98,3.8+6.37*(1.-exp(-t*3.2))+.53*t)
			var height=1.2+3.46*(1.-exp(-t*1.36))+.37*t
			roll.node.set_instance_shader_parameter("bounds",Vector3(roll.span+width,height,width))
			roll.node.set_instance_shader_parameter("age",t)
			roll.node.set_instance_shader_parameter("fade",smoothstep(0.,.062,t)*(1.-smoothstep(.88,CLOUD_LIFE,t)))
	if clouds.is_empty(): return
	for i in range(clouds.size()-1,-1,-1):
		var c=clouds[i]
		c.age+=dt
		if c.age>=(1.74 if c.has("plaster") else 2.38 if c.low else CLOUD_LIFE):
			c.node.queue_free()
			clouds.remove_at(i)
		else: update_cloud(c)
	if clouds.is_empty(): game.set_volumes(false)

func plaster(point,scale):
	lobe(point,Vector3(.09,0.,.04),.2,true,.0)
	clouds.back().plaster=scale
	update_cloud(clouds.back())
	game.set_volumes(true)
