extends "res://src/venue.gd"
## Built as sections, including the flanks, upper galleries and skylight.
## Treads are drawn individually over short, separately breakable ramp colliders.
var walkways={}
var roof_glass=[]
var flights=[]
var bridges=[]
var windows={}
var timber_losses=0
var rail_losses=0
var walk_cells={}
var arches=[]
var terrace=[]
var terrace_posts=[]
const EAVE=9.6
const WING=6.4
const BAYS=24

func rod(h,s,a,b,width,key="pipe",collision=false):
	var basis=Basis(Quaternion(UP,a.direction_to(b)))
	var tr=s.body.transform.affine_inverse()*Transform3D(basis,(a+b)*.5)
	var size=Vector3(width,a.distance_to(b),width)
	h.part(s,tr.origin,size,key,tr.basis.get_euler())
	if collision:
		secondary_shape(s,tr.origin,size)
		s.body.get_child(-1).basis=tr.basis

func hoop(h,s,p,r,width,key,axis=D):
	var tr=Basis(Quaternion(UP,axis))
	var basis=s.body.basis.inverse()*tr
	h.part(s,s.body.to_local(p),Vector3(r,width,r),key,basis.get_euler())

func ring_mesh():
	var m=TorusMesh.new()
	m.inner_radius=.87
	m.outer_radius=1.
	m.ring_segments=24
	m.rings=8
	return m

func structure_materials(h):
	meshes.scroll=ring_mesh()
	h.materials.scroll=h.materials.brass
	meshes.wheelrim=meshes.scroll
	h.materials.wheelrim=h.materials.rib
	h.surface("gilt","dcba72",.61,.27)
	h.surface("lacquered","294239",.36,.41)
	h.surface("moulding","ab976d",.35,.49)
	h.materials.post=h.materials.lacquered
	h.materials.rim=h.materials.gilt
	h.materials.wood=material(h,"wood",preload("res://shaders/teak.gdshader"))
	h.materials.wood.set_shader_parameter("burl",preload("res://art/mineral.png"))
	h.materials.wood.set_shader_parameter("grain",preload("res://art/pbr/concrete_wall_006_Diffuse.jpg"))
	h.materials.bark=material(h,"bark",preload("res://shaders/teak.gdshader"))
	h.materials.bark.set_shader_parameter("burl",preload("res://art/mineral.png"))
	h.materials.bark.set_shader_parameter("grain",preload("res://art/pbr/concrete_wall_006_Diffuse.jpg"))
	h.materials.bark.set_shader_parameter("trunk",true)
	h.materials.stem=h.materials.bark

func bar(h,a,b,width,key,host,hp=1.6):
	return super.bar(h,a,b,width,key,host,maxf(hp,3.42))

func window(h,zone,p,dim,b,host):
	var sheet=pane_at(h,p,dim,b,host)
	if not windows.has(zone): windows[zone]=[]
	windows[zone].append(sheet.id)
	return sheet

