extends "res://src/venue.gd"
var stacks=[]
var galleries=[]
var pages=0
var sun
var dust

func configure(h):
	super.configure(h)
	ceiling_height=9.6
	focus=Vector3(0.,3.84,-1.)
	floors.set_shader_parameter("folio",true)
	var oak=material(h,"wood",preload("res://shaders/library_joinery.gdshader"))
	oak.set_shader_parameter("fibres",preload("res://art/mineral.png"))
	h.wall_color=Color("ffb865")
	h.stone("walnut","703e27",.44,.076,.23)
	h.stone("sand","bda077",.63,.036,.03)
	h.surface("shade","126141",.11,.22,.93)
	h.surface("satin","6d2921",.0,.62)
	h.surface("vellum","ffe0a3",.07,.26,2.1)
	h.surface("mullion","392523",.65,.3)
	meshes.spines=bindings_mesh()
	material(h,"spines",preload("res://shaders/spines.gdshader"))
	material(h,"print",preload("res://shaders/folio_leaf.gdshader"))
	dust=material(h,"motes",preload("res://shaders/motes.gdshader"))
	meshes.shade=meshes.pipe
	meshes.vellum=meshes.globe

func atmosphere(h,env):
	env.background_color=Color("ffebc5")
	env.background_energy_multiplier=3.1
	env.ambient_light_color=[Color("eed4c3"),Color("ffd4ad"),Color("6985bd"),Color("d3cfe9")][h.theme]
	env.fog_light_color=Color("ca845a")
	env.fog_density=.004
	env.volumetric_fog_density=.014
	env.volumetric_fog_albedo=Color("ffdcb6")
	env.tonemap_exposure=1.25
	env.glow_intensity=.38
	sun=DirectionalLight3D.new()
	h.add_child(sun)
	sun.look_at(Vector3(-1.,-.53,.32),UP)
	sun.light_energy=[4.84,5.6,.68,2.73][h.theme]
	sun.light_color=Color("ffe1a8") if h.theme!=2 else Color("94adff")
	sun.light_volumetric_fog_energy=1.9
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=51.
	sun.light_angular_distance=.42

func dust_motes(h):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=2048
	for i in mm.instance_count:
		var x=rng.randf_range(-4.4,8.9)
		var y=7.68-(9.5-x)*.53+rng.randf_range(-1.,1.4)
		var z=(i%5-2)*6.4+rng.randf_range(-1.5,1.5)+(9.5-x)*.32
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,maxf(y,.44),z)))
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf()))
	var mi=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=dust
	mi.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(mi)

# One draw instance contains seven real bindings. The collision belongs to the
# group, so an opening in a row is always a physical gap from either side.
func bindings_mesh():
	var source=BoxMesh.new().get_mesh_arrays()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for book in 7:
		for i in source[Mesh.ARRAY_INDEX]:
			var q=source[Mesh.ARRAY_VERTEX][i]
			st.set_normal(source[Mesh.ARRAY_NORMAL][i])
			st.set_uv(Vector2(q.x+.5,q.y+.5))
			st.set_uv2(Vector2(book,0.))
			q.x=(book-3.+q.x*.99)/7.
			st.add_vertex(q)
	st.index()
	return st.commit()

func case_wood(h,rack,offset,size,hp):
	var s=item(h,rack.body.transform*offset,size,"wood","joinery",rack.body.rotation.y,rack.id,hp)
	s.owner_case=rack.id
	s.blast_protected=true
	rack.joints[s.id]=[]
	return s

func join_pieces(rack,a,b):
	rack.joints[a].append(b)
	rack.joints[b].append(a)

