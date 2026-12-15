extends SceneTree
# Keep the live map and collision shapes, but advance perception by hand.
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func steer(a,dt,visible):
	var b=a.behaviour
	var point=a.game.player.position if visible else b.known_position(a)
	var delta=(point-a.position)*Vector3(1.,0.,1.)
	return b.route(a,dt,visible,delta.normalized(),delta.length())

func track(game):
	var a=game.spawn(0,Vector3(0.,.04,-6.))
	var b=a.behaviour
	var sighting=Vector3(.4,.04,1.)
	game.player.position=sighting
	var patrol=b.known_position(a)
	expect(patrol!=sighting and b.memory==0.,"no initial sighting")
	steer(a,.04,true)
	game.player.position=Vector3(-6.,.04,-8.)
	steer(a,.21,false)
	var cue=Vector3(-2.,.04,-2.)
	b.hear(a,cue)
	expect(b.known_position(a)==sighting and not b.searching,"recent sighting beats an imprecise sound")
	var dir=steer(a,.83,false)
	expect(b.searching and b.observed==sighting and dir.z>.4,"investigate last seen point")
	game.player.position=Vector3(7.,.04,-10.)
	expect(b.known_position(a)==sighting and b.focus(a).z>a.position.z,"hidden motion leaves the search alone")
	a.position=sighting+Vector3.FORWARD*.87
	expect(steer(a,.05,false)==Vector3.ZERO and b.checking,"pause near last sighting")
	var gaze=b.focus(a)
	steer(a,.43,false)
	expect(gaze.distance_to(b.focus(a))>.001,"look around during pause")
	steer(a,2.,false)
	expect(b.known_position(a)==patrol and not b.checking and not b.searching,"resume patrol")
	b.hear(a,cue)
	expect(b.known_position(a)==cue and b.observed==sighting and b.memory==0.,"sound prompts investigation without sight")
	steer(a,.12,false)
	var leg=b.destination
	b.hear(a,cue+Vector3.LEFT*.35)
	steer(a,.02,false)
	expect(b.destination==leg and b.lead_time>0.,"nearby cues do not restart a leg")
	b.sense(a,5.,false)
	expect(b.known_position(a)==patrol and not b.searching,"sound expires")
	b.hear(a,cue)
	steer(a,.1,true)
	expect(b.known_position(a)==game.player.position and b.hearing==0. and not b.searching,"reacquire cancels search")

func shelter(game):
	var h=game.hall
	var e=h.encounters
	expect(not e.can_stand(game,Vector3(2.345,0.,-13.545)),"reject shelter inside a lobby desk")
	var a=game.spawn(1,Vector3(-5.,.04,-10.),1)
	var b=a.behaviour
	game.player.position=Vector3(-3.1,.04,9.3)
	steer(a,.04,true)
	expect(b.post>=0 and b.state=="seek","choose a shelter")
	if b.post<0: return
	var id=b.post
	var other=game.spawn(1,Vector3(-5.,.04,-12.),1)
	expect(e.choose(game,other,-1,game.player.position).get("id",-1)!=id,"one reservation per post")
	expect(e.crowding(game,other,b.exit_point)>2.,"leave room to emerge")
	expect(e.shields(game,id,b.home,game.player.position),"reserved column still shields its occupant")
	# Simulate a gap in the collider while leaving the column registered.
	# A second obstacle further down the room must not count as this one.
	var body=h.sections[id].body
	var layers=body.collision_layer
	body.collision_layer=0
	await physics_frame
	steer(a,.42,false)
	expect(b.post<0 and b.previous==id and h.sections.has(id),"abandon broken hiding place")
	body.collision_layer=layers

func partition(game):
	# Thin, intact glass between adjacent grid-cell centres, as in Folio.
	var a=game.spawn(0,Vector3(.1,.04,-2.96))
	var pane=game.hall.section("glass",Vector3(.0,1.4,-2.4),Vector3(2.,2.8,.018),1.)
	pane.pane=true
	for i in 16:
		await physics_frame
		a.velocity=Vector3.BACK*2.
		a.move_and_slide()
	expect(a.is_on_wall(),"glass blocks the direct path")
	a.arrived=.58
	var direction=a.behaviour.path(a,Vector3(.1,0.,2.),.01)
	expect(absf(direction.x)>.85 and absf(a.waypoint.x)>1.,"detour toward a clear partition edge")

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	await physics_frame
	track(game)
	await shelter(game)
	await partition(game)
	if not failed: print("AWARENESS OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
