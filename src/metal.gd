extends RefCounted
## Model a bent sheet around a local indentation. Only contacted parts are
## promoted from the static instance buffer. The bore is open on both sides.
var count=0
var perforations=0
var finishes={}
var dark=StandardMaterial3D.new()

func _init():
	dark.albedo_color=Color("090d0d")
	dark.roughness=.83
	dark.cull_mode=BaseMaterial3D.CULL_DISABLED

func finish(key):
	if finishes.has(key): return finishes[key]
	var m=ShaderMaterial.new()
	m.shader=preload("res://shaders/bent.gdshader")
	m.set_shader_parameter("finish",preload("res://art/pbr/metal_plate_03_Diffuse.jpg"))
	m.set_shader_parameter("arm",preload("res://art/pbr/metal_plate_03_arm.jpg"))
	m.set_shader_parameter("paint",Color("b89766") if key in ["bronze","ribbed"] else Color("84918f") if key=="alloy" else Color("434d4b"))
	m.set_shader_parameter("ribbed",key=="ribbed")
	m.set_shader_parameter("emboss",preload("res://art/pbr/metal_plate_03_nor_gl.jpg"))
	finishes[key]=m
	return m

func impact(h,s,p,n,energy,scatter):
	var normal=Vector3.BACK if s.kind=="lift" else s.body.basis.transposed()*n
	if not s.has("metal"):
		var axis=normal.abs().max_axis_index()
		var out=Vector3.ZERO
		out[axis]=signf(normal[axis])
		var u=Vector3.ZERO
		u[(axis+1)%3]=1.
		var v=out.cross(u)
		if absf(s.size.dot(u))<absf(s.size.dot(v)):
			u=v
			v=out.cross(u)
		var basis=Basis(u,v,out)
		var shape=(basis.transposed()*s.size).abs()
		var vis=MeshInstance3D.new()
		s.body.add_child(vis)
		s.metal={"node":vis,"size":shape,"basis":basis,"marks":[],"wear":0.}
		for part in s.parts: h.hide_part(part)
		count+=1
	var panel=s.metal
	var point=panel.basis.transposed()*s.body.to_local(p)
	var dim=Vector2(panel.size.x,panel.size.y)
	var center=Vector2(point.x,point.y).clamp(-dim*.5,dim*.5)
	var strength=clampf(sqrt(energy),.61,1.66)
	panel.wear+=strength*(.21 if scatter else 1.)
	if s.kind=="lift":
		dent_door(s,center,strength,scatter,h.layout)
		h.game.effects.metal_contact(p,n)
		h.game.sound.surface("iron",p,strength,scatter,h.clock)
		if h.clock-panel.get("flex_at",-1.)>.075:
			panel.flex_at=h.clock
			h.game.sound.at("flex%d"%int(s.p.x>0.),p,-.5,.87 if h.game.player.slow else 1.,true)
		return h.structure_model.erode(s,p,strength*(.13 if scatter else .78))
	var through=panel.wear>=1.55 or energy>2.
	var radius=minf(dim.y*.29,.051*strength)
	if through: perforations+=1
	if panel.marks.size()<12:
		panel.marks.append([center,radius,through,strength])
		rebuild(s)
	h.game.effects.metal_contact(p,n)
	h.game.sound.surface("iron",p,strength,scatter,h.clock)
	return panel.wear>=(2.76 if s.kind=="trim" else 5.2)

