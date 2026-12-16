extends RefCounted
## Geometry portion of the Unreal simulation stream. IDs are connection-local.
## Keep references only while visible so destruction and restarts reclaim meshes.
const Surface=preload("res://src/ue_mesh.gd")
const RecordedBatch=preload("res://src/ue_multimesh.gd")
const Rubble=preload("res://src/rubble_body.gd")

class Binding:
	var id:int
	var mover:MeshInstance3D
	var shape:int
	var mesh:Mesh
	var shader:Shader
	var world:Transform3D
	var material:Material
	var batch:MultiMesh
	var count:int
	var flags:int
	var skin:Skin
	var palette:Array[Transform3D]=[]
	var indices:PackedInt32Array

var shapes:Dictionary={}
var instances:Dictionary={}
var tags:Dictionary={}
var particles=preload("res://src/ue_particles.gd").new()
var next_shape=1
var next_instance=1
var scene:Node
var tracked:Dictionary[int,GeometryInstance3D]={}
# Only nodes with an existing placement may move between full scene packets.
var movers:Array[Binding]=[]
# A settled shard already has a persistent placement in Unreal. Keep it
# there until the body wakes, leaves the tree or changes visibility.
var resting:Dictionary[int,Dictionary]={}
var pinned:Dictionary[Mesh,int]={}
var sleeping_nodes:Dictionary[int,MeshInstance3D]={}
var parked:Array[int]=[]
var last_mask=0
var fog:Dictionary[int,FogVolume]={}
var signs={}

func resume_piece(id:int):
	if not resting.has(id): return
	var parts:Dictionary=resting[id]
	var mesh:Mesh=parts[0].mesh
	if pinned[mesh]==1: pinned.erase(mesh)
	else: pinned[mesh]-=1
	instances[id]=parts
	tracked[id]=sleeping_nodes[id]
	sleeping_nodes.erase(id)
	resting.erase(id)

func resume_all():
	for id in resting.keys(): resume_piece(id)

func resume_body(body:RigidBody3D):
	for child in body.get_children():
		if child is MeshInstance3D: resume_piece(child.get_instance_id())

func retain_piece(id:int,node:MeshInstance3D,parts:Dictionary):
	var body=node.get_parent()
	# Jolt may put a whole island to sleep before the support check has
	# frozen its individual pieces. Both kinds of rest keep their last
	# placement. A physics wake and an explicit support release have
	# distinct signals. Neither needs a new mesh or placement ID.
	if not (body is Rubble and body.loose and (body.freeze or body.sleeping)): return false
	var resume=resume_piece.bind(id)
	if not node.visibility_changed.is_connected(resume):
		node.visibility_changed.connect(resume)
	var wake=resume_body.bind(body)
	if not body.rest_changed.is_connected(wake):
		body.rest_changed.connect(wake)
	if not body.sleeping_state_changed.is_connected(wake):
		body.sleeping_state_changed.connect(wake)
	resting[id]=parts
	sleeping_nodes[id]=node
	parked.append(id)
	var mesh:Mesh=node.mesh
	pinned[mesh]=pinned.get(mesh,0)+1
	return true

func track(node:Node):
	if node is FogVolume and is_instance_valid(scene) and scene.is_ancestor_of(node):
		fog[node.get_instance_id()]=node
	if (node is MeshInstance3D or node is MultiMeshInstance3D or node is Label3D) and is_instance_valid(scene) and scene.is_ancestor_of(node):
		tracked[node.get_instance_id()]=node

func untrack(node:Node):
	if node is FogVolume: fog.erase(node.get_instance_id())
	if node is GeometryInstance3D:
		resume_piece(node.get_instance_id())
		tracked.erase(node.get_instance_id())
	if node is Label3D: signs.erase(node.get_instance_id())

# Rooms such as Archive have tens of thousands of physics and support
# nodes, but only a few hundred draws. Visit the latter on each tick.
func observe(game:Node):
	resume_all()
	scene=game
	tracked.clear()
	fog.clear()
	var tree=scene.get_tree()
	if not tree.node_added.is_connected(track):
		tree.node_added.connect(track)
		tree.node_removed.connect(untrack)
	for node in scene.find_children("*","GeometryInstance3D",true,false): track(node)
	for node in scene.find_children("*","FogVolume",true,false): track(node)

