extends RefCounted
## A section starts as one obstacle. On first damage the separate cladding
## and core get their own shapes, so holes can be queried from either side.
const FACES=["night","walnut","sand","clay","paperwall","granite","smoked","marble","onyx","grey","limestone"]
const AXES=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var released=0
var rebuilt=0

func slab(a):
	var size=a[2].basis.get_scale().abs()
	return a[0] in FACES and size.z<=.111 and size.y>.17 and size.x>.16

func split(s):
	if s.has("shapes") or s.kind not in ["wall","bay","pillar","wreck"]: return
	s.shapes={}
	for index in s.parts.size():
		var a=s.parts[index]
		if not slab(a) and a[0]!="concrete_side": continue
		var collider=CollisionShape3D.new()
		collider.set_meta("panel_index",index)
		var box=BoxShape3D.new()
		box.size=a[2].basis.get_scale().abs()
		collider.shape=box
		collider.transform=s.body.transform.affine_inverse()*a[2].orthonormalized()
		s.body.add_child(collider)
		s.shapes[index]=collider
		if a.size()>3:
			var panel=a[3]
			panel.collider=collider
			if panel.loose: collider.disabled=true
			elif panel.node.mesh: sync(panel)
	if not s.shapes.is_empty(): s.body.get_child(0).disabled=true

# Mesh.get_faces() runs the positions through Godot's triangle mesh
# grid. Reproduce the same local spacing before scaling to world units
# so adjacent collider edges agree with existing and detached panels.
const FACE_GRID=Vector3(.0001,.0001,.0001)

func collision_faces(vertices:PackedVector3Array,indices=null):
	var faces=PackedVector3Array()
	if indices==null:
		faces.resize(vertices.size())
		for i in vertices.size(): faces[i]=vertices[i].snapped(FACE_GRID)
	else:
		var order:PackedInt32Array=indices
		faces.resize(order.size())
		for i in order.size(): faces[i]=vertices[order[i]].snapped(FACE_GRID)
	return faces

func sync(panel,source=null):
	if not panel.has("collider") or not is_instance_valid(panel.collider): return
	if panel.loose:
		panel.collider.disabled=true
		return
	# An existing panel can acquire a new collider when a support falls.
	# During a rebuild the in-memory vertices are already in face order.
	var corners:PackedVector3Array=source if source!=null else panel.node.mesh.get_faces()
	var shell=ConcavePolygonShape3D.new()
	shell.backface_collision=true
	shell.set_faces(Transform3D(Basis.from_scale(panel.size),Vector3.ZERO)*corners)
	panel.collider.shape=shell

# A jagged face can project into its neighbour's nominal box. Recover
# the owning cell from the triangles used for the last collider, even
# when the physics backend returns no triangle index.
func contact_cell(panel,local,normal,fallback):
	if not panel.has("facets") or not panel.has("collider"): return fallback
	var shape=panel.collider.shape
	if not shape is ConcavePolygonShape3D: return fallback
	var points=shape.get_faces()
	if points.size()!=panel.facets.size()*12: return fallback
	var p=local*panel.size
	var delta=normal*.012
	var center=(local+Vector3.ONE*.5)*Vector3(panel.grid)
	for i in panel.facets.size():
		var c=panel.facets[i]
		if not panel.get("natural",false) and (c+Vector3.ONE*.5).distance_squared_to(center)>2.: continue
		for j in 4:
			var k=i*12+j*3
			if Geometry3D.segment_intersects_triangle(p+delta,p-delta,points[k],points[k+1],points[k+2])!=null:
				return Vector3i(c)
	return fallback