# Side aisle posts carry the springers of the barrel vault.
func arcade(h):
	var ties=[]
	columns(h,2,"limestone","burnished")
	for j in ROWS.size():
		for side in [-1,1]:
			var id=h.columns[Vector2i(side,j)]
			var p=Vector3(side*piers,3.2,ROWS[j])
			var s=bar(h,p,p+UP*(EAVE-3.2),.27,"post",id,11.8)
			s.thin=false
			arches.append(s.id)
			caps[j][0 if side<0 else 1]=s.id
			for i in 10:
				var off=Basis(UP,TAU*i/10.).x*.132
				h.part(s,off-UP*.04,Vector3(.034,5.88,.034),"pipe" if i%5==1 else "post")
			for sign_y in [-1,1]:
				for i in 8:
					var diam=[.66,.62,.49,.43,.37,.325,.31,.34][i]
					h.part(s,sign_y*UP*(3.13-i*.084),Vector3(diam,.096,diam),"rim" if i in [1,3,7] else "post")
				h.part(s,sign_y*UP*3.06,Vector3(.69,.13,.69),"brass")
			var bracket=p+UP*5.28
			rod(h,s,bracket+X*side*.03,bracket-X*side*.76,.086,"post",true)
			rod(h,s,bracket-UP*.57,bracket-X*side*.69,.059,"pipe",true)
			hoop(h,s,bracket-UP*.162-X*side*.261,.159,.079,"scroll")
			for k in [1.32,3.86,5.54]:
				h.part(s,UP*(k-3.2),Vector3(.345,.061,.345),"rim")
			var foot=h.sections[id]
			for i in 4:
				h.part(foot,UP*(.701-i*.078),Vector3(1.38-.086*i,.084,1.38-.086*i),"moulding" if i%2 else "burnished")
			lantern(h,p-X*side*.73-UP*1.04,id,Color("ffb762"),2.54)
			if j<4:
				var tie=bar(h,p+UP*6.23,p+UP*6.23+D*6.4,.175,"rib",s.id,4.7)
				ties.append([tie,j,0 if side<0 else 1])
				for edge in [0,1]:
					var root=p+UP*6.14+D*6.4*edge
					knee(h,root,D*(1-2*edge),2.93,2.4,tie.id)
					knee(h,root-UP*6.37,D*(1-2*edge),2.54,.59,h.columns[Vector2i(side,j+edge)])
				for k in 6:
					h.part(tie,Vector3(.0,(k-2.5)*.995,.09),Vector3(.237,.089,.222),"gilt")
			knee(h,p+UP*6.14,-X*side,2.18,1.45,s.id)
			knee(h,p+UP*5.61,X*side,2.73,1.93,s.id)
	for link in ties:
		h.depend(link[0],[caps[link[1]][link[2]],caps[link[1]+1][link[2]]])

# Curved cast-iron brackets, with independent collision segments for the arch.
func knee(h,p,dir,span,rise,host):
	var point=p-UP*rise
	var s
	for i in 9:
		var t=(i+1)*PI/18.
		var q=p+dir*span*(1.-cos(t))-UP*rise*(1.-sin(t))
		if i==0: s=bar(h,point,q,.13,"post",host,2.35)
		else: rod(h,s,point,q,.135,"post",true)
		var inset=(dir-UP)*.086
		rod(h,s,point-inset,q-inset,.04,"pipe")
		if i in [2,4,6]:
			var radius=minf((p.y-q.y)*.55,span*.133)
			hoop(h,s,q+UP*radius-dir*radius*.39,radius,.16,"scroll",dir.cross(UP))
			rod(h,s,q,q+UP*(p.y-q.y),.04,"post")
		point=q

func balustrade(h,a,b,host):
	var delta=b-a
	var at=a+UP*.96
	var s=bar(h,at,b+UP*.96,.083,"wood",host,3.72)
	s.finish="banister"
	rod(h,s,a+UP*.86,b+UP*.86,.046)
	rod(h,s,a+UP*.115,b+UP*.115,.062,"post",true)
	var n=maxi(1,roundi(delta.length()/.29))
	for k in n+1:
		var base=a.lerp(b,k/float(n))
		var w=.066 if k==0 or k==n else .029
		rod(h,s,base,base+UP*.94,w,"post",true)
		rod(h,s,base+UP*.36,base+UP*.6,w*1.32,"post")
		if k<n:
			hoop(h,s,base+delta*(.5/n)+UP*.7,.113,.053,"scroll",delta.cross(UP).normalized())
		if k==0:
			rod(h,s,base+UP*.91,base+UP*1.047,.098,"rim")
			h.part(s,s.body.to_local(base+UP*1.057),Vector3.ONE*.115,"finial")
	return s

# Adjacent pieces can carry one another but never act as foundations.
# Only recheck neighbors of a lost member or mount. Each island needs
# a continuous path to a live bearing, even if it still contains a cycle.
var joints={}
var bearings={}
var watched={}
var disturbed={}
var released_spans=0
var wall_posts={}

func span(id):
	joints[id]=[]

func join(a,b):
	if a==b or a<0 or b<0: return
	joints[a].append(b)
	joints[b].append(a)

func bear(id,host):
	if host<0: return
	if not bearings.has(id): bearings[id]=[]
	bearings[id].append(host)
	if not watched.has(host): watched[host]=[]
	watched[host].append(id)

func lost_span(id):
	for neighbor in joints.get(id,[]): disturbed[neighbor]=true
	for neighbor in watched.get(id,[]): disturbed[neighbor]=true