# Label3D rasterizes into atlas quads that do not exist on a headless GPU.
# Bake local glyph contours only when the text changes, e.g. on locale swaps.
func sign_mesh(label:Label3D):
	var old=signs.get(label.get_instance_id())
	if old and old.text==label.text and old.pixel_size==label.pixel_size: return old
	var text=TextMesh.new()
	text.text=label.text
	text.font=preload("res://i18n/UninsurableUI.otf")
	text.font_size=label.font_size
	text.pixel_size=label.pixel_size
	text.depth=.001
	text.material=StandardMaterial3D.new()
	text.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	text.material.albedo_color=label.modulate
	signs[label.get_instance_id()]=text
	return text

func append_movement(buf:StreamPeerBuffer):
	for state in movers:
		var node:=state.mover
		if not is_instance_valid(node) or not node.is_visible_in_tree() or node.is_queued_for_deletion():
			continue
		var layers:=node.layers
		if not (layers&last_mask) or (state.flags&1)!=((layers>>3)&1) or state.mesh!=node.mesh or state.skin!=node.skin:
			continue
		write_changes(buf,state,node.global_transform,null)
		if state.skin: write_pose(buf,state,node,false)

func append_frame(game,buf:StreamPeerBuffer,reset:bool):
	movers.clear()
	if scene!=game: observe(game)
	var mask=game.camera.cull_mask if is_instance_valid(game.camera) else 0
	if reset or last_mask!=mask:
		resume_all()
		last_mask=mask
	if reset:
		shapes.clear()
		instances.clear()
		next_shape=1
		next_instance=1
	tags.clear()
	if is_instance_valid(game.hall):
		for key in game.hall.materials:
			var mat=game.hall.materials[key]
			if mat is Material and not tags.has(mat):
				tags[mat]="black_%d"%game.hall.layout if key=="black" and game.hall.layout else key
	particles.begin(game.camera,game.theme,game.quality)
	for node in fog.values(): particles.fog_volume(node)
	var visible={}
	var used={}
	var changed={}
	for source_id in tracked:
		var node:GeometryInstance3D=tracked[source_id]
		if not (node.layers & mask) or not node.is_visible_in_tree() or node.is_queued_for_deletion():
			continue
		var mesh:Mesh
		var batch:MultiMesh
		var count=0
		if node is Label3D:
			mesh=sign_mesh(node)
		elif node is MeshInstance3D:
			mesh=node.mesh
		elif node is MultiMeshInstance3D:
			batch=node.multimesh
			if not batch: continue
			mesh=batch.mesh
			count=batch.visible_instance_count if batch.visible_instance_count>=0 else batch.instance_count
			if count==0: continue
			if batch is RecordedBatch and (batch.rewritten or not batch.dirty.is_empty()):
				changed[batch]=true
		if not mesh: continue
		var flags=1 if node.layers&8 else 0
		if node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: flags|=16
		# Opaque architecture shares inexpensive box casters across materials.
		# The visible meshes have shadow casting off whenever a proxy exists.
		if node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: flags|=64
		var parts:Dictionary=instances[source_id] if instances.has(source_id) else {}
		# Most loose pieces have a single material and a fixed mesh. Reuse
		# the binding instead of rebuilding a dictionary and parsing its
		# shader path every frame. Still check visibility, pose and batches.
		var surface_count:=mesh.get_surface_count()
		if surface_count==1 and parts.size()==1 and not (batch is RecordedBatch and batch.rewritten):
			var previous:Binding=parts.get(0)
			var material:=node.material_override
			if previous and material and previous.mesh==mesh and previous.material==material \
					and previous.flags==flags and previous.batch==batch and previous.count==count \
					and (not material is ShaderMaterial or material.shader==previous.shader) \
					and not (node is MeshInstance3D and node.skin):
				used[mesh]=true
				write_changes(buf,previous,node.global_transform,batch)
				if not (node is MeshInstance3D and retain_piece(source_id,node,parts)):
					visible[source_id]=parts
					if node is MeshInstance3D and (flags&1 or node.get_parent() is Rubble):
						previous.mover=node
						movers.append(previous)
				instances.erase(source_id)
				continue
		var keep={}
		for i in surface_count:
			var mat:Material=node.material_override
			if not mat:
				mat=node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i)
			if Surface.omit(mat):
				particles.emit(node,Surface.shader_name(mat))
				continue
			write_surface(buf,used,parts,keep,node,mesh,i,mat,flags,node.global_transform,batch,count)
		if not keep.is_empty():
			visible[source_id]=keep
			if node is MeshInstance3D and (flags&1 or node.skin or node.get_parent() is Rubble):
				for i in keep:
					var state:Binding=keep[i]
					state.mover=node
					movers.append(state)
		if parts.is_empty(): instances.erase(source_id)
	# Iterating all settled pieces or mutating the dictionary during its
	# traversal both get costly in a pile. Wake/hide puts the node back.
	for id in parked: tracked.erase(id)
	parked.clear()
	for group in particles.batches.values():
		if not group.count: continue
		var source_id=group.get_instance_id()
		var keep={}
		write_surface(buf,used,instances.get(source_id,{}),keep,null,group.mesh,0,
			group.material,group.flags,Transform3D.IDENTITY,group,group.count)
		visible[source_id]=keep
		group.acknowledge()
	# All consumers of a shared batch must see the same changed slots.
	for batch in changed: batch.acknowledge()
	for parts in instances.values():
		for state in parts.values():
			buf.put_u8(6)
			buf.put_u32(state.id)
	instances=visible
	particles.write_sprays(buf,instances,reset)
	if particles.spray_count and particles.compare_slivers:
		for reference in [particles.check_bright,particles.check_dark]:
			buf.put_u32(reference.size())
			write_transforms(buf,reference,reference.size())
	for mesh in shapes.keys():
		if used.has(mesh) or pinned.has(mesh): continue
		for id in shapes[mesh].values():
			if id:
				buf.put_u8(7)
				buf.put_u32(id)
		shapes.erase(mesh)


