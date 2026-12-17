extends SceneTree
# Run with --smoke --menu for an isolated, in-memory profile.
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

func mouse(button,pressed,control=false):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.ctrl_pressed=control
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func steps(n):
	for i in n: await physics_frame

func run():
	g=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(g)
	g.test_type="display"
	g.tester=false
	g.mode=1
	var ui=g.overlay
	var b=g.bindings
	ui.command("settings")
	ui.command("controls")
	ui.command("bind"+str(b.FIRE))
	tap(KEY_U)
	ui.command("bind"+str(KEY_2))
	mouse(MOUSE_BUTTON_XBUTTON1,true)
	mouse(MOUSE_BUTTON_XBUTTON1,false)
	expect(b.action(KEY_U)==b.FIRE and b.action(-MOUSE_BUTTON_XBUTTON1)==KEY_2,"bind weapon and fire")
	b.reset()
	b.restore(g.records.settings.keys)
	expect(b.action(KEY_U)==b.FIRE and b.action(-MOUSE_BUTTON_XBUTTON1)==KEY_2,"reload keyboard and mouse")
	expect(not b.assign(KEY_W,b.NEXT) and not b.assign(b.AIM,KEY_F4),"reject scroll holds and reserved keys")
	tap(KEY_ESCAPE)
	expect(ui.page=="settings","back to options")
	tap(KEY_ESCAPE)
	g.start()
	await steps(25)
	tap(KEY_U)
	await steps(2)
	expect(g.player.shots==1,"remapped fire")
	mouse(MOUSE_BUTTON_XBUTTON1,true)
	mouse(MOUSE_BUTTON_XBUTTON1,false)
	expect(g.player.equip==3,"remapped weapon")
	b.reset()
	g.start()
	await steps(25)
	tap(KEY_F4)
	expect(g.show_fps,"F4 detail display")
	tap(KEY_F3)
	expect(not g.show_fps,"F3 detail display")
	b.native_mac=true
	key(KEY_CTRL,true)
	mouse(MOUSE_BUTTON_RIGHT,true,true)
	await steps(5)
	var p=g.player
	expect(p.aim==0. and p.shots==1 and p.slow,"macOS Ctrl-click shoots without aiming")
	expect(not g.field.shots.is_empty(),"live round")
	if g.field.shots.is_empty():
		g.exit_code=1
		g.shutdown()
		return
	var round=g.field.shots[0]
	tap(KEY_P)
	mouse(MOUSE_BUTTON_RIGHT,false)
	key(KEY_CTRL,false)
	var frozen=round.p
	var eye=p.view
	var camera=g.camera
	var start=camera.global_transform
	await steps(5)
	expect(g.state=="photo" and paused and frozen==round.p and camera!=eye,"freeze on P")
	key(KEY_CTRL,true)
	await steps(20)
	var travel=frozen.distance_to(round.p)
	expect(g.state=="photo" and not paused and travel>.24 and travel<1.6,"slow flight")
	expect(camera.global_transform.is_equal_approx(start) and p.shots==1,"no drift or firing")
	var position=p.position
	key(KEY_D,true)
	await steps(9)
	key(KEY_D,false)
	expect(camera.position.distance_to(start.origin)>.09 and p.position.distance_to(position)<.04,"fly without moving player")
	key(KEY_CTRL,false)
	frozen=round.p
	var clock=g.hall.clock
	await steps(12)
	expect(paused and clock==g.hall.clock and frozen==round.p,"refreeze on release")
	key(KEY_CTRL,true)
	await steps(7)
	key(KEY_CTRL,false)
	expect(paused and frozen!=round.p,"repeat stepping")
	b.assign(KEY_CTRL,-MOUSE_BUTTON_XBUTTON2)
	key(KEY_CTRL,true)
	expect(paused,"old key no longer advances")
	key(KEY_CTRL,false)
	mouse(MOUSE_BUTTON_XBUTTON2,true)
	await steps(4)
	expect(g.photo.advancing and not paused,"remapped preview hold")
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(paused and not g.photo.advancing,"focus loss refreezes")
	mouse(MOUSE_BUTTON_XBUTTON2,false)
	b.reset()
	tap(KEY_P)
	expect(not paused and g.state=="live" and g.camera==eye,"return to eye")
	await steps(4)
	mouse(MOUSE_BUTTON_RIGHT,true)
	await steps(6)
	expect(p.aim>.1 and p.shots==1,"normal right button aims")
	mouse(MOUSE_BUTTON_RIGHT,false)
	key(KEY_CTRL,true)
	mouse(MOUSE_BUTTON_RIGHT,true,true)
	key(KEY_CTRL,false)
	expect(b.down(b.FIRE) and not b.down(b.AIM),"Ctrl released before mouse")
	mouse(MOUSE_BUTTON_RIGHT,false)
	expect(not b.down(b.FIRE) and not b.down(b.AIM),"mouse release clears Ctrl-click")
	b.native_mac=false
	g.layout=3
	g.start()
	await steps(12)
	var h=g.hall
	var debris=RigidBody3D.new()
	debris.collision_layer=68
	debris.freeze=true
	h.add_child(debris)
	var c=g.effects.contacts
	var before=c.walls
	var contact={"collider":debris,"position":Vector3.ZERO,"normal":Vector3.LEFT}
	c.imprint(g.effects,contact,1.2,true)
	expect(c.debris_marks==1 and c.walls==before and c.last_size<=.25,"small moving prints stay separate from wall prints")
	debris.queue_free()
	var fronts=h.sections.values().filter(func(s):return s.get("finish","")=="front")
	expect(fronts.size()==154 and h.batches.city_road.instance_count==1 and h.batches.city_crown.instance_count==36,"office fronts and skyline")
	for width in [.422,.396]:
		var front=fronts.filter(func(s):return is_equal_approx(s.size.x,width))[0]
		var normal=front.body.basis.z
		var rack=h.sections[h.supports[front.id][0]]
		var begin=front.p+normal*.05
		var hit=g.ray(begin,front.p-normal*.16,1)
		expect(not hit.is_empty() and hit.collider==front.body,"front owns collision")
		g.field.launch(begin,-normal,1.54)
		expect(not h.sections.has(front.id) and rack.hp<2.1,"round breaks front and reaches cabinet")
		var n=h.affected
		h.hit(rack.id,rack.p,normal,5.)
		expect(not h.sections.has(rack.id) and h.affected==n,"one counter entry per damaged object")
	var enemy=g.spawn(0,Vector3(3.4,.05,12.))
	enemy.die(Vector3.FORWARD,false)
	enemy.credit(false)
	expect(g.records.stats.get("kill",0)==1,"one kill per enemy")
	g.player.switch_to(5)
	g.player.fire()
	expect(g.player.shots==1,"one shot per shell")
	g.start()
	expect(g.hall.affected==0 and g.player.shots==0 and not g.records.stats.has("kill"),"reset counters")
	g.exit_code=1 if failed else 0
	if not failed: print("PHOTO OK ",count," checks")
	g.shutdown()
