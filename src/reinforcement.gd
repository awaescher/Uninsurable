extends RefCounted
## Recessed rough concrete and ribbed steel. The front layer masks this mesh
## until a real opening is present, in both the primary and reflected views.
var mesh
var finish
var aggregate_mesh:ArrayMesh
var steel_source:Array
var shadow_rod:ArrayMesh
var st
var rng=RandomNumberGenerator.new()
func _init():
	rng.seed=9942
	finish=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.metallic=.61
	finish.roughness=.47
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.normal_enabled=true
	finish.normal_texture=preload("res://art/pbr/metal_plate_03_nor_gl.jpg")
	finish.normal_scale=.36
	build()

# Colour passes keep every normal, UV seam and steel rib. For the
# shadow pass weld identical positions only, without simplifying faces.
func weld_depth(data:Array):
	var source=ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var depth=SurfaceTool.new()
	depth.begin(Mesh.PRIMITIVE_TRIANGLES)
	if data[Mesh.ARRAY_INDEX]!=null:
		for i in data[Mesh.ARRAY_INDEX]: depth.add_vertex(vertices[i])
	else:
		for point in vertices: depth.add_vertex(point)
	depth.index()
	source.shadow_mesh=depth.commit()
	return source

# Embedded aggregate has shorter, uneven cleavage planes than falling
# panel corners. Keep the same twelve triangles per grain in both engines.
func gravel():
	if aggregate_mesh: return aggregate_mesh
	var band=PackedVector3Array([
		Vector3(.51,.06,-.02),Vector3(.34,-.03,.29),Vector3(-.23,-.09,.39),
		Vector3(-.47,.05,.1),Vector3(-.36,.1,-.28),Vector3(.17,-.05,-.4)])
	var high=Vector3(-.13,.37,-.08)
	var low=Vector3(.18,-.36,.13)
	var shape=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_smooth_group(-1)
	for i in band.size():
		var a=band[i]
		var b=band[(i+1)%band.size()]
		for p in [high,a,b,low,b,a]: shape.add_vertex(p)
	shape.generate_normals()
	aggregate_mesh=weld_depth(shape.commit_to_arrays())
	return aggregate_mesh

func add_to(h,s):
	if s.get("cage",false): return
	s.cage=true
	s.steel_rest=[]
	s.grain_pos=PackedVector3Array()
	var depth=.465 if h.fitout else .58 if h.spa else (.753 if h.layout==1 else 1.)
	for a in s.parts:
		if a[0]!="concrete_side": continue
		var m=a[2]
		m.basis=m.basis.orthonormalized().scaled_local(Vector3(1.47*depth,1.591,1.47*depth))
		a[2]=m
		h.batches[a[0]].set_instance_transform(a[1],m)
	var vis=MultiMeshInstance3D.new()
	vis.multimesh=MultiMesh.new()
	vis.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	vis.multimesh.mesh=mesh
	vis.multimesh.instance_count=16
	vis.material_override=finish
	var k=0
	for side in 4:
		var rot=Basis(Vector3.UP,side*PI*.5)
		for x in [-.48,.48]:
			s.steel_rest.append(Transform3D(rot,rot*Vector3(x,0.,.812)))
			vis.multimesh.set_instance_transform(k,s.steel_rest.back())
			k+=1
		for y in [-.36,.34]:
			var across=rot*Basis(Vector3.BACK,PI*.5)
			s.steel_rest.append(Transform3D(across.scaled_local(Vector3(.61,1.05,.61)),rot*Vector3(0.,y,.838)))
			vis.multimesh.set_instance_transform(k,s.steel_rest.back())
			k+=1
	vis.scale=Vector3(depth,1.,depth)
	s.body.add_child(vis)
	s.steel=vis
	shadow_for(vis,s.steel_rest)
	# Aggregate islands at the back of the cavity break the otherwise flat plane.
	var debris=MultiMeshInstance3D.new()
	debris.multimesh=MultiMesh.new()
	debris.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	debris.multimesh.mesh=gravel()
	debris.multimesh.instance_count=4*210
	debris.material_override=h.materials.rubble
	for side in 4:
		var b=Basis(Vector3.UP,side*PI*.5)
		for i in 210:
			var size=rng.randf()
			var scale=.021+.082*size*size
			# Bury the center inside the concrete. Chips used to float
			# outside the exposed face, even over intact sections.
			var inset=scale*rng.randf_range(.036,.264)
			var pos=b*Vector3(rng.randf_range(-.726,.726),rng.randf_range(-.738,.738),.735-inset)
			var rot=Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf())*PI)
			s.grain_pos.append(pos)
			debris.multimesh.set_instance_transform(side*210+i,Transform3D(rot.scaled_local(Vector3(1.,.67+.27*size,1.1-.33*size)*scale),pos))
	debris.scale=Vector3(depth,1.,depth)
	s.body.add_child(debris)
	s.aggregate=debris

