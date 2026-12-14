extends RefCounted
const ADVANCE=0
const COVER=1
const ROAM=2
const HEAVY=3
var role=0
var post=-1
var previous=-1
var state="enter"
var remaining=0.
var destination=Vector3.ZERO
var shown=0
var side=1.
var height=0.
var timer=0.
var home=Vector3.ZERO
var tangent=Vector3.ZERO
var width=0.
var exit_point=Vector3.ZERO
var retry=0.
var lean=0.
var lead_time=0.
var probe_time=0.
var pauses=0
var turns=0
var observed=Vector3.ZERO
var memory=.0
var heard=Vector3.ZERO
var hearing=.0
var unseen=.0
var patience=.0
var searching=false
var checking=false
var sweep_center=Vector3.ZERO
var lateral=0.
var approach=Vector3.ZERO
var watching=false
var last_pause=-1
var resumed=0
const FLAT=Vector3(1.,0.,1.)

# Only a confirmed sighting can change observed. The approach is a patrol
# destination chosen from the actor's entry, independent of the visitor.
func known_position(a):
	if approach==Vector3.ZERO:
		patience=.5+.5*cos(a.phase)
		# The inner returns of the lobby and the shelf aisles in Archive
		# leave the middle open. Keep the patrol goal out of the masonry.
		var lane=.68 if a.game.hall.layout in [0,5] else 2.65
		approach=Vector3(lane if a.position.x>=0. else -lane,0.,11. if a.position.z<=0. else -11.)
	return observed if memory>0. else heard if hearing>0. else approach

# The cue is already an approximate location. It gives a direction to
# investigate, never a visual fix. Nearby repeated sounds extend the same leg.
func hear(a,point):
	if memory>0. and unseen<.62: return
	known_position(a)
	if hearing<=0. or heard.distance_squared_to(point)>2.25:
		heard=point
		checking=false
		watching=false
		lead_time=0.
		unseen=0.
	memory=0.
	hearing=3.1+patience*1.1
	searching=true

func sense(a,dt,visible):
	known_position(a)
	if post>=0 and not a.game.hall.encounters.available(a.game.hall,post):
		release(a)
	if visible:
		if searching or checking:
			lead_time=0.
			watching=false
		observed=a.game.player.position
		memory=4.2+patience*1.6
		hearing=0.
		unseen=0.
		searching=false
		checking=false
	elif memory>0. or hearing>0.:
		memory=maxf(0.,memory-dt)
		hearing=maxf(0.,hearing-dt)
		unseen+=dt
		# Don't change plans just because a pillar crosses the sight line.
		if memory<=0. and hearing<=0.:
			searching=false
			checking=false
			lead_time=0.
		elif not searching and unseen>.42+.46*patience:
			searching=true
			lead_time=0.
			watching=false
	if a.position.distance_to(approach)<2.45:
		approach.z*=-1.
		if memory<=0. and hearing<=0.: lead_time=0.

func focus(a):
	var point=known_position(a)
	if not searching: return point
	var delta=sweep_center if checking else (point-a.position)*FLAT
	if delta.length_squared()<.04: return point
	var sweep=.68 if checking else .23
	var yaw=sin(unseen*3.+a.phase)*sweep*smoothstep(.42,1.22,unseen)
	return a.position+delta.rotated(Vector3.UP,yaw)