func cut(h,host,panel,frame,point,n,wear,source=Vector3.ZERO):
	# A compact grid only exists on exposed concrete. Keep dents for the
	# first impacts, then remove whole cells. Shared corners avoid cracks.
	if not panel.has("grid"):
		panel.grid=Vector3i((panel.size/.224).ceil()).max(Vector3i(2,2,2))
		panel.voids={}
		panel.fatigue={}
	var grid=panel.grid
	var local=frame.affine_inverse()*point
	var normal=frame.basis.orthonormalized().transposed()*n
	var aim=(local+Vector3.ONE*.5)*Vector3(grid)-normal*.1
	aim=aim.clampf(0.,100.).min(Vector3(grid)-Vector3.ONE*.001)
	var key=Vector3i(aim.floor())
	var column=host.kind=="pillar"
	if column and not source.is_zero_approx(): key=contact_cell(panel,local,normal,key)
	var buildup=panel.fatigue.get(key,0.)+wear
	panel.fatigue[key]=buildup
	var threshold=1.94 if column else 1.46
	# Resolve exposed stone locally. The first chip advances into the
	# contact patch, the second widens the cavity along the broken rim.
	# The exposed contact drives a continuous channel, including the back half.
	var direct=false
	if column and not source.is_zero_approx():
		var entry=frame.basis.orthonormalized().transposed()*source
		var axis=entry.abs().max_axis_index()
		direct=true
		threshold=.71
		normal=AXES[axis]*signf(entry[axis])
	if buildup<threshold: return
	panel.fatigue[key]=buildup-threshold if column else .0
	var releases=2 if column else (3 if wear>=1.3 else 2)
	if direct: releases=5 if wear>=1.05 else 2
	var primary=Vector3i(-1,-1,-1)
	for k in releases:
		var score=INF
		var cell=Vector3i(-1,-1,-1)
		for y in range(maxi(0,key.y-1),mini(grid.y,key.y+2)):
			for x in grid.x:
				for z in grid.z:
					var v=Vector3i(x,y,z)
					if panel.voids.has(v): continue
					var d=Vector3(v)+Vector3.ONE*.5-aim
					var projection=d.dot(normal)
					var error=d.length_squared()+projection*projection*(-.67)+maxf(0.,projection)*2.+absf(d.y)*.46
					if direct:
						# Stay on adjacent stone. Do not remove invisible cells
						# somewhere across the pillar once this patch is open.
						if k==0:
							if d.length_squared()>2.45: continue
							error=-1. if v==key else d.length_squared()+maxf(0.,projection)*2.
						else:
							var edge=Vector3(v-primary)
							var along=-edge.dot(normal)
							if along>1.5 and along<2.5 and edge.length_squared()<4.01 and wear>=1.05:
								if not panel.voids.has(v+Vector3i(normal)): continue
								error=-.5
							elif edge.length_squared()>1.01: continue
							elif along>.5:
								error=-1.
							elif absf(edge.dot(normal))<.5:
								error=d.length_squared()
							else: continue
					if error<score:
						score=error
						cell=v
		if cell.x<0: break
		if k==0: primary=cell
		release_cell(h,host,panel,frame,cell,n)

func release_cell(h,host,panel,frame,cell,n):
	if panel.voids.has(cell): return
	if host.kind=="wreck" and panel.voids.is_empty(): h.game.effects.deposits.cover(host,false)
	panel.voids[cell]=true
	released+=1
	var grid=panel.grid
	var center=(Vector3(cell)+Vector3.ONE*.5)/Vector3(grid)-Vector3.ONE*.5
	var site=frame*center
	h.game.effects.core_piece(site+n*.12,n,panel.size/Vector3(grid),panel.origin+center*panel.size)
	if not panel.get("natural",false): h.rebar.reveal(host,site,n)
	if host.kind=="pillar":
		if not panel.has("rows"): panel.rows={}
		panel.rows[cell.y]=panel.rows.get(cell.y,0)+1
		var fraction=float(panel.rows[cell.y])/(grid.x*grid.z)
		if fraction>=.88: host.severed=true
		host.section_loss=maxf(host.get("section_loss",0.),fraction)
		host.integrity=minf(host.get("integrity",1.),1.-fraction)
		if host.get("severed",false): host.bias=-n*Vector3(.32,0.,.32)

func corner(c,dims):
	var p=Vector3(c)/Vector3(dims)-Vector3.ONE*.5
	var noise=Vector3(sin(Vector3(c).dot(Vector3(13,5,17))),sin(Vector3(c).dot(Vector3(29,13,7))),sin(Vector3(c).dot(Vector3(19,23,11))))
	for a in 3:
		if c[a]!=0 and c[a]!=dims[a]: p[a]+=.174*noise[a]/dims[a]
	return p

# Map a jittered solid grid to an unjointed shaft. Adjacent faces reuse
# their bent edges. End rings on successive courses share a perimeter.
func hewn(c,grid):
	var v=corner(c,grid)
	if c.y==0 or c.y==grid.y: v=Vector3(c)/Vector3(grid)-Vector3.ONE*.5
	var radial=Vector2(v.x*sqrt(1.-2.*v.z*v.z),v.z*sqrt(1.-2.*v.x*v.x))
	var noise=sin(Vector3(c).dot(Vector3(61,23,17)))
	if c.y!=0 and c.y!=grid.y:
		radial*=.988+.016*noise
		v.y+=noise*.09/grid.y
	return Vector3(radial.x,v.y,radial.y)