# The cabinet is just a pivot for its members, never a solid hull. Each
# surviving upright and shelf carries its own shape, trim and impact state.
var footings={}
var mounted=[]
func bookcase(h,p,host,yaw,mobile):
	var center=p+UP*1.35
	var s=h.section("fitout",center,Vector3(1.58,2.7,.455),1.,UP*yaw)
	s.body.collision_layer=0
	s.finish="rack" if mobile else "wall_shelf"
	s.blast_protected=true
	s.direction=D
	s.contents=[]
	s.joints={}
	s.boards=[]
	s.books=[]
	s.feet=[]
	s.hosts=[]
	var depth=.455 if mobile else .39
	var axis=s.body.basis.x
	if mobile: stacks.append(s.id)
	else: mounted.append(s.id)
	for edge in [-1,1]:
		var bearing=h.floor_below(p+axis*edge*.745) if mobile else host
		s.hosts.append(bearing)
		if mobile:
			if not footings.has(bearing): footings[bearing]=[]
			if s.id not in footings[bearing]: footings[bearing].append(s.id)
	h.depend(s,[s.hosts[0]] if s.hosts[0]==s.hosts[1] else s.hosts)
	var previous=[]
	for j in 7:
		var y=j*.425-1.273
		var boards=[]
		var row=[]
		# Offset the joints from shelf to shelf so damage does not cut a
		# perfectly vertical line down the case.
		var edges=[-.706,rng.randf_range(-.29,-.18),rng.randf_range(.18,.29),.706]
		for k in 3:
			var width=edges[k+1]-edges[k]
			var off=Vector3(edges[k]+width*.5,y,0.)
			var board=case_wood(h,s,off,Vector3(width,.052,depth),rng.randf_range(2.4,3.8))
			boards.append(board.id)
			if k: join_pieces(s,boards[k-1],board.id)
			for face in [-1,1]:
				h.part(board,D*face*(depth*.5+.002),Vector3(width,.009,.012),"brass")
			if j==6: continue
			var height=rng.randf_range(.328,.368)
			var pos=s.body.transform*(off+UP*(.026+height*.5)+D*rng.randf_range(-.018,.018))
			var b=item(h,pos,Vector3(width-.003,height,depth*.79),"spines","books",yaw,board.id)
			b.blast_protected=true
			b.owner_case=s.id
			board.books=b.id
			row.append(b.id)
			s.contents.append(b.id)
		s.boards.append(boards)
		if j<6: s.books.append(row)
		var ends=[]
		for side in 2:
			var edge=2*side-1
			var low=-1.35 if not j else y-.2125
			var high=1.35 if j==6 else y+.2125
			var post=case_wood(h,s,Vector3(.745*edge,(low+high)*.5,0.),Vector3(.078,high-low,depth+.005),rng.randf_range(3.2,4.6))
			for face in [-1,1]:
				h.part(post,D*face*(depth*.5+.01),Vector3(.014,high-low,.018),"brass")
			join_pieces(s,post.id,boards[side*2])
			if j: join_pieces(s,post.id,previous[side])
			else: s.feet.append(post.id)
			ends.append(post.id)
		previous=ends
	s.contents.append_array(s.joints.keys())
	return s

# Flood only the affected case from the feet that still touch the ground.
# Wall racks also have rear fasteners at each course, unlike the free rows.
func check_case(h,id,lost_id):
	var rack=h.sections.get(id)
	if not rack or rack.get("failing",false) or rack.get("checking",false) or falling.has(id): return
	var queue=[]
	if rack.finish=="rack":
		for edge in 2:
			var host=rack.hosts[edge]
			if host!=lost_id and h.sections.has(host): queue.append(rack.feet[edge])
	elif h.sections.has(rack.hosts[0]) and rack.hosts[0]!=lost_id:
		for row in rack.boards:
			queue.append(row[0])
			queue.append(row[2])
	var held={}
	while not queue.is_empty():
		var key=queue.pop_back()
		if key==lost_id or held.has(key) or not h.sections.has(key): continue
		held[key]=true
		queue.append_array(rack.joints[key])
	rack.checking=true
	if held.is_empty():
		h.remove_section(rack.id,rack.p,Vector3.DOWN,true)
	else:
		for key in rack.joints:
			if key!=lost_id and not held.has(key) and h.sections.has(key):
				h.remove_section(key,h.sections[key].p,Vector3.DOWN,true)
	rack.checking=false