# Plan short, individually timed legs. Keep the last observed position
# while the target is out of sight. A noisy crowd gives moving actors room.
func roam(a,dt,visible,flat,d):
	var g=a.game
	if searching and (checking or known_position(a).distance_to(a.position)<1.45):
		if not checking:
			checking=true
			sweep_center=(known_position(a)-a.position)*FLAT
			if sweep_center.length_squared()<.04: sweep_center=-a.basis.z
			memory=minf(memory,1.04+patience*.72)
			hearing=minf(hearing,1.04+patience*.72)
		a.pursuing=false
		return Vector3.ZERO
	if watching:
		a.pursuing=false
		if remaining>0. and (not visible or d>2.6): return Vector3.ZERO
		watching=false
		resumed+=1
		lead_time=0.
	a.pursuing=true
	if d<2.6 and visible:
		var back=a.position-flat*1.35
		return path(a,back,dt)*.62 if g.hall.floor_below(back)>=0 else Vector3.ZERO
	lead_time-=dt
	var dist=(destination-a.position)*FLAT
	if lead_time<=0. or dist.length()<.48 or (a.arrived>.48 and a.path_cd<=0.) or g.hall.floor_below(destination)<0:
		if not searching and turns>0 and turns!=last_pause and a.arrived<.48 and ((visible and d<10.) or turns%2==0):
			watching=true
			pauses+=1
			last_pause=turns
			remaining=.34+.41*patience+.46*absf(sin(a.phase+turns))
			a.pursuing=false
			return Vector3.ZERO
		turns+=1
		var point=known_position(a)
		var offset=(point-a.position)*FLAT
		var forward=offset.normalized()
		var right=forward.cross(Vector3.UP)
		if lateral==0.: lateral=-1. if a.left else 1.
		elif a.arrived>.32 or turns%3==0: lateral=-lateral
		var leg=clampf(offset.length()-5.1-1.6*patience,-.52,4.9)
		var spread=2.15+.81*sin(a.phase+turns)
		if not visible:
			leg=minf(4.9,offset.length())
			spread=minf(spread,leg*.41)
		if not visible and leg<4.9: spread=minf(spread,.92)
		var best=INF
		destination=a.position
		for bias in [lateral,-lateral,lateral*.46,-lateral*.46]:
			var q=a.position+forward*leg+right*bias*spread
			q=q.clamp(Vector3(-8.57,-1.,-17.7),Vector3(8.57,1.,17.7))
			q.y=0.
			if not g.hall.encounters.can_stand(g,q): continue
			var cost=absf(q.x)*.036+(0. if bias==lateral else .51)+g.hall.encounters.crowding(g,a,q)
			if not g.ray(a.position+Vector3.UP,q+Vector3.UP,1|64).is_empty(): cost+=1.3
			if not visible and not g.hall.window_view(q+Vector3.UP*1.41,point+Vector3.UP*1.41): cost+=.92
			if cost<best:
				best=cost
				destination=q
		if best==INF: destination=point
		lead_time=clampf(a.position.distance_to(destination)/maxf(.5,a.speed)+.45,1.25,3.7)
		a.path_cd=0.
	return path(a,destination,dt)*(.67 if visible and d<8. else 1.)

func change(a,next,duration):
	state=next
	if next=="hide" or (next=="seek" and a.age>1.): a.game.sound.voices.callout(a,"cover")
	remaining=duration
	timer=0.
	a.path_cd=0.

func release(a):
	previous=post
	post=-1
	a.game.hall.encounters.changes+=1
	lead_time=0.
	retry=.48+patience*.38
	change(a,"move",0.)

# Thin partitions can pass exactly between two open grid cells. When a
# character actually stalls, follow the contact toward a clear edge before
# retrying the usual route. This never changes the shared navigation grid.
func detour(a):
	var normal=(a.get_wall_normal()*FLAT).normalized()
	if normal.length_squared()<.9: return false
	var along=normal.cross(Vector3.UP)
	if along.dot(known_position(a)-a.position)<0.: along=-along
	var g=a.game
	var fallback=Vector3.ZERO
	for reach in [1.32,2.1,2.9]:
		for sideway in [along,-along]:
			var q=a.position+normal*.22+sideway*reach
			if not g.hall.encounters.can_stand(g,q): continue
			if not g.ray(a.position+Vector3.UP,q+Vector3.UP,1|64).is_empty(): continue
			if g.hall.floor_below(a.position.lerp(q,.5))<0: continue
			if fallback==Vector3.ZERO: fallback=q
			if not g.ray(q+Vector3.UP,q+Vector3.UP-normal*1.1,1|64).is_empty(): continue
			a.waypoint=q
			return true
	if fallback==Vector3.ZERO: return false
	a.waypoint=fallback
	return true

func path(a,dest,dt):
	var delta=(dest-a.position)*FLAT
	if delta.length_squared()<.088: return Vector3.ZERO
	if a.path_cd<=0. or a.waypoint.distance_squared_to(a.position)<.13:
		if a.arrived>.36 and a.is_on_wall() and detour(a):
			a.path_cd=clampf(a.position.distance_to(a.waypoint)/maxf(.5,a.speed),.48,1.3)
			return ((a.waypoint-a.position)*FLAT).normalized()
		var from=a.position+Vector3.UP*.89
		var to=dest+Vector3.UP*.89
		var sideway=delta.normalized().cross(Vector3.UP)*.38
		var direct=a.game.ray(from,to,1).is_empty() and a.game.ray(from+sideway,to+sideway,1).is_empty() and a.game.ray(from-sideway,to-sideway,1).is_empty()
		if direct:
			for i in range(1,ceili(delta.length()/.86)+1):
				if a.game.hall.floor_below(a.position+delta*minf(1.,i*.86/delta.length()))<0:
					direct=false
					break
		a.waypoint=dest if direct and a.arrived<.17 else a.game.next_point(a.position,dest)
		a.path_cd=.24
	return ((a.waypoint-a.position)*FLAT).normalized()

