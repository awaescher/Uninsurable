extends RefCounted
## FOLIO. All placements live on the same section/dependency graph as the hall.
const UP=Vector3.UP
const Z=Vector3.ZERO
const X=Vector3.RIGHT
const D=Vector3.BACK
var rng=RandomNumberGenerator.new()
var roofs={}
var perimeter_supports={}
var spray=[]
var scraps={}
var resting={}
var torn=0
var sparks=0
var lost={}
var sample=[]
var test_wall
var reverse_wall

func configure(h):
	rng.seed=707612
	h.materials.black.set_shader_parameter("folio",true)
	h.materials.pane.set_shader_parameter("studio",true)
	h.stone("clay","b24e2d",.69,.035,.035)
	h.stone("paperwall","d5c9b1",.71,.012,.08)
	h.surface("chalk","e6dbbf",.04,.43)
	h.surface("ash","bc7542",.04,.39)
	h.surface("veneer","814328",.07,.39)
	h.surface("lacquer","d6d3bc",.38,.26)
	h.surface("steel","343b41",.63,.32)
	h.surface("pewter","92928c",.69,.29)
	h.surface("flax","e4e0ce",0.,.81)
	h.surface("wheel","202125",.45,.42)
	h.surface("pencil","fbac32",.07,.5)
	h.surface("cup","456a64",.07,.15)
	h.surface("coffee","291409",.1,.19)
	for key in ["petrol","backrest","cushion"]:
		var textile=ShaderMaterial.new()
		textile.shader=preload("res://shaders/folio_fabric.gdshader")
		textile.set_shader_parameter("flecks",preload("res://art/mineral.png"))
		textile.set_shader_parameter("dye",Color("30535b" if key=="petrol" else "2c393f"))
		h.materials[key]=textile
	h.materials.flax.cull_mode=BaseMaterial3D.CULL_DISABLED
	h.surface("cork","b37748",.02,.86)
	h.surface("print","f9f1dc",0.,.67)
	h.surface("coral","d94b22",.01,.44)
	h.surface("fern","6a8541",.0,.62)
	h.surface("accent","ff8131",.14,.36,1.3)
	h.surface("indicator","9fffea",.05,.21,1.53)
	h.materials.screen=ShaderMaterial.new()
	h.materials.screen.shader=preload("res://shaders/folio_screen.gdshader")
	h.materials.reeds=ShaderMaterial.new()
	h.materials.reeds.shader=preload("res://shaders/folio_reeds.gdshader")
	h.materials.opal.albedo_color=Color("fff3dc")
	h.materials.opal.emission=Color("fff1d2")

func atmosphere(h,env):
	var daylight=[1.,.83,.026,.29][h.theme]
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var horizon=ShaderMaterial.new()
	horizon.shader=preload("res://shaders/folio_sky.gdshader")
	horizon.set_shader_parameter("daylight",daylight)
	env.sky.sky_material=horizon
	env.ambient_light_color=[Color("e4edff"),Color("eed9c1"),Color("869fc4"),Color("97baf6")][h.theme]
	env.fog_light_color=Color("c7bac0")
	env.volumetric_fog_density=.0031 if h.theme!=2 else .009
	env.glow_intensity=.39
	env.tonemap_exposure=1.09
	var sun=DirectionalLight3D.new()
	h.add_child(sun)
	sun.look_at(Vector3(-1.,-.285,.56),UP)
	sun.light_energy=daylight*4.85
	sun.light_color=[Color("ffdda5"),Color("ffb778"),Color("b3c4ff"),Color("a7c7ff")][h.theme]
	sun.light_volumetric_fog_energy=.29
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=49.
	sun.shadow_normal_bias=.62
	sun.shadow_bias=.015
	sun.shadow_blur=1.14