func settle_spans(h):
	var held={}
	for seed in disturbed:
		if held.has(seed) or not h.sections.has(seed) or h.pending.has(seed): continue
		var seen={seed:true}
		var queue=[seed]
		var i=0
		var supported=false
		while i<queue.size() and not supported:
			var id=queue[i]
			i+=1
			for host in bearings.get(id,[]):
				if h.sections.has(host) and not h.pending.has(host):
					supported=true
					break
			if supported: break
			for neighbor in joints[id]:
				if held.has(neighbor):
					supported=true
					break
				if seen.has(neighbor) or not h.sections.has(neighbor) or h.pending.has(neighbor): continue
				seen[neighbor]=true
				queue.append(neighbor)
		if supported: held.merge(seen)
		else:
			for id in seen:
				h.pending[id]=h.clock+rng.randf_range(.04,.15)
				released_spans+=1
	disturbed.clear()

# Small independent boards use the same material batches as the whole deck.
# Build the physical load paths from shared edges, excluding corner contacts,
# the glass inlay, and boards which only overlap in plan on different floors.
func join_decks(h):
	for s in walkways.values():
		if not s.has("board"): continue
		var half=s.size*.5
		for x in range(floori(s.p.x-half.x-.01),floori(s.p.x+half.x+.01)+1):
			for z in range(floori(s.p.z-half.z-.01),floori(s.p.z+half.z+.01)+1):
				for id in walk_cells.get(Vector2i(x,z),[]):
					if id>=s.id or id in joints[s.id]: continue
					var t=walkways[id]
					if not t.has("board") or absf(t.p.y-s.p.y)>.01: continue
					var overlap=(s.size+t.size)*.5-(s.p-t.p).abs()
					if minf(overlap.x,overlap.z)>-.01 and maxf(overlap.x,overlap.z)>.05: join(s.id,id)
		if s.p.y>4.: continue
		var side=signi(roundi(s.p.x))
		var station=clampi(roundi(s.p.z/6.4)+2,0,4)
		if absf(absf(s.p.x)-piers)<half.x+.49 and absf(ROWS[station]-s.p.z)<half.z+.49:
			bear(s.id,h.columns[Vector2i(side,station)])
		if absf(s.p.x)+half.x>9.44:
			var post=roundi(s.p.z/1.6)+12
			if absf(s.p.z-(post-12)*1.6)<half.z+.08:
				bear(s.id,wall_posts.get(Vector2i(side,post),-1))
	for flight in flights:
		for lane in 3:
			var foot=flight.bottom[lane]
			if flight.upper: join(foot,deck_at(flight.from+X*flight.offsets[lane]+UP*.08-D*.05))
			else: bear(foot,h.floor_below(flight.from+X*flight.offsets[lane]))
			var head=flight.top[lane]
			join(head,deck_at(flight.to+X*flight.offsets[lane]+UP*.08+D*.05*signf(flight.to.z-flight.from.z)))

func planks(h,p,width,length):
	var nx=ceili(width/1.26)
	var nz=roundi(length/.4)
	var w=width/nx
	var d=length/nz
	var boards=[]
	for i in nx:
		var strip=[]
		for j in nz:
			var pos=p+Vector3((i+.5)*w-width*.5,-.095,(j+.5)*d-length*.5)
			var s=h.section("fitout",pos,Vector3(w-.003,.19,d-.003),5.08)
			s.finish="timber"
			s.board=true
			h.part(s,Z,s.size,"wood")
			if j==0 or j==nz-1:
				var end=-1. if j==0 else 1.
				h.part(s,D*end*(d*.5-.064)-UP*.11,Vector3(w,.085,.116),"burnished")
			walkways[s.id]=s
			span(s.id)
			strip.append(s)
		boards.append(strip)
	return boards

func guard(h,board,axis,side):
	var half=board.size*.5
	var mid=board.p+UP*half.y+axis*side*(axis.dot(half)-.03)
	var end=Vector3(axis.z,0.,axis.x)
	var extent=end*(half.dot(end)+.0015)
	balustrade(h,mid-extent,mid+extent,board.id)

