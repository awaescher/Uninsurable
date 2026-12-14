extends "res://src/conservatory.gd"
var sky
var rain
var moon
var wet_spots=[]
var impacts=[]
var leaks={}
var rain_batches=[]
var shower_count={"impact":0,"debris":0,"blast":0}
var flash=0.
var next_storm=4.2
var thunder_at=INF
var strikes=0

var trees=[]
var broken_leaves=0
var wet_clock=0.
var foliage

var daylight=1.
var sun_base=0.
var botany=[]
var redirected=false
var routes=preload("res://src/garden_paths.gd").new()
var hanging=[]
var broken_boughs=0

func configure(h):
	super.configure(h)
	focus=Vector3(0.,5.42,-6.)
	h.wall_color=Color("ffb060")
	h.stone("limestone","cfbd9d",.58,.033,.08)
	h.stone("clay","baa883",.52,.083,.15)
	h.surface("brass","b68849",.66,.35)
	h.surface("rib","394438",.52,.39)
	h.surface("petal","cf5526",.0,.38)
	h.surface("pollen","ebb358",.08,.32,.19)
	h.surface("fern","364c23",.0,.64)
	h.surface("dial","ebdfbb",.09,.5,.75)
	h.surface("soil","291c14",.04,.93)
	h.surface("terra","96523a",.06,.63)
	h.surface("sliver","cc955e",.0,.76)
	h.surface("cutleaf","74933a",.0,.44)
	h.surface("floret","f2e7ca",0.,.61)
	structure_materials(h)
	daylight=[1.,.57,.013,.043][h.theme]
	sun_base=[3.03,3.56,.25,.71][h.theme]
	sky=ShaderMaterial.new()
	sky.shader=preload("res://shaders/house_sky.gdshader")
	sky.set_shader_parameter("clouds",preload("res://art/mineral.png"))
	rain=material(h,"rain",preload("res://shaders/downpour.gdshader"))
	material(h,"pane",preload("res://shaders/canopy.gdshader"))
	h.materials.pane.set_shader_parameter("oxide",preload("res://art/mineral.png"))
	for m in [sky,h.materials.pane]: m.set_shader_parameter("day",daylight)
	foliage=material(h,"frond",preload("res://shaders/leaf.gdshader"))
	foliage.set_shader_parameter("tissue",preload("res://art/mineral.png"))
	for k in 5:
		var key=["frond","fan","spear","vineleaf","fernleaf"][k]
		meshes[key]=leaf_mesh(k)
		h.materials[key]=foliage
	for key in ["petal","floret","pollen","finial"]: meshes[key]=meshes.globe
	h.materials.finial=h.materials.gilt
	meshes.dial=meshes.pipe
	meshes.terra=meshes.pipe.duplicate()
	meshes.terra.bottom_radius=.32
	meshes.soil=meshes.pipe
	meshes.stem=meshes.pipe.duplicate()
	meshes.stem.top_radius=.335

func preview(h,dt,cam,t):
	cam.position=Vector3(-1.07+1.29*sin(.171*t),7.99+.12*cos(t*.27),16.61+.26*cos(t*.143))
	cam.look_at(Vector3(-2.44,6.1,-8.))
	cam.fov=55.
	tick(h,dt)

func atmosphere(h,env):
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.ambient_light_color=[Color("d9e8dd"),Color("ffdebd"),Color("739dbb"),Color("95abf4")][h.theme]
	env.fog_light_color=Color("ece3bf") if daylight>.1 else Color("497f94")
	env.fog_density=.004
	env.volumetric_fog_density=.008 if daylight>.1 else .018
	env.volumetric_fog_albedo=Color("e9edd6") if daylight>.1 else Color("a3d8e9")
	env.volumetric_fog_ambient_inject=.025
	env.tonemap_exposure=1.01 if daylight>.1 else 1.31
	env.glow_intensity=.26
	moon=DirectionalLight3D.new()
	h.add_child(moon)
	moon.look_at(Vector3(-.66,-1. if h.theme!=1 else -.56,.39),UP)
	moon.light_color=[Color("ffedc5"),Color("ffba6f"),Color("a5c4db"),Color("9bd8ff")][h.theme]
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=56.
	moon.light_angular_distance=.59
	moon.directional_shadow_blend_splits=true
	moon.shadow_normal_bias=.53
	moon.light_volumetric_fog_energy=.88
	moon.light_energy=sun_base

