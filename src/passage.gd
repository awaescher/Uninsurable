extends RefCounted
## Short-range steering between graph updates. The room graph knows the
## layout. Only a sweep through the live scene knows about a newly fallen
## block or an opening just wide enough to fit a character.
const ANGLES=[.55,1.02,1.44,1.84]
const KNEE=preload("res://src/footing.gd").KNEE
var probes=[]
var wait=.0
var heading=Vector3.ZERO
var bypass=Vector3.ZERO
var commitment=.0
var passing=.0
var side=.0

func configure(a):
	# A touch more clearance than the actual capsule allows a passing
	# shoulder to round a corner without scraping it. Retain the shapes.
	var top=1.43 if a.kind==3 else 1.84
	for low in [.055,KNEE]:
		var probe=PhysicsShapeQueryParameters3D.new()
		var shape=CapsuleShape3D.new()
		shape.radius=.402
		shape.height=top-low
		probe.shape=shape
		# Only layer 64 can be stepped onto using footing.move. A low
		# partition on the structural layer is still impassable.
		probe.collision_mask=1 if low<KNEE else 64
		probes.append([probe,Vector3.UP*((low+top)*.5)])

func clear(a,from,leg):
	# A broad sweep prevents missing narrow posts between pencil rays.
	# Check the floor at both the far landing and under the next stride.
	var h=a.game.hall
	if h.floor_below(from+leg)<0 or h.floor_below(from+leg*.5)<0: return false
	var space=a.get_world_3d().direct_space_state
	if probes.is_empty(): configure(a)
	for pair in probes:
		var probe=pair[0]
		probe.motion=leg
		probe.transform=Transform3D(Basis.IDENTITY,from+pair[1])
		if space.cast_motion(probe)[0]<.999: return false
	return true

func scan(a,forward,reach):
	heading=forward
	wait=.12+.028*sin(a.phase)
	var from=a.position
	if clear(a,from,forward*reach):
		bypass=Vector3.ZERO
		return
	# Keep the same side of an obstacle as the distant goal swings
	# around it. Prefer space left vacant by the rest of the group.
	var preferred=side if commitment>0. else 1.
	var best=INF
	var choice=Vector3.ZERO
	var chosen=.0
	for angle in ANGLES:
		for sign_x in [preferred,-preferred]:
			var aim=forward.rotated(Vector3.UP,-sign_x*angle)
			var step=aim*reach
			if not clear(a,from,step): continue
			var cost=angle+.41*a.game.hall.encounters.crowding(a.game,a,from+step)
			if not clear(a,from+step,forward*.67): cost+=.56
			if sign_x!=preferred: cost+=1.17 if commitment>0. else .03
			if cost<best:
				best=cost
				choice=aim
				chosen=sign_x
		if best<angle+.35: break
	if chosen==.0:
		# In a pocket, let the contact-based detour handle short moves.
		bypass=Vector3.ZERO
		return
	side=chosen
	bypass=choice
	commitment=.54

func steer(a,goal,dt):
	wait-=dt
	commitment=maxf(.0,commitment-dt)
	var moving=goal.length_squared()>.08
	if not moving:
		bypass=Vector3.ZERO
		wait=.0
	else:
		var forward=goal.normalized()
		if wait<=.0 or heading.dot(forward)<.66:
			var reach=clampf(.55+a.speed*goal.length()*.34,.84,1.95)
			# A waypoint may end at a partition or turn sharply around a
			# corner. Don't steer away from obstacles beyond this leg.
			if a.path_cd>.0:
				var path=(a.waypoint-a.position)*Vector3(1.,0.,1.)
				if forward.dot(path.normalized())>.93:
					reach=clampf(path.length(),.27,reach)
			scan(a,forward,reach)
	var squeeze=.0
	if not bypass.is_zero_approx():
		squeeze=side*clampf(1.-heading.dot(bypass),.23,1.)
		goal=bypass*goal.length()*lerpf(.94,.65,absf(squeeze))
	passing=move_toward(passing,squeeze,dt*4.6)
	return goal