func stairs(h,side,end,upper):
	var floor_y=3.2 if upper else 0.
	var dz=1 if upper else -end
	var x=side*(3.07 if upper else 7.94)
	var width=1.89 if upper else 3.04
	var first=Vector3(x,floor_y,9.6 if upper else 16.*end)
	var ids=[]
	var sides=[]
	var offsets=[-width/3.,0.,width/3.]
	var previous=[]
	var rot=X*(-dz*atan(.5))
	var bottom=[]
	for i in 10:
		var row=[]
		for lane in 3:
			var center=first+Vector3(0.,.32,.64*dz)*(i+.5)+X*offsets[lane]
			var s=h.section("fitout",center-Basis.from_euler(rot).y*.091,Vector3(width/3.,.182,sqrt(.512)),5.08,rot)
			s.finish="timber"
			s.step=true
			h.part(s,Z,s.size,"wood")
			for k in 2:
				var step=center+Vector3(0.,.16*(k-.5),.32*dz*(k-.5))
				h.tread(s,step,Vector3(width/3.,.158,.32),"wood")
				h.part(s,s.body.to_local(step+Vector3(0.,.077,-dz*.144)),Vector3(width/3.,.022,.035),"brass",-rot)
			if lane!=1:
				var edge=lane-1
				var x_edge=edge*(width/6.-.057)
				h.part(s,Vector3(x_edge,-.091,0.),Vector3(.108,.181,s.size.z),"lacquered")
				h.part(s,Vector3(x_edge,-.18,0.),Vector3(.12,.046,s.size.z),"brass")
				var c=center+X*edge*(width/6.-.049)
				var extent=Vector3(0.,.16,.32*dz)
				balustrade(h,c-extent,c+extent,s.id)
				if lane==0: sides.append(s.id)
			else: ids.append(s.id)
			walkways[s.id]=s
			span(s.id)
			if i>0: join(s.id,previous[lane])
			else: bottom.append(s.id)
			if lane>0: join(s.id,row.back())
			row.append(s.id)
		previous=row
	flights.append({"from":first,"to":first+Vector3(0.,3.2,6.4*dz),"parts":ids,"sides":sides,"bottom":bottom,"top":previous,"offsets":offsets,"side":side,"upper":upper})

func promenades(h):
	for side in [-1,1]:
		for i in BAYS:
			var z=(i-11.5)*1.6
			var p=Vector3(5.2*side,3.2,z)
			var deck=planks(h,p,2.4,1.6)
			var open=absf(z)>9.6 and absf(z)<16.
			if not open: planks(h,Vector3(7.94*side,3.2,z),3.08,1.6)
			else:
				for s in deck[1 if side>0 else 0]: guard(h,s,X,side)
			if i in [2,21]: stairs(h,side,signi(roundi(z)),false)
			if i==17: stairs(h,side,1,true)
			for s in deck[0 if side>0 else 1]:
				if i not in [5,6,16,17]: guard(h,s,X,-side)
				h.part(s,X*(-side*.58)-UP*.059,Vector3(.131,.291,.398),"rib")
				h.part(s,X*(-side*.64)+UP*.02,Vector3(.041,.04,.398),"gilt")
			if i in [16,17]:
				var landing=planks(h,Vector3(3.*side,3.2,z),2.,1.6)
				for s in landing[0 if side>0 else 1]: guard(h,s,X,-side)
				if i==16:
					for strip in landing: guard(h,strip[0],D,-1)
	# The glass rests on a crossbar spanning the two inside wooden boards.
	for i in 8:
		var x=i-3.5
		var bearings_at_ends=[]
		for edge in [-1,1]:
			var p=Vector3(x,3.2,-9.6+edge*1.22)
			var deck=planks(h,p,1.,.76)[0]
			var outer=deck[1 if edge>0 else 0]
			bridges.append(outer.id)
			guard(h,outer,D,edge)
			bearings_at_ends.append(deck[0 if edge>0 else 1].id)
		var beam=item(h,Vector3(x-.485,3.116,-9.6),Vector3(.061,.155,1.69),"rib","beam",0.,bearings_at_ends[0],3.7)
		h.depend(beam,bearings_at_ends)
		var pane=window(h,"bridge",Vector3(x,3.189,-9.6),Vector2(.956,1.671),Basis(X,-PI*.5),beam.id)
		walkways[pane.id]=pane
		if i==4: hero.bridge=pane.id
	# High viewing terrace spanning the entrance. Both posts land on the promenade.
	for i in 6:
		var side=1 if i>=3 else -1
		var p=Vector3((i-2.5)*1.6,6.4,17.41)
		var deck=planks(h,p,1.6,2.82)
		terrace.append(deck[1 if side>0 else 0][1].id)
		for strip in deck:
			if i in [2,3]: guard(h,strip.front(),D,-1)
			h.part(strip.front(),Vector3(0.,-.13,-.131),Vector3(.8,.245,.21),"lacquered")
		if i in [0,5]:
			var edge=deck[1 if side>0 else 0]
			for s in edge: guard(h,s,X,side)
			var site=p+X*side*.32
			var post=bar(h,site-UP*.19,site-UP*3.2,.21,"post",edge[3].id,4.7)
			span(post.id)
			join(edge[3].id,post.id)
			post.foot=site-UP*3.04
			terrace_posts.append(post)


