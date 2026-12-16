extends RefCounted
## Repeated, opaque pieces of trim retain their original mesh and material.
## Jolt still owns every individual body. Update just the moving slots.
const CAPACITY=32
class Batch:
	var node:MultiMeshInstance3D
	var visuals:Array[MeshInstance3D]=[]
	var origins:PackedColorArray
	var slots={}
	var moving={}
	var mesh:Mesh

	func write(i:int):
		var visual=visuals[i]
		node.multimesh.set_instance_transform(i,visual.global_transform)
		if node.multimesh.use_custom_data:
			node.multimesh.set_instance_custom_data(i,origins[i])

	func add(visual:MeshInstance3D,origin:Vector3):
		var body=visual.get_parent()
		var i=visuals.size()
		slots[visual]=i
		visuals.append(visual)
		origins.append(Color(origin.x,origin.y,origin.z,1.))
		visual.hide()
		write(i)
		node.multimesh.visible_instance_count=visuals.size()
		if not body.sleeping and not body.freeze: moving[visual]=i
		body.sleeping_state_changed.connect(sleep_changed.bind(body,visual))
		body.rest_changed.connect(sleep_changed.bind(body,visual))
		body.tree_exiting.connect(remove.bind(visual),CONNECT_ONE_SHOT)

	func sleep_changed(body,visual):
		# A support leaving the tree can still wake its former neighbours
		# after their own tree_exiting callbacks have released the slots.
		if not slots.has(visual): return
		if body.sleeping or body.freeze:
			write(slots[visual])
			moving.erase(visual)
		else: moving[visual]=slots[visual]

	func remove(visual):
		var i=slots[visual]
		moving.erase(visual)
		slots.erase(visual)
		var last=visuals.pop_back()
		if last!=visual:
			visuals[i]=last
			origins[i]=origins[visuals.size()]
			slots[last]=i
			if moving.has(last): moving[last]=i
			write(i)
		origins.resize(visuals.size())
		node.multimesh.visible_instance_count=visuals.size()

var batches={}
func track(fx,visual:MeshInstance3D,origin:Vector3):
	var material=visual.material_override
	if material is StandardMaterial3D:
		if material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or material.billboard_mode!=0 or material.next_pass: return
	elif not (material is ShaderMaterial and material.shader in [preload("res://shaders/onyx.gdshader"),preload("res://shaders/teak.gdshader"),preload("res://shaders/library_joinery.gdshader")]): return
	if not batches.has(material): batches[material]=[]
	var list=batches[material]
	for group in list:
		if group.mesh==visual.mesh and group.visuals.size()<CAPACITY:
			group.add(visual,origin)
			return
	var group=Batch.new()
	group.mesh=visual.mesh
	group.node=MultiMeshInstance3D.new()
	group.node.material_override=material
	group.node.layers=visual.layers
	group.node.cast_shadow=visual.cast_shadow
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=material is ShaderMaterial
	mm.mesh=visual.mesh
	mm.instance_count=CAPACITY
	mm.visible_instance_count=0
	group.node.multimesh=mm
	fx.add_child(group.node)
	list.append(group)
	group.add(visual,origin)

func sync():
	for list in batches.values():
		for group in list:
			for visual in group.moving:
				group.node.multimesh.set_instance_transform(group.moving[visual],visual.global_transform)
