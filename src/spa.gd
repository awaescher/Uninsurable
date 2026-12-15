extends RefCounted
## Travertine baths. Every stone belongs to a breakable section. The
## barrel vault, ribs and cloister arches share the piers' support graph.
const BASIN=1.226
var piers=[]
var meshes={}
var flights=[]
var galleries=[]
const SURFACE=-.026
const ROWS=[-14.4,-9.6,-4.8,0.,4.8,9.6,14.4]
var water=preload("res://src/bath_water.gd").new()
var finishes=[]
var crowns=[]
var ribs=[]

func configure(h,reflection):
	h.void_color=Color("090e15")
	h.stone("concrete","bcad91",.84,.01,.04)
	h.stone("limestone","b89970",.77,.01,.08)
	h.stone("marble","ead3ac",.55,.02,.1)
	h.stone("onyx","69513d",.52,.04,.12)
	h.stone("travertine","9d7657",.72,.02,.14)
	h.stone("soffit","87705e",.67,.02,.03)
	h.surface("opal","ffe2a1",.04,.26,4.6)
	h.surface("amber","ffbe67",.09,.24,3.8)
	h.surface("lagoon","b6ffff",.09,.23,5.6)
	for key in ["limestone","marble","onyx","concrete","black","travertine","soffit"]:
		var m=h.materials[key]
		m.set_shader_parameter("baths",{"black":3,"travertine":4,"onyx":5,"limestone":2}.get(key,1))
		m.set_shader_parameter("albedo_pbr",preload("res://art/pbr/concrete_wall_006_Diffuse.jpg"))
		m.set_shader_parameter("normal_pbr",preload("res://art/pbr/concrete_wall_006_nor_gl.jpg"))
		m.set_shader_parameter("arm_pbr",preload("res://art/pbr/concrete_wall_006_arm.jpg"))
		m.set_shader_parameter("span",2.32)
		m.set_shader_parameter("nero",false)
		m.set_shader_parameter("detail",.62)
		finishes.append(m)
	h.materials.concrete_side=h.materials.concrete
	h.surface("gilt","be9251",.74,.26)
	h.surface("fern","ffffff",0.,.54)
	h.materials.fern.vertex_color_use_as_albedo=true
	h.materials.fern.cull_mode=BaseMaterial3D.CULL_DISABLED
	meshes.fern=fern_mesh()
	var ring=CylinderMesh.new()
	ring.height=1.
	ring.radial_segments=40
	for key in ["ring_base","ring_cap","ring_gold"]:
		meshes[key]=ring
		h.materials[key]=h.materials[{"ring_base":"onyx","ring_cap":"marble","ring_gold":"gilt"}[key]]
	var hoop=TorusMesh.new()
	hoop.inner_radius=.59
	hoop.outer_radius=.72
	hoop.rings=6
	hoop.ring_segments=16
	meshes.filigree=hoop
	h.materials.filigree=h.materials.gilt
	water.setup(h,reflection,finishes)

func basin_at(p):
	return (absf(p.x)<3.2 and absf(p.z)<12.8) or (absf(absf(p.z)-7.2)<.8 and absf(p.x)<8.)

func deck(h,s,_xi,_zi):
	if s.p.y<-.3:
		s.wet=true
		h.part(s,Vector3.UP*(.165+BASIN+SURFACE),Vector3(1.6,1.,1.6),"water")
		return
	for inward in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if not basin_at(s.p+inward*1.6): continue
		var b=Basis(Vector3.UP,atan2(inward.x,inward.z))
		var rot=b.get_euler()
		var wall=h.section("roof",s.p+inward*.707-Vector3.UP*BASIN*.5,Vector3(1.6,BASIN-.33,.186),3.7,rot)
		h.depend(wall,[s.id])
		h.part(wall,Vector3.ZERO,wall.size,"onyx")
		h.part(wall,Vector3(0,-.331,.096),Vector3(1.597,.075,.026),"marble")
		h.part(s,inward*.65+Vector3.UP*.168,Vector3(1.596,.058,.32),"marble",rot)
		h.part(s,inward*.452+Vector3.UP*.168,Vector3(1.598,.017,.019),"bronze",rot)
		if absf(absf(s.p.x)-4.)<.01 and inward.x!=0. and (absf(absf(s.p.z)-8.8)<.01 or absf(absf(s.p.z)-2.4)<.01):
			var first=s.parts.size()
			h.part(s,inward*.833-Vector3.UP*.314,Vector3(.09,.255,.67),"bronze")
			h.part(s,inward*.881-Vector3.UP*.314,Vector3(.031,.163,.54),"lagoon")
			h.fittings.casing(s,first)
			h.lamp(s,inward*1.27-Vector3.UP*.216,Color("53f0ff"),4.6*h.theme_energy(),9.2,true)
			h.fixtures.back()[0].set_meta("caustic",true)
			# A second beam just above the lip lights the outer arcade.
			h.lamp(s,inward*1.27+Vector3.UP*.53,Color("55ddea"),2.32*h.theme_energy(),9.7,true)
			h.fixtures.back()[0].set_meta("caustic",true)
			var light=h.fixtures.back()[0]
			light.light_volumetric_fog_energy=.34
			light.light_specular=.38
			light.light_size=.094

