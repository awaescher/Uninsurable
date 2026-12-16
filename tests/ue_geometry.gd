extends SceneTree
## Run against the staged simulation, after Godot import.
var geometry=preload("res://src/ue_geometry.gd").new()
var game
var failures=0
var checks=0
var defs={}
var vertices={}
var active={}
var flags={}
var names={}
var ops={}
var world={}
var anchors={}
var slots={}
var poses={}

func _initialize():
	stage.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func frame(reset=false,movement=false):
	if reset:
		defs.clear()
		vertices.clear()
		active.clear()
		flags.clear()
		names.clear()
		world.clear()
		anchors.clear()
		slots.clear()
		poses.clear()
	var b=StreamPeerBuffer.new()
	var t=Time.get_ticks_usec()
	if movement: geometry.append_movement(b)
	else: geometry.append_frame(game,b,reset)
	var duration=Time.get_ticks_usec()-t
	b.seek(0)
	ops.clear()
	while b.get_available_bytes()>0:
		var op=b.get_u8()
		var id=b.get_u32()
		ops[op]=ops.get(op,0)+1
		match op:
			1:
				check(not defs.has(id),"redefined active mesh")
				var n=b.get_u32()
				vertices[id]=n
				var indices=b.get_u32()
				var f=b.get_u32()
				var stride=3+(3 if f&1 else 0)+(2 if f&2 else 0)+(4 if f&4 else 0)+(8 if f&8 else 0)+(2 if f&16 else 0)
				check(n>0 and (indices if indices else n)%3==0,"invalid triangle list")
				b.seek(b.get_position()+4*(stride*n+indices))
				defs[id]=f
			2:
				active[id]=b.get_u32()
				check(defs.has(active[id]),"missing mesh definition")
				names[id]=b.get_string(b.get_u32())
				b.seek(b.get_position()+28)
				flags[id]=b.get_u32()
				if flags[id]&32:
					anchors[id]=Vector3(b.get_float(),b.get_float(),b.get_float())
				else: anchors.erase(id)
				world[id]=b.get_data(48)[1]
				slots[id]=b.get_u32()
				b.seek(b.get_position()+48*slots[id])
			3:
				check(active.has(id),"unknown placement")
				world[id]=b.get_data(48)[1]
			4:
				check(active.has(id),"unknown batch")
				for i in b.get_u32():
					check(b.get_u32()<slots[id],"invalid slot")
					b.seek(b.get_position()+48)
			5:
				check(active.has(id) and (defs[active[id]]&8)!=0,"missing skin attributes")
				poses[id]=b.get_data(48*b.get_u32())[1]
			6:
				check(active.erase(id),"removed missing placement")
				names.erase(id)
				slots.erase(id)
				flags.erase(id)
				world.erase(id)
				anchors.erase(id)
				poses.erase(id)
			7:
				vertices.erase(id)
				check(defs.erase(id) and id not in active.values(),"removed live mesh")
			8:
				var old_count=b.get_u32()
				var new_count=b.get_u32()
				check(slots.get(id)==old_count and new_count>0,"resize an existing batch")
				b.seek(b.get_position()+48*maxi(0,new_count-old_count))
				slots[id]=new_count
			_:
				check(false,"unknown opcode %d"%op)
				break
	print("layout ",game.layout," bytes ",b.get_size()," export us ",duration," ops ",ops)
	return b.get_size()

func shadow_slots():
	var total=0
	for id in flags:
		if flags[id]&64:
			check(flags[id]==64 and slots[id]>0,"opaque shadow proxy with no visible pass")
			total+=slots[id]
	return total

func check_anchors():
	check(not anchors.is_empty(),"released pieces retain rest coordinates")
	for source in geometry.instances:
		for binding in geometry.instances[source].values():
			if not anchors.has(binding.id): continue
			var owner=geometry.tracked.get(source)
			var value=owner.get_instance_shader_parameter("stone_origin") if owner else null
			check(value is Vector4 and anchors[binding.id]==Vector3(value.x,value.y,value.z),
				"rest coordinates survive serialization in metres")

