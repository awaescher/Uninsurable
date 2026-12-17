extends SceneTree
# Use the input map, a live capsule and the doors' real travel time.
var game
var failed=false
var checks=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	checks+=1
	if not ok:
		failed=true
		printerr("FAIL ",game.layout," ",game.mode," ",label," ",game.player.position)

func key(code,pressed):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func wait_steps(n):
	for i in n: await physics_frame

func obstruction(h):
	key(KEY_F,true)
	key(KEY_F,false)
	await wait_steps(31)
	var gap=h.open_amount
	var guest=game.spawn(0,Vector3(0,.04,-19.17))
	guest.speed=0.
	guest.cooldown=90.
	await wait_steps(7)
	expect(not game.closing and h.open_amount>gap and h.cabin.blocked,"visitor reverses moving doors")
	await wait_steps(310)
	expect(not game.won and h.open_amount==1. and h.cabin.retry==3.,"occupied doorway keeps timer stopped")
	guest.position=Vector3(3.,.04,-15.)
	await wait_steps(130)
	key(KEY_F,true)
	key(KEY_F,false)
	await wait_steps(133)
	expect(not game.closing and h.cabin.retry>0. and h.cabin.retry<.2,"three seconds after clearing, no F bypass")
	await wait_steps(35)
	expect(game.closing and h.open_amount<.85,"automatic retry after visitor")
	var prop=RigidBody3D.new()
	prop.collision_layer=4
	prop.collision_mask=1
	prop.gravity_scale=0.
	prop.position=Vector3(.1,1.3,-17.8)
	var shape=CollisionShape3D.new()
	shape.shape=SphereShape3D.new()
	shape.shape.radius=.11
	prop.add_child(shape)
	h.add_child(prop)
	prop.linear_velocity=Vector3(0,0,-24.)
	await wait_steps(11)
	expect(not game.closing and h.cabin.retry>0. and prop.position.z< -19.5,"flying object interrupts second attempt")
	prop.queue_free()
	await wait_steps(44)
	expect(h.open_amount==1. and h.cabin.retry>2.5,"delay counts from fully open")
	await wait_steps(270)
	expect(game.closing and not game.won,"automatic retry after flying object")
	game.field.launch(Vector3(0,1.7,-17.95),Vector3.FORWARD,1.)
	await wait_steps(4)
	expect(game.closing and h.cabin.retry==0.,"round crossing the opening does not interrupt")