func build():
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	rod(Vector3(0,-.8,0),Vector3(0,.8,0),.022)
	st.generate_normals()
	st.index()
	steel_source=st.commit_to_arrays()
	mesh=weld_depth(steel_source)
	st=null
	# A bar has an octagonal core. The 26 raised ribs stay in the camera
	# meshes. A second mesh only for the shadow atlas uses the mean radius.
	var depth=SurfaceTool.new()
	depth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for k in [0,2,1,1,2,3]:
			var angle=(i+k%2)*TAU/8.
			var radius=.022*(1.+.14*.17)
			depth.add_vertex(Vector3(-cos(angle)*radius,-.8 if k<2 else .8,sin(angle)*radius))
	depth.index()
	shadow_rod=depth.commit()

func shadow_for(cage,poses):
	var shadow=MultiMeshInstance3D.new()
	var grid=MultiMesh.new()
	grid.transform_format=MultiMesh.TRANSFORM_3D
	grid.mesh=shadow_rod
	grid.instance_count=poses.size()
	for i in poses.size(): grid.set_instance_transform(i,poses[i])
	shadow.multimesh=grid
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	cage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cage.set_meta("shadow_grid",grid)
	cage.add_child(shadow)

func rod(a,b,r):
	var axis=a.direction_to(b)
	var vx=axis.cross(Vector3.BACK if abs(axis.z)<.7 else Vector3.UP).normalized()
	var vy=axis.cross(vx)
	var spans=roundi(a.distance_to(b)/.061)
	var rings=[]
	for i in spans:
		for d in [0.,.14,.28]: rings.append([float(i+d)/spans,r*(1.17 if d==.14 else 1.)])
	rings.append([1.,r])
	var metal=Color("64584d").lerp(Color("373a38"),rng.randf())
	for j in range(1,rings.size()):
		for i in 8:
			for k in [0,2,1,1,2,3]:
				var ring=rings[j-1+int(k/2)]
				var angle=(i+k%2)*TAU/8.
				var direction=vx*cos(angle)+vy*sin(angle)
				st.set_color(metal.lightened(.19) if ring[1]>r else metal)
				st.set_uv(Vector2((i+k%2)/8.,ring[0]*2.))
				st.add_vertex(a.lerp(b,ring[0])+direction*ring[1])

