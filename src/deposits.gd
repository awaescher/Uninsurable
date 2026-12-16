extends Node3D
## Static instances by support tile, with a loose-stone height field. Only a
## changing heap needs work. No individual sleeping rigid bodies for grit.
const PAGE=256
const CELL=.1
const NEIGHBORS=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,
	Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]
var pages={}
var by_tile={}
var by_cell={}
var dirty_cells={}
var jobs=[]
var covers={}
var coarse_mesh
var coarse_count=0
var rock_count=0
var use_lod=true
var fx_owner
# A slot moves between compact MultiMeshes. Never keep a reference to
# the batch here, so clearing the level also releases the GPU resources.
class Grain:
	var pose:Transform3D
	var cell:Vector2i
	var lift:float
	var extent:float
	var mat:String
	var batch:Vector3i
	var slot:int
	var low=false
var heights={}
var count=0
var rng=RandomNumberGenerator.new()
var pending={}
var surfaces={}
var refresh=0.
var gravel_mesh
var faceted_mesh:ArrayMesh

func _init(): rng.seed=8764

# Cheap asymmetric rock with a bevelled shoulder. Its face normals stay
# flat so the individual grains still catch light when they overlap.
func stone_mesh():
	if gravel_mesh: return gravel_mesh
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings=[]
	for y in [-.42,.09,.41]:
		var ring=[]
		for i in 6:
			var a=TAU*i/6.+y*.21
			var r=(.52 if y==.09 else .38)+.083*sin(i*31.83+y*17.)
			ring.append(Vector3(cos(a)*r+.16*y,y+sin(a*3.1+y*13.)*.087,sin(a)*r))
		rings.append(ring)
	for i in 6:
		var j=(i+1)%6
		for k in 2:
			var lo=rings[k]
			var hi=rings[k+1]
			for point in [lo[i],lo[j],hi[j],lo[i],hi[j],hi[i]]: st.add_vertex(point)
		for point in [rings[2][i],rings[2][j],Vector3(-.02,.52,.06),rings[0][j],rings[0][i],Vector3(.06,-.47,.0)]:
			st.add_vertex(point)
	st.generate_normals()
	var data=st.commit_to_arrays()
	gravel_mesh=ArrayMesh.new()
	gravel_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	faceted_mesh=faceted_stone(data[Mesh.ARRAY_VERTEX])
	return gravel_mesh

# The pale rubble shader reconstructs its facet normal from screen
# derivatives. Its vertex deformation uses position alone. Share all
# coincident corners, retaining the winding and every bevel triangle.
func faceted_stone(vertices:PackedVector3Array):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in vertices: surface.add_vertex(point)
	surface.index()
	return surface.commit()

func bucket(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x*10.),floori(p.z*10.))

func position_at(k:Vector2i)->Vector3:
	return Vector3((k.x+.5)*CELL,0.,(k.y+.5)*CELL)

func level(p:Vector3)->float:
	return heights.get(bucket(p),0.)

func downhill(hall,k:Vector2i)->Vector2i:
	# A 10 cm bin cannot stand much higher than its neighbours. Let the
	# next stone roll down the steepest exposed side, even across a joint.
	for step in 18:
		var high:float=heights.get(k,0.)
		if high<.072: break
		var candidate:=k
		var drop:=.072
		var offset:=rng.randi_range(0,7)
		for j in 8:
			var i:=(offset+j)%8
			var other:Vector2i=k+NEIGHBORS[i]
			var neighbor:float=heights.get(other,0.)
			var slope:=(high-neighbor)*(.7071 if i>=4 else 1.)
			if slope>drop:
				drop=slope
				candidate=other
		if candidate==k: break
		k=candidate
		if hall.floor_below(position_at(k))<0: break
	return k