func blast(h,point):
	for segment in walkways.values():
		var delta=(segment.body.to_local(point).abs()-segment.size*.5).max(Z)
		if delta.length_squared()<3.24:
			h.remove_section(segment.id,segment.p,point.direction_to(segment.p),true)
	for id in stacks:
		if not h.sections.has(id) or falling.has(id): continue
		var s=h.sections[id]
		var offset=s.p-point
		if offset.length_squared()>8.41: continue
		var direction=D if offset.z>=0. else -D
		begin_fall(h,s,direction,s.contents)
	# Fastened shelves lose just the bindings and boards nearest the blast.
	for id in mounted:
		var rack=h.sections.get(id)
		if not rack or rack.p.distance_squared_to(point)>19.36: continue
		for key in rack.contents:
			var part=h.sections.get(key)
			if not part or part.p.distance_squared_to(point)>3.24: continue
			h.remove_section(key,part.p,point.direction_to(part.p),true)

# Each span rests on a front bearer and wall anchors. Each narrow slice
# carries only its own overhang and balustrade.
var landings={}
var flights={}
var walkways={}
var deck_bins={}
func walkway(s):
	s.finish="deck"
	s.blast_protected=true
	walkways[s.id]=s
	var span=(s.body.basis.y.abs()*s.size.y+s.body.basis.z.abs()*s.size.z).z*.5
	for bin_id in range(floori(s.p.z-span),floori(s.p.z+span)+1):
		if not deck_bins.has(bin_id): deck_bins[bin_id]=[]
		deck_bins[bin_id].append(s.id)
	return s

func spindle(h,rail,top,height):
	# Bars carry an inclined basis. Keep both post and collider plumb.
	var offset=rail.body.to_local(top-UP*height*.5)
	var upright=rail.body.basis.inverse()
	var size=Vector3(.046,height,.046)
	h.part(rail,offset,size,"pipe",upright.get_euler())
	h.part(rail,offset,Vector3(.095,.33,.095),"rim",upright.get_euler())
	secondary_shape(rail,offset,size)
	rail.body.get_child(-1).basis=upright

func stairs(h,side,j):
	var dir=1 if j==1 else -1
	var center=Vector3(side*6.92,3.2*(j-.5),12.8*dir)
	var slope=-dir*atan(.5)
	var size=Vector3(2.16,.19,sqrt(3.2))
	var path={"ids":[],"checking":false}
	path.ids.append(h.floor_below(center-D*3.25) if j==1 else landings[Vector3i(side,1,12)])
	for segment in 4:
		var at=center+Vector3(0.,.8,dir*1.6)*(segment-1.5)
		var s=walkway(h.section("fitout",at-Basis(X,slope).y*.095,size,4.78,X*slope))
		path.ids.append(s.id)
		h.part(s,Z,size,"wood")
		for k in 5:
			var step=at+Vector3(0.,(k-2)*.16-.07,(k-2)*.32*dir)
			h.tread(s,step,Vector3(2.17,.179,.324),"wood")
			h.part(s,s.body.to_local(step+Vector3(0.,.077,-dir*.127)),Vector3(2.17,.018,.036),"brass",-X*slope)
		for edge in [-1,1]:
			var base=at+X*1.033*edge+UP*.89
			var delta=Vector3(0.,.4,.8*dir)
			var rail=bar(h,base-delta,base+delta,.063,"pipe",s.id,2.38)
			for k in [-.8,0.,.8]: spindle(h,rail,base+delta*k,.89)
	path.ids.append(landings[Vector3i(side,j,44 if j==1 else 3)])
	for ix in path.ids.size():
		flights[path.ids[ix]]=path
		if ix>0 and ix<path.ids.size()-1:
			h.depend(h.sections[path.ids[ix]],[path.ids[ix-1],path.ids[ix+1]])

func check_flight(h,id):
	var path=flights[id]
	if path.checking: return
	path.checking=true
	var held={}
	for direction in [-1,1]:
		var seq=path.ids.duplicate()
		if direction<0: seq.reverse()
		for key in seq:
			if key==id or not h.sections.has(key): break
			held[key]=true
	for key in path.ids.slice(1,-1):
		if key!=id and not held.has(key) and h.sections.has(key):
			h.remove_section(key,h.sections[key].p,Vector3.DOWN,true)
	path.checking=false

