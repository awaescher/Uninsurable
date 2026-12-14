extends "res://src/office.gd"
## Shared set pieces use the same section graph as Folio. Local transforms
## are retained for tilting assemblies, including their moving collisions.
const ROWS=[-12.8,-6.4,0.,6.4,12.8]
var meshes={}
var clock=0.
var falling={}
var tipped=0
var links=0
var landed=0
var caps=[]
var hero={}
var lamps=[]
var floors
var ceiling_height=8.
var piers=4.8
var focus=Vector3(0.,2.34,-3.)

func configure(h):
	super.configure(h)
	floors=h.materials.black
	floors.set_shader_parameter("folio",false)
	floors.set_shader_parameter("venue",h.layout)
	h.surface("brass","c49453",.8,.24)
	h.surface("enamel","131d23",.52,.23)
	h.surface("burnished","775134",.67,.31)
	h.surface("lit","ffbe73",.21,.19,4.2)
	h.surface("rib","1c3539",.67,.27)
	h.surface("wood","74412c",.02,.52)
	h.surface("bark","584234",.02,.78)
	h.surface("leaf","236035",0.,.54)
	h.surface("ceramic","c7a984",.19,.24)
	for key in ["wood","bark"]:
		var m=h.materials[key]
		m.albedo_texture=preload("res://art/mineral.png")
		m.uv1_scale=Vector3(.34,2.4,.51)
		m.albedo_color=m.albedo_color.lightened(.32)
	for key in ["post","pipe","stem","rim"]:
		var tube=CylinderMesh.new()
		tube.top_radius=.5
		tube.bottom_radius=.5
		tube.height=1.
		tube.radial_segments=18
		tube.rings=1
		meshes[key]=tube
		h.materials[key]=h.materials[{"post":"enamel","pipe":"brass","stem":"bark","rim":"burnished"}[key]]
	var globe=SphereMesh.new()
	globe.radial_segments=20
	globe.rings=10
	meshes.globe=globe
	h.materials.globe=h.materials.lit

func material(h,key,shader):
	var m=ShaderMaterial.new()
	m.shader=shader
	h.materials[key]=m
	return m

func preview(h,dt,cam,t):
	cam.position=Vector3(sin(.17*t)*1.25,1.42+.19*cos(.23*t),14.9+cos(t*.14))
	cam.look_at(focus)
	cam.fov=61.
	tick(h,dt)

func close(_h): pass
func glass_changed(_h,_s,_p,_collapse): pass
func ripple(_h,_p,_force,_source): pass
func lost_section(_h,s):
	falling.erase(s.id)
func blast(_h,_p): pass
func protect_blast(_s): return false

func tick(h,dt):
	clock+=dt
	super.tick(h,dt)
	for id in falling.keys():
		if h.sections.has(id): tilt_step(h,h.sections[id],dt)

func wall(h,p,yaw,face,prev=-1,door=false):
	var s=h.section("lift" if door else "wall",p,Vector3(1.6,1.6,.44),7.,UP*yaw)
	h.depend(s,[h.floor_below(p) if prev<0 else prev])
	if door:
		h.doors.append(s.id)
		h.part(s,Z,Vector3(1.59,1.59,.435),"bronze" if h.layout==5 else "slate")
	else:
		h.clad_wall(s,face)
	return s

func ends(h,title,face,trim,rows):
	for side in [-1,1]:
		for i in range(-6,6):
			var prev=-1
			for j in rows:
				var p=Vector3(i*1.6+.8,j*1.6+.8,19.12*side)
				var door=side<0 and absf(p.x)<1.6 and j<2
				var s=wall(h,p,0. if side<0 else PI,face,prev,door)
				prev=s.id
				if door: continue
				if i==-1 and j==2:
					h.sign_at(s,title,Vector3(-.8*side,.0,.261),.57,Color("fff1bd"))
					h.part(s,Vector3(-.8*side,-.47,.263),Vector3(2.42,.022,.042),"lit")
					h.lamp(s,D*.75,Color("ffdc91"),2.8,4.1)
				if j==0 and i==1 and side<0:
					h.part(s,Vector3(-.57,.4,.264),Vector3(.138,.292,.05),trim)
					h.part(s,Vector3(-.57,.4,.302),Vector3(.076,.073,.028),"opal")
				if absf(p.x)>1.6:
					h.part(s,Vector3(signf(p.x)*side*.69,0,.26),Vector3(.081,1.594,.082),trim)
					h.part(s,Vector3(0.,-.76,.257),Vector3(1.591,.068,.07),trim)
					if j==1 and i in [-5,-2,1,4]: lantern(h,p+s.body.basis.z*.44,s.id,h.wall_color,2.5)
				if j==rows-1: perimeter_supports[Vector2i(i,side)]=s.id