# Midribs are continuous. Individual folded leaflets droop and turn along
# their rachis, while broad leaves split every few veins at the outer edge.
func leaf_mesh(kind):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps=[32,29,17,9,19][kind]
	var feather=kind in [0,4]
	for j in steps:
		for side in [-1,1]:
			var notch=kind==1 and j>6 and (j*7+side)%9<2
			var shift=.107+.124*(j/float(steps)) if feather else .074
			var length=.79+.26*absf(sin(53.*j+side)) if feather else .98
			for rib in (2 if feather else 1):
				for segment in (3 if feather and rib==0 else 2):
					for q in [0,2,1,1,2,3]:
						var u=(segment+(q&1))/float(3 if feather and rib==0 else 2)
						var t=(j+(q>>1)*(1. if not feather or rib==1 else .76))/float(steps)
						var width=pow(maxf(0.,sin(t*PI)),.64)*length
						if kind==3: width=pow(maxf(.0,sin(pow(t,.67)*PI)),.68)
						var tip=t+shift*u*(1.-t)
						var z=u*width*.5
						if notch: z*=.56
						var bend=sin(t*PI)*.5-t*.147
						if kind==3: bend=.14*sin(t*PI)
						var fold=.18*z+.064*sin(PI*u)*width
						if feather: fold=-.39*z*u+z*sin(t*43.+side)*.113
						else: fold+=z*.061*cos(t*18.+side*2.)
						if rib==1:
							tip=t
							z=u*.015*(1.-t)
							fold=.006*(1.-u)
						var c=Color(.011,.026,.008).lerp([Color(.082,.166,.047),Color(.077,.204,.062),Color(.144,.251,.051),Color(.047,.128,.03),Color(.127,.226,.069)][kind],.28+.57*t+.15*u)
						st.set_color(c)
						st.set_uv(Vector2(.5+u*.5*side,t))
						st.add_vertex(Vector3(tip-.5,bend+fold,z*side))
	st.generate_normals()
	st.index()
	return st.commit()

func palm(h,p,host,tall,radius,tilt):
	var spin=Basis(D,tilt)
	var top=p+spin.y*tall
	var stem=bar(h,p,top,.326,"stem",host,3.8)
	stem.finish="trunk"
	stem.contents=[]
	stem.direction=(-X*signf(p.x)+D*signf(p.z)*.35).normalized()
	var rings=roundi(tall*5.)
	for i in rings:
		var w=.346-.112*float(i)/rings
		h.part(stem,UP*((i+.5)/rings-.5)*tall,Vector3(w,.042,w),"stem",X*sin(i)*.093)
	for i in 12:
		var b=Basis(UP,2.4*i)
		h.part(stem,UP*(tall*.5-.51+.034*i)+b.x*.147,Vector3(.196,.426,.171),"bark",(b*Basis(D,-.58)).get_euler())
	trees.append(stem.id)
	for j in 17:
		var fraction=float(j)/17.
		var rot=Basis(UP,j*2.39996+p.z)*Basis(D,-.62+fraction*1.63+rng.randf_range(-.09,.09))
		var length=radius*rng.randf_range(.85,1.19)*(1.07-.38*fraction)
		var rise=length*(.46+.19*fraction)
		var origin=top-UP*(.36-.4*fraction)
		var pos=origin+rot.x*length*.5+rot.y*rise*.183
		var leaf=h.section("fitout",pos,Vector3(length,rise*.52,.31*radius),1.,rot.get_euler())
		leaf.finish="pinna"
		leaf.body.collision_layer=32
		h.depend(leaf,[stem.id])
		h.part(leaf,-UP*rise*.183,Vector3(length,rise,radius*.37),"frond")
		stem.contents.append(leaf.id)
	return stem