func monolith(h,s):
	s.natural=true
	h.part(s,Vector3.ZERO,s.size,"concrete_side")
	var a=s.parts[0]
	h.batches.concrete_side[a[1]]=Transform3D(Basis.IDENTITY,Vector3.DOWN*40.)
	var mesh=MeshInstance3D.new()
	mesh.material_override=h.materials.concrete
	mesh.set_instance_shader_parameter("stone_origin",Vector4(s.p.x,s.p.y,s.p.z,1.))
	mesh.scale=s.size
	s.body.add_child(mesh)
	var panel={"node":mesh,"size":s.size,"origin":s.p,"natural":true,"core":true,"finish":"concrete_side","wear":0.,"loose":false,"sides":{},"grid":Vector3i(7,8,7),"voids":{},"fatigue":{}}
	a.append(panel)
	var masonry=h.structure_model.faces.masonry
	masonry.rebuild(panel)
	masonry.split(s)
	piers.append(s.id)

func stairs(h,side,end,landing=-1):
	var upper=landing>=0
	var width=2.27 if upper else 1.58
	var x=side*(7.34 if upper else 2.4)
	var start=16. if upper else 9.6
	var dz=-end if upper else end
	var count=4 if upper else 2
	var rise=(3.2 if upper else BASIN)/count
	var bottom=0. if upper else -BASIN
	var rot=Vector3.RIGHT*(-dz*atan(rise/1.6))
	var flight=[]
	for i in count:
		var mid=Vector3(x,bottom+rise*(i+.5),end*start+1.6*dz*(i+.5))
		var size=Vector3(width,.196,Vector2(1.6,rise).length())
		var s=h.section("roof",mid-Basis.from_euler(rot).y*.098,size,3.8,rot)
		flight.append(s.id)
		h.part(s,Vector3.ZERO,size,"onyx")
		var n=5 if upper else 4
		for k in n:
			var p=mid+Vector3(0,rise,1.6*dz)*((k+.5)/n-.5)
			h.tread(s,p,Vector3(width,rise/n-.004,1.6/n-.003),"marble")
			h.part(s,s.body.to_local(p+Vector3(0,rise/n*.5,-dz*.68/n)),Vector3(width-.031,.009,.039),"bronze",-rot)
		for edge in [-1,1]:
			var rail=mid+Vector3(edge*(width*.5-.057),.87,0)
			h.part(s,s.body.to_local(rail),Vector3(.055,.058,size.z+.009),"gilt")
			for k in 3:
				var pos=rail+Vector3(0.,rise,1.6*dz)*((k+.5)/3.-.5)-Vector3.UP*.44
				h.part(s,s.body.to_local(pos),Vector3(.032,.88,.032),"gilt",-rot)
		if not upper and i==1:
			h.part(s,s.body.to_local(mid+Vector3(0,-.081,-dz*.37)),Vector3(.91,.028,.052),"opal",-rot)
			h.lamp(s,s.body.to_local(mid+Vector3(0,.229,-dz*.34)),Color("88fffa"),.62,2.4)
	# Each half is carried from the nearest physical end. The void under
	# the upper steps cannot support them after the gallery edge fails.
	if not upper: landing=h.floor_below(Vector3(x,0.,end*(start+count*1.6+.8)))
	h.depend(h.sections[flight.front()],[h.floor_below(h.sections[flight.front()].p)])
	h.depend(h.sections[flight.back()],[landing])
	if upper:
		h.depend(h.sections[flight[1]],[flight.front()])
		h.depend(h.sections[flight[2]],[flight.back()])
	flights.append(flight)

