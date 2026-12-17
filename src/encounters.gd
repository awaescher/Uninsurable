extends RefCounted
## Spawn only from the perimeter of the arena. Never fall back to a central
## spawn if a bank of floor tiles has been destroyed.
const ADVANCE=0
const COVER=1
const ROAM=2
const HEAVY=3
var anchors=[]
var posts=[]
var movable_posts=[]
var visits=0
var peeks=0
var retreats=0
var changes=0
var clearance=PhysicsShapeQueryParameters3D.new()

func build(h):
	var capsule=CapsuleShape3D.new()
	capsule.radius=.37
	capsule.height=1.69
	clearance.shape=capsule
	clearance.collision_mask=1|64
	for s in h.sections.values():
		if s.kind=="pillar" and s.p.y<1.6: posts.append(s.id)
		if s.get("finish","")=="rack": movable_posts.append(s.id)
	for end in [-1,1]:
		for side in [-1,1]:
			var layout_a=[Vector2(7.08,14.93),Vector2(7.18,13.21),Vector2(7.24,11.31),Vector2(3.57,10.12),Vector2(3.64,12.41),Vector2(8.76,14.95),Vector2(7.09,9.79),Vector2(3.12,17.92)]
			var layout_b=[Vector2(7.59,17.18),Vector2(5.2,16.86),Vector2(8.57,15.26),Vector2(3.28,16.97),Vector2(8.56,13.18),Vector2(8.56,10.83),Vector2(6.26,15.69),Vector2(5.3,12.2)]
			var studio=[Vector2(3.14,17.92),Vector2(3.76,15.92),Vector2(3.19,13.69),Vector2(3.48,11.38),Vector2(5.14,17.39),Vector2(6.14,14.98),Vector2(2.05,16.91),Vector2(8.63,17.65)]
			var venue=[Vector2(3.21,17.33),Vector2(4.91,16.54),Vector2(6.65,17.41),Vector2(1.73,15.87),Vector2(5.33,14.53),Vector2(2.84,12.67),Vector2(6.18,13.43),Vector2(1.56,11.86)]
			if h.layout==5:
				venue=[Vector2(7.59,17.18),Vector2(5.2,16.86),Vector2(7.84,15.26),Vector2(3.28,16.97),Vector2(2.11,14.68),Vector2(1.56,11.86),Vector2(6.26,15.69),Vector2(5.3,12.2)]
			for p in (venue if h.venue else studio if h.office else layout_a if h.layout==0 else layout_b):
				anchors.append(Vector3(side*p.x,.08,end*p.y))

func wave(g):
	var count=mini(22,4+g.wave*2+g.difficulty*2) if g.mode==2 else 4+mini(g.wave,4)+g.difficulty
	if g.mode==1: count=4
	var player=g.player.position
	var pool=[]
	for point in anchors:
		if g.hall.floor_below(point)<0 or point.distance_to(player)<6.2: continue
		var ok=true
		for a in g.enemies:
			if is_instance_valid(a) and not a.dead and point.distance_to(a.position)<1.17: ok=false
		if not ok: continue
		var blocked=false
		for offset in [Vector3.ZERO,Vector3.LEFT*.35,Vector3.RIGHT*.35,Vector3.FORWARD*.35,Vector3.BACK*.35]:
			if not g.ray(point+offset,point+offset+Vector3.UP*1.72,1).is_empty():
				blocked=true
				break
		if blocked: continue
		var cost=randf_range(0.,2.8)
		if signf(point.z)==signf(player.z): cost+=3.8
		if g.ray(point+Vector3.UP*1.3,g.player.view.position,1).is_empty(): cost+=1.3
		if absf(point.z)<11.: cost+=.9
		pool.append([point,cost])
	for i in count:
		if g.enemies.size()>=(25 if g.mode==2 else 15) or pool.is_empty(): break
		pool.sort_custom(func(a,b):return a[1]<b[1])
		var point=pool.pop_front()[0]
		for pair in pool:
			if signf(pair[0].x)==signf(point.x): pair[1]+=1.7
			if point.distance_to(pair[0])<2.1: pair[1]+=2.
		var role=[ADVANCE,COVER,ROAM,ADVANCE,COVER,ROAM][i%6]
		if i==count-1 and g.wave%3==0: role=HEAVY
		var k=1 if role in [COVER,ROAM,HEAVY] else 0
		if g.mode==2: k=3 if i%3==1 else 2
		g.spawn(k,point,role)

