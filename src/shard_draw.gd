extends RefCounted
## Submit a page of irregular opaque fragments in one draw per pass. The
## original bodies remain authoritative, including wake-ups after a blast.
## Do not combine transparent shards: the renderer needs their sort order.
const PAGE=64
const MIN_BATCH=4
var pending={}
# Small plate fragments and structural rubble use different per-instance
# parameters even when both refer to the same stone shader.
var cores={}
# Form full pages across adjacent frames in a collapse. A pending
# fragment is still drawn individually at its current rigid-body pose.
const MAX_WAIT=5
class Queue:
	var items=[]
	var deadline=0
var frame=0
var owners=[]
var local_boxes:Array[AABB]=[]
var world_boxes:Array[AABB]=[]
var pages=[]
var active={}
var palette:Image
var texture:ImageTexture
var dirty=false
var free=[]
var used=0

func track(visual,origin,data:Array,core=false):
	var m=visual.material_override
	if not (m is ShaderMaterial and m.shader==preload("res://shaders/onyx.gdshader")): return
	var target=cores if core else pending
	if not target.has(m): target[m]={}
	var layers=visual.layers
	if not target[m].has(layers): target[m][layers]=Queue.new()
	target[m][layers].items.append([visual,origin,data])

func allocate():
	if not free.is_empty(): return free.pop_back()
	if not palette or used==palette.get_height():
		var previous=palette
		palette=Image.create_empty(5,maxi(512,used*2),false,Image.FORMAT_RGBAF)
		if previous:
			palette.blit_rect(previous,Rect2i(0,0,5,used),Vector2i.ZERO)
			texture.set_image(palette)
		else: texture=ImageTexture.create_from_image(palette)
	owners.append(null)
	local_boxes.append(AABB())
	world_boxes.append(AABB())
	used+=1
	return used-1

func vector(v:Vector3,w:float)->Color:
	return Color(v.x,v.y,v.z,w)

func update_pose(i:int,visual:MeshInstance3D):
	var t=visual.global_transform
	world_boxes[i]=t*local_boxes[i]
	owners[i].moved=true
	var b=t.basis.orthonormalized()
	palette.set_pixel(0,i,vector(b.x,t.origin.x))
	palette.set_pixel(1,i,vector(b.y,t.origin.y))
	palette.set_pixel(2,i,vector(b.z,t.origin.z))
	dirty=true

func wake(i,body,visual):
	if owners[i]==null or not is_instance_valid(visual) or not visual.is_inside_tree(): return
	if body.sleeping or body.freeze:
		update_pose(i,visual)
		active.erase(i)
	else:
		active[i]=visual

func remove(i,page):
	active.erase(i)
	owners[i]=null
	page.moved=true
	palette.set_pixel(3,i,Color(0,0,0,0))
	dirty=true
	page.count-=1
	if page.count==0:
		# A slot stays reserved until its last triangle leaves the draw list.
		free.append_array(page.slots)
		page.node.queue_free()
		pages.erase(page)

func build(fx,material,queue,core):
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var lookup=PackedVector2Array()
	var slots:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var mesh=MeshInstance3D.new()
	var page={"slots":[],"count":0,"node":mesh,"moved":true}
	while page.count<PAGE and not queue.is_empty():
		var pair=queue.pop_back()
		var visual=pair[0]
		if not is_instance_valid(visual) or not visual.is_inside_tree(): continue
		var body=visual.get_parent()
		if body.is_queued_for_deletion(): continue
		var data:Array=pair[2]
		var i=allocate()
		page.slots.append(i)
		owners[i]=page
		local_boxes[i]=visual.mesh.get_aabb()
		page.count+=1
		var first=vertices.size()
		vertices.append_array(data[Mesh.ARRAY_VERTEX])
		# Plain panels can still share a page with indexed rubble.
		if data[Mesh.ARRAY_INDEX]!=null:
			if indices.is_empty():
				indices.resize(first)
				for j in first: indices[j]=j
			var order:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var at:=indices.size()
			indices.resize(at+order.size())
			for j in order.size(): indices[at+j]=first+order[j]
		elif not indices.is_empty():
			for j in range(first,vertices.size()): indices.append(j)
		normals.append_array(data[Mesh.ARRAY_NORMAL])
		if data[Mesh.ARRAY_COLOR]!=null:
			colors.append_array(data[Mesh.ARRAY_COLOR])
		else:
			colors.resize(vertices.size())
			for j in range(first,vertices.size()): colors[j]=Color.WHITE
		slots.resize(vertices.size()-first)
		slots.fill(Vector2(float(i),0.))
		lookup.append_array(slots)
		palette.set_pixel(3,i,vector(visual.scale,1.))
		palette.set_pixel(4,i,vector(pair[1],1.))
		update_pose(i,visual)
		if not body.sleeping and not body.freeze: active[i]=visual
		body.sleeping_state_changed.connect(wake.bind(i,body,visual))
		body.rest_changed.connect(wake.bind(i,body,visual))
		body.tree_exiting.connect(remove.bind(i,page),CONNECT_ONE_SHOT)
		mesh.layers=visual.layers
		visual.hide()
	if not page.count:
		mesh.free()
		return
	pages.append(page)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=lookup
	if not indices.is_empty(): arrays[Mesh.ARRAY_INDEX]=indices
	mesh.mesh=ArrayMesh.new()
	mesh.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.material_override=material
	material.set_shader_parameter("shard_poses",texture)
	mesh.set_instance_shader_parameter("grouped",true)
	mesh.set_instance_shader_parameter("fragment_piece",core)
	fx.add_child(mesh)

func flush(fx,queues,core):
	for material in queues:
		for queue in queues[material].values():
			var list:Array=queue.items
			if list.size()<MIN_BATCH: continue
			while list.size()>=PAGE: build(fx,material,list,core)
			if list.size()<MIN_BATCH: queue.deadline=0
			elif not queue.deadline: queue.deadline=frame+MAX_WAIT
			elif frame>=queue.deadline:
				build(fx,material,list,core)
				queue.deadline=0

func sync(fx):
	frame+=1
	flush(fx,pending,false)
	flush(fx,cores,true)
	for i in active: update_pose(i,active[i])
	if dirty:
		# The GPU applies the transforms in the vertex shader. Publish the
		# matching world bounds to Godot before it culls cameras and lights.
		for page in pages:
			if not page.moved: continue
			page.moved=false
			var first=true
			var bounds:AABB
			for i in page.slots:
				if owners[i]==null: continue
				bounds=world_boxes[i] if first else bounds.merge(world_boxes[i])
				first=false
			page.node.custom_aabb=bounds.grow(.015)
		texture.update(palette)
		dirty=false