func gallery(h,side,level,i,anchor,walls):
	var z=(i-5.5)*3.2
	var opening=(level==1 and i in [9,10]) or (level==2 and i in [1,2])
	var middle=Vector3(side*6.92,level*3.2-.117,z)
	var bearer=item(h,middle-X*side*1.989-UP*.200,Vector3(.216,.171,3.2),"wood","joinery",0.,anchor,5.6)
	bearer.blast_protected=true
	for k in 4:
		var zz=z+(k-1.5)*.8
		var point=Vector3(side*6.92,middle.y,zz)
		var deck=walkway(item(h,point-X*side*1.62,Vector3(1.03,.234,.8),"wood","deck",0.,bearer.id,4.35))
		var outer=walkway(item(h,point+X*side*1.62,Vector3(1.03,.234,.8),"wood","deck",0.,walls[0 if k<2 else 1],4.35))
		if k==0: galleries.append(deck.id)
		if not opening:
			var span=walkway(item(h,point,Vector3(2.21,.234,.8),"wood","deck",0.,deck.id,4.84))
			h.depend(span,[deck.id,outer.id])
			landings[Vector3i(side,level,i*4+k)]=span.id
		var r=4.66-.82*pow(sin(zz*PI/6.4),2.)
		var width=4.805-r
		var ledge=walkway(item(h,Vector3(side*(r+width*.5),middle.y,zz),Vector3(width,.266,.8),"wood","deck",0.,deck.id,3.4))
		var a=Vector3(side*(4.66-.82*pow(sin((zz-.4)*PI/6.4),2.)),middle.y,zz-.4)
		var b=Vector3(side*(4.66-.82*pow(sin((zz+.4)*PI/6.4),2.)),middle.y,zz+.4)
		var rail=bar(h,a+UP*1.16,b+UP*1.16,.099,"wood",ledge.id,2.74)
		var beam=bar(h,a,b,.239,"wood",ledge.id,3.21)
		rail.finish="joinery"
		beam.finish="joinery"
		h.part(beam,Vector3(-side*.107,0.,0.),Vector3(.041,beam.size.y,.049),"brass")
		for v in 4: spindle(h,rail,a.lerp(b,v*.25)+UP*1.16,1.07)

# Paper lands on the upper galleries and stairs and clears with the support.
func catch_scrap(_h,a,prev_y):
	if prev_y<.065: return -1
	var p=a[2]
	var best=-1
	var height=-INF
	for id in deck_bins.get(floori(p.z),[]):
		var s=walkways.get(id)
		if not s: continue
		var up=s.body.basis.y
		var y=s.p.y+(s.size.y*.5-up.z*(p.z-s.p.z))/up.y
		if y<=height or prev_y<y-.004 or p.y>y+.007: continue
		var local=s.body.to_local(Vector3(p.x,y,p.z)).abs()
		if local.x>s.size.x*.5 or local.z>s.size.z*.5: continue
		best=id
		height=y
	if best>=0: a[2].y=height+.006+.0007*(a[1]%6)
	return best

func reading(h,p):
	var desk=item(h,p+UP*.813,Vector3(1.68,.117,2.7),"wood","timber",0.,-1,1.92)
	for x in [-.754,.754]:
		for z in [-1.22,1.22]:
			var foot=Vector3(x,-.407,z)
			h.part(desk,foot,Vector3(.108,.817,.108),"stem")
			secondary_shape(desk,foot,Vector3(.108,.817,.108))
	for side in [-1,1]:
		var q=p+D*side*.77+UP*.882
		var mat=item(h,q,Vector3(1.21,.021,.748),"satin","paper",0.,desk.id)
		for k in 4:
			var b=item(h,q+Vector3(.49,k*.064+.042,.13),Vector3(.299,.063,.409),"veneer" if k%2 else "petrol","paper",rng.randf_range(-.24,.24),mat.id)
			h.part(b,Z,Vector3(.303,.041,.404),"flax")
		var pos=p+D*side*.57-X*.21+UP*1.219
		var s=h.section("light",pos,Vector3(.493,.58,.21),.47)
		s.mount=desk.id
		s.cover="opal"
		h.depend(s,[desk.id])
		h.part(s,-UP*.316,Vector3(.28,.057,.28),"pipe")
		h.part(s,-UP*.127,Vector3(.043,.417,.043),"pipe")
		h.part(s,UP*.049,Vector3(.463,.228,.228),"shade",D*PI*.5)
		h.part(s,-UP*.044,Vector3(.401,.126,.163),"vellum")
		h.lamp(s,-UP*.104,Color("ffe3a2"),2.6,3.72)
		lamps.append(s.id)
		var chair=item(h,p+D*side*1.74+UP*.49,Vector3(.59,.109,.56),"satin","chair")
		h.part(chair,Vector3(0.,.279,.254*side),Vector3(.59,.581,.065),"wood")
		for x in [-.24,.24]:
			for z in [-.214,.214]: h.part(chair,Vector3(x,-.243,z),Vector3(.058,.49,.058),"stem")

