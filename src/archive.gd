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
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(mi)

func bookcase(h,p,host,yaw,mobile):
	var center=p+UP*1.35
	var s=h.section("fitout",center,Vector3(1.58,2.7,.455),2.02 if mobile else 3.2,UP*yaw)
	s.finish="rack" if mobile else "timber"
	s.direction=D
	var side=Vector3(.079,2.68,.46)
	var shape=s.body.get_child(0)
	shape.shape=BoxShape3D.new()
	shape.shape.size=side
	shape.position=-X*.745
	secondary_shape(s,X*.745,side)
	h.depend(s,[host])
	if mobile:
		s.contents=[]
		stacks.append(s.id)
	for x in [-.745,.745]:
		h.part(s,X*x,side,"wood")
		for face in [-1,1]:
			h.part(s,X*x+D*face*.237,Vector3(.014,2.58,.018),"brass")
	for j in 7:
		var off=UP*(j*.425-1.273)
		var size=Vector3(1.574,.052,.455)
		secondary_shape(s,off,size)
		h.part(s,off,size,"wood")
		for face in [-1,1]:
			h.part(s,off+D*face*.229,Vector3(1.556,.009,.012),"brass")
		if j==6: break
		var b=item(h,center+off+UP*.202,Vector3(1.406,.36,.33),"spines","books",yaw,s.id)
		if mobile:
			b.owner_case=s.id
			s.contents.append(b.id)
	return s

func stairs(h,side,j,host):
	var dir=1 if j==1 else -1
	var center=Vector3(side*6.92,3.2*(j-.5),12.8*dir)
	var slope=-dir*atan(.5)
	var size=Vector3(2.16,.19,sqrt(51.2))
	var s=h.section("fitout",center-UP*.098,size,2.54,X*slope)
	s.finish="timber"
	h.depend(s,[host])
	h.part(s,Z,size,"wood")
	for k in 20:
		var tread=s.body.to_local(center+Vector3(0.,(k-9.5)*.16-.07,(k-9.5)*.32*dir))
		h.part(s,tread,Vector3(2.17,.179,.324),"wood",-X*slope)
		h.part(s,tread+Vector3(0.,.077,-dir*.127),Vector3(2.17,.018,.036),"brass",-X*slope)
	for edge in [-1,1]:
		var base=center+X*1.033*edge+UP*.89
		var delta=Vector3(0.,1.6,3.2*dir)
		bar(h,base-delta,base+delta,.063,"pipe",s.id)
		for k in 9:
			h.part(s,s.body.to_local(base+delta*(k*.25-1.)-UP*.46),Vector3(.044,.956,.044),"pipe",-X*slope)

func gallery(h,side,level,i,anchor):
	var z=(i-5.5)*3.2
	var opening=(level==1 and i in [9,10]) or (level==2 and i in [1,2])
	var middle=Vector3(side*6.92,level*3.2-.117,z)
	var deck
	if opening:
		for edge in [-1,1]:
			var edge_deck=item(h,middle+X*side*1.62*edge,Vector3(1.03,.234,3.199),"wood","timber",0.,anchor,2.95)
			if edge<0: deck=edge_deck
		if i in [9,2]: stairs(h,side,level,anchor)
	else:
		deck=item(h,middle,Vector3(4.29,.234,3.199),"wood","timber",0.,anchor,2.95)
	galleries.append(deck.id)
	for k in 4:
		var zz=z+(k-1.5)*.8
		var r=4.66-.82*pow(sin(zz*PI/6.4),2.)
		var point=Vector3(r*side,middle.y,zz)
		var outer=5.04-r
		var ledge=item(h,point+X*side*outer*.5,Vector3(outer,.266,.802),"wood","timber",0.,deck.id,1.86)
		var a=Vector3(side*(4.66-.82*pow(sin((zz-.4)*PI/6.4),2.)),middle.y,zz-.4)
		var b=Vector3(side*(4.66-.82*pow(sin((zz+.4)*PI/6.4),2.)),middle.y,zz+.4)
		var rail=bar(h,a+UP*1.16,b+UP*1.16,.099,"wood",ledge.id)
		var mid=a.lerp(b,.5)
		var beam=bar(h,a,b,.239,"wood",ledge.id)
		h.part(beam,Vector3(-side*.107,0.,0.),Vector3(.041,beam.size.y,.049),"brass")
		for v in 4:
			var off=rail.body.to_local(a.lerp(b,v*.25)+UP*.613)
			h.part(rail,off,Vector3(.046,1.07,.046),"pipe",rail.body.basis.inverse().get_euler())
			h.part(rail,off,Vector3(.095,.33,.095),"rim",rail.body.basis.inverse().get_euler())
		secondary_shape(rail,rail.body.to_local(mid+UP*.62),Vector3(.05,.81,1.04))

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
			var prev=-1
			for course in 6:
				var p=Vector3(side*9.51,course*1.6+.8,z)
				var yaw=-PI*.5*side
				if course>=4 and i not in [0,11]:
					var rim=bar(h,p-UP*.8,p+UP*.8,.135,"wood",prev)
					prev=rim.id
					for j in [-1,1]:
						var window=pane_at(h,p+D*.8*j,Vector2(1.586,1.58),Basis(UP,yaw),prev)
						window.skylight=true
						h.part(rim,D*j*1.56,Vector3(.171,1.59,.102),"mullion")
						h.part(rim,D*j*.8,Vector3(.054,1.58,.037),"brass")
					for yy in [-.774,0.,.774]: h.part(rim,UP*yy,Vector3(.097,.058,3.2),"mullion")
					continue
				for j in [-1,1]:
					var section=wall(h,p+D*j*.8,yaw,"walnut",prev)
					if j==1: prev=section.id
					if course%2==0:
						var stack=item(h,p+D*j*.8-X*side*.467+UP*.584,Vector3(1.584,2.77,.45),"wood","timber",yaw,section.id,2.12)
						for k in 6:
							var b=item(h,stack.p+UP*(k-2.5)*.436-X*.251*side,Vector3(1.496,.416,.228),"spines","books",yaw,stack.id)
							h.part(b,-UP*.207,Vector3(1.56,.038,.259),"wood")
			for level in [1,2]: gallery(h,side,level,i,h.columns[Vector2i(side,clampi(roundi(z/6.4)+2,0,4))]-6+level*2)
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
				if side==1 and j==2 and z>0: hero.shelf=rack.id
				last=rack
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

func strike(h,s,p,n,energy):
	if s.has("owner_case") and h.sections.has(s.owner_case):
		var rack=h.sections[s.owner_case]
		rack.hp-=clampf(sqrt(energy),.87,2.18)
		if rack.hp<=0.: begin_fall(h,rack,fall_axis(rack,n),rack.contents)
	super.strike(h,s,p,n,energy)

func release(h,s,p,n,chain):
	if s.finish=="books":
		var count=23 if chain else 37
		pages+=count
		shower(h,p,n,"print",count,.186)
		for j in (3 if chain else 7):
			var v=Vector3(rng.randf()-.5,rng.randf(),rng.randf()-.5)*3.25
			h.game.effects.chunk(p+v*.083,v,Vector3(.13,.041,.203),["dark","pale","gold"][j%3])
		if not chain or pages%3==0: h.game.sound.at("folio",p,-2.,rng.randf_range(.66,1.27),true)
		return
	if s.finish=="rack":
		for x in [-.74,.74]:
			var tr=s.body.transform*Transform3D(Basis.from_scale(Vector3(.08,2.63,.412)),X*x)
			h.game.effects.drop_part(s,["wood",-1,tr],n)
	super.release(h,s,p,n,chain)
