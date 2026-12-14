extends RefCounted
# A short arc over low barriers. Only planned at takeoff. Every frame the
# full standing capsule moves through the regular character solver.
const MAX_LIFT=1.38
var active=false
var start=Vector3.ZERO
var forward=Vector3.ZERO
var rise=.0
var drop=.0
var near_edge=.0
var far_edge=.0
var elapsed=.0
var up_time=.0
var across_time=.0
var down_time=.0
var runout=.0

func begin(actor,direction):
	var carry=actor.velocity.dot(direction)
	if carry<3.6 or actor.shape.shape.height<1.79: return false
	var origin=actor.global_transform
	var wall=KinematicCollision3D.new()
	if not actor.test_move(origin,direction*1.35,wall): return false
	if wall.get_normal().dot(direction)>-.8: return false
	near_edge=wall.get_travel().dot(direction)
	if near_edge<.19: return false
	# Find the top with a descending capsule. Reject ledges, overhead
	# fixtures and unstable landings. Regular jump remains available.
	var lift=Vector3.UP*MAX_LIFT
	if actor.test_move(origin,lift): return false
	var high=origin.translated(lift)
	var distance=near_edge+.4
	var top=KinematicCollision3D.new()
	if actor.test_move(high,direction*distance): return false
	if not actor.test_move(high.translated(direction*distance),-lift,top): return false
	rise=MAX_LIFT+top.get_travel().y+.105
	if top.get_normal().y<.71 or rise<.65 or rise>MAX_LIFT: return false
	var raised=origin.translated(Vector3.UP*rise)
	var landing=KinematicCollision3D.new()
	far_edge=.0
	for i in 7:
		var next=distance+.43+i*.21
		if actor.test_move(raised,direction*next): return false
		if not actor.test_move(raised.translated(direction*next),Vector3.DOWN*(rise+.22),landing): return false
		if landing.get_normal().y<.86 or absf(rise+landing.get_travel().y)>.19: continue
		far_edge=next
		break
	if far_edge<=.0: return false
	drop=-landing.get_travel().y
	up_time=.126+.095*rise
	across_time=(far_edge-near_edge)/clampf(carry*.78,4.8,7.2)
	down_time=.141+.114*drop
	runout=clampf(carry*.75,3.8,6.6)*down_time
	if actor.test_move(raised,direction*(far_edge+runout)): return false
	var end=raised.translated(direction*(far_edge+runout))
	if not actor.test_move(end,Vector3.DOWN*(drop+.09),landing): return false
	if landing.get_normal().y<.88 or absf(drop+landing.get_travel().y)>.075: return false
	if actor.test_move(raised.translated(direction*far_edge+Vector3.DOWN*(drop-.1)),direction*runout): return false
	for side in [-.17,.17]:
		var foot=end.origin+direction.cross(Vector3.UP)*side-Vector3.UP*drop
		var support=actor.game.ray(foot+Vector3.UP*.12,foot-Vector3.UP*.14,actor.collision_mask)
		if support.is_empty() or support.normal.y<.8: return false
	start=origin.origin
	forward=direction
	elapsed=.0
	active=true
	return true

func guide(actor,dt):
	elapsed+=dt
	var out=elapsed-up_time-across_time
	var up=minf(1.,elapsed/up_time)
	var across=clampf((elapsed-up_time)/across_time,.0,1.)
	var down=clampf(out/down_time,.0,1.)
	# Hermite interpolation matches the horizontal velocity on entry
	# and exit. A faster approach carries the player further on landing.
	var tangent=near_edge/up_time*(1.-across)-runout/down_time*across
	var distance=near_edge*up+(far_edge-near_edge)*smoothstep(.0,1.,across)+runout*down
	distance+=across*(1.-across)*tangent*across_time
	var height=rise*up*(2.-up)-drop*down*down
	var step=start+forward*distance+Vector3.UP*height-actor.global_position
	# Falling material can interrupt the arc. Relinquish control instead
	# of trying to catch up with the planned position through a new wall.
	if step.length()>dt*17. or actor.test_move(actor.global_transform,step):
		active=false
		actor.velocity.y=minf(.0,actor.velocity.y)
		return
	actor.velocity=step/dt
	if down>=1.: active=false
