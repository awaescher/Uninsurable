extends RefCounted
## Analytic ray intersections in the current animated bone frames. The movement
## capsule never participates. A miss keeps its original direction and range.
var ellipsoids=[]
var lines=[]
var transforms={}
var tick=-1
var center=Vector3.ZERO
var bound=1.53

func _init():
	ellipsoids=[
		["Head",Vector3(0,.122,.009),Vector3(.082,.117,.096),"head"],
		["Neck",Vector3(0,.039,.0),Vector3(.061,.076,.064),"body"],
		["Chest",Vector3(0,.091,.002),Vector3(.212,.17,.126),"body"],
		["Spine",Vector3(0,.103,0.),Vector3(.161,.194,.107),"body"],
		["Pelvis",Vector3(0,.045,0.),Vector3(.167,.137,.129),"body"]]
	for k in ["R","L"]:
		lines.append(["Shoulder"+k,"UpperArm"+k,.06,"arms"])
		lines.append(["UpperArm"+k,"Elbow"+k,.079,"arms"])
		lines.append(["Elbow"+k,"Wrist"+k,.063,"arms"])
		# Cross sections from tools/rig.py. A single tapered oval left
		# gaps at the knee, calf, ankle and front of the shoe.
		lines.append(["Thigh"+k,"Knee"+k,.104,"legs"])
		lines.append(["Knee"+k,"Foot"+k,.080,"legs"])
		ellipsoids.append(["Foot"+k,Vector3(0,-.061,.055),Vector3(.077,.059,.145),"legs"])
		ellipsoids.append(["Wrist"+k,Vector3(0,-.061,.0),Vector3(.047,.073,.047),"arms"])

func sample(rig):
	var frame=Engine.get_physics_frames()
	if tick==frame: return
	tick=frame
	var pose=rig.skeleton.global_transform
	for key in rig.id:
		transforms[key]=pose*rig.skeleton.get_bone_global_pose(rig.id[key])

func cast(actor,from,dir,hit):
	var rig=actor.rig
	center=actor.position+Vector3.UP*.94 if rig.dynamics.is_empty() else rig.dynamics.Pelvis[0].global_position
	var nearest=from+dir*clampf((center-from).dot(dir),.0,hit.distance)
	if center.distance_squared_to(nearest)>bound*bound:
		if rig.cuts.is_empty(): return
		var near_piece=false
		for k in rig.detached:
			var pos=rig.dynamics[k][0].global_position
			var closest=from+dir*clampf((pos-from).dot(dir),.0,hit.distance)
			if pos.distance_squared_to(closest)<.18:
				near_piece=true
				break
		if not near_piece: return
	sample(rig)
	var previous=hit.distance
	for entry in ellipsoids:
		var frame=transforms[entry[0]]
		var inverse=frame.affine_inverse()
		var o=(inverse*from-entry[1])/entry[2]
		var d=(inverse.basis*dir)/entry[2]
		test_ball(o,d,entry[3],entry[0],hit)
	for entry in lines:
		# Broken joints never leave invisible bridges between the pieces.
		if rig.cuts.has(entry[1]) and entry[0].begins_with("Shoulder"): continue
		var a=transforms[entry[0]].origin
		var b=transforms[entry[1]].origin
		if rig.cuts.has(entry[1]):
			b=transforms[entry[0]]*(rig.rest[entry[1]]-rig.rest[entry[0]])
		var axis=(b-a).normalized()
		if entry[3]=="legs":
			# Overlap the articulated ends, while keeping the open gap
			# between the legs. Use the cut pose for a detached joint.
			var upper=entry[0].begins_with("Thigh")
			for j in 6:
				var t=float(j)*.2
				var radius=([.105,.106,.102,.095,.086,.084] if upper else [.084,.079,.081,.073,.075,.069])[j]
				test_ball((from-a.lerp(b,t))/radius,dir/radius,"legs",entry[0],hit)
			continue
		var v=from-(a+b)*.5
		var r=entry[2]
		var ratio=r/(a.distance_to(b)*.5+r*.59)-1.
		test_ball((v+axis*v.dot(axis)*ratio)/r,(dir+axis*dir.dot(axis)*ratio)/r,entry[3],entry[0],hit)
	if hit.distance<previous:
		hit.collider=actor
		hit.position=from+dir*hit.distance

func test_ball(o,d,zone,bone,hit):
	var a=d.length_squared()
	var b=o.dot(d)
	var c=o.length_squared()-1.
	var delta=b*b-a*c
	if delta<0. or a<.0000001: return
	var t=(-b-sqrt(delta))/a
	if c<0.: t=0.
	if t>=.0 and t<hit.distance:
		hit.distance=t
		hit.zone=zone
		hit.bone=bone