func cluster(h,p,scale,host,species,flower=false):
	var bundles=[]
	for side in [-1,1]:
		var tuft=h.section("fitout",p+Vector3(side*.2725,.37,0.)*scale,Vector3(.545,.91,1.09)*scale,1.)
		tuft.finish="leaves"
		tuft.body.collision_layer=32
		h.depend(tuft,[host])
		botany.append(tuft.id)
		bundles.append(tuft)
	var count=[10,9,15,12][species]
	var phase=rng.randf()*TAU
	for j in count:
		var t=float(j)/count
		var yaw=j*2.39996+phase+rng.randf_range(-.16,.16)
		var length=scale*rng.randf_range(.69,1.2)*(1.-t*.21)
		var tilt=[-.21,.19,-.49,-.13][species]+t*1.38
		var rot=Basis(UP,yaw)*Basis(D,tilt)*Basis(X,rng.randf_range(-.49,.49))
		var key=["fan","spear","fernleaf","frond"][species]
		var size=Vector3(length,length*.59,length*[.44,.22,.46,.47][species])
		var s=bundles[0 if rot.x.x<0. else 1]
		h.part(s,p+rot.x*length*.5-s.p,size,key,rot.get_euler())
	if flower:
		for i in 3:
			var b=Basis(UP,phase+i*TAU/3.)
			var s=bundles[0 if b.x.x<0. else 1]
			var q=p+(UP*(.67+.12*i)+b.x*.286)*scale
			rod(h,s,p,q,.012,"fern")
			for k in 6:
				var rot=b*Basis(UP,PI*k)*Basis(D,.61)
				h.part(s,q+rot.x*.054+UP*.039*k-s.p,Vector3(.178,.045,.066)*scale,"petal" if k<4 else "pollen",rot.get_euler())

func creeper(h,p,host,length,width):
	var s
	for branch in 6:
		if branch%3==0:
			var offset=Vector3((-.25 if branch==0 else .25)*width,-length*.39,0.)
			s=h.section("fitout",p+offset,Vector3(width*.5,length*.94,.46),1.)
			s.finish="leaves"
			s.body.collision_layer=32
			h.depend(s,[host])
			hanging.append(s.id)
		var point=p+X*(branch-2.5)*width*.165
		var n=ceili(length*rng.randf_range(.29,1.12)/.158)
		for j in n:
			var q=point+Vector3(.061*sin(j*.92+branch),-.152,.057*cos(j*.79+branch))
			rod(h,s,point,q,.014,"fern")
			var rot=Basis(UP,j*2.4+branch)*Basis(D,rng.randf_range(-.81,.28))
			h.part(s,q+rot.x*.148-s.p,Vector3(.328,.25,.207)*rng.randf_range(.64,1.23),"vineleaf",rot.get_euler())
			point=q

func pot(h,p,size,host):
	var s=item(h,p+UP*size*.413,Vector3(size,size*.826,size),"terra","vessel",0.,host,1.65)
	for y in [.34,.28,-.34]:
		var radius=1.04 if y>0. else .751
		h.part(s,UP*y*size,Vector3(radius,.083,radius)*size,"terra" if y!=.28 else "rim")
	h.part(s,UP*.415*size,Vector3(.922,.03,.922)*size,"soil")
	return s