func gallery(h,side):
	var landings={}
	for i in 12:
		var z=(i-5.5)*1.6
		var row=roundi(z/4.8)+3
		var s=h.section("roof",Vector3(7.42*side,3.07,z),Vector3(3.82,.26,1.6),4.3)
		h.depend(s,[piers[(row+(7 if side>0 else 0))*3+1]])
		h.part(s,Vector3.ZERO,s.size,"marble")
		galleries.append(s.id)
		if i==0: landings[-1]=s.id
		if i==11: landings[1]=s.id
		var a=Vector3(-1.83*side,0,0.)
		for j in 3:
			h.part(s,a-Vector3.UP*(.132+j*.093),Vector3(.33-j*.042,.088,1.599),"onyx" if j!=1 else "bronze")
		var rail=h.section("roof",s.p+a+Vector3.UP*.677,Vector3(.078,1.093,1.6),1.16)
		rail.thin=true
		h.depend(rail,[s.id])
		for y in [-.48,.382,.529]:
			h.part(rail,Vector3.UP*y,Vector3(.078,.047,1.6),"gilt")
		for j in 8:
			var off=Vector3(0.,-.04,(j-3.5)*.2)
			h.part(rail,off,Vector3(.025,.92,.025),"gilt")
			h.part(rail,off,Vector3(.044,.144,.044),"bronze")
			if j%2==1: h.part(rail,off+Vector3(0.,.236,-.099),Vector3(.016,.145,.145),"filigree",Vector3.BACK*PI*.5)
		if i%3==1:
			var p=Vector3(-side*1.37,.37,.0)
			h.part(s,p,Vector3(.63,.48,1.33),"onyx")
			h.part(s,p+Vector3.UP*.227,Vector3(.67,.077,1.365),"bronze")
			for k in 5:
				h.part(s,p+Vector3(0.,.254,(k-2)*.24),Vector3(.79+sin(k*3.)*.25,.82+.31*cos(i*7.+k),.73),"fern",Vector3(0,k*2.,side*.27))
		if i%3==0:
			lantern(h,s,Vector3(-1.72*side,1.54,-.74),true)
		if i%3==2:
			h.part(s,Vector3(.0,-.161,0.),Vector3(1.89,.038,.103),"amber")
			h.lamp(s,Vector3(.0,-.423,0.),Color("ffc781"),.97*h.theme_energy(),4.3)
	return landings

func fern_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in 16:
		var b=Basis(Vector3.UP,branch*2.4)
		var length=.42+.31*absf(sin(branch*8.))
		var reach=.53+.59*absf(cos(branch*5.))
		for k in 7:
			var pts=[]
			for t in [k/7.,(k+1)/7.]:
				var w=.009+.092*sin(t*PI)
				var rise=t*length*(2.-1.74*t)+.18*t*cos(branch*6.66)
				for x in [-1,0,1]:
					pts.append(b*Vector3(x*w,rise-.023*abs(x),t*reach))
			for j in [0,1,3,3,1,4,1,2,4,4,2,5]:
				st.set_color(Color(.23,.48,.21).lightened(.05*int(j%3==1)))
				st.add_vertex(pts[j])
	st.generate_normals()
	return st.commit()

func steer(actor,target):
	var p=actor.position
	if p.y>=-.06:
		if (p.y>.25 or target.y>2.9) and (actor.monster or actor.behaviour.role==0):
			return gallery_route(actor,target)
		return null
	if target.y<-.12: return null
	var end=1 if p.z>0 else -1
	var side=1 if p.x>0 else -1
	var goal=Vector3(2.4*side,p.y,end*13.53)
	if absf(p.x)>3.06: goal=Vector3(2.36*side,p.y,7.2*end)
	elif absf(p.x-2.4*side)>.53: goal.z=end*minf(9.1,absf(p.z))
	return p.direction_to(goal)