# Score where neighbours are going, as well as where they stand now.
# A crouching actor still needs room to step out of a recess.
func crowding(g,a,q):
	var cost=0.
	for other in g.enemies:
		if other==a or not is_instance_valid(other) or other.inactive(): continue
		var plan=other.behaviour
		cost+=maxf(0.,2.55-q.distance_to(other.position))
		if plan.post>=0:
			cost+=maxf(0.,2.25-minf(q.distance_to(plan.home),q.distance_to(plan.exit_point)))
		elif plan.lead_time>0.:
			cost+=maxf(0.,2.1-q.distance_to(plan.destination))
	return cost

func available(h,id):
	return h.sections.has(id) and not h.pending.has(id) and not (h.venue and h.venue.falling.has(id))

# A ray from the feet can start *inside* a desk. Test the actual space
# needed to stand here. Leave room for a low lip or grit underfoot.
func can_stand(g,point):
	if g.hall.floor_below(point)<0: return false
	clearance.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP)
	return g.get_world_3d().direct_space_state.intersect_shape(clearance,1).is_empty()

# Racks can be turned across a passage. Measure in the post's own frame.
func shelter(g,post,point):
	var facing=post.body.basis.inverse()*(point-post.p)
	var axis=Vector3.BACK*signf(facing.z) if absf(facing.z)>absf(facing.x) else Vector3.RIGHT*signf(facing.x)
	var tangent=Vector3.UP.cross(axis)
	var center=post.p*Vector3(1.,0.,1.)
	var home=center-post.body.basis*(axis*(absf(axis.dot(post.size))*.5+.63))
	var width=absf(tangent.dot(post.size))*.5
	var frame={"id":post.id,"home":home,"tangent":post.body.basis*tangent,"width":width}
	if can_stand(g,home) and shields(g,post.id,home,point): return frame
	# A partition can run up to the middle of a pier. Try tucking closer
	# on either side while the remaining material still hides the actor.
	var offset=minf(width*.69,.39)*(-1. if facing.dot(tangent)<0. else 1.)
	for shift in [offset,-offset]:
		var q=home+post.body.basis*(axis*.18+tangent*shift)
		if can_stand(g,q) and shields(g,post.id,q,point):
			frame.home=q
			return frame
	return {}

func shields(g,id,home,point):
	if g.hall.floor_below(home)<0: return false
	var hit=g.ray(home+Vector3.UP*1.1,point+Vector3.UP*1.55,1|32)
	if hit.is_empty(): return false
	# A wall behind a broken column does not restore this hiding place.
	var found=hit.collider.get_meta("section",-1)
	return found==id or g.hall.sections.get(found,{}).get("owner_case",-1)==id

func choose(g,a,skip,player):
	var nearest=INF
	var found={}
	for id in posts+movable_posts:
		if id==skip or not available(g.hall,id): continue
		var post=g.hall.sections[id]
		var dist=post.p.distance_to(player)
		if dist<3. or absf(post.p.z-player.z)>absf(a.position.z-player.z)+2.: continue
		var taken=false
		for other in g.enemies:
			if other!=a and is_instance_valid(other) and not other.inactive() and other.behaviour.post==id:
				taken=true
				break
		if taken: continue
		var cost=post.p.distance_to(a.position)+dist*.47
		if post.get("finish","")=="rack": cost-=2.38
		if signf(post.p.x)!=signf(a.position.x): cost+=4.
		if a.behaviour.role==ROAM and absf(post.p.z)>9.: cost+=4.
		if cost>=nearest: continue
		var frame=shelter(g,post,player)
		if frame.is_empty(): continue
		cost+=crowding(g,a,frame.home)*1.5
		if cost<nearest:
			nearest=cost
			found=frame
	return found
