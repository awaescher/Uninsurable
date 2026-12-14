extends SceneTree
# Confirm what reaches behaviour through the actual sensing, collision and
# movement code, independently of the route planner's state-machine tests.
const DT=1./90.
var game
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func place(point):
	game.player.position=point
	game.camera.position=point+Vector3.UP*1.6

func box(point,layer):
	var block=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(3.,2.8,.12)
	block.add_child(shape)
	block.collision_layer=layer
	game.add_child(block)
	block.position=point
	return block

func watch():
	var a=game.spawn(0,Vector3(0.,.01,-3.))
	place(Vector3(0.,.01,2.))
	var sense=a.attention
	a.rotation.y=.0
	for i in 50: sense.perceive(a,DT)
	expect(not sense.looking and sense.recognition==0.,"silent visitor behind actor")
	game.player.noise(4.)
	expect(sense.notice==0.,"outside hearing distance")
	game.player.noise(6.)
	sense.perceive(a,DT)
	expect(sense.notice>0. and a.behaviour.hearing==0.,"response delay")
	for i in 40: sense.perceive(a,DT)
	expect(a.behaviour.hearing>0. and a.behaviour.observed==Vector3.ZERO,"heard without sight")
	var error=a.behaviour.heard.distance_to(game.player.position)
	expect(error>.2 and error<.5,"sound gives approximate position")
	var rate=.0
	var lead=.0
	for i in 85:
		var old=a.rotation.y
		sense.orient(a,DT,a.behaviour.heard,Vector3.ZERO)
		rate=maxf(rate,absf(angle_difference(old,a.rotation.y))/DT)
		lead=maxf(lead,absf(sense.lead))
	expect(rate<5.7 and -a.basis.z.z>.97 and lead>.25,"limited turn with head leading")
	expect(not sense.perceive(a,DT),"one exposed frame is insufficient")
	for i in 28: sense.perceive(a,DT)
	expect(sense.looking,"confirmed sighting")
	var blocker=box(Vector3(0.,1.4,-1.),64)
	await physics_frame
	expect(not sense.perceive(a,DT),"fallen obstacle interrupts sight immediately")
	a.behaviour.sense(a,DT,false)
	expect(a.behaviour.memory==0.,"no observation through rubble")
	blocker.free()
	await physics_frame
	expect(sense.perceive(a,.04),"fast reacquisition")
	# Place the capsule against a wall and drive it into the obstruction.
	# Count motion after collision, including the first grounded frame.
	blocker=box(Vector3(0.,1.4,-2.57),1)
	a.speed=0.
	a.cooldown=20.
	for i in 30:
		await physics_frame
		a.recoil_velocity=Vector3.BACK*2.
		a.tick(DT)
	expect(a.is_on_wall() and a.motion.length()<.05 and a.rig.travel<.2,"blocked feet do not run in place")
	blocker.free()
	a.queue_free()

func crowd():
	var a=game.spawn(0,Vector3(0.,.05,4.))
	var b=game.spawn(1,Vector3(0.,.05,5.6))
	a.intent=Vector3.BACK*a.speed
	b.intent=Vector3.FORWARD*b.speed
	var da=a.attention.space(a,Vector3.BACK,.2)
	var db=b.attention.space(b,Vector3.FORWARD,.2)
	expect(da.x*db.x<-.12,"crossing paths yield in opposite directions")
	b.position.y+=3.
	expect(absf(a.attention.space(a,Vector3.BACK,.6).x)<.01,"another floor is not a neighbour")
	a.queue_free()
	b.queue_free()

func horde():
	var a=game.spawn(3,Vector3(-.69,.01,14.31))
	a.rotation.y=-PI*.5
	place(Vector3(.69,.01,14.31))
	game.mode=2
	var eye=a.position+Vector3.UP
	var end=game.player.position+Vector3.UP
	expect(not game.ray(eye,end,1).is_empty() and game.hall.window_view(eye,end),"transparent lobby pane blocks passage but not sight")
	a.cooldown=.0
	a.reach_step(DT,true,Vector3.RIGHT,1.38)
	expect(a.windup==0.,"glass blocks contact")
	a.position=Vector3(-.69,.01,5.)
	place(Vector3(.69,.01,5.))
	var hp=game.player.hp
	a.reach_step(DT,true,Vector3.RIGHT,1.38)
	expect(a.windup>0. and hp==game.player.hp,"visible anticipation")
	for i in 24: a.reach_step(DT,false,Vector3.RIGHT,1.38)
	expect(a.windup==0. and hp==game.player.hp and a.cooldown>0.,"lost sight before contact")
	a.cooldown=.0
	for i in 24: a.reach_step(DT,true,Vector3.RIGHT,1.38)
	expect(game.player.hp<hp,"completed reach")
	var before=game.player.hp
	for i in 15: a.reach_step(DT,true,Vector3.RIGHT,1.38)
	expect(game.player.hp==before,"no duplicate contact during recovery")
	game.mode=1

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	await physics_frame
	await watch()
	game.enemies.clear()
	await process_frame
	crowd()
	game.enemies.clear()
	await process_frame
	horde()
	if not failed: print("PERCEPTION OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
