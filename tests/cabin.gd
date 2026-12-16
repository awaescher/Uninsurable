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
	key(button,true)
	await wait_steps(5)
	expect(game.called and not game.field.active and game.field.charge==3,"call takes priority")
	if mode==0:
		expect(game.lift_time>13.,"defence interval")
		game.lift_time=.05
	p.yaw=0.
	await wait_steps(166)
	expect(game.opened and h.open_amount==1. and not game.won,"wait for entry")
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
		await wait_steps(33)
		key(KEY_S,false)
		await wait_steps(46)
		expect(game.state=="live" and not game.closing and h.open_amount==1.,"step out to reopen")
		key(KEY_W,true)
		await wait_steps(35)
		key(KEY_W,false)
		await wait_steps(10)
	key(button,true)
	key(button,false)
	await wait_steps(47)
	expect(game.closing and h.open_amount>.45 and h.open_amount<.65 and not game.won,"close in progress")
	expect(game.field.charge==3 and not game.field.active,"close preserves charge")
	await wait_steps(65)
	expect(game.state=="over" and game.won and h.open_amount==0.,"only win after closing")
	expect(h.doors.all(func(id):return h.sections[id].body.position.is_equal_approx(h.sections[id].p)),"solid doors seated")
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