func check_transform_bytes():
	var matrices:Array[Transform3D]=[]
	for i in 64:
		var axes=Basis(Vector3(-.25*i,.41,0.),Vector3(0.,2.1,i*.14),Vector3(.1,-.35,1.))
		matrices.append(Transform3D(axes,Vector3(24.-i,.01*i,-35.7)))
	matrices[5]=Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO)
	for count in [0,1,3,4,5,37,64,68]:
		var scalar=StreamPeerBuffer.new()
		var packed=StreamPeerBuffer.new()
		for i in count:
			geometry.write_transform(scalar,matrices[i] if i<matrices.size() else Transform3D.IDENTITY)
		geometry.write_transforms(packed,matrices,count)
		check(scalar.data_array==packed.data_array,"UE transform bytes, count %d"%count)
	for count in [1,3,4,23,29]:
		var packed=StreamPeerBuffer.new()
		geometry.write_transforms(packed,matrices,count,39)
		var reference=StreamPeerBuffer.new()
		geometry.write_transforms(reference,matrices,39+count)
		check(packed.data_array==reference.data_array.slice(39*48),"nonzero slot offset %d"%count)

func check_resting():
	var body=preload("res://src/rubble_body.gd").new()
	body.loose=true
	body.freeze=true
	var piece=MeshInstance3D.new()
	piece.mesh=BoxMesh.new()
	piece.material_override=StandardMaterial3D.new()
	body.add_child(piece)
	game.add_child(body)
	var id=piece.get_instance_id()
	frame()
	check(frame()==0 and geometry.resting.has(id) and not geometry.tracked.has(id),"park frozen piece outside active traversal")
	piece.hide()
	frame()
	check(ops.has(6) and not geometry.pinned.has(piece.mesh),"hide retained piece")
	piece.show()
	frame()
	frame()
	body.wake()
	body.position.x+=1.
	frame()
	check(ops.has(3) and not geometry.resting.has(id) and geometry.tracked.has(id),"update waking piece")
	body.position.z+=.5
	frame(false,true)
	check(ops.size()==1 and ops.has(3),"physics pose without a scene rebuild")
	check(frame()==0,"full packet reuses the transmitted pose")
	body.sleeping=true
	frame()
	check(geometry.resting.has(id) and not geometry.tracked.has(id),"park a sleeping Jolt island")
	# A property assignment alone does not raise Jolt's wake signal.
	body.sleeping=false
	body.sleeping_state_changed.emit()
	body.position.x+=.25
	frame()
	check(ops.size()==1 and ops.has(3) and not geometry.resting.has(id),"Jolt wake reuses the placement")
	piece.hide()
	body.position.z+=.5
	check(frame(false,true)==0,"hidden piece waits for a full packet")
	piece.show()
	body.freeze=true
	frame()
	var mask=game.camera.cull_mask
	game.camera.cull_mask=mask & ~piece.layers
	frame()
	check(not geometry.resting.has(id) and not geometry.pinned.has(piece.mesh),"drop masked piece")
	game.camera.cull_mask=mask
	frame(true)
	frame()
	check(geometry.resting.has(id),"retain after camera reset")
	check(not geometry.movers.has(geometry.resting[id][0]),"resting pieces leave movement packets")
	body.free()
	frame()
	check(ops.has(6) and not geometry.resting.has(id) and not geometry.sleeping_nodes.has(id),"remove retained piece")

func check_dense():
	var node=MultiMeshInstance3D.new()
	var batch=preload("res://src/ue_multimesh.gd").new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=BoxMesh.new()
	batch.instance_count=64
	batch.dense=true
	node.multimesh=batch
	node.material_override=StandardMaterial3D.new()
	game.add_child(node)
	for pass_id in 3:
		for i in 64: batch.set_pose(i,Transform3D(Basis.IDENTITY,Vector3(i,pass_id,0)))
		check(batch.dirty.is_empty() and batch.rewritten,"dense poses do not allocate sparse entries")
		frame()
		check(ops.has(2) and not ops.has(4) and not batch.rewritten,"dense poses sent as a single packed update")
		check(frame()==0,"no repeated dense update on pause")
	node.free()
	frame()