func garden(h):
	for side in [-1,1]:
		for i in 12:
			var z=(i-5.5)*3.2
			var x=8.91*side
			var ground=absf(z)<9.6
			for floor_y in ([0.,3.2] if ground else [0.] if absf(z)>16. else []):
				var center=Vector3(x,floor_y,z)
				for k in 4:
					var base=center+D*(k-1.5)*.765
					var anchor=h.floor_below(base) if floor_y==0. else deck_at(base+UP*.2)
					var box=item(h,base+UP*.256,Vector3(1.,.51,.76),"wood","timber",0.,anchor,4.2)
					h.part(box,UP*.246,Vector3(1.05,.05,.764),"brass")
					h.part(box,UP*.263,Vector3(.961,.046,.761),"bark")
					var root=base+UP*.53
					cluster(h,root,1.12+rng.randf()*1.14,box.id,(i+k)%4,k==2 and i%2==1)
		for j in 4:
			var z=(j-1.5)*6.4
			var root=Vector3(side*(3.25 if j!=0 else 3.04),0.,z if j!=0 else -6.86)
			if side==1 and j==2: root.x+=.035
			if j==3: root=Vector3(4.56*side,3.2,11.38)
			var plinth=item(h,root+UP*.316,Vector3(1.21,.632,1.74),"wood","timber",0.,deck_at(root+UP*.16) if j==3 else -1,5.08)
			for k in [-1,1]:
				h.part(plinth,UP*k*.238,Vector3(1.277,.081,1.798),"burnished")
				h.part(plinth,X*k*.613,Vector3(.028,.48,1.71),"rib")
			h.part(plinth,UP*.322,Vector3(1.17,.029,1.69),"bark")
			var tall=([5.67,7.88,4.59,3.12] if side==1 else [7.6,5.08,6.33,4.22])[j]
			var s=palm(h,root+UP*.334+UP*.29,plinth.id,tall,1.91+rng.randf()*.67,side*(.036 if j<3 else .043))
			if j==2 and side==1: hero.tree=s.id
			for k in [-1,1]:
				var q=root+D*k*.551+UP*.65
				cluster(h,q,rng.randf_range(1.01,1.73),plinth.id,0 if j%2 else 1,k==1)
				cluster(h,q-X*.44*side,.87,plinth.id,2)
			lantern(h,root+D*.936+UP*.521,plinth.id,Color("ffc57b"),1.42)
		for i in [3,7,10,12,15,21]:
			var p=Vector3(4.41*side,3.2,(i-11.5)*1.6)
			var host=deck_at(p+UP*.14)
			var s=pot(h,p,.836,host)
			cluster(h,p+UP*.699,rng.randf_range(1.26,1.95),s.id,i%4,i%2==0)
			creeper(h,p-X*.592*side+UP*.69,s.id,rng.randf_range(1.07,2.29),.526)
		for i in [0,1,2,3,4]:
			var p=Vector3(side*4.8,8.48,ROWS[i])
			var host=caps[i][0 if side==-1 else 1]
			var urn=pot(h,p-X*side*.424,.78,host)
			cluster(h,p-X*side*.424+UP*.622,1.07,urn.id,2)
			creeper(h,p-X*.59*side+UP*.491,urn.id,rng.randf_range(1.25,3.33),.61)
			var q=Vector3(5.97*side,0.,ROWS[i]+1.21)
			var planter=pot(h,q,.71,h.floor_below(q))
			cluster(h,q+UP*.593,1.36,planter.id,1,i%2==1)
		var terrace_pot=pot(h,Vector3(4.25*side,6.4,16.58),.89,terrace[0 if side==-1 else 5])
		cluster(h,terrace_pot.p+UP*.38,1.44,terrace_pot.id,0,true)
	for i in [0,3,6,9,12,15]:
		var deck=h.sections[bridges[i]]
		creeper(h,deck.p+signf(deck.p.z+9.6)*D*.215,deck.id,rng.randf_range(.62,1.17),.83)

func build(h):
	arcade(h)
	promenades(h)
	shell(h)
	end_glass(h)
	lattice(h)
	ironwork(h)
	index_walkways()
	for post in terrace_posts:
		var support=deck_at(post.foot)
		h.depend(post,[support])
		join(post.id,support)
	join_decks(h)
	routes.setup(self)
	garden(h)
	for side in [-1,1]: downpour(h,Vector3(side*10.1,10.1,0.),Vector2(.6,38.),610)