# The office is on level twelve. The street, roofs and window ribbons
# share instanced meshes in both renderers, outside the playable footprint.
const STREET=-38.4
func exterior(h):
	var city=RandomNumberGenerator.new()
	city.seed=429
	var palette={"road":"394451","curb":"717c87","concrete":"949a9e","crown":"c2bfb7",
		"blue":"506f83","shade":"354756","light":"edc48b","lane":"d1cec0","tree":"476854"}
	for key in palette:
		var name="city_"+key
		h.surface(name,palette[key],.05,.68,1.42 if key=="light" else 0.)
		h.batches[name]=[]
	block(h,"road",Vector3(0,STREET-.3,0),Vector3(180,.6,180))
	for side in [-1,1]:
		block(h,"curb",Vector3(side*11.,STREET,0),Vector3(4.,.24,136.))
		block(h,"shade",Vector3(side*5.,STREET*.5-2.,0),Vector3(9.,-STREET-4.,39.))
		for k in range(-14,15):
			block(h,"lane",Vector3(side*16.,STREET+.022,k*4.),Vector3(.14,.02,2.1))
			if k%2==0:
				block(h,"tree",Vector3(side*12.,STREET+2.6,k*4.),Vector3(2.2,3.8,2.6))
		for row in 2:
			for j in range(-4,5):
				var z=j*13.8+row*4.
				var depth=city.randf_range(9.,14.)
				var wide=city.randf_range(9.8,12.7)
				var x=(21.+row*21.+depth*.5)*side
				var floors=city.randi_range(5,15)+row*4
				var roof=STREET+floors*3.1
				var tone="concrete" if (j+row)%3 else "shade"
				block(h,"curb",Vector3(x,STREET,z),Vector3(depth+2.6,.24,13.4))
				block(h,tone,Vector3(x,(STREET+roof)*.5,z),Vector3(depth,roof-STREET,wide))
				block(h,"crown",Vector3(x,roof,z),Vector3(depth+.32,.37,wide+.32))
				block(h,"shade",Vector3(x,roof+.8,z+1.),Vector3(depth*.46,1.5,wide*.48))
				block(h,"concrete",Vector3(x,roof+1.79,z+.7),Vector3(1.7,.52,1.9))
				var front=x-side*(depth*.5+.04)
				for k in floors:
					var y=STREET+1.65+k*3.1
					block(h,"blue",Vector3(front,y,z),Vector3(.11,1.93,wide-.56))
					block(h,"blue",Vector3(x,y,z),Vector3(depth-.56,1.93,wide+.12))
					if city.randf()<.38:
						block(h,"light",Vector3(front-side*.07,y,z+city.randi_range(-2,2)*wide/6.),Vector3(.06,1.81,wide*.145))
				for k in range(-2,4):
					block(h,tone,Vector3(front-side*.1,(STREET+roof)*.5,z+(k-.5)*wide/6.),Vector3(.24,roof-STREET,.24))

func block(h,key,center,extent):
	h.batches["city_"+key].append(Transform3D(Basis.IDENTITY.scaled(extent),center))

func build(h):
	exterior(h)
	for side in [-1,1]:
		end_wall(h,side)
		perimeter(h,side)
		for j in [-1,0,1]:
			var p=Vector3(4.8*side,0.,9.6*j)
			var prev=h.floor_below(p)
			for k in 3:
				var s=h.section("pillar",p+UP*(.8+1.6*k),Vector3(1.,1.6,1.),5.)
				h.part(s,Z,Vector3(.91,1.59,.91),"concrete_side")
				for face in 4:
					var spin=UP*face*PI*.5
					h.part(s,Basis.from_euler(spin)*D*.47,Vector3(.977,1.592,.06),"limestone",spin)
				h.depend(s,[prev])
				prev=s.id
			h.columns[Vector2i(side,j)]=prev
	rooms_and_deck(h)
	for i in range(-2,3):
		var z=i*6.4
		for side in [-1,1]:
			workstation(h,Vector3(side*1.14,0.,z),0. if posmod(i,2)==0 else PI,true,side)
		if i<2: planter(h,Vector3(0.,0.,z+3.2),2.96,0.)
	for side in [-1,1]:
		for i in [-2,-1,0,1]:
			var z=7.2*i+3.6
			workstation(h,Vector3(side*7.44,0,z),PI if i%2==0 else .0,false,side)
			cabinet(h,Vector3(side*6.8,0,z-2.85*signf(z)),0. if z>0. else PI)
		planter(h,Vector3(side*6.9,0.,-16.2),2.9,0.)
		cabinet(h,Vector3(side*6.6,0.,16.22),PI)
	if "--studio-tour" in OS.get_cmdline_user_args() and h.game.test_type=="test":
		test_layers(h)

func secondary_shape(s,center,size):
	var shape=CollisionShape3D.new()
	shape.position=center
	var box=BoxShape3D.new()
	box.size=size
	shape.shape=box
	s.body.add_child(shape)

