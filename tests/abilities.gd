extends SceneTree
# Exercise real input, flight, local wall collision and Jolt in the Lobby.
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

func held(code,pressed):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func step(n):
	for i in n: await physics_frame

func controls():
	var b=g.bindings
	b.restore({KEY_B:KEY_B})
	expect(b.action(KEY_B)==KEY_NONE and b.action(KEY_MINUS)==KEY_MINUS and OS.find_keycode_from_string("Minus")==KEY_MINUS,"migrate the old B default to the key after zero")
	b.restore({KEY_B:KEY_H})
	expect(b.action(KEY_H)==KEY_MINUS,"keep a customized DORN key")
	b.reset()
	for label in ["ß","-","°"]:
		b.after_zero_label=label.unicode_at(0)
		expect(b.name_for(KEY_MINUS)==label,"native label "+label)
	b.after_zero_label=0
	expect(OS.find_keycode_from_string("Ctrl")==KEY_CTRL and OS.find_keycode_from_string("Space")==KEY_SPACE,"Unreal key names")
	b.restore({KEY_V:KEY_V,KEY_Y:KEY_Z,KEY_F:KEY_F,KEY_X:KEY_X,KEY_R:KEY_H})
	expect(b.action(KEY_F)==KEY_F and b.action(KEY_CTRL)==KEY_CTRL and b.action(KEY_X)==KEY_NONE and b.action(KEY_H)==KEY_R,"old profile migrated")
	b.reset()
	for side in [true,false]:
		g.start()
		var p=g.player
		await step(9)
		held(KEY_A,true)
		held(KEY_C,true)
		await step(5)
		expect(p.crouch and p.slide<=0.,"moving crouch without slide")
		held(KEY_C,false)
		held(KEY_CTRL,true)
		if not side: held(KEY_W,true)
		await step(3)
		expect(not p.crouch and p.slow,"standing, slow")
		p.key(KEY_SPACE)
		await step(3)
		var aim=Vector3.LEFT if side else Vector3(-1,0,-1).normalized()
		expect(p.dash>0. and p.dash_dir.is_equal_approx(aim) and p.velocity.y>0.,"directional dive "+str(aim))
		held(KEY_A,false)
		held(KEY_W,false)
		held(KEY_CTRL,false)
		await step(2)
	g.mode=0
	g.start()
	g.player.position=Vector3(0,.05,-16.5)
	g.field.charge=3
	held(KEY_F,true)
	await step(6)
	expect(g.called and not g.field.active and g.field.charge==3,"lift has priority for entire hold")
	held(KEY_F,false)
	await step(3)
	g.mode=1

func pulse():
	g.start()
	var p=g.player
	var f=g.field
	p.position=Vector3(0,.04,8.)
	await step(5)
	for i in 2: g.spawn(0,Vector3(2,.05,-6.-i)).die(Vector3.FORWARD,false)
	held(KEY_F,true)
	await step(2)
	expect(not f.active and f.charge==2,"two frags insufficient")
	g.spawn(0,Vector3(2,.05,-10.)).die(Vector3.FORWARD,false)
	await step(2)
	expect(not f.active and f.charge==3,"no automatic activation")
	held(KEY_F,false)
	await step(2)
	var near=g.spawn(0,Vector3(0,.04,4.))
	var other=g.spawn(0,Vector3(2,.04,6.))
	var far=g.spawn(0,Vector3(0,.04,-2.61))
	for a in [near,other,far]:
		a.speed=0.
		a.cooldown=20.
	held(KEY_F,true)
	await step(4)
	expect(f.active and f.charge==0,"charge consumed")
	g.sound.voices.pressure(g,Vector3(.4,1.3,5.),Vector3(.4,1.3,3.))
	expect(near.duck==0.,"no slow projectile evasion")
	held(KEY_F,false)
	await step(4)
	expect(near.inactive() and other.inactive() and not far.inactive(),"10 m range")
	expect(near.ground.active and not other.ground.active,"only some fire from the floor")
	await step(180)
	var dist=4.-near.rig.dynamics.Pelvis[0].position.z
	print("Pulse travel ",dist," m")
	expect(dist>5.9 and dist<8.2 and f.charge==0,"throw distance and no self charge")
	await step(410)
	expect(near.ground.flashes>0,"return fire after settling")