func downpour(h,p,extent,count,bottom=0.):
	var height=p.y-bottom
	var drops=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	drops.mesh=BoxMesh.new()
	drops.mesh.size=Vector3(1.,.017,1.)
	drops.instance_count=count
	for i in count:
		var w=rng.randf_range(.003,.011)
		var offset=Vector3((rng.randf()-.5)*extent.x,-height*.5,(rng.randf()-.5)*extent.y)
		drops.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(w,height,w)),offset))
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf()))
	var mi=MultiMeshInstance3D.new()
	mi.multimesh=drops
	mi.material_override=rain
	mi.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	mi.position=p
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb=AABB(Vector3(-extent.x*.5-.18,-p.y-.18,-extent.y*.5),Vector3(extent.x+.36,p.y+.36,extent.y))
	h.add_child(mi)
	rain_batches.append(mi)
	return mi

func glass_changed(h,s,p,collapse):
	if not s.get("roof_panel",false): return
	if leaks.has(s.id):
		if not collapse or leaks[s.id].full: return
		leaks[s.id].batch.queue_free()
		rain_batches.erase(leaks[s.id].batch)
	var pos=s.p if collapse else p
	leaks[s.id]={"full":collapse,"pos":pos,"width":maxf(.23,absf(s.body.basis.x.x)*s.size.x*.97)}
	start_leak(h,leaks[s.id])
	h.game.sound.at("surge",pos,-12.,1.38,true)

func start_leak(h,leak):
	var pos=leak.pos
	var collapse=leak.full
	var landing=deck_at(pos)
	leak.landing=landing
	var height=walk_height(walkways[landing],pos) if landing>=0 else 0.
	leak.batch=downpour(h,pos,Vector2(leak.width,1.55) if collapse else Vector2(.43,.39),137 if collapse else 35,height)
	if landing>=0:
		leak.surface=Vector3(pos.x,height,pos.z)
		leak.since=clock
		return
	var nearest=-1
	var dist=INF
	for i in wet_spots.size():
		var length=wet_spots[i].point.distance_to(pos*Vector3(1.,0.,1.))
		if length<dist:
			dist=length
			nearest=i
	if dist<1.17 or wet_spots.size()>=24:
		var wet=wet_spots[nearest]
		wet.max_radius=minf(5.1,maxf(wet.max_radius+.54,dist+.74))
	else:
		wet_spots.append({"point":pos*Vector3(1.,0.,1.),"start":clock+.43,"max_radius":2.37 if collapse else 1.36,"radius":0.})

func ripple(h,p,force,source):
	if p.y>.66 or not h.sections.has(h.floor_below(p)): return
	p.y=.025
	for wet in wet_spots:
		if p.distance_to(wet.point)>wet.radius: continue
		var amount=clampf(sqrt(force)*.72,.59,4.2)
		if impacts.size()==10: impacts.pop_front()
		impacts.append(Vector4(p.x,p.z,clock,amount))
		var rings=PackedVector4Array(impacts)
		rings.resize(10)
		floors.set_shader_parameter("rings",rings)
		shower_count[source]+=1
		h.game.sound.at("splash",p,-10. if source=="debris" else -4.,rng.randf_range(.96,1.35),true)
		for j in (4 if source=="blast" else 1):
			h.game.effects.puff(p,Vector3(rng.randf()-.5,1.12,rng.randf()-.5)*amount,.24*amount,Color(.42,.81,.98,.44),.34)
		return

func protect_blast(s):
	return s.kind=="fitout" and s.finish in ["timber","banister","frame","beam","trunk"]