func add_wall(h,s):
	if s.get("cage",false): return
	s.cage=true
	s.steel_rest=[]
	s.grain_pos=PackedVector3Array()
	var rods=MultiMeshInstance3D.new()
	var grid=MultiMesh.new()
	grid.transform_format=MultiMesh.TRANSFORM_3D
	grid.mesh=mesh
	grid.instance_count=7
	for i in 5:
		s.steel_rest.append(Transform3D(Basis.from_scale(Vector3(.76,.994,.76)),Vector3((i-2)*.644,0.,.109)))
		grid.set_instance_transform(i,s.steel_rest.back())
	for j in 2:
		var rot=Basis(Vector3.BACK,PI*.5).scaled_local(Vector3(.49,1.98,.49))
		s.steel_rest.append(Transform3D(rot,Vector3(0.,-.36+j*.72,.134)))
		grid.set_instance_transform(5+j,s.steel_rest.back())
	rods.multimesh=grid
	rods.material_override=finish
	var thickness=s.size.z if s.size.z<s.size.x else s.size.x
	if s.size.z>s.size.x: rods.rotation.y=-PI*.5
	rods.scale.x=maxf(s.size.x,s.size.z)/3.2
	rods.position=rods.basis.z.normalized()*(.56 if thickness>.43 and s.has("shapes") and s.shapes.size()>2 else .0)
	s.body.add_child(rods)
	s.steel=rods
	shadow_for(rods,s.steel_rest)
	var aggregate=MultiMeshInstance3D.new()
	var grit=MultiMesh.new()
	grit.transform_format=MultiMesh.TRANSFORM_3D
	grit.mesh=gravel()
	grit.instance_count=195
	for i in grit.instance_count:
		var r=rng.randf_range(.017,.077)
		var rot=Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf())*PI)
		s.grain_pos.append(Vector3(rng.randf_range(-1.557,1.557),rng.randf_range(-.762,.762),.082))
		grit.set_instance_transform(i,Transform3D(rot.scaled(Vector3.ONE*r),s.grain_pos[i]))
	aggregate.multimesh=grit
	aggregate.material_override=h.materials.rubble
	aggregate.transform=rods.transform
	s.body.add_child(aggregate)
	s.aggregate=aggregate

func bend_profile(y:float,center:float)->float:
	return (1.-smoothstep(.0,.44,absf(y-center)))*(1.-smoothstep(.57,.8,absf(y)))

# Bend a touched bar once. Unaffected steel remains in the same GPU batch.
var bends=0
func reveal(s,point,n):
	if not s.has("steel"): return
	var grains=s.aggregate
	var contact=grains.to_local(point)
	for i in grains.multimesh.instance_count:
		if contact.distance_squared_to(s.grain_pos[i])<.097:
			s.grain_pos[i]=Vector3(0.,-50.,0.)
			grains.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3.ZERO))
	var cage=s.steel
	var grid=cage.multimesh
	if not s.has("bent"): s.bent={}
	var target=-1
	var best=.157
	var transform=Transform3D.IDENTITY
	for i in grid.instance_count:
		if s.bent.has(i): continue
		var candidate=cage.global_transform*s.steel_rest[i]
		var a=candidate*Vector3(0.,-.8,0.)
		var b=candidate*Vector3(0.,.8,0.)
		var d=Geometry3D.get_closest_point_to_segment(point,a,b).distance_squared_to(point)
		if d<best:
			best=d
			target=i
			transform=candidate
	if target<0: return
	var center=(transform.affine_inverse()*point).y
	var offset:Vector3=transform.basis.inverse()*(-n.normalized()*.122+Vector3.DOWN*.026)
	offset.y=0. # Deflect across the bar without stretching the ribs along its axis.
	# The outer array's duplicate still shares every packed channel with
	# the straight template used by all other rods in this room.
	var data=steel_source.duplicate()
	var positions:PackedVector3Array=data[Mesh.ARRAY_VERTEX].duplicate()
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL].duplicate()
	var y=INF
	var inward=0.
	var slope=0.
	for i in positions.size():
		var v=positions[i]
		if v.y!=y:
			y=v.y
			inward=bend_profile(y,center)
			if inward>0.: slope=(bend_profile(y+.001,center)-bend_profile(y-.001,center))/.002
		if inward<=0.: continue
		positions[i]=v+offset*inward
		# Inverse transpose of the local shear keeps the highlights on the bend.
		var normal=normals[i]
		normal.y-=normal.dot(offset)*slope
		normals[i]=normal.normalized()
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	var bent=MeshInstance3D.new()
	bent.mesh=ArrayMesh.new()
	bent.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	bent.material_override=finish
	bent.transform=s.steel_rest[target]
	cage.add_child(bent)
	# The bent replacement now owns both its silhouette and its shadow.
	var hidden=Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3.ZERO)
	grid.set_instance_transform(target,hidden)
	cage.get_meta("shadow_grid").set_instance_transform(target,hidden)
	s.bent[target]=true
	bends+=1
