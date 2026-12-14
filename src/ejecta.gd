extends Node3D
## Short-lived mineral spray beyond the contact puff. Each release has
## a single shader clock. No per-grain Nodes or physics-server bodies.
const LIFE=1.86
const FLY=1.17
const COUNTS=[114,256,512,768]
const LIMITS=[5,8,13,18]
var active=[]
var wakes=[]
var resting=[]
var wake_count=0
var exposure=1.
var idle=[]
var batches=[]
var specks=ShaderMaterial.new()
var mist=ShaderMaterial.new()
var shell=BoxMesh.new()
var count=0

func setup():
	specks.shader=preload("res://shaders/slivers.gdshader")
	mist.shader=preload("res://shaders/silt.gdshader")
	mist.set_shader_parameter("field",preload("res://art/pumice.tres"))
	# Broken triangular face with a raised ridge, a dark back and tapered edges.
	var pts=[Vector3(-.52,.23,.01),Vector3(-.27,-.43,.04),Vector3(.52,-.27,0.),
		Vector3(.24,.44,-.06),Vector3(.08,-.04,.21),Vector3(-.13,.14,-.2)]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 4:
		for j in [i,4,(i+1)%4,i,(i+1)%4,5]: st.add_vertex(pts[j])
	st.generate_normals()
	var shard=st.commit()
	for amount in COUNTS:
		var set_mm=[]
		for size in [amount,maxi(32,int(amount*.35))]:
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=shard
			mm.instance_count=size
			for i in size: mm.set_instance_transform(i,Transform3D.IDENTITY)
			mm.custom_aabb=AABB(Vector3(-6,-9,-6),Vector3(12,15,12))
			set_mm.append(mm)
		batches.append(set_mm)

func volume(parent):
	var cloud=MeshInstance3D.new()
	cloud.mesh=shell
	cloud.layers=preload("res://src/render_layers.gd").MIST
	cloud.material_override=mist
	cloud.custom_aabb=AABB(Vector3(-2,-2,-.25),Vector3(4,4,4.7))
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cloud)
	return cloud

func create_pair(parent):
	var cloud=volume(parent)
	var spray=MultiMeshInstance3D.new()
	spray.material_override=specks
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spray)
	return {"cloud":cloud,"spray":spray,"age":.0,"strength":.0}

func preview(tray):
	var sample=create_pair(tray)
	sample.spray.multimesh=batches[0][1]
	sample.spray.scale=Vector3.ONE*.0001
	sample.cloud.scale=Vector3.ONE*.0001

func release(p,n,axis,outflow,split,strength,sequence,tone,quality):
	# A close group from the same frame shares its outer plume. The
	# individual scars, contact jets and actual fragments remain separate.
	var origin=p+n*.026
	var small=strength<.68
	for i in range(active.size()-1,-1,-1):
		var recent=active[i]
		if recent.age>.045: break
		if recent.spray.position.distance_squared_to(origin)<(.24 if small else .078) and n.dot(recent.normal)>.75:
			recent.strength=minf(1.48,recent.strength+.15)
			recent.spray.multimesh=batches[quality][0]
			for node in [recent.spray,recent.cloud]: node.set_instance_shader_parameter("power",recent.strength)
			return
	while active.size()>=LIMITS[quality]: retire(0)
	var puff=idle.pop_back() if not idle.is_empty() else create_pair(self)
	var cloud=puff.cloud
	var spray=puff.spray
	var drift=n.lerp(outflow,.7*split).normalized()
	cloud.transform=Transform3D(Basis.looking_at(-drift,Vector3.RIGHT if absf(drift.y)>.94 else Vector3.UP),origin)
	spray.position=origin
	spray.multimesh=batches[quality][int(small)]
	puff.normal=n
	puff.age=0.
	puff.strength=clampf(strength,.48,1.3)
	for node in [spray,cloud]:
		node.visible=true
		node.set_instance_shader_parameter("seed_offset",fmod(sequence*137.51,3079.))
		node.set_instance_shader_parameter("age",.005)
		node.set_instance_shader_parameter("power",puff.strength)
	spray.set_instance_shader_parameter("shutter",exposure)
	spray.set_instance_shader_parameter("surface",n)
	spray.set_instance_shader_parameter("rebound",outflow)
	spray.set_instance_shader_parameter("incoming",axis)
	cloud.set_instance_shader_parameter("tint",tone*Vector3(.68,.77,.78))
	cloud.set_instance_shader_parameter("samples",[5,7,10,14][quality])
	cloud.set_instance_shader_parameter("facing",cloud.basis.transposed()*n)
	active.append(puff)
	count+=1

func retire(i):
	var puff=active.pop_at(i)
	puff.cloud.hide()
	puff.spray.hide()
	idle.append(puff)

func landing(pos,force,theme,quality):
	# A shallow secondary roll is driven only by a heavy floor contact.
	if wakes.size()>=3: retire_wake(0)
	var node=resting.pop_back() if not resting.is_empty() else volume(self)
	node.transform=Transform3D(Basis(Vector3.RIGHT,-PI*.5),pos)
	node.show()
	wake_count+=1
	node.set_instance_shader_parameter("seed_offset",float(wake_count%112)*4.711)
	node.set_instance_shader_parameter("age",.006)
	node.set_instance_shader_parameter("power",force)
	node.set_instance_shader_parameter("ground",1.)
	node.set_instance_shader_parameter("samples",[4,5,7,9][quality])
	node.set_instance_shader_parameter("tint",TONES[theme]*Vector3(.68,.77,.78))
	wakes.append({"cloud":node,"age":.0})

func retire_wake(index):
	var node=wakes.pop_at(index).cloud
	node.hide()
	resting.append(node)

const TONES=[Vector3(.53,.61,.52),Vector3(.69,.54,.39),Vector3(.22,.24,.31),Vector3(.49,.57,.62)]

func tick(dt):
	var shutter=clampf(Engine.time_scale,.07,1.)
	if exposure!=shutter:
		exposure=shutter
		for puff in active: puff.spray.set_instance_shader_parameter("shutter",exposure)
	for i in range(wakes.size()-1,-1,-1):
		var wake=wakes[i]
		wake.age+=dt*1.76
		if wake.age>=LIFE: retire_wake(i)
		else: wake.cloud.set_instance_shader_parameter("age",wake.age)
	for i in range(active.size()-1,-1,-1):
		var puff=active[i]
		puff.age+=dt
		if puff.age>=LIFE:
			retire(i)
			continue
		puff.cloud.set_instance_shader_parameter("age",puff.age)
		if puff.age<FLY: puff.spray.set_instance_shader_parameter("age",puff.age)
		else: puff.spray.hide()