func stake():
	g.start()
	var p=g.player
	var f=g.field
	p.position=Vector3(2.4,.04,11.)
	p.key(g.bindings.action(KEY_0))
	expect(p.equip==p.ZYKLON,"zero still selects Zyklon")
	p.key(g.bindings.action(KEY_MINUS))
	await step(33)
	var bolt=p.action.bolt
	expect(p.equip==p.DORN and bolt.visible and bolt.mesh.get_aabb().size.is_equal_approx(Vector3(.05,.5,.05)),"visible steel bolt")
	expect(bolt.position.y<.07 and bolt.position.y>.03,"seated below the shroud")
	p.fire()
	expect(p.ammo[p.DORN]==0 and is_equal_approx(p.reload_time,p.ADLER_RELOAD*2.),"single shot and double reload")
	await step(20)
	expect(not bolt.visible and not p.rig.loaded_bolt.visible,"empty after firing")
	await step(181)
	expect(p.ammo[p.DORN]==1 and bolt.visible and p.rig.loaded_bolt.visible,"loaded again")
	g.start()
	p=g.player
	f=g.field
	p.position=Vector3(.8,.04,16.)
	var a=g.spawn(0,Vector3(.8,.04,16.3))
	a.speed=0.
	a.cooldown=12.
	await step(5)
	var sk=a.rig.skeleton
	var point=sk.global_transform*a.rig.skeleton.get_bone_global_pose(a.rig.id.ThighL).origin
	point.y-=.13
	var start=point-Vector3.BACK*.42
	var wall=g.ray(start,start+Vector3.BACK*7.,1)
	expect(not wall.is_empty(),"wall behind target")
	f.launch(start,Vector3.BACK,p.POWER[p.DORN],false,0.,false,"stake")
	await step(5)
	expect(a.dead and a.pins==1 and not a.ground.active and a.rig.cuts.is_empty(),"lethal contact before wall, limb intact")
	await step(95)
	var mounts=f.stakes.anchors
	print("Pins ",mounts.size()," loose ",f.stakes.loose.size()," target ",point," wall ",wall.position)
	expect(mounts.size()==1,"wall retained a pin")
	if mounts.size()!=1: return
	var m=mounts[0]
	expect(not m.pin.is_empty(),"mounted actor")
	if m.pin.is_empty(): return
	var wear=g.hall.sections[m.id].slices[0].duplicate()
	expect(m.pin.bone=="ThighL" and m.shaft.visible,"correct limb")
	var leg=a.rig.dynamics.ThighL[0]
	var hold=leg.global_position
	print("Held at ",hold," anchor ",m.pin.anchor.position)
	expect(hold.distance_to(m.pin.anchor.position)<.38 and hold.z>18.35,"carried and held by leg")
	for i in 18:
		var h=g.ray(m.pos+m.normal*.45,m.pos-m.normal*.55,1)
		if h.is_empty(): break
		g.hall.surface_hit(h,p.POWER[p.ADLER],false,"cleave",m.normal,true)
		await step(2)
		if mounts.is_empty(): break
	await step(125)
	expect(mounts.is_empty() and a.pins==0 and f.stakes.loose.size()==1,"loss of local support drops the bolt")
	expect(leg.global_position.y<hold.y-.18,"leg free under gravity")

	# Compare a fresh wall at the same position, without the actor.
	g.start()
	await step(3)
	var h=g.ray(start,start+Vector3.BACK*7.,1)
	var id=h.collider.get_meta("section")
	g.field.launch(start,Vector3.BACK,g.player.POWER[g.player.ADLER],false,0.,false,"cleave")
	expect(g.hall.sections[id].slices[0]==wear,"DORN preserves Adler wall damage after carrying an actor")

func angled_impact(slow):
	g.start()
	var p=g.player
	p.position=Vector3(.8,.05,16.05)
	p.yaw=PI
	p.key(g.bindings.action(KEY_MINUS))
	var a=g.spawn(0,Vector3(.8,.05,17.65))
	a.speed=0.
	a.cooldown=40.
	await step(34)
	var sk=a.rig.skeleton
	var point=sk.global_transform*sk.get_bone_global_pose(a.rig.id.Chest).origin+Vector3.UP*.09
	var dir=g.camera.position.direction_to(point)
	p.pitch=asin(dir.y)
	p.yaw=atan2(-dir.x,-dir.z)
	p.always_on=slow
	await step(2)
	p.queued_fire=true
	await step(260 if slow else 42)
	expect(a.dead and a.pins==1 and p.shots==1 and g.field.stakes.anchors.size()==1,"downward contact holds, slow="+str(slow))
	for side in ["L","R"]:
		var shoe=a.rig.dynamics["Foot"+side][0]
		var floor_hit=g.ray(shoe.global_position+Vector3.UP*.43,shoe.global_position-Vector3.UP*.62,1)
		expect(not shoe.freeze and not floor_hit.is_empty() and shoe.global_position.y>floor_hit.position.y+.02,"feet clear floor after carry "+side)

func concurrent_contacts():
	var a=g.spawn(0,Vector3(.4,.04,5.))
	for key in ["UpperArmL","ThighR","ElbowR","Head","Head"]:
		var sk=a.rig.skeleton
		var point=sk.global_transform*sk.get_bone_global_pose(a.rig.id[key]).origin
		var hit={"collider":a,"zone":"arms","position":point,"bone":key}
		var shot={"style":"cleave","passed":{},"scatter":false,"v":Vector3.FORWARD,"power":5.25}
		g.field.actor_contact(shot,hit)
	expect(a.rig.cuts.size()==4 and a.rig.joints.size()==12,"five simultaneous contacts release four distinct joints")
	await step(20)
	expect(a.rig.dynamics.Chest[0].global_position.is_finite(),"released chains continue simulating")

func run():
	g=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(g)
	g.test_type="show"
	g.mode=1
	await controls()
	await pulse()
	await stake()
	await concurrent_contacts()
	await angled_impact(false)
	await angled_impact(true)
	if not failed: print("ABILITIES OK ",count," checks")
	g.exit_code=1 if failed else 0
	g.shutdown()