# Spatial buckets are shared by falling leaves, the rain and the path graph.
# The sweep uses the actual plane of each ramp and spans the glass inset.
func index_walkways():
	for s in walkways.values():
		var extent=(s.body.basis*s.size).abs()*.5+Vector3(.09,.0,.09)
		for x in range(floori(s.p.x-extent.x),floori(s.p.x+extent.x)+1):
			for z in range(floori(s.p.z-extent.z),floori(s.p.z+extent.z)+1):
				var key=Vector2i(x,z)
				if not walk_cells.has(key): walk_cells[key]=[]
				walk_cells[key].append(s.id)

func walk_height(s,p):
	if s.has("pane"): return s.p.y+.009
	var normal=s.body.basis.y
	return s.p.y+(s.size.y*.5-normal.z*(p.z-s.p.z))/normal.y

func deck_at(p):
	var best=0.
	var id=-1
	for key in walk_cells.get(Vector2i(floori(p.x),floori(p.z)),[]):
		var s=walkways.get(key)
		if not s: continue
		var height=walk_height(s,p)
		if height<=best or p.y<height-.006: continue
		var local=s.body.to_local(Vector3(p.x,height,p.z))
		var half=s.size*.5
		if s.has("board"):
			# Shared seams have one owner. A leak reaching a missing board
			# cannot be caught by the next board through the lookup tolerance.
			if local.x< -half.x-.0016 or local.x>=half.x+.0014: continue
			if local.z< -half.z-.0016 or local.z>=half.z+.0014: continue
		elif absf(local.x)>half.x+.004 or absf(local.z)>half.z+.004 or absf(local.y)>half.y+.004: continue
		best=height
		id=s.id
	return id

# The crown and the two lower roofs have separate radii. All heights meet
# the uprights at exactly the same stations, including the end fanlights.
func vault(i,z):
	if i<4:
		var t=i*.25
		return Vector3(-9.51+t*4.71,WING+2.01*sin(t*PI*.5),z)
	if i>20: return vault(24-i,z)*Vector3(-1,1,1)
	var angle=(i-12)*PI/16.
	return Vector3(4.8*sin(angle),EAVE+4.62*cos(angle),z)