func columns(h,count,key,trim):
	for j in ROWS.size():
		var pair=[]
		for side in [-1,1]:
			var p=Vector3(side*piers,0,ROWS[j])
			var prev=h.floor_below(p+X*.2+D*.2)
			for k in count:
				var s=h.section("pillar",p+UP*(k*1.6+.8),Vector3(1.,1.6,1.),5.)
				h.part(s,Z,Vector3(.91,1.59,.91),"concrete_side")
				for face in 4:
					var spin=UP*face*PI*.5
					h.part(s,Basis.from_euler(spin)*D*.47,Vector3(.977,1.592,.06),key,spin)
				for y in [-.761,.761]:
					h.part(s,UP*y,Vector3(1.053,.06,1.053),trim)
				if k in [0,count-1]:
					for t in 4:
						var w=1.27-t*.053
						h.part(s,UP*(.746-t*.095)*(1 if k!=0 else -1),Vector3(w,.094,w),trim if t%2 else key)
				h.depend(s,[prev])
				prev=s.id
			h.columns[Vector2i(side,j)]=prev
			pair.append(prev)
		caps.append(pair)

func deck_roof(h):
	for i in 6:
		for j in 12:
			var p=Vector3((i-2.5)*3.2,ceiling_height+.185,(j-5.5)*3.2)
			var roof=h.section("roof",p,Vector3(3.2,.38,3.2),4.)
			var side=signi(int(p.x))
			var row=clampi(roundi(p.z/6.4)+2,0,4)
			var holds=[h.columns[Vector2i(side,row)]]
			if absf(p.x)>7. or absf(p.z)>15.:
				holds.append(perimeter_supports[Vector2i(floori(p.x/1.6),signi(int(p.z)))])
			if absf(p.x)<2.: holds=caps[row].duplicate()
			h.depend(roof,holds)
			roofs[Vector2i(i,j)]=roof.id
			h.part(roof,Z,Vector3(3.18,.31,3.18),"coal")
			var frame="wood" if h.layout==5 else "enamel"
			for axis in [X,D]:
				var size=Vector3(.181,.291,3.18) if axis==X else Vector3(3.18,.291,.181)
				var beam=item(h,p+axis*1.498-UP*.426,size,frame,"beam",0.,roof.id,2.3)
				beam.thin=false
				h.part(beam,UP*-.147,size*Vector3(.932,.085,.932),"brass" if h.layout==5 else "steel")

func bar(h,a,b,width,key,host,hp=1.6):
	var delta=b-a
	var rot=Quaternion(UP,delta.normalized()).get_euler()
	var s=h.section("fitout",(a+b)*.5,Vector3(width,delta.length(),width),hp,rot)
	s.finish="frame"
	h.depend(s,[host])
	h.part(s,Z,s.size,key)
	return s

func pane_at(h,p,size,basis,host):
	var s=h.section("glass",p,Vector3(size.x,size.y,.018),1.,basis.get_euler())
	s.pane=true
	h.part(s,Z,s.size,"pane")
	h.depend(s,[host])
	return s

func lantern(h,p,host,tint,power):
	var s=h.section("light",p,Vector3(.296,.552,.296),.38)
	s.mount=host
	s.cover="opal"
	s.thin=true
	h.depend(s,[host])
	h.part(s,Z,Vector3(.239,.458,.239),"globe")
	for side in [-1,1]:
		h.part(s,UP*side*.235,Vector3(.304,.078,.304),"pipe")
		for c in [-1,1]:
			h.part(s,Vector3(side*.1,0.,c*.1),Vector3(.017,.43,.017),"post")
	h.lamp(s,Z,tint,power*h.theme_energy(),5.9)
	lamps.append(s.id)
	return s