func check_resize():
	var node=MultiMeshInstance3D.new()
	var batch=preload("res://src/ue_multimesh.gd").new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=BoxMesh.new()
	batch.instance_count=128
	batch.visible_instance_count=64
	for i in 128: batch.set_pose(i,Transform3D(Basis.IDENTITY,Vector3(i,0,0)))
	node.multimesh=batch
	node.material_override=StandardMaterial3D.new()
	game.add_child(node)
	frame()
	batch.visible_instance_count=60
	batch.set_pose(3,batch.get_pose(63))
	check(frame()==13+9+52 and ops.has(8) and ops.has(4),"shrink and patch a swapped slot")
	batch.set_pose(63,Transform3D.IDENTITY)
	check(frame()==0,"no hidden slot update")
	batch.visible_instance_count=65
	check(frame()==13+5*48 and ops.has(8),"restore all revealed slots without resending the prefix")
	check(frame()==0,"unchanged resized batch")
	node.free()
	frame()

func check_lighting():
	var link=root.get_node("Uplink")
	var ui=game.overlay
	var saved=game.records.settings.duplicate(true)
	var old_gi=game.indirect
	check(link.rays==0 and link.reflections==0 and not link.photo_paths,"new renderer defaults")
	check(game.auto_fps==(60 if OS.has_feature("windows") else 30),"platform resolution target")
	game.indirect=3
	link.load_lighting(game,{})
	check(game.indirect==2 and link.photo_paths,"migrate photo paths separately from Lumen")
	link.input_row("A 16 1600 900 0 1 1 31",game)
	ui.command("settings")
	ui.command("ue_rt-")
	ui.command("ue_reflections+")
	ui.command("ue_paths-")
	ui.command("back")
	link.load_lighting(game,{})
	link.load_lighting(game,game.records.settings)
	check(link.rays==2 and link.reflections==1 and not link.photo_paths and game.indirect==2,"persist independent lighting settings")
	ui.command("ue_rt+")
	ui.command("ue_reflections-")
	ui.command("ue_reflections-")
	link.input_row("A 16 1600 900 0 1 1 63",game)
	check(link.reflections==3 and link.active_reflections()==game.tr("OPT_UE_CACHE"),"surface cache selection and renderer feedback")
	link.input_row("A 16 1600 900 0 0 0 19",game)
	check(link.active_reflections()==game.tr("OPT_UE_LUMEN"),"surface cache fallback without hardware tracing")
	link.input_row("A 16 1600 900 0 1 1 63",game)
	var previous=game.languages.preference
	for language in game.languages.NAMES:
		game.languages.select(language)
		ui.command("settings")
		link.buf.clear()
		ui.emit_hud()
		var payload=link.buf.data_array.hex_encode()
		for label in [game.tr("OPT_UE_RT"),game.tr("OPT_MIRROR"),game.tr("OPT_PATHS"),game.tr("TIP_RES")%game.auto_fps,
				link.active_lighting(),link.active_reflections()]:
			check(label.to_utf8_buffer().hex_encode() in payload,"renderer option %s in %s"%[label,language])
		ui.command("back")
	game.languages.select(previous)
	game.records.settings=saved
	game.indirect=old_gi
	link.load_lighting(game,saved)