func end_wall(h,side):
	for i in range(-6,6):
		var prev=-1
		for k in 3:
			var p=Vector3(i*1.6+.8,.8+1.6*k,side*19.17)
			var lift=side==-1 and absf(p.x)<1.6 and k<2
			var s=h.section("lift" if lift else "wall",p,Vector3(1.6,1.6,.44),7.,UP*(PI if side>0 else 0.))
			if k==0: prev=h.floor_below(p)
			h.depend(s,[prev])
			prev=s.id
			if k==2: perimeter_supports[Vector2i(i,side)]=s.id
			if lift:
				h.doors.append(s.id)
				h.part(s,Z,Vector3(1.59,1.59,.435),"bronze")
				continue
			h.clad_wall(s,"clay" if absf(p.x)<5. else "paperwall")
			if absf(p.x)>4.9:
				for b in 12: h.part(s,Vector3((b-5.5)*.133,.0,.247),Vector3(.056,1.598,.067),"veneer")
			if k==2 and i==0:
				h.sign_at(s,"F O L I O",Vector3(.8*side,.0,.235),.58,Color("fff3ce"))
				h.part(s,Vector3(.8*side,-.46,.24),Vector3(2.2,.018,.02),"accent")
			if i in [-2,1] and k==1:
				h.sign_at(s,"12" if i==-2 else "↑",Vector3(0.,-.16,.235),.62)
			if side==-1 and i==1 and k==0:
				h.part(s,Vector3(-.5,.36,.25),Vector3(.17,.43,.062),"steel")
				h.part(s,Vector3(-.5,.36,.29),Vector3(.092,.092,.03),"opal")

func item(h,p,size,material,finish,yaw=0.,anchor=-1,hp=1.):
	var s=h.section("fitout",p,size,hp,UP*yaw)
	s.finish=finish
	h.part(s,Z,size,material)
	h.depend(s,[h.floor_below(p) if anchor<0 else anchor])
	return s

func perimeter(h,side):
	for j in 12:
		var z=(j-5.5)*3.2
		var p=Vector3(side*9.53,0.,z)
		var base=item(h,p+UP*.19,Vector3(3.2,.38,.16),"lacquer","timber",PI*.5,-1,2.4)
		var post=item(h,p+UP*2.52+D*1.53,Vector3(.117,4.28,.19),"steel","frame",PI*.5,base.id,2.)
		for i in [-1,1]:
			var pane=h.pane(p+D*i*.782+UP*2.48,1.555,4.19,PI*.5)
			h.depend(pane,[base.id])
		secondary_shape(post,Vector3(1.53,1.23,0.),Vector3(3.15,.082,.14))
		secondary_shape(post,Vector3(1.53,0.,0.),Vector3(.041,4.24,.104))
		h.part(post,Vector3(1.53,1.23,0.),Vector3(3.15,.082,.14),"steel")
		h.part(post,Vector3(1.53,0.,0.),Vector3(.041,4.24,.104),"steel")
		if j%3==0:
			secondary_shape(post,Vector3(1.53,1.58,-side*.15),Vector3(3.08,.88,.107))
			for i in 12:
				h.part(post,Vector3(1.53,2.-i*.076,-side*.15),Vector3(3.08,.026,.107),"pewter",X*.43)