func rebuild(s):
	var panel=s.metal
	var half=Vector2(panel.size.x,panel.size.y)*.5
	var z=panel.size.z*.5
	var u_count=clampi(ceili(half.x*18.),6,41)
	var v_count=clampi(ceili(half.y*18.),3,24)
	var sites=PackedVector2Array()
	for i in u_count: sites.append(Vector2(half.x*(-1.+2.*i/u_count),-half.y))
	for j in v_count: sites.append(Vector2(half.x,half.y*(-1.+2.*j/v_count)))
	for i in u_count: sites.append(Vector2(half.x*(1.-2.*i/u_count),half.y))
	for j in v_count: sites.append(Vector2(-half.x,half.y*(1.-2.*j/v_count)))
	for j in range(1,v_count):
		for i in range(1,u_count):
			var q=half*Vector2(2.*i/u_count-1.,2.*j/v_count-1.)
			var free=true
			for mark in panel.marks:
				if q.distance_to(mark[0])<mark[1]*2.2: free=false
			if free: sites.append(q)
	for mark in panel.marks:
		for i in 22:
			for ring in [1.,1.27,1.58,2.04,2.7]:
				var angle=TAU*i/22.
				var q=mark[0]+Vector2.from_angle(angle)*mark[1]*ring*(1.+.129*sin(i*7.942))
				if q.abs().x<half.x-.001 and q.abs().y<half.y-.001: sites.append(q)
		if not mark[2] and mark[0].abs().x<half.x-.001 and mark[0].abs().y<half.y-.001: sites.append(mark[0])
	var tri=Geometry2D.triangulate_delaunay(sites)
	var front=PackedVector3Array()
	var back=PackedVector3Array()
	var tint=PackedColorArray()
	for q in sites:
		var bent=0.
		var crater=0.
		var wear=0.
		for mark in panel.marks:
			var r=q.distance_to(mark[0])/mark[1]
			var edge=1.-pow(absf(q.x/half.x),4.)
			bent+=exp(-absf(q.x-mark[0].x)/.24)*minf(.084,half.x*.18)*mark[3]*edge
			crater+=exp(-r*r*.61)*minf(z*1.38,.054)*mark[3]
			wear+=exp(-pow((r-1.22)*3.1,2.))
		front.append(panel.basis*Vector3(q.x,q.y,z-bent-minf(z*1.48,crater)))
		back.append(panel.basis*Vector3(q.x,q.y,-z-bent-.18*crater))
		tint.append(Color(minf(1.,wear),0.,0.,1.))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(finish(s.parts[0][0]))
	st.set_smooth_group(0)
	var shell=PackedVector3Array()
	var rim={}
	for k in range(0,tri.size(),3):
		var a=tri[k]
		var b=tri[k+1]
		var c=tri[k+2]
		var mid=(sites[a]+sites[b]+sites[c])/3.
		var hole=false
		for mark in panel.marks:
			if mark[2] and mid.distance_to(mark[0])<mark[1]: hole=true
		if hole: continue
		if (sites[b]-sites[a]).cross(sites[c]-sites[a])<0.:
			var tmp=b
			b=c
			c=tmp
		for e in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
			var inv=Vector2i(e.y,e.x)
			if rim.has(inv): rim.erase(inv)
			else: rim[e]=true
		for layer in 2:
			for id in ([a,c,b] if layer==0 else [a,b,c]):
				var vert=front[id] if layer==0 else back[id]
				st.set_color(tint[id])
				st.set_uv(sites[id]/1.24)
				st.add_vertex(vert)
				shell.append(vert)
	if shell.is_empty(): return
	st.generate_normals()
	var mesh=st.commit()
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(dark)
	st.set_smooth_group(-1)
	for e in rim:
		for v in [front[e.x],front[e.y],back[e.x],back[e.x],front[e.y],back[e.y]]:
			st.add_vertex(v)
			shell.append(v)
	st.generate_normals()
	st.commit(mesh)
	panel.node.mesh=mesh
	var shape=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(shell)
	s.body.get_child(0).shape=shape

