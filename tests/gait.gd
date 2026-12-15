extends SceneTree
# Drive the shipped skin on a level track, through a turn, and across
# two independent supports. Measure bones after IK, including root motion.
const DT=1./90.
const TRACK=Vector3(0.,18.,0.)
var count=0
var failed=false

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func advance(actor,velocity,turn=.0,dt=DT):
	actor.position+=velocity*dt
	actor.rotation.y+=turn*dt
	var r=actor.rig
	r.travel_step(dt,velocity,1.)
	r.animate(r.elapsed,r.travel,velocity.length(),.0)

func foot(actor,i):
	var r=actor.rig
	return r.skeleton.global_transform*r.skeleton.get_bone_global_pose(r.id["Foot"+r.feet[i].key]).origin

func walk(actor,direction,angular):
	var r=actor.rig
	var previous={}
	var slip=.0
	var peak=.0
	var highest=.0
	var planted=0
	var forward=.0
	var braking=.0
	var signpost=actor.rotation.y
	for n in 300:
		var speed=2.1*minf(smoothstep(.0,28.,n),1.-smoothstep(228.,247.,n))
		var velocity=direction.rotated(Vector3.UP,actor.rotation.y-signpost)*speed
		advance(actor,velocity,angular if n>28 and n<201 else .0)
		for i in 2:
			var p=foot(actor,i)
			var leg=r.feet[i]
			if n>=40 and n<216:
				highest=maxf(highest,p.y-TRACK.y)
				if leg.lift<.001:
					if previous.has(i):
						slip=maxf(slip,previous[i].distance_to(p))
						planted+=1
					previous[i]=p
				else: previous.erase(i)
			if not p.is_finite(): failed=true
		var lag=r.weight.dot(direction.rotated(Vector3.UP,actor.rotation.y-signpost))
		if n<28: forward=maxf(forward,lag)
		if n>227: braking=minf(braking,lag)
		peak=maxf(peak,r.hip_drop)
	var name="role %d %s curve %.1f"%[r.kind,direction,angular]
	print(name," slip ",slip," planted ",planted," peak lift ",highest," hip drop ",peak)
	expect(planted>80 and slip<.002,"planted stride "+name)
	expect(highest>.174 and highest<.41,"alternating swing "+name)
	expect(forward>.25 and braking<-.25,"opposed acceleration and braking "+name)
	expect(r.weight.length()<.05 and r.stride_load==0.,"settled "+name)

func turn_in_place(actor):
	var r=actor.rig
	var steps=[0,0]
	var peak=.0
	var lost=0
	var slip=.0
	var previous={}
	for n in 165:
		advance(actor,Vector3.ZERO,2.4 if n<109 else .0)
		peak=maxf(peak,r.turn_load)
		var anchors=0
		for i in 2:
			var p=foot(actor,i)
			if p.y<TRACK.y+.116:
				if previous.has(i):
					slip=maxf(slip,p.distance_to(previous[i]))
				previous[i]=p
				anchors+=1
			elif p.y>TRACK.y+.14:
				steps[i]+=1
				previous.erase(i)
		if not anchors: lost+=1
	print("pivot ",steps," missed ",lost," slip ",slip)
	expect(steps.min()>3 and lost==0 and slip<.012,"one foot supports each turn step")
	expect(peak>.5 and absf(r.turn_load)<.02,"hips follow, then settle")

func brake(actor):
	# Deliberately arrest a running body mid-stride. A foot high in
	# the recovery arc must still land over several simulation ticks.
	var high=-1
	var before=.0
	for n in 90:
		advance(actor,actor.rig.skeleton.global_basis.z*4.6)
		for i in 2:
			if foot(actor,i).y>TRACK.y+.236:
				high=i
				before=foot(actor,i).y
		if high>=0: break
	expect(high>=0,"raised ankle in fast stride")
	if high<0: return
	advance(actor,Vector3.ZERO)
	expect(absf(before-foot(actor,high).y)<.048,"stop absorbs impact over time")
	for i in 90: advance(actor,Vector3.ZERO)
	expect(absf(foot(actor,high).y-TRACK.y-.113)<.003,"recovery foot settles")

func block(x,level,layer):
	var body=StaticBody3D.new()
	body.collision_layer=layer
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.66,.12,1.3)
	body.add_child(shape)
	body.position=TRACK+Vector3(x,level-.06,0.)
	root.add_child(body)
	return body

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	seed(9217)
	for kind in 4:
		var actor=game.spawn(kind,TRACK)
		walk(actor,Vector3.BACK,1.2)
		walk(actor,actor.rig.skeleton.global_basis.x,.0)
		turn_in_place(actor)
		brake(actor)
	var lower=block(-.35,-.12,1)
	var upper=block(.35,.17,64)
	var walker=game.spawn(0,TRACK)
	await physics_frame
	for i in 90: advance(walker,Vector3.ZERO)
	var high=foot(walker,0).y-TRACK.y
	var low=foot(walker,1).y-TRACK.y
	print("split footing ",high," ",low)
	expect(absf(high-.283)<.005 and absf(low+.007)<.005,"separate rubble and step heights")
	upper.free()
	await physics_frame
	for i in 90: advance(walker,Vector3.ZERO)
	expect(absf(foot(walker,0).y-TRACK.y-.113)<.005,"lost support refreshes")
	lower.free()
	if not failed: print("GAIT OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