func rooms_and_deck(h):
	for i in 6:
		for j in 12:
			var p=Vector3((i-2.5)*3.2,4.985,(j-5.5)*3.2)
			var roof=h.section("roof",p,Vector3(3.2,.38,3.2),4.)
			var side=signi(int(p.x))
			var col=h.columns[Vector2i(side,clampi(roundi(p.z/9.6),-1,1))]
			var bearings=[col]
			if absf(p.z)>13. or absf(p.x)>7.:
				bearings.append(perimeter_supports[Vector2i(floori(p.x/1.6),signi(int(p.z)))])
			elif absf(p.z)>2. and absf(p.z)<7.:
				var adjacent=h.columns[Vector2i(side,0 if col!=h.columns[Vector2i(side,0)] else signi(int(p.z)))]
				bearings.append(adjacent)
			if absf(p.x)<2.: bearings.append(h.columns[Vector2i(-side,clampi(roundi(p.z/9.6),-1,1))])
			h.depend(roof,bearings)
			roofs[Vector2i(i,j)]=roof.id
			h.part(roof,Z,Vector3(3.188,.31,3.188),"coal")
			var band=item(h,p-UP*.51+D*1.45,Vector3(3.19,.408,.285),"paperwall","beam",0.,roof.id,2.2)
			band.thin=false
			if i in [1,4]:
				var trunk=item(h,p-UP*.58-X*side*.78,Vector3(.59,.325,3.19),"steel","duct",0.,roof.id,1.92)
				for k in 14: h.part(trunk,D*(k-6.5)*.225-UP*.172,Vector3(.61,.04,.038),"coal")
				for k in 3: h.part(trunk,X*(.45+k*.13),Vector3(.088,.098,3.194),"pewter")
			if j%2==1 and i in [0,2,3,5]:
				strip(h,roof,p-UP*1.49)
			elif j%2==0 and i in [1,4]:
				strip(h,roof,p-UP*1.49-X*side*1.13)
	for side in [-1,1]:
		for j in 4:
			var z=(j-1.5)*7.2
			# One open bay at each end of the row and a cross aisle at the piers.
			for i in 4:
				var center=z+(i-1.5)*1.8
				if absf(center)<1.9 or absf(absf(center)-9.6)<1.72: continue
				var left=center-.9
				var right=center+.9
				for at in [-9.6,0.,9.6]:
					if left>=at-.7 and left<at+.5: left=at+.51
					if right<=at+.7 and right>at-.5: right=at-.51
				if right-left>.25:
					partition(h,Vector3(side*4.8,0.,(left+right)*.5),right-left,PI*.5)
			var sign_center=Vector3(4.8*side,3.055,z)
			var hangers=[]
			for k in [-1,1]:
				var rod=sign_center+D*2.82*k+UP*.95
				var support=roofs[Vector2i(1 if side<0 else 4,floori((rod.z+19.2)/3.2))]
				hangers.append(item(h,rod,Vector3(.028,1.58,.028),"steel","frame",0.,support).id)
			var sign_panel=item(h,sign_center,Vector3(7.19,.32,.115),"steel","frame",PI*.5,hangers[0],2.8)
			h.depend(sign_panel,hangers)
			h.sign_at(sign_panel,["MAP_ARCHIVE","SIGN_FORM","SIGN_TYPE","SIGN_PRINT"][j],Vector3(0.,0.,-.066*side),.116,Color("f6e5c4"),PI if side>0 else 0.,"F  /  "+str(j+1)+"       ")
		for j in range(-2,3):
			for i in 3:
				partition(h,Vector3(side*(5.6+1.55*i),0.,j*7.2),1.55,0.)

func partition(h,p,w,yaw):
	var along=Basis(UP,yaw).x
	var bottom=item(h,p+UP*.039,Vector3(w,.078,.099),"steel","frame",yaw,-1,1.54)
	var pane=h.pane(p+UP*1.478,w-.046,2.8,yaw)
	h.depend(pane,[bottom.id])
	item(h,p+UP*1.478+along*(w*.5-.018),Vector3(.044,2.82,.094),"pewter","frame",yaw,bottom.id)
	item(h,p+UP*2.895,Vector3(w,.071,.11),"steel","frame",yaw,bottom.id)

func strip(h,host,p):
	var s=h.section("light",p,Vector3(2.58,.116,.34),.32)
	s.cover="opal"
	s.pendant_strip=true
	s.mount=host.id
	s.thin=true
	h.depend(s,[host.id])
	h.part(s,Z,s.size,"lacquer")
	s.casing=[s.parts[0]]
	for i in [-1,1]:
		h.part(s,D*i*.072-UP*.066,Vector3(2.49,.018,.126),"opal")
		var wire=item(h,p+X*i*.99+UP*.6,Vector3(.021,1.18,.021),"steel","frame",0.,s.id)
		wire.suspended=s.id
	for i in 13: h.part(s,X*(i-6)*.198-UP*.077,Vector3(.011,.027,.328),"pewter")
	h.lamp(s,-UP*.143,h.high_color,2.26*h.theme_energy(),5.46,false,65.)
	h.fixtures.back()[0].set_meta("luminous_area",Vector2(2.49,.27))

