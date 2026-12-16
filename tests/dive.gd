extends SceneTree
# Drive the actual key path and freeze the skinned visitor, not a mock camera.
var g
var count=0
var failed=false

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func key(code,pressed):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func wait_steps(n):
	for i in n: await physics_frame

func bone(rig,label):
	return rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id[label]).origin

func trial(buttons,heading,steer=KEY_NONE):
	var p=g.player
	p.position=Vector3(0.,11.05,0.)
	p.velocity=Vector3.ZERO
	p.yaw=0.
	await wait_steps(42)
	var origin=p.position
	expect(p.is_on_floor(),"level start")
	key(KEY_CTRL,true)
	for code in buttons: key(code,true)
	await wait_steps(3)
	tap(KEY_SPACE)
	await wait_steps(3)
	expect(p.dash>0. and p.dash_dir.is_equal_approx(heading) and not p.is_on_floor(),"immediate takeoff "+str(heading))
	var peak=0.
	var eye=0.
	var ticks=0
	var corrected=false
	var photographed=false
	var release=steer==KEY_S
	var clock=p.body_time-p.dive_age
	var drift=0.
	while p.dash>0. and ticks<1300:
		drift=maxf(drift,absf(p.dive_age-(p.body_time-clock)))
		peak=maxf(peak,p.position.y-origin.y)
		eye=maxf(eye,g.camera.position.y-origin.y)
		if not corrected and p.dive_age>=.21 and steer!=KEY_NONE:
			corrected=true
			for code in buttons: key(code,false)
			key(steer,true)
		if not photographed and p.dive_age>=.4:
			photographed=true
			for code in buttons: key(code,false)
			if steer!=KEY_NONE: key(steer,false)
			var pose=p.position
			var view=g.camera.global_transform
			var head=bone(p.rig,"Head")
			var foot=(bone(p.rig,"FootL")+bone(p.rig,"FootR"))*.5
			var span=head-foot
			expect(span.normalized().dot(heading)>.91 and absf(span.y)<.38 and span.length()>1.27,"horizontal visitor "+str(span))
			tap(KEY_P)
			await process_frame
			await process_frame
			expect(g.state=="photo" and paused and p.position==pose and head.is_equal_approx(bone(p.rig,"Head")),"P holds airborne pose")
			expect(g.camera.is_position_in_frustum(head) and g.camera.is_position_in_frustum(foot),"photo frames both ends")
			tap(KEY_P)
			expect(g.state=="live" and not paused and view.is_equal_approx(g.camera.global_transform),"P restores view")
			if steer!=KEY_NONE: key(steer,true)
			if release: key(KEY_CTRL,false)
		await physics_frame
		ticks+=1
	for code in buttons: key(code,false)
	if steer!=KEY_NONE: key(steer,false)
	key(KEY_CTRL,false)
	var delta=p.position-origin
	print("Dive ",heading," steer ",steer," delta ",delta," peak %.3f eye %.3f ticks %d"%[peak,eye,ticks])
	var seconds=float(ticks)/Engine.physics_ticks_per_second
	expect(photographed and drift<.002 and peak>1.5 and eye>2.22,"airborne arc on world clock")
	if release: expect(seconds>6. and seconds<7.2,"release Ctrl mid-flight for normal speed")
	else: expect(seconds>12.6 and seconds<13.2,"hold Ctrl for full slow motion")
	expect(delta.dot(heading)>6. and delta.dot(heading)<8.6 and p.is_on_floor(),"landing distance")
	if steer==KEY_D: expect(delta.x>.75 and delta.x<2.1,"partial right correction")
	elif steer==KEY_S: expect(delta.dot(heading)<7.2,"reverse input brakes without reversing")
	else: expect(delta.slide(heading).length()<.09,"no lateral drift")
	await wait_steps(34)
	expect(p.dive_pose==0. and not p.crouch and p.height>1.51,"stand after landing")

func run():
	g=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(g)
	g.test_type="display"
	g.mode=1
	g.start()
	g.tester=false
	# A level track above the lobby gives all eight directions equal room.
	var ground=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(23.,.4,23.)
	ground.add_child(col)
	g.add_child(ground)
	ground.position.y=10.8
	for pair in [[[KEY_W],Vector3.FORWARD],[[KEY_A],Vector3.LEFT],[[KEY_S],Vector3.BACK],[[KEY_D],Vector3.RIGHT],
			[[KEY_A,KEY_W],Vector3(-1,0,-1)],[[KEY_D,KEY_W],Vector3(1,0,-1)],[[KEY_A,KEY_S],Vector3(-1,0,1)],[[KEY_D,KEY_S],Vector3(1,0,1)]]:
		await trial(pair[0],pair[1].normalized())
	await trial([KEY_W],Vector3.FORWARD,KEY_D)
	await trial([KEY_W],Vector3.FORWARD,KEY_S)
	tap(KEY_SPACE)
	await wait_steps(6)
	expect(g.player.velocity.y>0. and g.player.dash<=0. and g.player.dive_pose==0.,"normal jump unchanged")
	if not failed: print("DIVE OK ",count," checks")
	g.exit_code=1 if failed else 0
	g.shutdown()