func deposit(fx,p:Vector3,basis:Basis,extent:Vector3,key:String):
	var hall=fx.game.hall
	var tile:int=hall.floor_below(p)
	if tile<0: return
	var rock:=key=="pale" or key=="dark"
	var k:=bucket(p)
	if rock:
		var next:=downhill(hall,k)
		if next!=k:
			k=next
			p=position_at(k)+Vector3(rng.randf_range(-.044,.044),0.,rng.randf_range(-.044,.044))
			tile=hall.floor_below(p)
			if tile<0: return
	# Only solid stone displaces the next layer. Fine dust, shells, glass
	# and stains cannot turn into a structural mound.
	var lift:float=heights.get(k,0.)
	var base:=extent.y*.43+lift+(.0015 if key=="red" else .0)
	var height:=lift
	if rock:
		var rise:=extent.x*extent.y*extent.z/(CELL*CELL)*1.23
		height+=minf(extent.y*.91,rise)
		heights[k]=height
		if height>.105: pending[tile]=true
		var tilt:=.13+minf(.39,lift*1.6)
		basis=basis*Basis.from_euler(Vector3(rng.randf_range(-tilt,tilt),0.,rng.randf_range(-tilt,tilt)))
	p.y=base+hall.paving_height(p,tile)
	var rec:=Grain.new()
	rec.pose=Transform3D(basis.scaled_local(extent),p)
	rec.cell=k
	rec.lift=base
	rec.extent=extent[extent.max_axis_index()]
	rec.mat=key
	if not fx_owner: fx_owner=fx
	if rock:
		rock_count+=1
		if not by_cell.has(k): by_cell[k]=[]
		by_cell[k].append(rec)
		if use_lod:
			if covers.has(k) or height>.08: schedule(k)
			if int(height*20.)>int(lift*20.):
				for offset in NEIGHBORS:
					if by_cell.has(k+offset): schedule(k+offset)
	insert(rec,false)
	if not by_tile.has(tile): by_tile[tile]=[]
	by_tile[tile].append(rec)
	count+=1
	if not fx.game.keep_traces and count>3000: lose_tile(by_tile.keys()[0])

# Four faces under cover, preserving each individual transform. Visible
# surfaces still use the original 36 triangles with their facet normals.
func tetrahedron():
	if not coarse_mesh:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var pts=[Vector3(-.48,-.41,-.37),Vector3(.51,-.4,-.34),Vector3(.04,-.43,.58),Vector3(-.05,.51,.04)]
		for i in [0,2,1,0,1,3,1,2,3,2,0,3]: st.add_vertex(pts[i])
		st.generate_normals()
		coarse_mesh=st.commit()
	return coarse_mesh

func insert(rec:Grain,low:bool):
	var key=rec.mat
	var rock=key=="pale" or key=="dark"
	var pos=rec.pose.origin
	# Cull independent 6.4 m regions instead of a hall-sized bounding
	# box. Smaller non-stone types retain a shared batch per material.
	var id=Vector3i(0,0,0)
	if rock:
		id=Vector3i(floori((pos.x+3.2)/6.4),floori(pos.z/6.4),(0 if key=="pale" else 1)+(2 if low else 0))
	else: id.z=key.hash()
	if not pages.has(id):
		var render=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		if rock and not low and not gravel_mesh: stone_mesh()
		mm.mesh=tetrahedron() if low else faceted_mesh if key=="pale" else gravel_mesh if rock else fx_owner.chip_mesh
		mm.instance_count=PAGE
		mm.visible_instance_count=0
		mm.custom_aabb=AABB(Vector3(-11.,-1.,-21.),Vector3(22.,10.,42.))
		if rock: mm.custom_aabb=AABB(pos,Vector3.ZERO).grow(.5)
		render.multimesh=mm
		render.material_override=fx_owner.materials[key]
		render.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key=="pale" and fx_owner.game.quality>=2 and not low else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(render)
		pages[id]=[mm,[]]
	var page=pages[id]
	var mesh:MultiMesh=page[0]
	var slots:Array=page[1]
	if slots.size()==mesh.instance_count:
		mesh.instance_count*=2
		for other in slots: mesh.set_instance_transform(other.slot,other.pose)
	rec.batch=id
	rec.slot=slots.size()
	rec.low=low
	if low: coarse_count+=1
	slots.append(rec)
	mesh.set_instance_transform(rec.slot,rec.pose)
	mesh.visible_instance_count=slots.size()
	if rock: expand_rock_bounds(mesh,pos,rec.extent)
	elif pos.y+rec.extent>9.: mesh.custom_aabb=mesh.custom_aabb.expand(pos+Vector3.UP*rec.extent)

func expand_rock_bounds(mesh:MultiMesh,pos:Vector3,extent:float):
	# A generous radius covers rotation, the bevel and the rubble shader's
	# vertex warping. Expand in steps to avoid repeated renderer updates.
	var bound=mesh.custom_aabb
	var r=Vector3.ONE*(2.*extent)
	if not bound.has_point(pos+r) or not bound.has_point(pos-r):
		mesh.custom_aabb=bound.merge(AABB(pos-r,r*2.).grow(.33))

func unlink(rec:Grain):
	var page=pages[rec.batch]
	var mesh:MultiMesh=page[0]
	var slots:Array=page[1]
	var last=slots.pop_back()
	if last!=rec:
		slots[rec.slot]=last
		last.slot=rec.slot
		mesh.set_instance_transform(last.slot,last.pose)
	mesh.visible_instance_count=slots.size()
	if rec.low: coarse_count-=1

func schedule(k):
	if dirty_cells.has(k): return
	dirty_cells[k]=true
	jobs.append(k)