func trip(room,mode):
	game.layout=room
	game.mode=mode
	game.start()
	game.tester=false
	var h=game.hall
	var p=game.player
	p.position=Vector3(0,.05,-15.08)
	p.yaw=PI
	var button=KEY_H if room==3 else KEY_F
	game.bindings.assign(KEY_F,button)
	game.field.charge=3
	await wait_steps(8)
	expect(game.lift_action()=="ACT_LIFT" and h.open_amount==0.,"call prompt even looking away")
	var wave=game.wave
	var enemies=game.enemies.size()
	key(button,true)
	await wait_steps(5)
	expect(game.called and not game.field.active and game.field.charge==3,"call takes priority")
	if mode!=1:
		expect(game.lift_time>13. and game.wave==wave+1 and game.enemies.size()>enemies,"defence interval and wave")
		# Keep the empty-door timing test separate from the occupied trip.
		for actor in game.enemies:
			actor.speed=0.
			actor.cooldown=90.
	else:
		expect(game.lift_time>5.9 and game.enemies.is_empty() and game.wave==wave,"sandbox waits without spawning enemies")
	if room==0 and mode==1:
		await wait_steps(510)
		expect(not game.opened and h.open_amount==0.,"no premature arrival")
	else: game.lift_time=.05
	p.yaw=0.
	await wait_steps(166)
	expect(game.opened and h.open_amount==1. and not game.won,"wait for entry")
	var leaf=h.sections[h.doors[0]]
	var angle=leaf.body.basis.z
	var faces=leaf.parts.filter(func(a):return a[2].basis.get_scale().x>1.4 and a[2].basis.get_scale().y>1.4)
	var outer=faces[-1]
	var inner=faces[0]
	h.hit(leaf.id,leaf.body.position,angle,1.)
	var panel=leaf.metal
	expect(panel.node.material_override==h.materials[outer[0]] and panel.rear.node.material_override==h.materials[inner[0]],"both original finishes")
	if panel.node.material_override is ShaderMaterial:
		var anchor=panel.node.get_instance_shader_parameter("stone_origin")
		expect(Vector3(anchor.x,anchor.y,anchor.z).is_equal_approx(outer[2].origin),"material coordinates follow sliding panel")
	var original=panel.node.mesh
	h.hit(leaf.id,leaf.body.position,-angle,1.)
	expect(panel.node.mesh==original and panel.rear.has("last_center"),"interior dents independently")
	key(KEY_W,true)
	await wait_steps(62)
	expect(not game.won and game.lift_action()=="","threshold")
	await wait_steps(40)
	key(KEY_W,false)
	await wait_steps(15)
	expect(p.is_on_floor() and p.position.z< -20.65 and game.lift_action()=="ACT_CLOSE","walk inside past former limit")
	expect(game.state=="live" and not game.closing and game.field.charge==3,"hold does not confirm")
	key(button,false)
	await wait_steps(3)
	if room==0 and mode==1:
		key(button,true)
		await wait_steps(3)
		key(button,false)
		key(KEY_S,true)
		await wait_steps(55)
		key(KEY_S,false)
		await wait_steps(46)
		expect(game.state=="live" and not game.closing and h.open_amount==1.,"step out to reopen")
		key(KEY_W,true)
		await wait_steps(57)
		key(KEY_W,false)
		await wait_steps(10)
	if room==0 and mode==1:
		await obstruction(h)
		await wait_steps(25)
	else:
		key(button,true)
		key(button,false)
		await wait_steps(47)
	expect(game.closing and h.open_amount>.2 and h.open_amount<.85 and not game.won,"close in progress")
	expect(game.field.charge==3 and not game.field.active,"close preserves charge")
	await wait_steps(90)
	expect(game.state=="over" and game.won and h.open_amount==0.,"only win after closing")
	expect(h.doors.all(func(id):return h.sections[id].body.position.is_equal_approx(h.sections[id].p)),"solid doors seated")
	expect(panel.node.global_transform.is_equal_approx(outer[2]) and panel.node.mesh==original,"finish stays with moving leaf")
	expect(game.records.stats.has("escape")==(mode==0),"escape award stays in Escape")
	print("Cabin ",room," mode ",mode," position ",p.position)
	# Flush the last Jolt contact callbacks before starting the next room.
	await process_frame

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="display"
	for room in 7: await trip(room,1)
	await trip(0,0)
	await trip(0,2)
	game.mode=1
	game.start()
	var h=game.hall
	var p=game.player
	expect(not game.called and not game.opened and not game.closing and game.lift_action()=="","reset away from lift")
	p.position=Vector3(0,.04,-16.5)
	h.remove_section(h.doors[0],Vector3(0,1.3,-19.),Vector3.BACK,false)
	expect(game.lift_action()=="" and not game.use_lift(),"destroyed lift disabled")
	game.start()
	h=game.hall
	game.player.position=Vector3(0,.04,-16.5)
	game.call_lift()
	game.lift_time=.05
	await wait_steps(170)
	var visitor=game.spawn(0,Vector3(.1,.04,-21.5))
	visitor.speed=0.
	await wait_steps(12)
	expect(not visitor.dead and visitor.is_on_floor(),"cabin is inside the room for actors")
	h.remove_section(h.cabin.deck,Vector3(0,0,-21.),Vector3.UP,false)
	expect(not game.won and game.reason=="END_DESTROYED" and not h.lift_ok,"cabin floor loss")
	if not failed: print("CABIN OK ",checks," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
