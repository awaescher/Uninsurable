extends SceneTree
# Measure final bones against the visible boxes, independent of both the
# ramp collision shape and the rig's own support sampling code.
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func visible_treads(hall):
	var ids=[]
	if hall.spa:
		ids=hall.spa.flights[7]
	else:
		for flight in hall.venue.flights:
			if flight.from.z>15. and flight.from.x>0.: ids=flight.parts
	var result=[]
	for id in ids:
		for part in hall.sections[id].parts:
			var shape=part[2]
			if part[0] not in ["wood","marble"] or absf(shape.basis.z.y)>.001: continue
			var size=shape.basis.get_scale()
			result.append(AABB(shape.origin-size*.5,size))
	return result

func traverse(game,spa,descending):
	game.layout=2 if spa else 4
	game.start()
	seed(9217)
	var start=Vector3(7.34,.08,16.9) if spa else Vector3(6.11,.08,17.1)
	game.player.position=Vector3(7.34,3.28,7.42) if spa else Vector3(1.,6.94,17.)
	if descending:
		start=Vector3(7.34,3.23,9.12) if spa else Vector3(7.94,3.23,9.1)
		game.player.position=Vector3(7.34,.9,18.19) if spa else Vector3(7.94,.9,18.)
	game.player.velocity=Vector3.ZERO
	var actor=game.spawn(0,start)
	actor.cooldown=100.
	if descending: actor.behaviour.hear(actor,Vector3(start.x,0.,18.))
	var name=("Therma" if spa else "Eden")+(" down" if descending else " up")
	var tops=visible_treads(game.hall)
	expect(tops.size()==20,name+" visible treads")
	var rig=actor.rig
	var stance=[0,0]
	var samples=[0,0]
	var total=.0
	var worst=.0
	var used={}
	for n in 640:
		await physics_frame
		if (actor.position.z>16.12 if descending else actor.position.z<9.5): break
		if actor.position.z>15.55 or actor.position.z<10.05: continue
		for i in 2:
			var leg=rig.feet[i]
			stance[i]=stance[i]+1 if leg.lift<.001 else 0
			if stance[i]<6: continue # Let a new contact take the body's weight.
			var ankle=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id["Foot"+leg.key]).origin
			for top in tops:
				if absf(ankle.x-top.get_center().x)>top.size.x*.5: continue
				if absf(ankle.z-top.get_center().z)>top.size.z*.5-.004: continue
				var error=absf(ankle.y-.113-top.end.y)
				samples[i]+=1
				used[top]=true
				total+=error
				worst=maxf(worst,error)
				break
	var contacts=maxi(1,samples[0]+samples[1])
	print(name," planted ",samples," across ",used.size()," treads mean ",total/contacts," worst ",worst)
	expect(actor.position.y<.15 if descending else actor.position.y>3.1,name+" reached landing")
	expect(samples.min()>55 and used.size()>=6,name+" both feet supported across flight")
	expect(worst<.005,name+" ankles rest on rendered steps")

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="display"
	game.mode=1
	for descending in [false,true]:
		await traverse(game,false,descending)
		await traverse(game,true,descending)
	if not failed: print("TREADS OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