func build(h):
	ends(h,"MAP_ARCHIVE","sand","wood",6)
	columns(h,6,"walnut","brass")
	deck_roof(h)
	for side in [-1,1]:
		for i in 12:
			var z=(i-5.5)*3.2
			var prev={-1:-1,1:-1}
			var walls={}
			for course in 6:
				var p=Vector3(side*9.51,course*1.6+.8,z)
				var yaw=-PI*.5*side
				if course>=4 and i not in [0,11]:
					var rim=bar(h,p-UP*.8,p+UP*.8,.135,"wood",prev[1])
					h.depend(rim,prev.values())
					prev={-1:rim.id,1:rim.id}
					for j in [-1,1]:
						var window=pane_at(h,p+D*.8*j,Vector2(1.586,1.58),Basis(UP,yaw),rim.id)
						window.skylight=true
						h.part(rim,D*j*1.56,Vector3(.171,1.59,.102),"mullion")
						h.part(rim,D*j*.8,Vector3(.054,1.58,.037),"brass")
					for yy in [-.774,0.,.774]: h.part(rim,UP*yy,Vector3(.097,.058,3.2),"mullion")
					continue
				for j in [-1,1]:
					var section=wall(h,p+D*j*.8,yaw,"walnut",prev[j])
					prev[j]=section.id
					if course%2==0:
						bookcase(h,p+D*j*.8-X*side*.435-UP*.8,section.id,yaw,false)
				if course%2==1: walls[(course+1)>>1]=[prev[-1],prev[1]]
			for level in [1,2]: gallery(h,side,level,i,h.columns[Vector2i(side,clampi(roundi(z/6.4)+2,0,4))]-6+level*2,walls[level])
		for level in [1,2]: stairs(h,side,level)
		for j in ROWS.size():
			var host=h.columns[Vector2i(side,j)]
			for level in 3:
				lantern(h,Vector3(side*4.112,2.16+level*3.2,ROWS[j]),host-4+level*2,Color("ffb762"),3.64)
		for z in [-10.36,4.42]:
			var last
			for j in 3:
				var p=Vector3(side*2.88,0.,z+2.25*j)
				var rack=bookcase(h,p,h.floor_below(p),0.,true)
				if last:
					last.next_host=rack.id
					rack.prev_host=last.id
				if side==-1 and j==2 and z>0: hero.shelf=rack.id
				last=rack
		for z in [-13.23,13.23,-1.81,1.81]:
			var p=Vector3(side*(2.88 if absf(z)>10. else 6.92),0.,z)
			bookcase(h,p,h.floor_below(p),0.,true)
		reading(h,Vector3(side*2.72,0.,.23))
		for z in [-6.6,6.6]: reading(h,Vector3(side*6.92,0.,z))
	for z in [-12.8,-6.4,0.,6.4,12.8]:
		var host=roofs[Vector2i(3,floori(z/3.2+6))]
		var p=Vector3(0.,6.88,z)
		var cord=bar(h,p,p+UP*2.74,.06,"pipe",host)
		for j in 10:
			var spin=Basis(UP,j*TAU/10.)
			var off=spin.x*.84
			h.part(cord,off*.5-UP*1.369,Vector3(.867,.047,.046),"brass",spin.get_euler())
			h.part(cord,off-UP*1.262,Vector3(.052,.24,.052),"pipe")
			var light=h.section("light",p+off+UP*.271,Vector3(.16,.27,.16),.32)
			light.mount=cord.id
			light.cover="opal"
			h.depend(light,[cord.id])
			h.part(light,Z,Vector3(.174,.273,.174),"vellum")
			h.lamp(light,Z,Color("ffbf72"),.85,5.19)
			lamps.append(light.id)
		h.part(cord,-UP*1.389,Vector3(.21,.37,.21),"pipe")
	dust_motes(h)

