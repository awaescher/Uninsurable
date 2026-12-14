extends SceneTree
# Real CharacterBody3D movement in the undamaged central aisle of the Lobby.
const DT=1./90.
var game
var p
var count=0
var failed=false

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func held(code,pressed):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func advance(n):
	for i in n:
		await physics_frame
		p.step(DT*Engine.time_scale)

func box(point,size,layer):
	var block=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	block.add_child(shape)
	block.collision_layer=layer
	game.add_child(block)
	block.position=point
	return block

func reset():
	p.position=Vector3(.1,.01,2.)
	p.velocity=Vector3.ZERO
	p.yaw=.0
	await advance(7)
	expect(p.is_on_floor(),"start on floor")

func jump():
	await reset()
	p.key(KEY_SPACE)
	await advance(1)
	expect(p.velocity.y>6.4 and p.velocity.y<6.7 and not p.vault.active,"regular jump impulse")
	await advance(22)
	expect(p.position.y>.94 and p.rig.airborne>.95,"unassisted jump")
	p.key(KEY_SPACE)
	await advance(29)
	expect(p.jump_buffer==.0 and p.velocity.y< -4.,"early jump expires")
	p.key(KEY_SPACE)
	await advance(12)
	expect(p.jump_buffer==.0 and p.velocity.y>5.,"short press before landing jumps again")
	await advance(41)
	Engine.time_scale=p.SLOW_RATE
	p.key(KEY_SPACE)
	await advance(13)
	expect(p.jump_buffer==.0 and p.position.y>.6,"slow motion buffer uses real time")
	Engine.time_scale=1.
	game.shake=1.
	var peak=.0
	for i in 28:
		await advance(1)
		peak=maxf(peak,p.position.y+p.height-game.camera.position.y)
	expect(peak>.068 and peak<.14 and p.is_on_floor(),"compression with no second jump")
	game.shake=.0
	p.camera_step(.0)
	expect(absf(p.position.y+p.height-game.camera.position.y)<.001 and absf(game.camera.rotation.x)<.001,"shake off and level aim")
	await advance(35)
	expect(p.rig.compression==.0,"landing recovers")

func barriers():
	await reset()
	var block=box(Vector3(.1,.49,.95),Vector3(2.,.98,.32),64)
	await physics_frame
	p.velocity=Vector3.FORWARD*7.
	expect(p.vault.begin(p,Vector3.FORWARD),"clear path over rubble")
	var fast_runout=p.vault.runout
	p.vault.active=false
	p.velocity=Vector3.FORWARD*4.2
	expect(p.vault.begin(p,Vector3.FORWARD) and p.vault.runout<fast_runout-.21,"momentum affects landing distance")
	p.vault.active=false
	p.velocity=Vector3.FORWARD*7.
	block.position.y+=.74
	p.position.y+=.74
	await physics_frame
	expect(not p.vault.begin(p,Vector3.FORWARD),"reject an unsupported landing")
	p.position.y-=.74
	block.position.y-=.74
	await physics_frame
	var roof=box(Vector3(.1,2.52,.9),Vector3(2.,.16,2.65),1)
	await physics_frame
	expect(not p.vault.begin(p,Vector3.FORWARD),"head clearance")
	roof.free()
	var wall=box(Vector3(.1,1.8,-.52),Vector3(2.,3.6,.2),1)
	await physics_frame
	expect(not p.vault.begin(p,Vector3.FORWARD),"blocked landing")
	wall.free()
	block.collision_layer=1
	await physics_frame
	p.velocity=Vector3.FORWARD*2.
	expect(not p.vault.begin(p,Vector3.FORWARD),"no automatic climb from a walk")
	held(KEY_W,true)
	held(KEY_SHIFT,true)
	await physics_frame
	p.velocity=Vector3.FORWARD*7.
	p.key(KEY_SPACE)
	await advance(1)
	expect(p.vault.active,"existing sprint and jump trigger")
	var peak=.0
	var previous=p.position
	var worst=.0
	var wall_contact=false
	var phase=p.rig.travel
	for i in 64:
		await advance(1)
		peak=maxf(peak,p.position.y)
		worst=maxf(worst,p.position.distance_to(previous))
		wall_contact=wall_contact or p.is_on_wall()
		previous=p.position
		if i==28: expect(phase==p.rig.travel,"no air strides")
	expect(peak>1. and peak<1.24 and not p.vault.active and p.position.z<.1 and p.is_on_floor(),"over and down")
	expect(worst<.18 and not wall_contact,"no teleport or clipping")
	await advance(12)
	expect(p.rig.travel>phase,"stride resumes")
	held(KEY_W,false)
	held(KEY_SHIFT,false)
	await reset()
	held(KEY_W,true)
	held(KEY_SHIFT,true)
	await physics_frame
	p.velocity=Vector3.FORWARD*7.
	p.key(KEY_SPACE)
	await advance(13)
	expect(p.vault.active,"second takeoff")
	wall=box(Vector3(.1,1.8,.46),Vector3(2.,3.6,.14),1)
	await advance(70)
	expect(not p.vault.active and p.position.z>.85,"new obstruction interrupts arc")
	await advance(18)
	var bob=p.bob
	var stopped=p.rig.travel
	await advance(28)
	expect(absf(p.bob-bob)<.01 and absf(p.rig.travel-stopped)<.01 and p.speed<.02,"no footfalls against a wall")
	held(KEY_W,false)
	held(KEY_SHIFT,false)
	block.free()
	wall.free()

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	p=game.player
	await jump()
	await barriers()
	if not failed: print("TRAVERSAL OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