func write_surface(buf:StreamPeerBuffer,used:Dictionary,parts:Dictionary,keep:Dictionary,node,
		mesh:Mesh,i:int,mat:Material,flags:int,world:Transform3D,batch:MultiMesh,count:int):
	if not shapes.has(mesh): shapes[mesh]={}
	var surfaces:Dictionary=shapes[mesh]
	if not surfaces.has(i):
		surfaces[i]=next_shape if Surface.define(buf,next_shape,mesh,i) else 0
		next_shape+=1
	if not surfaces[i]: return
	used[mesh]=true
	var state:Binding=parts.get(i)
	if not state:
		state=Binding.new()
		state.id=next_instance
		next_instance+=1
	else:
		parts.erase(i)
	var full=state.shape!=surfaces[i] or state.material!=mat or state.flags!=flags or state.batch!=batch
	# Dense effects use the existing packed update. Unreal reuses the
	# component and its slot storage even when the visible count changes.
	if batch is RecordedBatch and batch.rewritten: full=true
	# Growing rubble pages used to replay thousands of stationary transforms
	# whenever a single chip landed. Keep dense rewrites on the packed path.
	var prefix=mini(state.count,count)
	var resize=not full and state.count!=count and batch is RecordedBatch and node!=null \
		and prefix>=16 and batch.dirty.size()<prefix/2
	if state.count!=count and not resize: full=true
	if full:
		state.shape=surfaces[i]
		state.mesh=mesh
		state.shader=mat.shader if mat is ShaderMaterial else null
		state.material=mat
		state.flags=flags
		state.batch=batch
		state.count=count
		state.world=world
		buf.put_u8(2)
		buf.put_u32(state.id)
		buf.put_u32(state.shape)
		Surface.describe(buf,mesh,mat,tags.get(mat,""),flags,node)
		write_transform(buf,state.world)
		buf.put_u32(count)
		if batch is RecordedBatch:
			write_transforms(buf,batch.poses,count)
		else:
			for index in count: write_transform(buf,batch.get_instance_transform(index))
	elif resize:
		buf.put_u8(8)
		buf.put_u32(state.id)
		buf.put_u32(state.count)
		buf.put_u32(count)
		write_transforms(buf,batch.poses,count-prefix,prefix)
		state.count=prefix
		write_changes(buf,state,world,batch)
		state.count=count
	else:
		write_changes(buf,state,world,batch)
	if node is MeshInstance3D and node.skin:
		write_pose(buf,state,node,full)
	keep[i]=state