# Record only the interior footprint of a solid fallen course. Withdraw
# that guarantee when it is opened up or removed. No per-frame ray casts.
func cover(s,add):
	if not use_lod: return
	# All probes lie in the horizontal plane through this section.
	var origin:Vector3=s.p
	var center:=bucket(origin)
	origin.y=0.
	var inverse:Basis=s.body.basis.transposed()
	var half:Vector3=s.size*.5-Vector3.ONE*.18
	var id:int=s.id
	for x in range(-14,15):
		for z in range(-14,15):
			var k:=center+Vector2i(x,z)
			if add:
				var d:=(inverse*(position_at(k)-origin)).abs()
				if d.x>half.x or d.y>half.y or d.z>half.z: continue
				covers[k]=id
			elif covers.get(k,-1)==id: covers.erase(k)
			else: continue
			if by_cell.has(k): schedule(k)

func update_lod(budget=320):
	# A stable pile is never traversed. Amortise work across render frames
	# even in slow motion. Keep the edges and two exposed layers detailed.
	while not jobs.is_empty() and budget>0:
		var k=jobs.pop_back()
		dirty_cells.erase(k)
		if not by_cell.has(k): continue
		var level_here=heights.get(k,0.)
		var lid=level_here-.086
		if lid>.0:
			for offset in NEIGHBORS:
				lid=minf(lid,heights.get(k+offset,.0)-.022)
		var covered=covers.has(k)
		for rec in by_cell[k]:
			var low=use_lod and (rec.lift+rec.extent*.7<lid or (covered and rec.pose.origin.y+rec.extent<.54))
			if low!=rec.low:
				unlink(rec)
				insert(rec,low)
		budget-=by_cell[k].size()

func update_surfaces(hall,dt):
	# Put collision updates ahead of cosmetic changes during a collapse.
	update_lod(48 if fx_owner and fx_owner.flakes.size()>800 else 320)
	refresh-=dt
	if pending.is_empty() or refresh>0.: return
	refresh=.12
	var quota=4
	for tile in pending.keys():
		pending.erase(tile)
		if not hall.sections.has(tile): continue
		var center=hall.sections[tile].p*Vector3(1.,0.,1.)
		var corner=bucket(center+Vector3(.01,0.,.01))-Vector2i(8,8)
		var field=PackedFloat32Array()
		# Average four bins at a time. One 9x9 contact surface per occupied
		# tile, on the same actor collision layer as the large fragments.
		for z in 9:
			for x in 9:
				var k=corner+Vector2i(x*2,z*2)
				var height=.25*(heights.get(k,.0)+heights.get(k-Vector2i.RIGHT,.0)+heights.get(k-Vector2i.DOWN,.0)+heights.get(k-Vector2i.ONE,.0))
				var p=center+Vector3(x-4,0.,z-4)*.2
				field.append((height+hall.paving_height(p,tile)-.016)*5.)
		if not surfaces.has(tile):
			var body=StaticBody3D.new()
			body.collision_layer=64
			body.collision_mask=0
			body.position=center
			var shape=CollisionShape3D.new()
			shape.shape=HeightMapShape3D.new()
			shape.shape.map_width=9
			shape.shape.map_depth=9
			shape.scale=Vector3.ONE*.2
			body.add_child(shape)
			add_child(body)
			surfaces[tile]=body
		surfaces[tile].get_child(0).shape.map_data=field
		quota-=1
		if quota==0: break

func resettle(fx,tile):
	if not by_tile.has(tile): return
	for rec in by_tile[tile]:
		rec.pose.origin.y=rec.lift+fx.game.hall.paving_height(rec.pose.origin,tile)
		pages[rec.batch][0].set_instance_transform(rec.slot,rec.pose)
		if rec.mat in ["pale","dark"]: expand_rock_bounds(pages[rec.batch][0],rec.pose.origin,rec.extent)
		if covers.has(rec.cell): schedule(rec.cell)
	if surfaces.has(tile): pending[tile]=true

func lose_tile(tile):
	if not by_tile.has(tile): return
	for rec in by_tile[tile]:
		unlink(rec)
		var k=rec.cell
		if rec.mat in ["pale","dark"]:
			rock_count-=1
			if by_cell.has(k):
				by_cell.erase(k)
				heights.erase(k)
				for offset in NEIGHBORS:
					if by_cell.has(k+offset): schedule(k+offset)
		count-=1
	by_tile.erase(tile)
	pending.erase(tile)
	if surfaces.has(tile):
		surfaces[tile].collision_layer=0
		surfaces[tile].queue_free()
		surfaces.erase(tile)

func clear_floor():
	for child in get_children(): child.queue_free()
	pages.clear()
	by_cell.clear()
	dirty_cells.clear()
	jobs.clear()
	covers.clear()
	coarse_count=0
	rock_count=0
	by_tile.clear()
	heights.clear()
	pending.clear()
	surfaces.clear()
	count=0