func shell(h):
	var lintels={}
	var ribs=[]
	var rails=[]
	for side in [-1,1]:
		for i in BAYS:
			var z=(i-11.5)*1.6
			var foot=wall(h,Vector3(side*9.51,.8,z),-PI*.5*side,"clay")
			var c=Vector3(side*9.51,1.6,z)
			var post=bar(h,c-D*.8,c-D*.8+UP*4.8,.108,"post",foot.id,3.8)
			wall_posts[Vector2i(side,i)]=post.id
			for k in 3:
				var pos=c+UP*(k+.5)*1.6
				window(h,"side",pos,Vector2(1.575,1.57),Basis(UP,PI*.5),post.id)
				rod(h,post,pos+UP*.8-D*.8,pos+UP*.8+D*.8,.072,"rib",true)
				rod(h,post,pos-UP*.8,pos+UP*.8,.028,"brass",true)
			var top=Vector3(side*4.8,8.41,z)
			var j=clampi(roundi(z/6.4)+2,0,4)
			var transom=bar(h,top-D*.8,top+D*.8,.139,"rib",caps[j][0 if side<0 else 1])
			lintels[Vector2i(side,i)]=transom.id
			window(h,"clerestory",top+UP*.595,Vector2(1.58,1.18),Basis(UP,PI*.5),transom.id)
			for k in [-.8,-.4,0.,.4]:
				rod(h,transom,top+D*k,top+D*k+UP*1.19,.079 if k==-.8 else .025,"post",true)
			rod(h,transom,top-D*.8+UP*.915,top+D*.8+UP*.915,.036,"pipe")
	for row in BAYS:
		var z=(row-11.5)*1.6
		var j=clampi(roundi(z/6.4)+2,0,4)
		var primary=(row%4)==0
		var rib=[]
		var runners=[]
		for k in 24:
			var a=vault(k,z)
			var b=vault(k+1,z)
			var end=k<4 or k>=20
			if k==3: b.y=8.41
			if k==20: a.y=8.41
			var host=caps[j][0 if k<12 else 1]
			var edge=bar(h,a-D*.8,b-D*.8,.135 if primary else .053,"rib",host,5.25 if primary else 3.28)
			var rail=bar(h,a-D*.8,a+D*.8,.054 if k!=12 else .143,"post",edge.id,3.42)
			# Rings run across the vault. The purlins connect successive rings.
			# A missing pier only releases the part of the frame that is cut off.
			for id in [edge.id,rail.id]:
				span(id)
				h.supports.erase(id)
			if k in [4,19] and primary and row>=4: bear(edge.id,host)
			if k in [0,23]: bear(edge.id,wall_posts[Vector2i(-1 if k==0 else 1,row)])
			if k in [3,20]: bear(edge.id,lintels[Vector2i(-1 if k==3 else 1,row)])
			if k not in [0,4,20]: join(edge.id,rib.back())
			if row>0: join(edge.id,rails[row-1][k])
			join(edge.id,rail.id)
			rib.append(edge.id)
			runners.append(rail.id)
			var basis=Basis(a.direction_to(b),D,a.direction_to(b).cross(D))
			var pane=window(h,"wing" if end else "vault",(a+b)*.5,Vector2(a.distance_to(b),1.596),basis,rail.id)
			pane.roof_panel=true
			roof_glass.append(pane.id)
			if k==12 and row==18: hero.roof=pane.id
			if k==7 and row==17: hero.rupture=pane.id
			if primary:
				var inward=basis.z
				var depth=.185 if end else .329
				var c=a-D*.8+inward*depth
				var e=b-D*.8+inward*depth
				rod(h,edge,c,e,.075,"pipe",true)
				rod(h,edge,a-D*.8,e,.041,"rib",true)
				rod(h,edge,c,b-D*.8,.041,"rib")
				rod(h,edge,a-D*.8,c,.055,"post")
				hoop(h,edge,c.lerp(e,.5)-inward*depth*.5,depth*.44,.114,"scroll")
			if row==23: rod(h,edge,a+D*.8,b+D*.8,.125,"post",true)
			if k in [4,20] and row%4==0:
				rod(h,rail,a-D*.8,a+D*.8,.145,"rib",true)

		ribs.append(rib)
		rails.append(runners)
	for row in BAYS:
		for k in 24:
			var id=roof_glass[row*24+k]
			var mounts={ribs[row][k]:1.,rails[row][k]:1.}
			if row+1<BAYS: mounts[ribs[row+1][k]]=1.
			if k not in [3,19,23]: mounts[rails[row][k+1]]=1.
			h.structure_model.anchor(h,id,mounts,1.5/mounts.size())

