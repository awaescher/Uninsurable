extends SceneTree
# Watch the actual joint pivots from impact through the landing. A plausible
# final pose can hide an overstretched arm during the first few frames.
var g
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func joints(rig):
	var links=[]
	for joint in rig.joints.values():
		var a=joint.get_node(joint.node_a)
		var b=joint.get_node(joint.node_b)
		links.append([a,a.to_local(joint.global_position),b,b.to_local(joint.global_position)])
	return links

func impact(bone,at,obstacle=false,turned=false,check_hold=true):
	g.start()
	g.player.position=at-Vector3.BACK*1.6
	var a=g.spawn(0,at)
	a.speed=0.
	a.cooldown=30.
	for i in 6: await physics_frame
	var rig=a.rig
	if turned: a.rotate_y(PI)
	var sk=rig.skeleton
	var point=sk.global_transform*sk.get_bone_global_pose(rig.id[bone]).origin
	if bone=="UpperArmL":
		point=point.lerp(sk.global_transform*sk.get_bone_global_pose(rig.id.ElbowL).origin,.35)
	if obstacle:
		var block=StaticBody3D.new()
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(1.2,.69,.24)
		block.add_child(col)
		block.position=Vector3(at.x,.39,at.z+.84)
		g.hall.add_child(block)
		await physics_frame
	var f=g.field
	f.launch(point,Vector3.BACK,g.player.POWER[g.player.DORN],false,0.,false,"stake")
	var s=f.shots.back()
	f.actor_contact(s,{"collider":a,"position":point,"bone":bone,"zone":"arms"})
	var links=joints(rig)
	var gap=0.
	var peak_travel=0.
	var max_speed=0.
	var distance=0.
	var origin=rig.dynamics.Pelvis[0].position
	for i in 162:
		await physics_frame
		for link in links:
			gap=maxf(gap,link[0].to_global(link[1]).distance_to(link[2].to_global(link[3])))
		for rec in rig.dynamics.values():
			max_speed=maxf(max_speed,rec[0].linear_velocity.length())
		var travel=origin.distance_to(rig.dynamics.Pelvis[0].position)
		peak_travel=maxf(peak_travel,travel-distance)
		distance=maxf(distance,travel)
	print("Pin ",bone," z ",at.z," obstacle ",obstacle," peak gap %.4f, speed %.2f, travel %.2f, pins %d"%[gap,max_speed,distance,a.pins])
	expect(gap<.085,"joint separation "+bone)
	expect(max_speed<13. and peak_travel<.27,"no whip "+bone)
	if not obstacle and at.z<16.35:
		expect(peak_travel>.22,"rapid whole-body displacement "+bone)
	if obstacle: expect(distance<1.6,"divider stops the body")
	if not check_hold: return
	if obstacle or at.z<10. or (bone=="WristR" and not turned):
		expect(a.pins==0 and distance<6.,"release when blocked or too far")
	else:
		expect(a.pins==1 and f.stakes.anchors.size()==1,"near wall holds "+bone)
		if a.pins==1 and not f.stakes.anchors.is_empty():
			var pin=f.stakes.anchors[0].pin
			expect(pin.bone==bone and f.stakes.contact(pin).distance_to(pin.anchor.global_position)<.06,"contact stays on "+bone)

func run():
	g=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(g)
	g.test_type="display"
	g.mode=1
	await impact("UpperArmL",Vector3(.8,.04,16.3))
	# First the wrist is a forearm length beyond the chest, out of
	# reach even with the torso against the wall. Then reverse the pose.
	await impact("WristR",Vector3(.8,.04,16.3))
	await impact("WristR",Vector3(.8,.04,16.3),false,true)
	await impact("UpperArmL",Vector3(.8,.04,16.3),true)
	await impact("UpperArmL",Vector3(.8,.04,3.8))
	# A dislodged facing can spawn right inside the body. Sweep both
	# orientations and several distances, including just under the panel.
	for i in 12:
		var key=["UpperArmL","WristR","Chest","ElbowL","ThighR","Pelvis"][i%6]
		await impact(key,Vector3(.8,.04,18.1-.245*i),false,i%3!=0,false)
	if not failed: print("PINS OK ",count," checks")
	g.exit_code=1 if failed else 0
	g.shutdown()