func workstation(h,p,yaw,divider,side):
	var b=Basis(UP,yaw)
	var legs=[]
	for end in [-1,1]:
		var leg=item(h,p+b.x*end*.877+UP*.36,Vector3(.069,.719,.648),"lacquer","frame",yaw)
		h.part(leg,UP*-.318,Vector3(.113,.084,.775),"steel")
		legs.append(leg.id)
	var top=item(h,p+UP*.755,Vector3(2.06,.08,.91),"chalk","timber",yaw,-1,2.1)
	h.depend(top,legs)
	h.part(top,D*.458-UP*.008,Vector3(2.054,.031,.009),"ash")
	var files=item(h,p+b.x*.563+UP*.334,Vector3(.456,.664,.641),"lacquer","drawer",yaw,-1,2.1)
	for i in 3:
		var front=item(h,files.p+b*Vector3(0.,(i-1)*.201,.332),Vector3(.422,.188,.021),"chalk","front",yaw,files.id)
		secondary_shape(front,Vector3(0.,.043,.018),Vector3(.157,.017,.041))
		h.part(front,Vector3(0.,.043,.018),Vector3(.157,.017,.041),"steel")
	if divider:
		var back=p-b.z*.48
		var panel=item(h,back+UP*.89,Vector3(2.2,1.055,.065),"petrol","cloth",yaw,top.id,2.72)
		h.part(panel,UP*.53,Vector3(2.2,.026,.072),"pewter")
		for i in 3:
			h.part(panel,Vector3(.48+i*.16,.296+sin(float(i))*.045,.037),Vector3(.126,.15,.006),["flax","coral","cork"][i],D*(i-1)*.15)
		var upper=h.pane(back+UP*1.615,2.197,.383,yaw)
		h.depend(upper,[panel.id])
		var wing=item(h,p+X*side*1.064+D*signf(b.z.z)*.177+UP*.818,Vector3(1.34,.93,.057),"petrol","cloth",PI*.5,top.id,2.68)
		h.part(wing,UP*.469,Vector3(1.34,.024,.066),"pewter")
		var cap=h.pane(wing.p+UP*.627,1.335,.29,PI*.5)
		h.depend(cap,[wing.id])
	var screen=item(h,p+UP*1.202-b.z*.213,Vector3(.846,.483,.064),"coal","terminal",yaw+rng.randf_range(-.2,.2),top.id)
	secondary_shape(screen,Vector3(0.,-.31,-.02),Vector3(.065,.19,.076))
	h.part(screen,D*.035,Vector3(.819,.45,.008),"screen")
	h.part(screen,Vector3(.371,-.234,.034),Vector3(.023,.006,.003),"indicator")
	h.part(screen,Vector3(0.,-.31,-.02),Vector3(.065,.19,.076),"pewter")
	h.part(screen,Vector3(0.,-.398,-.02),Vector3(.369,.016,.22),"steel")
	var input=item(h,p+UP*.814+b.z*.2,Vector3(.468,.035,.149),"steel","keys",yaw+.09,top.id)
	for k in 5:
		for j in 15:
			h.part(input,D*(k-2)*.027+X*(j-7)*.03+UP*.02,Vector3(.025,.008,.022),"coal")
	item(h,input.p+input.body.basis.x*.351,Vector3(.076,.043,.115),"coal","keys",yaw,top.id)
	var count=7+int(absf(p.z*3.43+side*2.5))%17
	var stack=item(h,p+UP*(.795+count*.007)+b.x*.729-b.z*.034,Vector3(.296,count*.014,.348),"flax","paper",yaw-.08,top.id)
	for i in count:
		h.part(stack,UP*(i+.5-count*.5)*.014,Vector3(.304,.009,.362),"print" if i%4 else "cork",UP*rng.randf_range(-.125,.125))
	h.part(stack,UP*(count*.007+.002),Vector3(.26,.003,.319),"petrol" if side==1 else "coral")
	for j in 5: h.part(stack,UP*(count*.007+.005)+D*(j*.013-.092),Vector3(.184,.002,.006),"print")
	for i in 4:
		var q=Vector3(-.57-.031*i,.044+.003*i,.172+.005*i)
		h.part(top,q,Vector3(.29,.003,.193),"print" if i else "cork",UP*(.12-.13*i))
	var cup=item(h,p+UP*.868-b.x*.836+b.z*.176,Vector3(.105,.143,.105),"cup","paper",yaw,top.id)
	h.part(cup,UP*.073,Vector3(.095,.003,.095),"coffee")
	if side>0:
		for j in 5: h.part(cup,UP*.114+D*.013*(j-2),Vector3(.009,.17+j*.009,.009),"pencil",D*.19*(j-2))
	binders(h,p-b.x*.731-b.z*.212+UP*.974,yaw,top.id)
	var turn=yaw+rng.randf_range(-.63,.63)
	var chair=item(h,p+UP*.482+b.z*.998,Vector3(.547,.103,.524),"cushion","chair",turn)
	secondary_shape(chair,-UP*.244,Vector3(.084,.411,.084))
	h.part(chair,-UP*.244,Vector3(.084,.411,.084),"pewter")
	for k in 5:
		var spin=UP*k*TAU/5.
		var a=Basis.from_euler(spin).z
		h.part(chair,a*.154-UP*.399,Vector3(.054,.044,.319),"steel",spin)
		h.part(chair,a*.288-UP*.442,Vector3(.072,.062,.074),"wheel",spin+X*PI*.5)
	for arm in [-1,1]:
		secondary_shape(chair,X*arm*.26+UP*.214,Vector3(.05,.037,.302))
		h.part(chair,X*arm*.26+UP*.115,Vector3(.028,.22,.034),"steel")
		h.part(chair,X*arm*.26+UP*.214,Vector3(.05,.037,.302),"coal")
	var rear=item(h,chair.p+UP*.326+Basis(UP,turn).z*.259,Vector3(.518,.579,.105),"backrest","cloth",turn,chair.id,1.)
	h.part(rear,Vector3(0.,-.16,.062),Vector3(.076,.384,.047),"pewter",X*.1)
	h.part(rear,Vector3(0.,-.161,.062),Vector3(.385,.046,.048),"steel")
	for i in [-1,1]: h.part(rear,Vector3(.174*i,-.135,.045),Vector3(.039,.144,.064),"steel")

