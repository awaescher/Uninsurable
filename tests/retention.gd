extends SceneTree
# Sandbox in Eden, with a burst above the old 10,240-body ceiling.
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

func ragdolls():
	var actors=[]
	for i in game.FALLEN_LIMIT+4:
		var a=game.spawn(0,Vector3((i%5-2)*.7,.05,12.-floori(i/5.)*.6))
		a.die(Vector3.DOWN,false)
		actors.append(a)
		if i<3: await steps(1)
	var pinned=actors[0]
	pinned.pins=1
	await steps(245)
	expect(game.fallen.size()==actors.size(),"fresh falls stay visible")
	await steps(55)
	expect(pinned in game.fallen and not is_instance_valid(actors[1]),"oldest unpinned actor retires first")
	expect(game.fallen.size()>game.FALLEN_LIMIT,"several falls are spread across ticks")
	pinned.pins=0
	await steps(80)
	expect(not is_instance_valid(pinned) and game.fallen.size()==game.FALLEN_LIMIT,"released pin and old actors retire")
	expect(actors.back() in game.fallen,"newest actor stays")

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
	game.gameplay_press(KEY_N)
	var wave=game.enemies.duplicate()
	var starts=wave.map(func(a): return a.position)
	await steps(60)
	expect(game.wave==69 and wave.size()==4,"N spawns wave 69")
	for i in wave.size():
		var a=wave[i]
		expect(a.is_on_floor() and ((starts[i]-a.position)*Vector3(1,0,1)).length()>.1,"new actor walks under load")
		a.impact(a.position+Vector3.UP*1.35,Vector3.FORWARD,4.,"body","Chest")
	await steps(100)
	for a in wave:
		expect(a in game.fallen and a.rig.dynamics.Chest[0].global_position.y<.8,"struck actor falls under load")
	expect(is_instance_valid(first),"fresh convex fragment survives the burst")
	await steps(145)
	expect(not is_instance_valid(first) and fx.small_debris.size()>fx.SMALL_LIMIT,"small pieces retire in batches")
	await steps(1720)
	expect(fx.small_debris.size()==fx.SMALL_LIMIT and is_instance_valid(newest),"high detail keeps recent chips")
	game.retention=0
	game.update_retention()
	await steps(390)
	expect(fx.small_debris.size()==fx.LIMITED_SMALL_LIMIT and is_instance_valid(newest),"limited also retires oldest first")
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
	await ragdolls()
	game.gameplay_press(KEY_BACKSPACE)
	await steps(20)
	await debris()
	game.gameplay_press(KEY_BACKSPACE)
	await steps(4)
	expect(game.fallen.is_empty() and game.effects.small_debris.is_empty(),"reset starts fresh")
	game.exit_code=1 if failed else 0
	if not failed: print("RETENTION OK ",checks," checks")
	game.shutdown()