func blast(h,p):
	# A compact break surrounded by weaker wear, measured against the
	# actual member rather than its centre, including long sloping parts.
	for s in h.sections.values():
		if not protect_blast(s) or not h.sections.has(s.id): continue
		var distance=(s.body.to_local(p).abs()-s.size*.5).max(Z).length()
		if distance>2.65: continue
		s.hp-=10.4*pow(1.-distance/2.65,1.4)
		if s.hp>0.: continue
		var impulse=(p.direction_to(s.p)+UP*.21).normalized()
		if s.finish=="trunk": begin_fall(h,s,impulse,s.contents)
		else: h.remove_section(s.id,s.p,impulse,true)
	for wet in wet_spots:
		if wet.radius>.4 and p.distance_to(wet.point)<4.:
			ripple(h,wet.point.lerp(p*Vector3(1,0,1),.085),29.,"blast")
			for i in 4:
				ripple(h,wet.point+Basis(UP,PI*.5*i).x*.32,7.,"blast")
			return

func tick(h,dt):
	if not disturbed.is_empty(): settle_spans(h)
	super.tick(h,dt)
	if redirected:
		redirected=false
		for leak in leaks.values():
			if leak.landing>=0 and not walkways.has(leak.landing):
				rain_batches.erase(leak.batch)
				leak.batch.queue_free()
				start_leak(h,leak)
	if clock>=next_storm:
		strikes+=1
		next_storm=clock+rng.randf_range(8.,18.)
		flash=.51
		thunder_at=clock+1.01
	if clock>=thunder_at:
		h.game.sound.at("thunder",Vector3(2.,6.,6.),2.,rng.randf_range(.81,1.05),true)
		thunder_at=INF
	flash=maxf(.0,flash-dt)
	var energy=flash*1.83*(.14 if flash>.26 and flash<.41 else 1.)
	if moon: moon.light_energy=sun_base+energy*6.4
	sky.set_shader_parameter("storm",energy)
	for m in [rain,h.materials.pane]:
		m.set_shader_parameter("storm",energy)
		m.set_shader_parameter("time",clock)
	foliage.set_shader_parameter("time",clock)
	floors.set_shader_parameter("story_time",clock)
	wet_clock-=dt
	if leaks.is_empty() or wet_clock>0.: return
	wet_clock=.05
	var soaked=PackedVector4Array()
	soaked.resize(24)
	var count=0
	for leak in leaks.values():
		if leak.landing<0: continue
		var point=leak.surface
		soaked[count]=Vector4(point.x,point.y,point.z,minf(sqrt(maxf(.0,clock-leak.since)),1.54 if leak.full else .86))
		count+=1
		if count==24: break
	h.materials.wood.set_shader_parameter("wet_count",count)
	h.materials.wood.set_shader_parameter("upper_wet",soaked)
	if wet_spots.is_empty(): return
	var data=PackedVector4Array()
	data.resize(24)
	for i in wet_spots.size():
		var wet=wet_spots[i]
		var t=maxf(0.,clock-wet.start)
		wet.radius=minf(.25+sqrt(t)*.98,wet.max_radius) if t>0. else 0.
		data[i]=Vector4(wet.point.x,wet.point.z,maxf(.21,wet.radius),minf(1.,t*1.45))
	floors.set_shader_parameter("puddles",data)


func catch_scrap(_h,a,prev_y):
	if prev_y<.065: return -1
	var p=a[2]
	var id=deck_at(Vector3(p.x,prev_y,p.z))
	if id<0: return -1
	var y=walk_height(walkways[id],p)
	if p.y>y+.007: return -1
	a[2].y=y+.006+.0007*(a[1]%6)
	return id

func lost_section(h,s):
	super.lost_section(h,s)
	lost_span(s.id)
	if walkways.erase(s.id):
		clear_tile(s.id)
		redirected=true
		if routes: routes.block(s.id)

func splinters(h,p,n,burst):
	shower(h,p,n,"ash",26 if burst else 11,.196 if burst else .109)
	shower(h,p,n,"sliver",17 if burst else 6,.095 if burst else .054)
	h.game.effects.puff(p+n*.034,n*.61+UP*.11,.69 if burst else .261,Color(.46,.29,.135,.39),.52)
	h.game.sound.at("veneer",p,-2. if burst else -5.,rng.randf_range(.68,1.08),true)

