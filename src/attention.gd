extends RefCounted
## Sight is checked against the actual view, sound only suggests a location.
## All timers here follow simulation time, including in photo and slow motion.
const FLAT=Vector3(1.,0.,1.)
var recognition=0.
var looking=false
var notice=0.
var listen_cd=0.
var sound_point=Vector3.ZERO
var climb=Vector3.ZERO
var commitment=0.
var angular_speed=0.
var lead=.0
var steering=Vector3.ZERO
var passage=preload("res://src/passage.gd").new()
var shoulder=.0

func listen(a,source,radius):
	if looking or listen_cd>0.: return
	var range_sq=source.distance_squared_to(a.position)
	if range_sq>radius*radius: return
	# Keep the correct storey, but only report a region along it. Individual
	# estimates are stable for the duration of a cue, even in a dense crowd.
	var error=minf(.42,.07*sqrt(range_sq))
	var bearing=a.phase+a.age*.67
	sound_point=source+Vector3(cos(bearing),0.,sin(bearing))*error
	notice=.11+.14*absf(sin(a.phase))+.009*sqrt(range_sq)
	listen_cd=notice+.37

func perceive(a,dt):
	listen_cd=maxf(.0,listen_cd-dt)
	var g=a.game
	var offset=(g.player.position-a.position)*FLAT
	var forward=(-a.basis.z).rotated(Vector3.UP,a.rig.glance)
	var alignment=forward.dot(offset.normalized())
	var threshold=-.38 if looking else -.08 if a.monster else .19
	var clear=false
	if alignment>threshold or offset.length_squared()<.33:
		var eye=a.position+Vector3.UP*(.88 if a.kind==3 else 1.48-.34*a.crouch)
		clear=g.hall.window_view(eye,g.player.view.position)
	# Lose the line of sight immediately. Reacquire more readily after
	# a brief interruption than when noticing a new arrival at the edge.
	var duration=.09+.073*absf(sin(a.phase))+.075*(1.-maxf(.0,alignment))
	recognition=move_toward(recognition,1. if clear else .0,dt/duration if clear else dt*3.2)
	looking=clear and recognition>=1.
	if looking:
		notice=0.
	elif notice>0.:
		notice-=dt
		if notice<=0.:
			a.behaviour.hear(a,sound_point)
			if a.behaviour.hearing>0.: a.path_cd=.0
	return looking

func stairs(a,dt,target):
	var g=a.game
	if g.layout!=4 and not g.hall.spa: return null
	commitment=maxf(.0,commitment-dt)
	# Remember a flight once begun. A ceiling blocking sight should not
	# make actors turn around halfway up the very same stairs.
	if looking: commitment=.0
	if commitment>0.:
		if absf(a.position.y-climb.y)<.22: commitment=.0
		else: target=climb
	var direction
	if g.layout==4:
		if target.y>.09 or a.position.y>.09: direction=g.hall.venue.routes.steer(a,target)
	else: direction=g.hall.spa.steer(a,target)
	if direction!=null and absf(a.position.y-target.y)>1. and commitment<=0.:
		climb=target
		commitment=14.
	return direction

# Predict a crossing briefly, yielding to a neighbour already occupying
# a lane. Right-hand passing breaks the symmetry of a head-on encounter.
func space(a,goal,dt,stairs=false):
	var adjust=Vector3.ZERO
	var moving=goal.length_squared()>.04
	var forward=goal.normalized()
	var right=forward.cross(Vector3.UP)
	var squeeze=.0
	for other in a.game.enemies:
		if other==a or not is_instance_valid(other) or other.inactive(): continue
		var gap=other.position-a.position
		if absf(gap.y)>1.15: continue
		gap.y=.0
		var r2=gap.length_squared()
		if r2>6.25: continue
		if r2<.00001: gap=Vector3.RIGHT*(.001 if other.get_instance_id()>a.get_instance_id() else -.001)
		var room=.86 if a.monster else .98
		var distance=sqrt(r2)
		if distance<room:
			adjust-=gap.normalized()*minf(1.,(room-distance)*2.6)
		if not moving or gap.dot(forward)<=0.: continue
		var along=other.intent.dot(forward)
		var across=other.intent.dot(right)
		var speed=goal.length()*a.speed
		var same=along>.25 and absf(across)<along*.42
		if same:
			# Keep a stride's headway even when relative speed is too
			# small for the time-to-contact test to react.
			var queue=(1.-smoothstep(room,room+.87,distance))*(1.-smoothstep(.19,room,absf(gap.dot(right))))
			adjust-=forward*queue*maxf(.0,speed-along)/maxf(.01,a.speed)
		var closing=goal*a.speed-other.intent
		var when=gap.dot(closing)/maxf(.01,closing.length_squared())
		if when<=0. or when>.55: continue
		var pass_by=gap-closing*when
		var risk=(1.-smoothstep(.24,room,pass_by.length()))*(1.-smoothstep(.17,.55,when))
		if risk<=.001: continue
		var side=-1. if pass_by.dot(right)>.12 else 1.
		# A queue slows down before swerving. At a crossing, the
		# actor who will arrive second yields more space.
		var second=false
		if not same and absf(across)>.18:
			var their_time=-gap.dot(right)/across
			var our_distance=gap.dot(forward)+along*their_time
			second=their_time>0. and our_distance>speed*their_time
		var brake=.13 if same else .74 if second else .44
		adjust+=(right*side*(.24 if same else .88)-forward*brake)*risk
		if risk>absf(squeeze): squeeze=side*risk
	steering=steering.lerp(adjust.limit_length(),1.-exp(-dt*12.))
	var result=(goal+steering).limit_length()
	# Stairs and pool exits already follow dedicated three-dimensional
	# routes. Ground-floor clearance probes would see their own ramp.
	if not stairs and a.position.y>=-.1 and a.position.y<.24:
		result=passage.steer(a,result,dt)
		if absf(passage.passing)>absf(squeeze): squeeze=passage.passing
	shoulder=move_toward(shoulder,squeeze,dt*4.)
	# Don't let avoidance shove an actor into a missing floor tile.
	if a.position.y<.24 and a.game.hall.floor_below(a.position+result*.52)<0:
		a.path_cd=.0
		return goal if a.game.hall.floor_below(a.position+goal*.52)>=0 else Vector3.ZERO
	return result

func orient(a,dt,focus,motion):
	var gaze=(focus-a.position)*FLAT
	var face=gaze.normalized()
	var travel=motion*FLAT
	if travel.length_squared()>.26:
		if a.monster or (a.pursuing and a.burst_left==0 and (not looking or a.cooldown>.38)):
			face=face.lerp(travel.normalized(),.24 if looking else .83)
	if face.length_squared()<.001: face=-a.basis.z
	var error=wrapf(atan2(-face.x,-face.z)-a.rotation.y,-PI,PI)
	var rate=4.2 if a.rig.heavy else 4.65 if a.kind==2 else 7.1 if a.kind==3 else 5.65
	angular_speed=move_toward(angular_speed,clampf(error*9.,-rate,rate),dt*rate*6.8)
	var turn=angular_speed*dt
	if signf(turn)==signf(error) and absf(turn)>absf(error):
		turn=error
		angular_speed=.0
	a.rotation.y+=turn
	# Lead with the eyes and head while shoulders and feet catch up.
	var want=.0
	if gaze.length_squared()>.01:
		var yaw=wrapf(atan2(-gaze.x,-gaze.z)-a.rotation.y,-PI,PI)
		want=clampf(yaw,-.52,.52) if looking or absf(yaw)<1.9 else .0
	lead=move_toward(lead,want,dt*4.2)