func gallery_route(a,target):
	var p=a.position
	var side=signf(target.x if target.y>2.9 else p.x)
	var up=target.y>2.9 and (p.y<.22 or target.x*p.x>0.)
	if p.y>3. and up:
		if p.distance_to(target)<1.25: return Vector3.ZERO
		return (Vector3(7.32*side,p.y,target.z)-p).normalized() if absf(target.z-p.z)>1. else ((target-p)*Vector3(1.,0.,1.)).normalized()
	if not up: side=signf(p.x)
	var end=1 if p.z>=0. else -1
	var index=(4 if side>0. else 0)+(2 if end>0 else 0)+1
	var sections=a.game.hall.sections
	if not flights[index].all(func(id):return sections.has(id)):
		if not flights[index+(2 if end<0 else -2)].all(func(id):return sections.has(id)): return null
		end=-end
	var foot=Vector3(7.34*side,0.,end*16.75)
	if p.y<.22 and (absf(p.x-foot.x)>.74 or absf(p.z-foot.z)>1.32):
		if a.path_cd<=0.:
			a.waypoint=a.game.next_point(p,foot)
			a.path_cd=.24
		return ((a.waypoint-p)*Vector3(1.,0.,1.)).normalized()
	var goal=Vector3(foot.x,p.y,end*(9.03 if up else 16.8))
	return p.direction_to(goal)


func build(h):
	for side in [-1,1]:
		for row in ROWS.size():
			var center=Vector3(4.8*side,0.,ROWS[row])
			var prev=h.floor_below(center+Vector3(.31,0.,.31))
			for j in 3:
				var s=h.section("pillar",center+Vector3.UP*(.8+1.6*j),Vector3(1.29,1.6,1.29),5.)
				h.depend(s,[prev])
				prev=s.id
				monolith(h,s)
				if j!=1:
					var up=1. if j==2 else -1.
					for tier in 5:
						var w=[1.54,1.48,1.39,1.34,1.36][tier]
						h.part(s,Vector3(0,up*(.756-.089*tier),0),Vector3(w,.088,w),"ring_base" if tier in [0,2] else "ring_cap")
					h.part(s,Vector3.UP*up*.355,Vector3(1.31,.026,1.31),"ring_gold")
				if j==0: lantern(h,s,Vector3(0,.02,.78),row%2==1)
				if j==2 and row%2==0:
					var off=Vector3(-side*.91,.15,0)
					h.part(s,off,Vector3(.095,.064,.43),"amber")
					h.lamp(s,off+Vector3(-side*.32,.4,0),Color("ffb265"),2.73*h.theme_energy(),6.2)
			h.columns[Vector2i(side,row)]=prev
	# Each rib is supported from its ends. Coursed brick spans between ribs.
	for row in ROWS.size():
		var pair=[h.columns[Vector2i(-1,row)],h.columns[Vector2i(1,row)]]
		ribs.append(arch(h,Vector3(0,4.8,ROWS[row]),4.8,21,.58,.68,0.,pair,true))
		for side in [-1,1]:
			if row>0:
				arch(h,Vector3(4.8*side,4.8,ROWS[row]-2.4),2.4,13,.83,.43,PI*.5,[h.columns[Vector2i(side,row)],h.columns[Vector2i(side,row-1)]],false)
	for bay in range(-1,ROWS.size()):
		var z=-12.+bay*4.8
		for i in 21:
			var angle=((i+.5)/21.-.5)*PI
			var p=Vector3(5.35*sin(angle),4.8+5.35*cos(angle),z)
			var dim=Vector3(.81,.51,4.79)
			# Raise the springing over the balcony. The two outer strips
			# become cornices, leaving the full lateral arch open.
			if i in [0,20,1,19]:
				var lower=i==0 or i==20
				p=Vector3(signf(p.x)*(5.45 if lower else 5.19),6.86 if lower else 6.61,z)
				dim=Vector3(.55,.17,4.79) if lower else Vector3(.32,.23,4.79)
				angle=0.
			var s=h.section("roof",p,dim,3.1,Vector3(0,0,-angle))
			h.part(s,Vector3.ZERO,dim,"travertine")
			var rests=[]
			if bay>=0: rests.append(ribs[bay][i])
			if bay+1<ROWS.size(): rests.append(ribs[bay+1][i])
			h.depend(s,rests)
			crowns.append(s.id)
	enclose(h)
	for side in [-1,1]:
		var landings=gallery(h,side)
		for end in [-1,1]:
			stairs(h,side,end)
			stairs(h,side,end,landings[end])
			spring(h,side,end)