# Split a directly hit board across its broad face. The two sides of each
# break share a slanted cut, with small notches in the exposed end grain.
# Retain the wood coordinates of the parent even as the bodies spin apart.
func split_wood(h,s,p,n):
	var fx=h.game.effects
	var axis=s.size.min_axis_index()
	var u=(axis+1)%3
	var v=(axis+2)%3
	var dim=Vector2(s.size[u],s.size[v])
	var along=dim.max_axis_index()
	var at=s.body.to_local(p)
	var uv=Vector2(at[u],at[v])/dim+Vector2.ONE*.5
	var cross=1-along
	var strips=2 if dim[cross]>.35 else 1
	var rect=fx.cutting.perimeter(dim)
	var count=3 if dim[along]>1.35 or rng.randf()<.28 else 2
	var seam=rng.randf_range(.41,.59)*dim[cross]
	var across=Vector2.RIGHT if cross==0 else Vector2.DOWN
	for lane in strips:
		var rest=rect
		if strips==2:
			var side=1. if lane==0 else -1.
			rest=fx.cutting.clip(rect,across*side,seam*side)
		for j in count:
			var piece=rest
			if j<count-1:
				var edge=Vector2.ZERO
				edge[along]=1.
				edge[cross]=rng.randf_range(-.24,.24)*dim[along]/dim[cross]
				var cut=(j+1.)/count+clampf(uv[along]-.5,-.31,.31)*.34+rng.randf_range(-.055,.055)
				var d=cut*dim[along]+edge[cross]*dim[cross]*.5
				piece=fx.cutting.clip(rest,edge,d)
				rest=fx.cutting.clip(rest,-edge,-d)
			var part=fx.cutting.piece(piece,s.size,axis*2+1,s.size[axis],{},true)
			if part.is_empty(): continue
			var rb=fx.piece_body(part,s.body.transform,s.size,h.materials.wood,s.parts[0][2].origin,s.size[axis])
			rb.set_meta("trim",true)
			rb.linear_velocity=n*rng.randf_range(.43,1.04)+p.direction_to(rb.position)*1.32-UP*.41
			rb.angular_velocity=Vector3(rng.randfn(),rng.randfn(),rng.randfn())*2.7
			fx.keep_fragment(rb)

func begin_fall(h,s,travel,clumps):
	if falling.has(s.id): return
	tipped+=1
	var dir=(travel*Vector3(1,0,1)).normalized()
	if dir.is_zero_approx(): dir=D
	var pivot=s.p-UP*s.size.y*.5+dir*minf(s.size.z*.47,.35)
	var group={}
	for id in [s.id]+clumps:
		if h.sections.has(id):
			var part=h.sections[id]
			group[id]=part.body.transform
	falling[s.id]={"move":dir,"pivot":pivot,"axis":UP.cross(dir),"angle":0.,"speed":.45,"group":group,"bump":false}
	h.game.sound.at("flex0",s.p,-3.,.83,true)

func tilt_step(h,s,dt):
	var f=falling[s.id]
	f.speed+=dt*(14.2/maxf(.75,s.size.y))*sin(f.angle+.19)
	f.angle=minf(PI*.5,f.angle+dt*f.speed)
	var rot=Basis(f.axis,f.angle)
	var tr=Transform3D(rot,f.pivot-rot*f.pivot)
	for id in f.group:
		if not h.sections.has(id): continue
		var m=h.sections[id]
		m.body.transform=tr*f.group[id]
		m.p=m.body.position
		for a in m.parts: h.batches[a[0]].set_instance_transform(a[1],tr*a[2])
	if not f.bump and f.angle>=.73:
		f.bump=true
		var tip=f.pivot+rot*UP*s.size.y
		var neighbor=s.get("next_host" if f.move.z>0. else "prev_host",-1)
		if h.sections.has(neighbor) and not falling.has(neighbor):
			var next=h.sections[neighbor]
			if tip.distance_to(next.p)<1.25:
				links+=1
				begin_fall(h,next,f.move,next.contents)
		var obstacle=h.game.ray(tip-f.move*.37,tip+f.move*.79,1)
		if not obstacle.is_empty():
			var target=h.sections.get(obstacle.collider.get_meta("section",-1))
			if target and not f.group.has(target.id):
				h.hit(target.id,obstacle.position,obstacle.normal,5.)
	if f.angle>=PI*.5:
		var end=f.pivot+f.move*s.size.y
		h.game.sound.at("impact_low",end,0.,.72,true)
		h.game.thump(.38,.56,.14)
		h.game.effects.puff(end,UP*.54,1.34,Color(.55,.47,.35,.32),.77)
		landed+=1
		falling.erase(s.id)
		h.remove_section(s.id,end,UP,true)

func fall_axis(s,n):
	if s.finish=="rack" and absf(n.z)>.41: return -D*signf(n.z)
	return s.direction

func strike(h,s,p,n,energy):
	if s.has("contents"):
		if falling.has(s.id): return
		# Shelving has local joints. Only the Archive blast handler starts
		# a tilt, whereas a tree trunk can still break under direct damage.
		if s.finish=="rack":
			tear(h,s,p,n)
			return
		s.hp-=sqrt(energy)
		if s.hp<=0.: begin_fall(h,s,fall_axis(s,n),s.contents)
		else: tear(h,s,p,n)
		return
	super.strike(h,s,p,n,energy)

func release(h,s,p,n,chain):
	if s.has("contents"):
		for id in s.contents:
			if h.sections.has(id): h.remove_section(id,h.sections[id].body.position,UP,true)
		shower(h,p,n,"ash",24,.163)
		h.game.sound.at("veneer",p,-2.,.65,true)
		return
	super.release(h,s,p,n,chain)
