extends SceneTree
# Contact and support checks use the same bodies, masks and 90 Hz clock
# as live play. Place the test stack outside the room to isolate its supports.
const Piece=preload("res://src/rubble_body.gd")
const SITE=Vector3(30,0,10)
var failed=false
var count=0

func expect(value,message):
	count+=1
	if not value:
		printerr("FAIL ",message)
		failed=true

func _initialize():
	run.call_deferred()

func drop(fx,center):
	var rb=Piece.new()
	rb.collision_layer=4|64
	rb.collision_mask=1|4
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3(.4,.25,.4)
	rb.add_child(collider)
	rb.position=center
	fx.keep_fragment(rb)
	return rb

func damaged_panel():
	var cut=preload("res://src/panel_cut.gd").new()
	var dim=Vector2(1.2,.8)
	var size=Vector3(dim.x,dim.y,.06)
	var cells=cut.partition(dim,dim*.5,false)
	var wear=PackedFloat32Array()
	for i in 81: wear.append(.07 if i in range(32,49) else .012)
	var skin={"dims":Vector2i.ONE,"cuts":{Vector2i.ZERO:wear}}
	var parts=cut.pieces(cells,size,5,size.z,skin,true)
	expect(parts.size()==cells.size(),"each cell has a result in generation order")
	for i in cells.size():
		var serial=cut.piece(cells[i],size,5,size.z,skin,true)
		var part=parts[i]
		if serial.is_empty():
			expect(part.is_empty(),"a hole stays open")
			continue
		expect(part.mid==serial.mid and part.area==serial.area and part.shape.points==serial.shape.points,
				"parallel cut preserves hull, placement and area")
		expect(part.surface==serial.surface and part.mesh.get_faces()==serial.mesh.get_faces(),
				"parallel cut preserves winding and attributes")
	wear.fill(.07)
	skin.cuts[Vector2i.ZERO]=wear
	for part in cut.pieces(cells,size,5,size.z,skin,true):
		expect(part.is_empty(),"fully breached plate produces no mesh or collider")

func repeated_wear(h,tile):
	for hits in [1,18,19,60]:
		var single={"kind":"floor","size":tile.size,"body":tile.body}
		var batch=single.duplicate()
		var failed_once=false
		for i in hits:
			failed_once=h.structure_model.erode(single,SITE,1.52)
			if failed_once: break
		var failed_batch=h.structure_model.erode(batch,SITE,1.52,hits)
		expect(failed_once==failed_batch and single.slices==batch.slices and single.integrity==batch.integrity,
				"repeated wear keeps tie order and stops at the original failure threshold")

func mixed_page(fx):
	# Fresh and previously scarred faces can share a page. Keep their
	# triangle order when either type is the first draw in that page.
	var cut=preload("res://src/panel_cut.gd").new()
	var dim=Vector2(1.2,.8)
	var size=Vector3(dim.x,dim.y,.06)
	var poly=cut.partition(dim,dim*.5,false).front()
	var fresh=cut.piece(poly,size,5,size.z,{},true)
	var plain=cut.piece(poly,size,5,size.z)
	expect(fresh.surface[Mesh.ARRAY_INDEX]!=null and plain.surface[Mesh.ARRAY_INDEX]==null,"both submission formats")
	expect(fresh.shape.points==plain.shape.points and fresh.mid==plain.mid,"same convex contact hull")
	var material=ShaderMaterial.new()
	material.shader=preload("res://shaders/onyx.gdshader")
	for order in [[fresh,plain,fresh],[plain,fresh,plain]]:
		var draw=preload("res://src/shard_draw.gd").new()
		var expected=PackedVector3Array()
		var pending=[]
		var bodies=[]
		for part in order:
			var body=Piece.new()
			var visual=MeshInstance3D.new()
			visual.mesh=part.mesh
			body.add_child(visual)
			body.position=SITE
			fx.add_child(body)
			bodies.append(body)
			pending.push_front([visual,SITE,part.surface])
			expected.append_array(part.mesh.get_faces())
		draw.build(fx,material,pending,false)
		draw.sync(fx)
		expect(draw.pages.size()==1 and draw.pages[0].node.mesh.get_faces()==expected,"indexed and unindexed triangles retain order")
		var before=draw.pages[0].node.custom_aabb
		bodies[1].position.x+=2.
		draw.sync(fx)
		var center=bodies[1].global_transform*order[1].mesh.get_aabb().get_center()
		expect(not before.has_point(center) and draw.pages[0].node.custom_aabb.has_point(center),"group bounds follow moving shards")
		for body in bodies: body.free()
		expect(draw.pages.is_empty(),"mixed page retires after last piece")

func run():
	if not "--smoke" in OS.get_cmdline_user_args() or not "--menu" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="rubble_test"
	game.mode=1
	game.start()
	var h=game.hall
	var fx=game.effects
	damaged_panel()
	mixed_page(fx)
	var tile=h.section("floor",SITE-Vector3.UP*.1,Vector3(3,.2,3),7.)
	repeated_wear(h,tile)
	var lower=drop(fx,SITE+Vector3.UP*.24)
	var upper=drop(fx,SITE+Vector3.UP*.59)
	await process_frame
	expect(not lower.freeze and not upper.freeze,"no suspension in flight")
	for i in 115: await process_frame
	expect(lower.freeze and upper.freeze,"both supported pieces settle")
	expect(lower.support==tile.body and upper.support==lower,"only upward contacts carry the pile")
	expect(lower.max_contacts_reported==0 and upper.max_contacts_reported==0,"resting contacts no longer reported")
	var ray=game.ray(SITE+Vector3.UP,SITE,64)
	expect(ray.get("collider")==upper,"settled piece still blocks movement")
	if tile.body.has_user_signal(&"surface_changed"): tile.body.emit_signal(&"surface_changed")
	expect(not lower.freeze and not upper.freeze and upper.max_contacts_reported==3,"surface change wakes the stack")
	for i in 95: await process_frame
	expect(upper.freeze,"stack can settle again")
	lower.wake()
	lower.apply_central_impulse(Vector3.RIGHT*2.)
	# Jolt publishes the post-impulse velocity at the next state sync.
	for i in 3: await process_frame
	expect(not lower.freeze and not upper.freeze and lower.linear_velocity.x>.1,"impulse releases dependent pieces")
	var extra=drop(fx,SITE+Vector3(-1,.38,0))
	for i in 100: await process_frame
	expect(extra.freeze,"nearby piece has independent support")
	tile.body.queue_free()
	for i in 38: await process_frame
	expect(not extra.freeze and extra.position.y<-.3,"loss of a floor releases the collider")
	# Reproduce the order at shutdown when one support starts a chain
	# of wake notifications after another piece has already left the tree.
	var exiting=drop(fx,SITE+Vector3.UP)
	var visual=MeshInstance3D.new()
	visual.mesh=BoxMesh.new()
	visual.material_override=StandardMaterial3D.new()
	exiting.add_child(visual)
	fx.trim_draw.track(fx,visual,Vector3.ZERO)
	var batch=fx.trim_draw.batches[visual.material_override][0]
	fx.fragments.erase(exiting)
	fx.remove_child(exiting)
	exiting.rest_changed.emit()
	expect(batch.slots.is_empty() and batch.moving.is_empty(),"released trim stays removed after late wake")
	exiting.free()
	game.exit_code=1 if failed else 0
	if not failed: print("RUBBLE OK ",count," checks")
	game.shutdown()
