extends SceneTree
# Sandbox in Eden and Archive, crossing the old 10,240-body ceiling.
const Piece=preload("res://src/rubble_body.gd")
var game
var failed=false
var checks=0

func _initialize():
	run.call_deferred()

func expect(value,message):
	checks+=1
	if not value:
		printerr("FAIL ",message)
		failed=true

func steps(n):
	for i in n: await physics_frame

func drop(shape,where,structural=false):
	var rb=Piece.new()
	rb.freeze=true
	rb.collision_layer=4
	rb.collision_mask=1
	rb.position=where
	var collider=CollisionShape3D.new()
	collider.shape=shape
	rb.add_child(collider)
	if structural: game.effects.keep_body(rb)
	else: game.effects.keep_fragment(rb)
	return rb

func wave_under_load():
	game.gameplay_press(KEY_N)
	var wave=game.enemies.duplicate()
	var starts=wave.map(func(a): return a.position)
	await steps(48)
	expect(wave.size()==4,"N spawns four enemies")
	for i in wave.size():
		var a=wave[i]
		expect(a.is_on_floor() and ((starts[i]-a.position)*Vector3(1,0,1)).length()>.1,"new actor walks under load")
		a.impact(a.position+Vector3.UP*1.35,Vector3.FORWARD,4.,"body","Chest")
	await steps(96)
	for a in wave:
		var r=a.rig.dynamics
		expect(a in game.fallen and r.Chest[0].global_position.y<.8,"struck actor falls under load")
		for side in ["L","R"]:
			for pair in [["UpperArm","Elbow"],["Elbow","Wrist"],["Thigh","Knee"],["Knee","Foot"]]:
				var span=r[pair[0]+side][0].position.distance_to(r[pair[1]+side][0].position)
				expect(span<.6,"connected limbs stay together in wave "+str(game.wave))

func archive():
	game.layout=5
	game.retention=1
	game.start()
	await steps(20)
	seed(260)
	# In 1.0.1 this filled the remaining slots partway through the first
	# ragdoll of wave 3. Wave 4 could no longer move at all.
	var chip=BoxShape3D.new()
	chip.size=Vector3.ONE*.15
	for i in 614: drop(chip,Vector3(30+i%100,0,40+floori(i/100.)))
	for i in 5: await wave_under_load()
	expect(game.fallen.size()==20,"all five Archive waves remain")

func debris():
	var fx=game.effects
	var plank=BoxShape3D.new()
	plank.size=Vector3(1.7,.04,.05)
	var large=drop(plank,Vector3(30,2,0))
	var block=drop(BoxShape3D.new(),Vector3(30,2,-1),true)
	var chip=BoxShape3D.new()
	chip.size=Vector3.ONE*.02
	var hull=ConvexPolygonShape3D.new()
	hull.points=PackedVector3Array([Vector3.ZERO,Vector3.RIGHT*.1,Vector3.UP*.1,Vector3.BACK*.1])
	var first=drop(hull,Vector3(30,0,4),true)
	var lost=drop(chip,Vector3(30,-10,5))
	var newest
	for i in 5200:
		newest=drop(chip,Vector3(40+i%100,0,40+floori(i/100.)))
	await steps(4)
	expect(not is_instance_valid(lost) and fx.small_debris.size()==5201,"falling out releases the slot")
	expect(game.find_children("*","PhysicsBody3D",true,false).size()>10240,"pressure exceeds the old Jolt limit")
	seed(260)
	game.wave=68
	await wave_under_load()
	expect(game.wave==69,"late Eden wave")
	var oldest=game.fallen.front()
	for i in 40:
		game.spawn(0,Vector3((i%5-2)*.7,.05,12.-floori(i/5.)*.6)).die(Vector3.DOWN,false)
	var prints=[]
	for i in 1500:
		var decal=Decal.new()
		game.hall.add_child(decal)
		fx.keep_mark(decal)
		prints.append(decal)
	expect(is_instance_valid(first),"fresh convex fragment survives the burst")
	await steps(145)
	expect(not is_instance_valid(first) and fx.small_debris.size()>fx.SMALL_LIMIT,"small pieces retire in batches")
	await steps(1720)
	expect(fx.small_debris.size()==fx.SMALL_LIMIT and is_instance_valid(newest),"high detail keeps recent chips")
	expect(prints.all(func(d): return is_instance_valid(d) and d.is_inside_tree()),"small debris cleanup preserves 1500 decals")
	expect(game.fallen.size()==44 and oldest in game.fallen,"no oldest-first culling of bodies")
	game.retention=0
	game.update_retention()
	await steps(390)
	expect(fx.small_debris.size()==fx.LIMITED_SMALL_LIMIT and is_instance_valid(newest),"limited also retires oldest first")
	expect(game.fallen.size()==44 and oldest in game.fallen,"limited debris also leaves bodies in place")
	var chest=oldest.rig.dynamics.Chest[0]
	var before=chest.global_position
	oldest.rig.push(before,Vector3.UP,28.,"Chest")
	await steps(5)
	expect(chest.global_position.distance_to(before)>.02,"oldest body still responds")
	expect(large in fx.fragments and block in fx.bodies,"thin plank and structural block both remain")
	game.field.launch(Vector3(30,2,2),Vector3.FORWARD,2.)
	await steps(4)
	expect(large.linear_velocity.z<0 and block.linear_velocity.z<0,"one round wakes both retained pieces in order")

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="display"
	game.mode=1
	game.quality=3
	game.retention=1
	game.update_retention()
	game.start()
	await steps(20)
	expect(game.layout==4 and game.keep_traces,"Eden Sandbox with Auto on Ultra")
	await debris()
	game.gameplay_press(KEY_BACKSPACE)
	await steps(4)
	expect(game.fallen.is_empty() and game.effects.small_debris.is_empty(),"reset starts fresh")
	await archive()
	game.exit_code=1 if failed else 0
	if not failed: print("RETENTION OK ",checks," checks")
	game.shutdown()