func arch(h,base,r,count,width,depth,yaw,pair,main):
	var ids=[]
	var frame=Basis(Vector3.UP,yaw)
	for i in count:
		var angle=((i+.5)/count-.5)*PI
		var b=frame*Basis(Vector3.BACK,-angle)
		var center=base+b.y*r
		var span=2.*(r-depth*.48)*tan(.5*PI/count)
		var dim=Vector3(span,depth,width)
		var s=h.section("roof",center,dim,2.05,b.get_euler())
		# Three stepped courses follow the changing radius of the voussoir.
		for band in 3:
			var y=depth*(band-1)/3.
			var size=Vector3(2.*(r+y-depth*.14)*tan(.5*PI/count)-.006,depth*.34,width*(1.09 if band!=1 else 1.))
			h.part(s,Vector3.UP*y,size,"onyx" if band==0 else "limestone")
		for face in [-1,1]:
			h.part(s,Vector3(0,.01,face*width*.53),Vector3(span*.94,depth*.59,.06),"marble")
		if i==count/2 and main:
			h.part(s,Vector3.DOWN*.15,dim*Vector3(.76,1.19,1.28),"marble")
		ids.append(s.id)
	for i in count:
		var anchors=[]
		if i<=count/2: anchors.append(ids[i-1] if i>0 else pair[0])
		if i>=count/2: anchors.append(ids[i+1] if i+1<count else pair[1])
		h.depend(h.sections[ids[i]],anchors)
	return ids

func lantern(h,s,off,lit):
	var start=s.parts.size()
	for sign_y in [-1.,1.]:
		h.part(s,off+Vector3.UP*sign_y*.235,Vector3(.273,.072,.273),"bronze")
		h.part(s,off+Vector3.UP*sign_y*.29,Vector3(.184,.046,.184),"iron")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			h.part(s,off+Vector3(.108*x,0,.108*z),Vector3(.014,.434,.014),"bronze")
	h.part(s,off,Vector3(.198,.4,.198),"opal")
	h.fittings.casing(s,start)
	h.lamp(s,off+Vector3.BACK*.23,Color("ffc181") if h.theme!=2 else Color("ef5341"),(2.46 if lit else 1.18)*h.theme_energy(),4.9)