func tick(h,dt):
	super.tick(h,dt)
	dust.set_shader_parameter("time",clock)

func lost_section(h,s):
	super.lost_section(h,s)
	if s.get("finish","")=="joinery" and s.has("owner_case"): check_case(h,s.owner_case,s.id)
	if flights.has(s.id): check_flight(h,s.id)
	if walkways.erase(s.id): clear_tile(s.id)
	if footings.has(s.id):
		for id in footings[s.id]: check_case(h,id,s.id)
		footings.erase(s.id)

func strike(h,s,p,n,energy):
	if s.has("contents"):
		# A scripted hit on the aggregate follows the same local damage path
		# as a hit on one of its members.
		var nearest=null
		var distance=INF
		for id in s.contents:
			var piece=h.sections.get(id)
			if not piece: continue
			var d=(piece.body.to_local(p).abs()-piece.size*.5).max(Z).length_squared()
			if d<distance:
				distance=d
				nearest=piece
		if nearest: strike(h,nearest,p,n,energy)
		return
	if s.finish in ["joinery","deck"]:
		s.hp-=clampf(sqrt(energy),.8,2.1)
		if s.hp<=0.: h.remove_section(s.id,p,n,false)
		else:
			h.game.effects.mark(s.body,p,n,.052)
			shower(h,p,n,"ash",10,.084)
			h.game.sound.at("veneer",p,-4.,rng.randf_range(.86,1.08),true)
		return
	super.strike(h,s,p,n,energy)

func release(h,s,p,n,chain):
	var f=h.game.effects
	if s.finish=="books":
		var count=rng.randi_range(10,18) if chain else rng.randi_range(31,42)
		pages+=count
		shower(h,p,n,"print",count,.137)
		# A few intact volumes tumble separately from the torn paper.
		var copies=1 if chain else rng.randi_range(2,4)
		for j in copies:
			var tr=s.body.transform*Transform3D(Basis.from_scale(Vector3(s.size.x*.13,s.size.y*rng.randf_range(.73,.97),s.size.z*.85)),X*s.size.x*((j+.5)/copies-.5))
			f.drop_part(s,[["satin","veneer","flax"][rng.randi_range(0,2)],-1,tr],n)
		if not chain or pages%3==0: h.game.sound.at("folio",p,-2.,rng.randf_range(.66,1.27),true)
		return
	if s.finish in ["joinery","deck"]:
		if s.has("books") and h.sections.has(s.books):
			h.remove_section(s.books,h.sections[s.books].p,n,true)
		if not chain:
			split_wood(h,s,p,n)
			shower(h,p,n,"ash",18,.128)
			h.game.sound.at("veneer",p,-3.,rng.randf_range(.64,.99),true)
			return
		var along=s.size.max_axis_index()
		var count=rng.randi_range(3,5) if s.size[along]>1. else 1
		var left=-.5
		for j in count:
			var right=.5 if j==count-1 else (j+1.+rng.randf_range(-.19,.19))/count-.5
			var length=s.size
			length[along]*=right-left
			var offset=Z
			offset[along]=(right+left)*.5*s.size[along]
			var tr=s.body.transform*Transform3D(Basis.from_scale(length*.979),offset)
			f.drop_part(s,["wood",-1,tr],n)
			left=right
		shower(h,p,n,"ash",3,.128)
		if s.id%7==0: h.game.sound.at("veneer",p,-3.,rng.randf_range(.64,.99),true)
		return
	super.release(h,s,p,n,chain)