func end_glass(h):
	ends(h,"E D E N","clay","burnished",3)
	for side in [-1,1]:
		var z=19.12*side
		var posts={}
		for i in range(-6,6):
			var p=Vector3(i*1.6+.8,4.8,z)
			var host=perimeter_supports[Vector2i(i,side)]
			var height=4.8 if absf(p.x)<4.8 else 1.6
			var post=bar(h,p-X*.8,p-X*.8+UP*height,.123,"post",host,2.1)
			posts[i]=post.id
			for k in int(height/1.6):
				var center=p+UP*(.8+1.6*k)
				window(h,"end",center,Vector2(1.595,1.595),Basis.IDENTITY,post.id)
				rod(h,post,center-UP*.8,center+UP*.8,.035,"pipe",true)
				rod(h,post,center+UP*.8-X*.8,center+UP*.8+X*.8,.081,"rib",true)
				if k==2:
					for dir in [-1,1]:
						rod(h,post,center-X*.8+UP*.73*dir,center+X*.8-UP*.73*dir,.033,"post")
		# Individual trapezoidal lites below the roof. The top edge is shared
		# by the visible mesh, the collider and the subsequent fracture sites.
		for k in 24:
			var a=vault(k,z)
			var b=vault(k+1,z)
			var bottom=EAVE
			if k<4 or k>=20:
				bottom=WING
				if k==3: b.y=8.41
				if k==20: a.y=8.41
			var p=Vector3((a.x+b.x)*.5,bottom,z)
			var host=posts[floori(p.x/1.6)]
			var mullion=bar(h,a,b,.124,"post",host)
			if a.y-bottom>.001: rod(h,mullion,a,Vector3(a.x,bottom,z),.059,"rib",true)
			var high=maxf(a.y,b.y)-bottom
			var pane=window(h,"fanlight",p+UP*high*.5,Vector2(b.x-a.x,high),Basis.IDENTITY,mullion.id)
			pane.profile=Vector2(a.y-bottom,b.y-bottom)
			h.glazing.profile(h,pane)
			if k==10 and side<0: hero.fan=pane.id
		clock_face(h,Vector3(0.,7.53,z-side*.18),-side,posts[0])

func clock_face(h,p,side,host):
	var plate=h.section("fitout",p,Vector3(2.94,2.94,.168),3.7)
	plate.finish="frame"
	h.depend(plate,[host])
	h.part(plate,Z,Vector3(2.83,.166,2.83),"dial",X*PI*.5)
	var main=plate.body.get_child(0)
	main.shape=CylinderShape3D.new()
	main.shape.radius=1.46
	main.shape.height=.168
	main.rotation.x=PI*.5
	var front=p+D*side*.101
	hoop(h,plate,front,1.52,.46,"wheelrim")
	for r in [1.435,1.27,.91,.23]: hoop(h,plate,front+D*side*.034,r,.22,"scroll")
	for i in 60:
		var angle=TAU*i/60.
		var dir=Vector3(sin(angle),cos(angle),0.)
		var major=i%5==0
		rod(h,plate,front+dir*(.91 if major else 1.141),front+dir*1.26,.084 if major else .03,"post")
		if major:
			rod(h,plate,p+dir*1.46,p+dir*1.83,.078,"pipe",true)
			hoop(h,plate,p+dir*1.64,.161,.15,"scroll")
			rod(h,plate,front+dir*.29,front+dir*.73,.029,"pipe")
	for dir in [Vector3(.986,.48,0.),Vector3(-.69,.67,0.)]:
		rod(h,plate,front-dir*.188+D*.053*side,front+dir+D*.053*side,.093,"post")

func lattice(h):
	for idx in ROWS.size():
		var z=ROWS[idx]
		var y=9.37
		var s=bar(h,Vector3(-4.8,y,z),Vector3(4.8,y,z),.098,"rib",caps[idx][0],3.7)
		h.depend(s,caps[idx])
		for side in [-1,1]:
			var base=Vector3(4.8*side,y,z)
			rod(h,s,base,Vector3(0.,10.26,z),.067,"pipe",true)
			for k in 6:
				var q=base-X*side*.8*(k+1)
				rod(h,s,q,q+UP*.145*(k+1),.027,"post")
		var top=Vector3(0.,13.97,z)
		var pole=bar(h,top,Vector3(0.,y-.11,z),.082,"pipe",s.id)
		hoop(h,pole,Vector3(0.,10.92,z),.61,.172,"scroll")
		hoop(h,pole,Vector3(0.,10.92,z),.509,.091,"wheelrim")
		for k in 8:
			var dir=Basis(D,k*PI*.25).x
			rod(h,pole,Vector3(0.,10.92,z),Vector3(0.,10.92,z)+dir*.52,.034,"pipe")
		var lamp=lantern(h,Vector3(0.,8.93,z),pole.id,Color("ffd998"),3.65)
		for edge in [-1,1]:
			var c=lamp.p+UP*edge*.293
			hoop(h,lamp,c,.289,.118,"scroll",UP)
			for k in 6:
				var dir=Basis(UP,TAU*k/6.).x
				rod(h,lamp,c+dir*.284,c+UP*edge*.21,.034,"pipe")
		for k in 6:
			var c=lamp.p+Basis(UP,TAU*k/6.).x*.261
			rod(h,lamp,c-UP*.29,c+UP*.29,.029,"pipe")