static func write_changes(buf:StreamPeerBuffer,state:Binding,world:Transform3D,batch:MultiMesh):
	if state.world!=world:
		state.world=world
		buf.put_u8(3)
		buf.put_u32(state.id)
		write_transform(buf,world)
	if batch is RecordedBatch and not batch.dirty.is_empty():
		write_batch(buf,state,batch)

static func write_transform(buf:StreamPeerBuffer,t:Transform3D):
	var b=t.basis
	buf.put_float(b.x.x)
	buf.put_float(b.x.y)
	buf.put_float(b.x.z)
	buf.put_float(b.y.x)
	buf.put_float(b.y.y)
	buf.put_float(b.y.z)
	buf.put_float(b.z.x)
	buf.put_float(b.z.y)
	buf.put_float(b.z.z)
	buf.put_float(t.origin.x)
	buf.put_float(t.origin.y)
	buf.put_float(t.origin.z)

# Each full pose is four consecutive float3s in the little-endian desktop
# protocol. Pack the visible prefix once instead of 12 calls per instance.
static func write_transforms(buf:StreamPeerBuffer,poses:Array[Transform3D],count:int,first:int=0):
	if count<4 or buf.big_endian or OS.has_feature("double"):
		for i in range(first,first+count):
			write_transform(buf,poses[i] if i<poses.size() else Transform3D.IDENTITY)
		return
	var columns:=PackedVector3Array()
	columns.resize(count*4)
	for i in count:
		var t:=poses[first+i] if first+i<poses.size() else Transform3D.IDENTITY
		var j:=4*i
		columns[j]=t.basis.x
		columns[j+1]=t.basis.y
		columns[j+2]=t.basis.z
		columns[j+3]=t.origin
	buf.put_data(columns.to_byte_array())

static func write_batch(buf:StreamPeerBuffer,state:Binding,batch:RecordedBatch):
	var count=0
	for i in batch.dirty:
		if i<state.count: count+=1
	if not count: return
	buf.put_u8(4)
	buf.put_u32(state.id)
	buf.put_u32(count)
	for i in batch.dirty:
		if i>=state.count: continue
		buf.put_u32(i)
		write_transform(buf,batch.get_pose(i))

static func write_pose(buf:StreamPeerBuffer,state:Binding,node:MeshInstance3D,full:bool):
	var skeleton=node.get_node_or_null(node.skeleton) as Skeleton3D
	if not skeleton: return
	var skin=node.skin
	if state.skin!=skin:
		state.skin=skin
		state.palette.resize(skin.get_bind_count())
		state.indices.resize(skin.get_bind_count())
		for i in state.indices.size():
			var index=skin.get_bind_bone(i)
			if index<0: index=skeleton.find_bone(skin.get_bind_name(i))
			state.indices[i]=index
		full=true
	var relative=Transform3D.IDENTITY
	if state.world!=skeleton.global_transform and state.world.basis.determinant()!=0.:
		relative=state.world.affine_inverse()*skeleton.global_transform
	for i in state.indices.size():
		var bone=state.indices[i]
		var pose=relative*skeleton.get_bone_global_pose(bone)*skin.get_bind_pose(i) if bone>=0 else Transform3D.IDENTITY
		if state.palette[i]!=pose:
			state.palette[i]=pose
			full=true
	if full:
		buf.put_u8(5)
		buf.put_u32(state.id)
		buf.put_u32(state.palette.size())
		write_transforms(buf,state.palette,state.palette.size())
