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
	var tile=h.section("floor",SITE-Vector3.UP*.1,Vector3(3,.2,3),7.)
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