# Carve only the neighbourhood of new fractures. Smooth towards retained
# stone, then split shared edges along an irregular, repeatable contour.
# The same edge may be reached from two different face directions.
func chipped_rim(panel):
	var grid=panel.grid
	var rim={}
	for cell in panel.voids:
		for i in 8:
			var vertex=cell+Vector3i(i&1,(i>>1)&1,(i>>2)&1)
			if rim.has(vertex): continue
			var sum=Vector3.ZERO
			var count=0
			for j in 8:
				var offset=Vector3i(j&1,(j>>1)&1,(j>>2)&1)
				var c=vertex-offset
				if c.min(Vector3i.ZERO)!=Vector3i.ZERO or c.min(grid-Vector3i.ONE)!=c or panel.voids.has(c): continue
				count+=1
				sum+=Vector3.ONE*.5-Vector3(offset)
			if count==0: continue
			var code=Vector3(vertex)+panel.origin
			var chipped=hewn(vertex,grid)
			var noise=Vector3(sin(code.dot(Vector3(61,23,17))),sin(code.dot(Vector3(11,31,13))),sin(code.dot(Vector3(17,7,5))))
			var shift=(sum*(.61/count)+noise*.104)/Vector3(grid)
			if vertex.y==0 or vertex.y==grid.y: shift.y=0.
			rim[vertex]=chipped+shift
	return rim

func jagged(a,b,va,vb,grid,origin):
	var code=Vector3(va+vb)+origin
	var edge=b-a
	var noise=Vector3(sin(code.dot(Vector3(11,17,31))),sin(code.dot(Vector3(17,7,13))),sin(code.dot(Vector3(31,29,19))))
	var offset=noise.slide(edge.normalized())*minf(.018,edge.length()*.19)
	if va.y==vb.y and (va.y==0 or va.y==grid.y): offset.y=0.
	return (a+b)*.5+offset

func rebuild(panel):
	rebuilt+=1
	var natural=panel.get("natural",false)
	var rim=chipped_rim(panel) if natural else {}
	var grid=panel.grid
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var remaining=false
	panel.facets=PackedVector3Array()
	for y in grid.y:
		for x in grid.x:
			for z in grid.z:
				var c=Vector3i(x,y,z)
				if panel.voids.has(c): continue
				remaining=true
				for f in 6:
					var axis=f>>1
					var step=Vector3i(AXES[axis])*(1 if f%2 else -1)
					var neighbor=c+step
					var inner=panel.voids.has(neighbor)
					if not inner and neighbor[axis]>=0 and neighbor[axis]<grid[axis]: continue
					panel.facets.append(Vector3(c))
					var start=c+step.max(Vector3i.ZERO)
					var right=Vector3i(AXES[(axis+1)%3])
					var up=Vector3i(Vector3(step).cross(Vector3(right)))
					start-=up.min(Vector3i.ZERO)
					var quad=[]
					var keys=[start,start+right,start+right+up,start+up]
					var broken=false
					for vertex in keys:
						if rim.has(vertex):
							quad.append(rim[vertex])
							broken=true
						else: quad.append(hewn(vertex,grid) if natural else corner(vertex,grid))
					var mid=(quad[0]+quad[1]+quad[2]+quad[3])*.25
					if inner: mid-=Vector3(step)*(.13+.15*absf(sin(float(x*7+y*11+z))))/grid[axis]
					if broken:
						var contour=[]
						for i in 4:
							var j=(i+1)%4
							contour.append(quad[i])
							if rim.has(keys[i]) or rim.has(keys[j]):
								contour.append(jagged(quad[i],quad[j],keys[i],keys[j],grid,panel.origin))
							else: contour.append((quad[i]+quad[j])*.5)
						quad=contour
						# contact_cell groups four triangles per lookup entry.
						panel.facets.append(Vector3(c))
					for i in quad.size():
						var a=quad[i]
						var b=quad[(i+1)%quad.size()]
						var norm=(a-mid).cross(b-mid).normalized()
						st.set_color(Color(.52,1.,1.,.51) if inner else Color.WHITE)
						for p in [mid,b,a]:
							if natural and not inner and axis!=1:
								st.set_normal(Vector3(p.x,0.,p.z).normalized().lerp(norm,.16).normalized())
							else: st.set_normal(norm)
							st.add_vertex(p)
	if not remaining:
		panel.loose=true
		panel.node.hide()
		sync(panel)
		return
	var surface=st.commit_to_arrays()
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	panel.node.mesh=mesh
	if panel.has("collider"): sync(panel,collision_faces(surface[Mesh.ARRAY_VERTEX]))
