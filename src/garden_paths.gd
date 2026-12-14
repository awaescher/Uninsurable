extends RefCounted
# Small graph of walkable lanes above the ground grid. Every sample is
# associated with the board or bridge pane it stands on.
var nav=AStar3D.new()
var supported_by={}
var entries=[]
var lanes={}
var access=0

func sample(v,pos):
	var id=lanes.get(pos,-1)
	if id>=0: return id
	id=nav.get_available_point_id()
	nav.add_point(id,pos)
	lanes[pos]=id
	if pos.y>.07:
		var host=v.deck_at(pos+Vector3.UP*.1)
		if host>=0:
			if not supported_by.has(host): supported_by[host]=[]
			supported_by[host].append(id)
	return id

func block(host):
	for id in supported_by.get(host,[]): nav.set_point_disabled(id)
	supported_by.erase(host)

func lane(v,a,b):
	var steps=ceili(a.distance_to(b)/(.6 if absf(a.y-b.y)>.01 else .74))
	var prev=sample(v,a)
	for k in range(1,steps+1):
		var pos=a.lerp(b,k/float(steps)) if k<steps else b
		var point=sample(v,pos)
		nav.connect_points(prev,point)
		prev=point

func setup(v):
	for side in [-1,1]:
		var last
		for z in [-17.2,-9.6,-8.6,8.6,17.2]:
			var p=Vector3(5.68*side,3.2,z)
			if last!=null: lane(v,last,p)
			last=p
	for flight in v.flights:
		var dir=signf(flight.to.z-flight.from.z)
		var a=flight.from
		var b=flight.to
		var from=a-Vector3.BACK*dir
		var to=b+Vector3.BACK*dir
		lane(v,from,a)
		lane(v,a,b)
		lane(v,b,to)
		if flight.upper:
			lane(v,Vector3(flight.side*5.68,3.2,8.6),from)
			lane(v,to,Vector3(0.,6.4,17.))
		else:
			entries.append(sample(v,from))
			lane(v,to,Vector3(flight.side*5.68,3.2,to.z))
	lane(v,Vector3(-5.68,3.2,-9.6),Vector3(-4.,3.2,-9.6))
	lane(v,Vector3(4.,3.2,-9.6),Vector3(5.68,3.2,-9.6))
	for i in 8:
		var q=Vector3(i-4.,3.2,-9.6)
		lane(v,q,q+Vector3.RIGHT)

func entry(h,from,target):
	var best=INF
	var found=-1
	for id in entries:
		var q=nav.get_point_position(id)
		if h.floor_below(q)<0: continue
		var path=nav.get_point_path(id,target)
		if path.is_empty(): continue
		var weight=q.distance_to(from)+path.size()*.66
		if weight<best:
			found=id
			best=weight
	return found

func elevated(v,pos):
	if pos.y<.09: return false
	var id=v.deck_at(pos+Vector3.UP*.12)
	return id>=0 and absf(pos.y-v.walk_height(v.walkways[id],pos))<.64

func steer(a,target):
	var g=a.game
	var v=g.hall.venue
	var from=a.position
	var up=elevated(v,from)
	var high=elevated(v,target)
	if not up and not high: return null
	if a.path_cd<=0. or a.waypoint.distance_to(from)<.29:
		var start=nav.get_closest_point(from)
		var end=nav.get_closest_point(target)
		if not up:
			start=entry(g.hall,from,end)
			if start<0: return null
			var foot=nav.get_point_position(start)
			var toward=foot-from
			# From the open bank reach the outer end of the stair first.
			if absf(toward.z)>1.62 or absf(toward.x)>1.27:
				a.waypoint=g.next_point(from,foot)
				a.path_cd=.19
				return ((a.waypoint-from)*Vector3(1.,0.,1.)).normalized()
			if absf(toward.x)>.47: a.waypoint=foot
			else: a.waypoint=foot-Vector3.BACK*signf(foot.z)*1.62
		elif not high: end=entry(g.hall,target,start)
		if up:
			if end<0: return null
			var path=nav.get_point_path(start,end)
			if path.is_empty(): return Vector3.ZERO
			a.waypoint=path[0]
			if from.distance_to(path[0])<.63 or nav.get_point_position(start).y<.01:
				if path.size()>1: a.waypoint=path[1]
				elif high and from.distance_to(target)<2.9: a.waypoint=target
			access+=1
		a.path_cd=.21
	if from.distance_to(target)<1.17: return Vector3.ZERO
	return ((a.waypoint-from)*Vector3(1.,0.,1.)).normalized()