func binders(h,p,yaw,host):
	var rack=item(h,p,Vector3(.36,.343,.237),"steel","paper",yaw,host)
	for i in 5:
		var c=X*(i-2)*.074
		h.part(rack,c,Vector3(.069,.354,.259),["petrol","cork","coal","flax","coral"][i])
		h.part(rack,c+UP*.043+D*.131,Vector3(.047,.128,.004),"print")
		h.part(rack,c-UP*.073+D*.131,Vector3(.033,.029,.005),"coal")

func cabinet(h,p,yaw):
	var s=item(h,p+UP*.592,Vector3(2.11,1.172,.51),"chalk","drawer",yaw,-1,2.45)
	for i in 2:
		var y=.274-i*.54
		var b=Basis(UP,yaw)
		for k in 5:
			var x=(k-2)*.397
			var front=item(h,s.p+b*Vector3(x,y,.27),Vector3(.396,.5,.028),"veneer","front",yaw,s.id)
			binders(h,p+b*Vector3(x,y+.546,.416),yaw,front.id)
	var printer=item(h,p+UP*1.376,Vector3(.653,.391,.524),"lacquer","terminal",yaw,s.id)
	h.part(printer,Vector3(0.,.162,.24),Vector3(.6,.094,.102),"steel")
	h.part(printer,Vector3(0.,-.04,.263),Vector3(.527,.116,.017),"coal")
	h.part(printer,Vector3(0.,-.09,.363),Vector3(.376,.019,.212),"print")
	h.part(printer,Vector3(.18,.12,.299),Vector3(.159,.066,.013),"indicator")

func planter(h,p,width,yaw):
	var s=item(h,p+UP*.295,Vector3(width,.59,.65),"veneer","timber",yaw,-1,2.)
	for i in 31:
		h.part(s,X*(i-15)*(width/31.),Vector3(.065,.49,.68),"ash")
	h.part(s,UP*.307,Vector3(width,.032,.679),"steel")
	for i in 4:
		var c=p+Basis(UP,yaw).x*(i-1.5)*width*.24
		item(h,c+UP*.941,Vector3(width*.24,.65,.59),"reeds","leaves",yaw+PI*(i%2),s.id)
	for k in [-1,1]:
		var glass=h.pane(p+UP*.866+Basis(UP,yaw).z*k*.352,width-.014,.54,yaw)
		h.depend(glass,[s.id])

func upholstery(rear):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		for side in [-1.,1.]:
			var normal=[X,UP,D][axis]*side
			var right=[UP,D,X][axis]
			var up=normal.cross(right)
			for i in 10:
				for j in 10:
					for k in [0,2,1,1,2,3]:
						var q=normal*.5+right*((i+k%2)*.1-.5)+up*((j+(k>>1))*.1-.5)
						var core=q.clampf(-.3,.3)
						var v=core+(q-core).normalized()*.2
						if rear:
							v.z+=.38*v.y-1.42*v.x*v.x+.18*cos(6.*v.y)
							v.x*=.93+.18*v.y
						st.add_vertex(v)
	st.generate_normals()
	st.index()
	return st.commit()