# Small independent linen shades held between trusses. The renderer and
# the double-sided collider share every fold of the surface.
func pleats():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for j in 18:
			for corner in [0,2,1,1,2,3]:
				var u=(i+(corner>>1))/32.
				var v=(j+(corner&1))/18.
				var sag=sin(v*PI)
				var folds=sin(u*37.+v*.82)+.68*sin(u*51.-v)
				var y=-sag*(.83+.18*sin(u*PI)+.12*folds)-.17*sin(u*PI)-.12*u
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(u-.5,y,v-.5))
	st.generate_normals()
	st.index()
	return st.commit()

func ironwork(h):
	var linen=material(h,"linen",preload("res://shaders/linen.gdshader"))
	linen.set_shader_parameter("fibres",preload("res://art/mineral.png"))
	meshes.linen=pleats()
	var forms={}
	for side in [-1,1]:
		var hand=0 if side==-1 else 1
		for i in 6:
			var host=caps[clampi(i,0,4)][hand]
			var z=6.4*(i-2.5)
			# Service pipes with unions and end flanges above the side galleries.
			var p=Vector3(8.86*side,6.11,z)
			var line=bar(h,p-D*3.2,p+D*3.2,.27,"post",host,2.1)
			for k in [-3.15,-1.88,.0,1.88,3.15]:
				h.part(line,UP*k,Vector3(.34,.083,.34),"pipe")
				if absf(k)>3.:
					for bolt in 8:
						var pos=Basis(UP,TAU*bolt/8.).x*.156+UP*k
						h.part(line,pos,Vector3(.032,.096,.032),"rim")
				else: rod(h,line,p+D*k,p+D*k+X*.66*side,.06,"post",true)
			if i in ([0,3,5] if side==1 else [1,4,5]):
				var width=3.12 if i==5 else 2.45
				var center=Vector3(side*(4.59-width*.5),9.24,z)
				var bar_left=bar(h,center-X*width*.5-D*3.2,center+X*width*.5-D*3.2,.079,"pipe",host)
				var bar_right=bar(h,center-X*width*.5+D*3.2,center+X*width*.5+D*3.2,.079,"pipe",host)
				var scale=Vector3(width,.91 if i!=5 else .713,6.4)
				var s=item(h,center,scale,"linen","awning",0.,bar_left.id,1.)
				h.structure_model.anchor(h,s.id,{bar_left.id:1.,bar_right.id:1.},.75)
				if not forms.has(scale):
					var faces=meshes.linen.get_faces()
					for k in faces.size(): faces[k]*=scale
					var cloth=ConcavePolygonShape3D.new()
					cloth.backface_collision=true
					cloth.set_faces(faces)
					forms[scale]=cloth
				s.body.get_child(0).shape=forms[scale]
				s.body.collision_layer=32
		# Ribbed stone surrounds and the cast metal lintel above the lift.
		for i in range(-6,6):
			var base=Vector3((i+.5)*1.6,4.71,19.12*side)
			var top=perimeter_supports[Vector2i(i,side)]
			var span=item(h,base-D*.286*side,Vector3(1.59,.218,.221),"moulding","beam",0.,top,2.45)
			h.part(span,UP*.127,Vector3(1.59,.07,.29),"burnished")
			for k in 6:
				h.part(span,Vector3((k-2.5)*.264,-.112,0.),Vector3(.121,.155,.237),"gilt")
			if i not in [-2,1]: continue
			var c=Vector3(1.784*signf(base.x),0.,side*18.78)
			var post=bar(h,c,c+UP*4.6,.245,"post",top,3.4)
			for k in 12:
				h.part(post,Basis(UP,TAU*k/12.).x*.122,Vector3(.038,4.45,.038),"pipe")
			for y in [-2.18,-1.99,1.,2.,2.16]:
				h.part(post,UP*y,Vector3(.423,.133,.423),"rim")