# Check both exits again after each retreat. Furniture, floor damage and
# companions can change which shoulder has space to look around a corner.
func choose_exit(a,point):
	var g=a.game
	var h=g.hall
	var e=h.encounters
	var preferred=1. if (point-home).dot(tangent)>=0. else -1.
	if shown>0 and (a.duck>0. or sin(a.phase+shown)>0.): preferred=-side
	var best=INF
	var watch=point+Vector3.UP*1.55
	for offset in [width+.76,1.86,2.38,3.04]:
		for direction in [preferred,-preferred]:
			var q=home+tangent*direction*offset
			if not e.can_stand(g,q): continue
			if not g.ray(home+Vector3.UP*.78,q+Vector3.UP*.78,1|64).is_empty(): continue
			var eye=q+Vector3.UP*1.38
			var clear=h.window_view(eye,watch)
			var cost=e.crowding(g,a,q)+(.37 if direction!=preferred else 0.)+(.0 if clear else 2.8)
			if cost<best:
				best=cost
				side=direction
				exit_point=q
		if best<1. or not h.venue: break
	return best<INF

func route(a,dt,visible,flat,d):
	var g=a.game
	var h=g.hall
	var e=h.encounters
	sense(a,dt,visible)
	var player=known_position(a)
	retry-=dt
	probe_time-=dt
	timer+=dt
	remaining-=dt
	lean=move_toward(lean,side*.26 if state=="show" else .0,dt*1.55)
	height=move_toward(height,.92 if state in ["rest","hide"] else 0.,dt*4.)
	a.crouch=height
	a.rig.bank=lean
	if role==ADVANCE or (visible and d<3.) or (role==HEAVY and a.age<2.):
		if post>=0: release(a)
		return roam(a,dt,visible,flat,d)
	if post>=0:
		if h.sections[post].p.distance_to(player)<2.95:
			release(a)
		elif probe_time<=0.:
			probe_time=.26+patience*.13
			if h.floor_below(exit_point)<0 or not e.shields(g,post,home,player):
				release(a)
	# If nobody reappears after a look, investigate the last sighting.
	# Keep short disappearances during the shelter cycle from cancelling it.
	if searching and unseen>1.8+patience*1.1 and state=="seek":
		release(a)
	if post<0 and not searching and retry<=0. and not watching:
		var frame=e.choose(g,a,previous,player)
		if not frame.is_empty():
			post=frame.id
			home=frame.home
			tangent=frame.tangent
			width=frame.width
			shown=0
			probe_time=.26+patience*.13
			if choose_exit(a,player): change(a,"seek",0.)
			else: release(a)
		else: retry=.65
	if post<0:
		return roam(a,dt,visible,flat,d)
	if state=="seek" or state=="hide":
		a.pursuing=true
		if ((a.position-home)*Vector3(1,0,1)).length()<.46:
			e.visits+=1
			change(a,"rest",randf_range(.41,.78)+.47*patience)
		elif timer>7.45 or a.arrived>.94:
			release(a)
		else: return path(a,home,dt)
	if state=="rest":
		a.pursuing=false
		if remaining<=0.:
			if choose_exit(a,player): change(a,"step",maxf(1.65,home.distance_to(exit_point)*.94))
			else: release(a)
		return Vector3.ZERO
	if state=="step":
		a.pursuing=false
		if visible and (((a.position-exit_point)*Vector3(1,0,1)).length()<.41 or timer>.28):
			shown+=1
			e.peeks+=1
			change(a,"show",randf_range(1.47,2.1) if role==HEAVY else randf_range(.88,1.39))
			a.cooldown=minf(a.cooldown,.18)
		elif remaining<=0.:
			release(a)
		else: return path(a,exit_point,dt)
	if state=="show":
		a.pursuing=false
		if remaining<=0. or a.stagger>.34 or (not visible and timer>.42):
			e.retreats+=1
			if shown>=(1 if role==ROAM else 3 if patience>.49 else 2): release(a)
			else: change(a,"hide",.0)
	return Vector3.ZERO