func grass():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 412:
		var root=Vector3(rng.randf_range(-.46,.46),-.5,rng.randf_range(-.43,.43))
		var b=Basis(UP,rng.randf()*TAU)
		var tint=Color("31491c").lerp(Color("aec439"),rng.randf())
		var width=rng.randf_range(.006,.021)
		var height=rng.randf_range(.3,1.24)
		var bend=rng.randf_range(.11,.47)
		for j in 4:
			for corner in [0,1,2,2,1,3]:
				var t=(j+(corner>>1))*.25
				st.set_color(tint.darkened(.63*(1.-t)))
				st.set_normal((b.z+UP*t*bend).normalized())
				st.add_vertex(root+UP*height*t-b.z*t*t*bend+b.x*width*(.03+1.-t)*(1 if corner%2 else -1))
	return st.commit()

# The cloth and veneer use the same local triangulation as the windows,
# with a much smaller tear radius and a different two-sided edge material.
func strike(h,s,p,n,energy):
	if s.has("suspended") and h.sections.has(s.suspended): h.remove_section(s.suspended,p,n,false)
	if s.finish in ["cloth","timber","drawer","frame","beam","duct"]:
		s.hp-=clampf(sqrt(energy),.84,2.24)
		if s.hp>0.:
			if s.finish in ["cloth","timber","drawer"]:
				tear(h,s,p,n)
			else:
				h.game.effects.metal_contact(p,n,18)
				h.game.sound.surface("iron",p,.67,false,h.clock)
			return
	h.remove_section(s.id,p,n,false)

func tear(h,s,p,n):
	var cloth=s.finish=="cloth"
	if cloth:
		var dim=Vector2(s.size.x,s.size.y)
		var q=s.body.to_local(p)
		var at=Vector2(q.x,q.y)+dim*.5
		if not s.has("glazing"):
			h.glazing.make_cells(s,at)
			h.hide_part(s.parts[0])
		var left=[]
		var phase=rng.randf()*TAU
		for cell in s.glazing.left:
			if not h.glazing.opening(cell,at,.112,phase): left.append(cell)
		s.glazing.left=h.glazing.attached(left,dim,[])
		if s.glazing.left.is_empty():
			h.remove_section(s.id,p,n,false)
			return
		h.glazing.rebuild(h,s,dim,true)
	else:
		var mark=MeshInstance3D.new()
		mark.mesh=BoxMesh.new()
		mark.mesh.size=Vector3(.087,.074,.009)
		mark.material_override=h.materials.coal
		s.body.add_child(mark)
		mark.global_position=p+n*.006
		mark.look_at(p+n,X if absf(n.y)>.9 else UP)
	shower(h,p,n,"petrol" if cloth else "ash",15,.061)
	h.game.sound.at("felt" if cloth else "veneer",p,-3.,1.12,true)

func release(h,s,p,n,chain):
	var f=h.game.effects
	lost[s.finish]=lost.get(s.finish,0)+1
	match s.finish:
		"terminal","keys":
			f.outage(p,n,true)
			sparks+=1
			f.drop_part(s,s.parts[0],n)
			for i in 25:
				f.chunk(p,n*1.1+Vector3(rng.randf()-.5,rng.randf(),rng.randf()-.5)*4.,Vector3(.028,.013,.039),"dark")
			shower(h,p,n,"print",7,.072)
		"frame","duct","beam","chair":
			f.metal_contact(p,n,21 if not chain else 8)
			h.game.sound.surface("iron",p,.82,chain,h.clock)
			f.drop_part(s,s.parts[0],n)
		"front":
			h.game.sound.at("veneer",p,-2.,.93,true)
			shower(h,p,n,"ash",12,.057)
			f.drop_part(s,s.parts[0],n)
		"cloth","paper","leaves":
			var key={"cloth":"petrol","paper":"print","leaves":"fern"}[s.finish]
			shower(h,p,n,key,28,.148 if key!="fern" else .082)
			h.game.sound.at("felt" if key=="petrol" else "folio",p,-3.,.81 if key!="fern" else 1.17,true)
		_:
			h.game.sound.at("veneer",p,-1.,.72,true)
			h.game.sound.at("impact_low",p,-8.,1.15,true)
			shower(h,p,n,"ash",25,.112)
			var extent=s.size/Vector3(4.,1.,1.)
			for k in 4:
				var tr=s.body.transform*Transform3D(Basis.IDENTITY.scaled(extent*.965),X*(k-1.5)*extent.x)
				f.drop_part(s,[s.parts[0][0],-1,tr],n)

