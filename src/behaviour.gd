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
var peek=0.
var height=0.
var reached=false
var timer=0.
var home=Vector3.ZERO
var exit_point=Vector3.ZERO
var retry=0.
var lean=0.
var lead_time=0.
var pauses=0
var turns=0
var observed=Vector3.ZERO
var memory=.0
var lateral=0.
var approach=Vector3.ZERO
var watching=false
var last_pause=-1
var resumed=0

# Plan short, individually timed legs. Keep the last observed position
# while the target is out of sight. A noisy crowd gives moving actors room.
func roam(a,dt,visible,flat,d):
	var g=a.game
	if watching:
		a.pursuing=false
		if remaining>0. and d>2.6: return Vector3.ZERO
		watching=false
		resumed+=1
		lead_time=0.
	a.pursuing=true
	if d<2.6 and visible:
		var back=a.position-flat*1.35
		return path(a,back,dt)*.62 if g.hall.floor_below(back)>=0 else Vector3.ZERO
	lead_time-=dt
	var dist=(destination-a.position)*Vector3(1.,0.,1.)
	if lead_time<=0. or dist.length()<.48 or a.arrived>.48 or g.hall.floor_below(destination)<0:
		if turns>0 and turns!=last_pause and a.arrived<.48 and ((visible and d<10.) or turns%2==0):
			watching=true
			pauses+=1
			last_pause=turns
			remaining=.47+.63*absf(sin(a.phase+turns))
			a.pursuing=false
			return Vector3.ZERO
		turns+=1
		var point=observed if memory>0. else approach
		var forward=((point-a.position)*Vector3(1.,0.,1.)).normalized()
		var right=forward.cross(Vector3.UP)
		if lateral==0.: lateral=-1. if a.left else 1.
		elif a.arrived>.32 or turns%3==0: lateral=-lateral
		var leg=clampf(point.distance_to(a.position)-6.,-.52,4.9)
		if not visible: leg=maxf(2.8,leg)
		var best=INF
		destination=a.position
		for bias in [lateral,-lateral,lateral*.46,-lateral*.46]:
			var q=a.position+forward*leg+right*bias*(2.15+.81*sin(a.phase+turns))
			q=q.clamp(Vector3(-8.57,-1.,-17.7),Vector3(8.57,1.,17.7))
			q.y=0.
			if g.hall.floor_below(q)<0 or not g.ray(q+Vector3.UP*.15,q+Vector3.UP*1.78,1|64).is_empty(): continue
			var cost=absf(q.x)*.036+(0. if bias==lateral else .51)
			for other in g.enemies:
				if other==a or not is_instance_valid(other) or other.inactive(): continue
				cost+=maxf(0.,2.65-q.distance_to(other.position))
				cost+=maxf(0.,2.1-q.distance_to(other.behaviour.destination))
			if not g.ray(a.position+Vector3.UP,q+Vector3.UP,1|64).is_empty(): cost+=1.3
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
	change(a,"move",.42)

func path(a,dest,dt):
	var delta=(dest-a.position)*Vector3(1.,0.,1.)
	if delta.length_squared()<.088: return Vector3.ZERO
	if a.path_cd<=0. or a.waypoint.distance_squared_to(a.position)<.13:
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
	return ((a.waypoint-a.position)*Vector3(1.,0.,1.)).normalized()

func route(a,dt,visible,flat,d):
	var g=a.game
	var h=g.hall
	var e=h.encounters
	if approach==Vector3.ZERO:
		approach=Vector3(signf(a.position.x)*(.68 if h.layout==5 else 2.65),0.,-signf(a.position.z)*11.)
	if visible:
		observed=g.player.position
		memory=4.2
	else: memory=maxf(.0,memory-dt)
	if a.position.distance_to(approach)<3.9: approach.z*=-1.
	var player=observed if memory>0. else approach
	timer+=dt
	remaining-=dt
	lean=move_toward(lean,side*.26 if state=="show" else .0,dt*1.55)
	height=move_toward(height,.92 if state in ["rest","hide"] else 0.,dt*4.)
	a.crouch=height
	a.rig.bank=lean
	if role==ADVANCE or d<3. or (role==HEAVY and a.age<2.):
		if post>=0: release(a)
		return roam(a,dt,visible,flat,d)
	if post>=0 and ((h.venue and h.venue.falling.has(post)) or not h.sections.has(post) or h.pending.has(post) or h.sections[post].p.distance_to(player)<2.95):
		release(a)
	if post<0 and remaining<=0.:
		post=e.choose(g,a,previous,player)
		if post>=0:
			var s=h.sections[post]
			var center=s.p*Vector3(1.,0.,1.)
			var outward=(player-center)*Vector3(1.,0.,1.)
			var extent=s.size.x*.5
			var axis=Vector3.BACK*signf(outward.z) if absf(outward.z)>absf(outward.x) else Vector3.RIGHT*signf(outward.x)
			var tangent=Vector3.UP.cross(axis)
			extent=absf(tangent.dot(s.size))*.5
			side=signf((player-center).dot(tangent))
			if side==0.: side=1.
			home=center-axis*(absf(axis.dot(s.size))*.5+.63)+tangent*side*.17
			exit_point=home+tangent*side*(extent+.62)
			var alternate=home-tangent*side*(extent+1.)
			var eye=Vector3.UP*1.38
			var watch=player+Vector3.UP*1.55
			var other_clear=h.floor_below(alternate)>=0 and g.ray(alternate+eye,watch,1|32).is_empty()
			if other_clear and (not g.ray(exit_point+eye,watch,1|32).is_empty() or h.floor_below(exit_point)<0):
				side=-side
				exit_point=alternate
			# Deep shelves, planters and bar tops can hide both standard exits.
			# Look a little further along the same face if the floor is clear.
			if h.venue and not g.ray(exit_point+eye,watch,1|32).is_empty():
				for offset in [1.73,-1.73,2.19,-2.19,2.71,-2.71,3.21,-3.21]:
					var trial=home+tangent*side*offset
					if h.floor_below(trial)<0: continue
					if not g.ray(home+Vector3.UP*.78,trial+Vector3.UP*.78,1).is_empty(): continue
					if not g.ray(trial+eye,watch,1|32).is_empty(): continue
					side*=signf(offset)
					exit_point=trial
					break
			shown=0
			change(a,"seek",0.)
			if h.floor_below(home)<0 or h.floor_below(exit_point)<0: release(a)
		else: remaining=.65
	if post<0:
		return roam(a,dt,visible,flat,d)
	if state=="seek" or state=="hide":
		a.pursuing=true
		if ((a.position-home)*Vector3(1,0,1)).length()<.46:
			e.visits+=1
			change(a,"rest",randf_range(.54,1.13))
		elif timer>7.45 or a.arrived>.94:
			release(a)
		else: return path(a,home,dt)
	if state=="rest":
		a.pursuing=false
		if visible and timer>.15 and g.ray(home+Vector3.UP*.97,g.camera.position,1|32).is_empty():
			release(a)
			return Vector3.ZERO
		if remaining<=0.: change(a,"step",maxf(1.65,home.distance_to(exit_point)*.94))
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
			if shown>=(1 if role==ROAM else 3): release(a)
			else: change(a,"hide",.0)
	return Vector3.ZERO
