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

func build(h):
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
		if g.ray(point+Vector3.UP*1.3,g.camera.position,1).is_empty(): cost+=1.3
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

func choose(g,a,skip,player):
	var nearest=INF
	var found=-1
	for id in posts+movable_posts:
		if g.hall.venue and g.hall.venue.falling.has(id): continue
		if id==skip or not g.hall.sections.has(id) or g.hall.pending.has(id): continue
		var post=g.hall.sections[id]
		var dist=post.p.distance_to(player)
		if dist<3. or absf(post.p.z-player.z)>absf(a.position.z-player.z)+2.: continue
		var taken=false
		for other in g.enemies:
			if other!=a and not other.dead and other.behaviour.post==id:
				taken=true
				break
		if taken: continue
		# Reject a ruined shelter if its open core no longer occludes the actor.
		var away=(post.p-player)*Vector3(1.,0.,1.)
		var front=Vector3.BACK*signf(away.z) if absf(away.z)>absf(away.x) else Vector3.RIGHT*signf(away.x)
		var center=post.p*Vector3(1.,0.,1.)
		var place=center+front*(absf(front.dot(post.size))*.5+.63)
		if g.hall.floor_below(place)<0: continue
		var occlusion=g.ray(place+Vector3.UP*1.1,player+Vector3.UP*1.55,1|32)
		if occlusion.is_empty() or occlusion.position.distance_to(post.p)>2.25: continue
		var cost=post.p.distance_to(a.position)+dist*.47
		if post.get("finish","")=="rack": cost-=2.38
		if signf(post.p.x)!=signf(a.position.x): cost+=4.
		if a.behaviour.role==ROAM and absf(post.p.z)>9.: cost+=4.
		if cost<nearest:
			nearest=cost
			found=id
	return found