func crush(h,contact):
	# A broad ceiling fragment can hit a partition even if its centre misses.
	for s in h.sections.values():
		if s.kind!="fitout" and not s.has("pane"): continue
		if s.parts.is_empty(): continue
		var gap=(s.body.to_local(contact).abs()-s.size*.5).max(Z)
		if gap.length()<.37: h.remove_section(s.id,contact,Vector3.DOWN,true)

func offcut():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts=[Vector3(-.39,0.,-.5),Vector3(-.51,0.,.26),Vector3(-.09,.51,.51),Vector3(.32,.44,.28),Vector3(.49,0.,-.31),Vector3(.19,.62,-.52)]
	for idx in [0,1,2,2,3,4,0,2,4,0,4,5,0,2,1,2,4,3,0,4,2,0,5,4]:
		st.add_vertex(pts[idx])
	st.generate_normals()
	return st.commit()

func shower(h,p,n,key,count,size):
	if not scraps.has(key):
		var mi=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new() if key in ["ash","print"] else offcut()
		mm.instance_count=512
		mm.visible_instance_count=0
		mi.multimesh=mm
		mi.material_override=h.materials[key]
		h.add_child(mi)
		scraps[key]=[mm,0,{},scraps.size()]
	var batch=scraps[key]
	for i in count:
		var slot=batch[1]%512
		var previous=batch[2].get(slot,-1)
		if resting.has(previous): resting[previous].erase(Vector2i(batch[3],slot))
		batch[1]+=1
		batch[0].visible_instance_count=mini(batch[1],512)
		var sz=Vector3(size*rng.randf_range(.28,1.),.003,size*rng.randf_range(.52,1.66))
		if key=="fern": sz.x*=.2
		if key=="ash": sz.x*=.26
		if key=="petrol": sz.y=.019
		var v=Vector3(rng.randf()-.5,rng.randf()*.8,rng.randf()-.5)*4.-n*rng.randf_range(-1.,2.)
		spray.append([batch,slot,p,v,sz,rng.randf_range(-PI,PI),batch[1]])
		torn+=1

func clear_tile(id):
	for a in resting.get(id,{}).values():
		if a[0][1]-a[2]<512: a[0][0].set_instance_transform(a[1],Transform3D(Basis.IDENTITY,Vector3(0.,-40.,0.)))
	resting.erase(id)

func catch_scrap(_h,_a,_prev_y):
	return -1

func tick(h,dt):
	for i in range(spray.size()-1,-1,-1):
		var a=spray[i]
		var mm=a[0][0]
		if a[0][1]-a[6]>=512:
			spray.remove_at(i)
			continue
		a[3].y-=dt*5.7
		a[3].x+=dt*2.*sin(a[5])
		a[3].z+=dt*1.7*cos(a[5])
		a[3]*=exp(-2.2*dt)
		var prev_y=a[2].y
		a[2]+=dt*a[3]
		a[5]+=dt*(3.+a[1]%7)
		var rot=Vector3(a[5],a[1]*1.7,.74*sin(a[5]))
		var landing=catch_scrap(h,a,prev_y) if a[3].y<0. else -1
		if a[2].y<.009 or landing>=0:
			var id=landing if landing>=0 else h.floor_below(a[2])
			if id>0:
				if not resting.has(id): resting[id]={}
				a[0][2][a[1]]=id
				resting[id][Vector2i(a[0][3],a[1])]=[a[0],a[1],a[6]]
				if landing<0: a[2].y=.005+.001*(a[1]%6)
			else: a[2].y=-40.
			rot=UP*a[5]
			spray.remove_at(i)
		mm.set_instance_transform(a[1],Transform3D(Basis.from_euler(rot).scaled_local(a[4]),a[2]))

func test_layers(h):
	for j in 16:
		var p=Vector3(-3.52,1.25,18.3-j*.17)
		var s
		if j%4==0: s=h.pane(p,.85,1.4,0.)
		else:
			var material=["","petrol","ash","print"][j%4]
			s=item(h,p,Vector3(.85,1.4,.046),material,["","cloth","timber","paper"][j%4],0.,-1,2.)
		sample.append(s)
	test_wall=item(h,Vector3(-3.52,1.25,15.46),Vector3(.87,1.58,.175),"steel","beam",0.,-1,3.)
	test_wall.thin=false
	reverse_wall=item(h,Vector3(-3.52,1.25,18.75),Vector3(.87,1.58,.175),"steel","beam",0.,-1,3.)
	reverse_wall.thin=false