func stage():
	check_transform_bytes()
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="display"
	check_lighting()
	game.mode=1
	game.start()
	game.set_physics_process(false)
	var actor=game.spawn(0,Vector3(1.,.04,-6.))
	await physics_frame
	frame(true)
	check("black" in names.values() and "skin" in names.values() and "portraits" in names.values(),"lobby material tags")
	check(not poses.is_empty(),"expected animated actor")
	for i in poses:
		check(defs[active[i]]==31,"the skin needs normals, UVs, per-vertex color and UV2")
	check(flags.values().any(func(f):return f&1),"first person mesh missing")
	var intact_shadows=shadow_slots()
	check(intact_shadows>0,"shared architecture casts shadows")
	check(frame()==0,"stationary frame should be empty")
	check_resize()
	check_resting()
	check_dense()
	game.photo.begin()
	frame()
	check(not flags.values().any(func(f):return f&1) and poses.size()>=2,"photo mode shows avatar without first-person draws")
	game.photo.finish()
	frame()
	check(flags.values().any(func(f):return f&1),"first person should resume")
	var old=poses.duplicate()
	actor.rig.skin.get_parent().set_bone_pose_rotation(0,Quaternion(Vector3.UP,.42))
	frame(false,true)
	check(poses!=old and ops.has(5) and not ops.has(1),"actor palette in a movement packet")
	check(frame()==0,"full packet reuses the transmitted palette")
	var selected
	for n in game.find_children("*","MultiMeshInstance3D",true,false):
		if not geometry.instances.has(n.get_instance_id()): continue
		if n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		var m=n.multimesh
		if m and m.visible_instance_count>2:
			selected=n
			break
	check(selected!=null,"missing architectural geometry")
	if selected:
		var m=selected.multimesh
		var p=m.get_pose(0)
		check(p!=Transform3D.IDENTITY,"headless renderer lost the building transform")
		m.set_pose(0,p.translated(Vector3(.5,0.,0.)))
		frame()
		check(ops.has(4) and not ops.has(1),"one-slot update")
		selected.position.y+=.1
		frame()
		check(ops.has(3),"batch origin update")
		selected.hide()
		frame()
		check(ops.has(6),"batch despawn")
		selected.show()
		frame()
		check(ops.has(2),"batch respawn")
	game.effects.powder.impact(Vector3.ZERO,Vector3.UP,Vector3.RIGHT,.65)
	game.effects.outage(Vector3(2.,2.,2.),Vector3.UP,true)
	game.effects.contacts.response.burst(game.effects,Vector3(1.,1.,1.),Vector3.RIGHT,1.,1.)
	game.effects.mark(game.effects,Vector3.ZERO,Vector3.RIGHT,1.,true)
	game.effects.mark(game.effects,Vector3.ONE,Vector3.RIGHT,1.)
	game.effects.powder.collapse(Vector3(0.,0.,1.),Vector3(0.,0.,8.),1.)
	game.effects.powder.ejecta.landing(Vector3(0.,.03,4.),.88,game.theme,game.quality)
	game.demo_break()
	var first_chip=Transform3D.IDENTITY
	for i in 2:
		game.effects.tick(.06)
		game.effects.render_flakes()
		frame()
		if i==0 and geometry.particles.batches.has("flake"):
			first_chip=geometry.particles.batches.flake.get_pose(0)
	check("spark" in names.values() and "mineral" in names.values() and "contact" in names.values(),"airborne particles")
	check("flake" in names.values() and "shale" in names.values(),"bright chips and darker stone slivers")
	check(not geometry.fog.is_empty() and geometry.particles.plumes.any(func(p):return p.count>0),
		"collapse fog and airborne powder reach the geometry stream")
	if geometry.particles.batches.has("flake"):
		var chip=geometry.particles.batches.flake.get_pose(0)
		check(chip.is_finite() and first_chip.origin!=chip.origin and first_chip.basis!=chip.basis,"chips move and tumble")
	check(shadow_slots()<intact_shadows,"lost architecture retires its shared shadow casters")
	check_anchors()
	for key in ["mark","red_mark","dust_sprite"]:
		var id=names.find_key(key)
		check(id!=null and (defs[active[id]]&2)!=0 and (flags[id]&2)!=0,key+" with UV and alpha")
	check(frame()==0,"paused particles and fragments should not retransmit")
	var prior=active.size()
	frame(true)
	check(active.size()==prior and not ops.has(6) and not ops.has(7),"reset replays exactly the current scene")
	for map in range(1,7):
		game.layout=map
		game.start()
		await physics_frame
		frame()
		check("black_%d"%map in names.values(),"missing floor material for %d"%map)
		check(frame()==0,"unmodified map should not retransmit")
		if map==2:
			var water=game.hall.spa.water
			var sheet=geometry.particles.batches.cascade.get_pose(0)
			water.impact(game.hall,Vector3.ZERO,1.3,"debris")
			water.tick(game.hall,.15)
			frame()
			check("spray" in names.values(),"water droplets")
			check("crown" in names.values() and "foam" in names.values(),"water sheet and broken rim")
			check(sheet!=geometry.particles.batches.cascade.get_pose(0),"cascade follows the water simulation")
			var pool=names.find_key("water")
			check(pool!=null and slots[pool]>1 and vertices[active[pool]]>=21*21,"shared water patches support surface displacement")
			check(frame()==0,"frozen splashes and cascades stay still")
	print("UE GEOMETRY %s %d checks"%["FAIL" if failures else "OK",checks])
	game.exit_code=1 if failures else 0
	game.shutdown()