func strike(h,s,p,n,energy):
	if s.finish in ["timber","banister","vessel"]:
		s.hp-=clampf(sqrt(energy)*.79,.55,2.24)
		if s.hp<=0.: h.remove_section(s.id,p,n,false)
		elif s.finish=="vessel": h.game.effects.chips(p,n,.87,false)
		else:
			splinters(h,p,n,false)
			h.game.effects.mark(s.body,p,n,.078)
		return
	if s.finish=="trunk": splinters(h,p,n,false)
	super.strike(h,s,p,n,energy)

func release(h,s,p,n,chain):
	var f=h.game.effects
	if s.finish=="awning":
		for k in 9:
			var spot=s.p+Vector3((rng.randf()-.5)*s.size.x,-.54,(rng.randf()-.5)*s.size.z)
			shower(h,spot,n,"flax",11,.157)
		h.game.sound.at("felt",p,-2.,.77,true)
		return
	if s.finish in ["pinna","leaves"]:
		if s.finish=="pinna": broken_leaves+=1
		else: broken_boughs+=1
		shower(h,p,n,"fern",16,.183)
		shower(h,p,n,"cutleaf",9,.094)
		if not chain or (broken_leaves+broken_boughs)%4==1:
			h.game.sound.at("felt",p,-3.,rng.randf_range(.82,1.37),true)
		return
	if s.finish=="vessel":
		f.chips(p,n,1.5,false)
		for i in 6:
			var size=s.size*Vector3(.33,.31,.141)
			var m=Transform3D(Basis(UP,TAU*i/6.).scaled_local(size),s.p+Basis(UP,TAU*i/6.).z*s.size.x*.371)
			f.drop_part(s,["terra",-1,m],n)
		h.game.sound.at("chinks",p,-3.,.69,true)
		return
	if s.finish=="trunk" or (s.finish in ["frame","beam"] and s.size.y>1.27 and s.size.x<.4):
		var tree=s.finish=="trunk"
		var count=clampi(ceili(s.size.y/(.62 if tree else .89)),2,12)
		var lower=-s.size.y*.5
		for k in count:
			var upper=s.size.y*.5 if k==count-1 else s.size.y*((k+1+rng.randf_range(-.21,.21))/count-.5)
			var size=Vector3(s.size.x,(upper-lower)*.98,s.size.z)
			var m=s.body.transform*Transform3D(Basis.from_scale(size),UP*(upper+lower)*.5)
			f.drop_part(s,[s.parts[0][0],-1,m],n)
			lower=upper
		if not tree:
			f.metal_contact(p,n,9)
			h.game.sound.surface("iron",p,.83,chain,h.clock)
			return
		splinters(h,p,n,true)
	elif s.finish in ["timber","banister"]:
		timber_losses+=1
		splinters(h,p,n,not chain)
		if s.finish=="banister":
			rail_losses+=1
			f.drop_part(s,s.parts[0],n)
			for i in range(3,s.parts.size(),7): f.drop_part(s,s.parts[i],n)
			h.game.sound.surface("iron",p,.67,true,h.clock)
		else:
			h.game.sound.at("impact_low",p,-6.,.92,true)
			if not chain:
				split_wood(h,s,p,n)
				return
			# Unloaded neighbours split into two halves along the grain.
			var rows=clampi(ceili(s.size.z/.48),1,5)
			var cut=clampf(s.body.to_local(p).x/s.size.x,-.225,.225)
			for j in rows:
				var seam=s.size.x*(cut+rng.randf_range(-.16,.16))
				for side in [-1,1]:
					var width=s.size.x*.5-side*seam
					var size=Vector3(width*.967,s.size.y*.84,s.size.z*.94/rows)
					var v=Vector3(seam+side*width*.5,0.,s.size.z*((j+.5)/rows-.5))
					var m=s.body.transform*Transform3D(Basis.from_scale(size),v)
					f.drop_part(s,["wood",-1,m],n+X*side*.54)
		return
	super.release(h,s,p,n,chain)
