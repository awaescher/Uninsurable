extends RefCounted
## Local visibility for opaque, repeated architecture. Slot IDs kept by
## gameplay never move. Within a sector only the live prefix is submitted.
var instance_count:int
var mesh:Mesh
var sectors:Dictionary={}
var slots:Array=[]
var rest:PackedVector3Array
var current:Array
var shadow
var shadow_offset=0

func build(h,template,poses,cell_width=9.6,cell_length=6.4):
	current=poses
	mesh=template.multimesh.mesh
	instance_count=poses.size()
	slots.resize(instance_count)
	rest.resize(instance_count)
	for i in instance_count:
		var p:Vector3=poses[i].origin
		rest[i]=p
		var cell=Vector2i(floori(p.x/cell_width),floori(p.z/cell_length)) if cell_width>0. else Vector2i.ZERO
		if not sectors.has(cell): sectors[cell]={"ids":[],"capacity":0}
		var page=sectors[cell]
		page.capacity+=1
		slots[i]=[page,-1]
	for page in sectors.values():
		var node=MultiMeshInstance3D.new()
		node.layers=template.layers
		node.material_override=template.material_override
		node.cast_shadow=template.cast_shadow
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=template.multimesh.use_custom_data
		mm.mesh=mesh
		mm.instance_count=page.capacity
		node.multimesh=mm
		page.mm=mm
		h.add_child(node)
	for i in instance_count: set_instance_transform(i,poses[i])
	template.free()

func set_instance_transform(i:int,pose:Transform3D):
	if shadow: shadow.set_instance_transform(shadow_offset+i,pose)
	current[i]=pose
	var slot=slots[i]
	var page=slot[0]
	var mm:MultiMesh=page.mm
	var ids:Array=page.ids
	var dst:int=slot[1]
	if pose.origin.y<=-39.:
		if dst>=0:
			var other:int=ids.pop_back()
			if i!=other:
				slots[other][1]=dst
				ids[dst]=other
				mm.set_instance_transform(dst,current[other])
				if mm.use_custom_data:
					var v=rest[other]
					mm.set_instance_custom_data(dst,Color(v.x,v.y,v.z,1.))
			slot[1]=-1
		mm.visible_instance_count=ids.size()
		return
	if dst<0:
		dst=ids.size()
		ids.append(i)
		slot[1]=dst
		mm.visible_instance_count=ids.size()
		if mm.use_custom_data:
			var v=rest[i]
			mm.set_instance_custom_data(dst,Color(v.x,v.y,v.z,1.))
	mm.set_instance_transform(dst,pose)