# The maps use square sliding door leaves. Keep the original rigid collision
# envelope. Deformation stays local to the moving face and cannot open a hole.
const GRID=72
const STRIDE=GRID+1
func dent_door(s,center,strength,scatter,layout):
	var panel=s.metal
	var size=Vector2(s.size.x-.009,s.size.y-.007)
	var step=size/GRID
	if not panel.has("sheet"):
		var sheet=[]
		sheet.resize(Mesh.ARRAY_MAX)
		var vertices=PackedVector3Array()
		var uv=PackedVector2Array()
		var colors=PackedColorArray()
		var normals=PackedVector3Array()
		var indices=PackedInt32Array()
		var face=.2685 if layout==0 else .2175
		panel.face=face
		for j in STRIDE:
			for i in STRIDE:
				var p=Vector2(i,j)*step-size*.5
				vertices.append(Vector3(p.x,p.y,face))
				colors.append(Color(0,0,p.x/1.6+.5,1))
				uv.append((Vector2(s.p.x,s.p.y)+p)/1.24)
				normals.append(Vector3.BACK)
				if i<GRID and j<GRID:
					var v=i+j*STRIDE
					indices.append_array(PackedInt32Array([v,v+STRIDE,v+1,v+1,v+STRIDE,v+STRIDE+1]))
		sheet[Mesh.ARRAY_VERTEX]=vertices
		sheet[Mesh.ARRAY_TEX_UV]=uv
		sheet[Mesh.ARRAY_COLOR]=colors
		sheet[Mesh.ARRAY_NORMAL]=normals
		sheet[Mesh.ARRAY_INDEX]=indices
		panel.sheet=sheet
		# A recessed dark backing closes the edge silhouette as the doors slide.
		var back=MeshInstance3D.new()
		back.mesh=BoxMesh.new()
		back.mesh.size=Vector3(size.x,size.y,.29)
		back.position.z=-.074
		back.material_override=dark
		s.body.add_child(back)
	var radius=(.123+.023*strength)*(.64 if scatter else 1.)
	var bounds=Vector2.ONE*radius*1.35
	var lo=Vector2i(((center-bounds+size*.5)/step).floor()).max(Vector2i.ZERO)
	var hi=Vector2i(((center+bounds+size*.5)/step).ceil()).min(Vector2i(GRID,GRID))
	var verts=panel.sheet[Mesh.ARRAY_VERTEX]
	var tint=panel.sheet[Mesh.ARRAY_COLOR]
	var normals=panel.sheet[Mesh.ARRAY_NORMAL]
	var face=panel.face
	var depth=(.031+.011*strength)*(.48 if scatter else 1.)
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var k=x+y*STRIDE
			var d=Vector2(verts[k].x,verts[k].y)-center
			var a=d.angle()
			var r=d.length()/radius*(1.+.043*cos(3.*a+center.y*31.)+.032*sin(7.*a))
			if r>1.3: continue
			var bowl=pow(maxf(0.,1.-r*r),1.6)+.33*exp(-r*r*39.)
			var lip=exp(-pow((r-.91)*7.,2.))
			var fold=sin(a*8.+r*3.)*exp(-pow((r-.65)*4.,2.))
			var push=depth*(bowl-.137*lip+.046*fold)
			verts[k].z=clampf(verts[k].z-push,face-.103,face+.012)
			tint[k].r=maxf(tint[k].r,.32*lip+.78*exp(-pow((r-.24)*9.,2.)))
			tint[k].g=clampf((face-verts[k].z)/.086,0.,1.)
	for y in range(maxi(0,lo.y-1),mini(GRID,hi.y+1)+1):
		for x in range(maxi(0,lo.x-1),mini(GRID,hi.x+1)+1):
			var k=x+y*STRIDE
			var dx=verts[k+int(x<GRID)]-verts[k-int(x>0)]
			var dy=verts[k+STRIDE*int(y<GRID)]-verts[k-STRIDE*int(y>0)]
			normals[k]=dx.cross(dy).normalized()
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,panel.sheet)
	mesh.surface_set_material(0,finish("ribbed" if layout!=0 else "slate"))
	panel.node.mesh=mesh
	panel.last_radius=radius
	panel.last_center=center