func enclose(h):
	for side in [-1,1]:
		for i in 12:
			var z=(i-5.5)*3.2
			var prev=h.floor_below(Vector3(9.*side,0,z))
			for j in 5:
				var s=h.section("bay",Vector3(9.54*side,.8+j*1.6,z),Vector3(3.2,1.6,.41),4.,Vector3(0,-side*PI*.5,0))
				h.depend(s,[prev])
				prev=s.id
				h.part(s,Vector3(0,0,-.05),Vector3(3.19,1.597,.298),"concrete_side")
				for k in [-1.,1.]:
					h.part(s,Vector3(.797*k,0,.17),Vector3(1.586,1.586,.075),"limestone")
					h.part(s,Vector3(k*1.48,0,.28),Vector3(.25,1.6,.29),"onyx")
				if j==1 and i%2==0 and absf(absf(z)-8.)>.1: lantern(h,s,Vector3(0,-.41,.4),true)
				if j in [0,3]:
					h.part(s,Vector3(0,-.63,.32),Vector3(3.2,.25,.36),"marble")
			var roof=h.section("roof",Vector3(side*7.28,7.63,z),Vector3(4.42,.46,3.197),3.)
			h.part(roof,Vector3.ZERO,roof.size,"travertine")
			h.depend(roof,[prev])
			var screen=h.section("wall",Vector3(5.09*side,7.17,z),Vector3(3.2,1.285,.48),3.7,Vector3(0,-side*PI*.5,0))
			h.part(screen,Vector3.ZERO,screen.size,"concrete_side")
			h.part(screen,Vector3(0,0,.258),Vector3(3.18,1.279,.062),"limestone")
			h.depend(screen,[roof.id])
		for i in 12:
			var x=(i-5.5)*1.6
			var prev=h.floor_below(Vector3(x,0,18.55*side))
			for j in (7 if absf(x)<5. else 5):
				var door=absf(x)<1.6 and j<2 and side<0
				var s=h.section("lift" if door else "wall",Vector3(x,.8+j*1.6,side*19.17),Vector3(1.6,1.6,.44),7. if door else 4.,Vector3(0,PI if side>0 else 0.,0))
				h.depend(s,[prev])
				prev=s.id
				if door:
					h.doors.append(s.id)
					h.part(s,Vector3.ZERO,Vector3(1.59,1.59,.435),"bronze")
					for flute in range(-4,5): h.part(s,Vector3(.164*flute,0,.218),Vector3(.018,1.575,.023),"iron")
					continue
				h.clad_wall(s,"limestone")
				if j==1 and absf(x)>1.6 and absf(x)<3.: lantern(h,s,Vector3(0,-.43,.46),true)
				if j==3 and i==(5 if side<0 else 6):
					rosette(h,s,Vector3(.8,.19,.346))
				if j==2 and i==(5 if side<0 else 6):
					var cen=.8
					h.sign_at(s,"T H E R M A",Vector3(cen,.36,.25),.29,Color("ffe7ba"))
					h.part(s,Vector3(cen,-.37,.282),Vector3(1.9,.05,.058),"amber")
					h.lamp(s,Vector3(cen,.12,1.),Color("ffc17c"),5.25*h.theme_energy(),5.)
				if absf(x)>1.61 and absf(x)<3.:
					h.part(s,Vector3(-signf(x)*.56,0,.31),Vector3(.34,1.6,.42),"onyx")

# Four bronze waterfall lips. A detached lip loses both its curtain
# and the circular disturbance on the water below it.
func spring(h,side,end):
	var p=Vector3(8.15*side,.96,7.2*end)
	var s=h.section("roof",p,Vector3(.34,1.92,1.32),2.6)
	h.depend(s,[h.floor_below(p)])
	h.part(s,Vector3.ZERO,s.size,"onyx")
	for edge in [-1,1]:
		h.part(s,Vector3(-.171*side,0.,edge*.525),Vector3(.1,1.925,.045),"bronze")
	h.part(s,Vector3(-.281*side,.566,0.),Vector3(.39,.091,.8),"bronze")
	h.part(s,Vector3(-.201*side,.362,0.),Vector3(.06,.069,.621),"opal")
	h.lamp(s,Vector3(-.75*side,.14,0.),Color("68f6fc"),2.34,3.8)
	var cascade=MeshInstance3D.new()
	cascade.mesh=water.fall_mesh
	cascade.material_override=water.fall_mat
	cascade.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	cascade.position=Vector3(-.461*side,.528,0.)
	cascade.rotation.y=-PI*.5*side
	cascade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.body.add_child(cascade)
	water.sources.append(s.id)
	water.dirty=true

func rosette(h,s,center):
	# A carved sun above the end entrances. Each part belongs to the host.
	var tr=Vector3.RIGHT*PI*.5
	h.part(s,center,Vector3(1.88,.18,1.88),"ring_base",tr)
	for r in [1.28,1.04,.47]:
		h.part(s,center+Vector3.BACK*.105,Vector3(r,.098,r),"filigree",tr)
	for i in 16:
		var b=Basis(Vector3.BACK,i*TAU/16.)
		var offset=b*Vector3(0.,.533,.134)
		h.part(s,center+offset,Vector3(.034,.65,.063),"gilt",b.get_euler())
		h.part(s,center+offset,Vector3(.162,.049,.294),"filigree",(b*Basis(Vector3.RIGHT,PI*.5)).get_euler())
	h.part(s,center+Vector3.BACK*.154,Vector3(.277,.128,.277),"ring_gold",tr)
	h.part(s,center+Vector3.BACK*.227,Vector3(.09,.09,.055),"amber")
	h.lamp(s,center+Vector3.BACK*.85,Color("ffb365"),2.64,4.1)
