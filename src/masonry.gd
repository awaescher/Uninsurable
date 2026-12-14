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
	var direct=column and not source.is_zero_approx()
	var threshold=.68 if direct else (1.94 if column else 1.46)
	var buildup=panel.fatigue.get(key,0.)+wear
	if buildup<threshold:
		panel.fatigue[key]=buildup
		return
	panel.fatigue.erase(key)
	if column:
		# A face shedding its finish can chip the backing directly underneath,
		# but must never dig out an unrelated cell behind an existing hole.
		if direct:
			var travel=-(frame.basis.inverse()*source)*Vector3(grid)
			channel(h,host,panel,frame,point,n,key,travel.normalized(),wear>=1.4)
		elif not panel.voids.has(key):
			release_cell(h,host,panel,frame,key,n)
		finish_cut(h,host,panel,frame,n)
		return
	for k in (3 if wear>=1.3 else 2):
		var score=INF
		var cell=Vector3i(-1,-1,-1)
		for y in range(maxi(0,key.y-1),mini(grid.y,key.y+2)):
			for x in grid.x:
				for z in grid.z:
					var v=Vector3i(x,y,z)
					if panel.voids.has(v): continue
					var d=Vector3(v)+Vector3.ONE*.5-aim
					var projection=d.dot(normal)
					var error=d.length_squared()-projection*projection*.67+maxf(0.,projection)*2.+absf(d.y)*.46
					if error<score:
						score=error
						cell=v
		if cell.x<0: break
		release_cell(h,host,panel,frame,cell,n)

const STEPS=[Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD,Vector3i.UP,Vector3i.DOWN]

func inside(cell:Vector3i,grid:Vector3i) -> bool:
	return cell.x>=0 and cell.y>=0 and cell.z>=0 and cell.x<grid.x and cell.y<grid.y and cell.z<grid.z

# Walk the actual local grid from the struck triangle. Count intact cells
# only, never jump a seam to meet a quota, and keep the path on oblique hits.
func channel(h,host,panel,frame,point,n,key,travel:Vector3,strong):
	var grid:Vector3i=panel.grid
	var cell:Vector3i=key
	var entry=(frame.affine_inverse()*point+Vector3.ONE*.5)*Vector3(grid)
	var origin=Vector3(cell)+(entry-Vector3(cell)).clampf(.001,.999)
	var step=Vector3i(travel.sign())
	var pace=Vector3(INF,INF,INF)
	var edge=pace
	for i in 3:
		if absf(travel[i])<.00001: continue
		pace[i]=absf(1./travel[i])
		edge[i]=(cell[i]+int(step[i]>0)-origin[i])/travel[i]
	var path:Array[Vector3i]=[]
	var quota=5 if strong else 3
	var axis=-1
	while inside(cell,grid) and path.size()<quota:
		if not panel.voids.has(cell):
			path.append(cell)
			release_cell(h,host,panel,frame,cell,n)
		axis=edge.min_axis_index()
		if edge[axis]==INF: break
		cell[axis]+=step[axis]
		edge[axis]+=pace[axis]
	# A ray on a rough grid seam can graze two cells at once. Free the
	# overlapping edge along the cut so a paper-thin tooth cannot seal it.
	var along=travel.abs().max_axis_index()
	for part in path:
		var t=(part[along]+.5-entry[along])/travel[along]
		var at_cell=entry+travel*t-Vector3(part)
		for j in 3:
			if j==along or absf(travel[j])>.24: continue
			var distance=absf(at_cell[j]-.5)
			if distance<.345 or distance>.72: continue
			var rim=part
			rim[j]+=1 if at_cell[j]>.5 else -1
			if inside(rim,grid) and not panel.voids.has(rim): release_cell(h,host,panel,frame,rim,n)
	if strong:
		# Spall only the lip of an actual channel. Alternating the chipped
		# side avoids an identical rectangular slot on every exposed face.
		var side=Vector3i.RIGHT if absf(travel.z)>absf(travel.x) else Vector3i.BACK
		if (key.x+key.y+key.z)%2: side=-side
		for i in mini(2,path.size()):
			var neighbor=path[i]+side
			if not inside(neighbor,grid): neighbor=path[i]-side
			if not panel.voids.has(neighbor): release_cell(h,host,panel,frame,neighbor,n)
	if path.is_empty() or inside(cell,grid) or axis==1 or host.get("natural",false): return
	# Knock out the small patch of back facing where the new channel ends.
	# Top/bottom breaks never reach through the next storey.
	var d=(frame.basis*(travel/Vector3(grid))).normalized()
	var outward=frame.basis[axis].normalized()*step[axis]
	var travel_dot=d.dot(outward)
	if travel_dot<.001: return
	var at=point+d*((host.size[axis]*.5-(point-host.p).dot(outward))/travel_dot)
	var index=h.corners.facing(h,host,at,outward)
	if index<0: return
	var face=h.structure_model.faces
	face.strike(h,host,at,outward,1.08,false,"return_edge",index)
	h.game.effects.spall(at,outward,.91,false,-d,host.parts[index][0])

# Inspect only the vertical lines containing actual damage. An untouched
# line reaches both ends and anchors every component sharing a face with it.
# A floating island touches neither end and breaks into debris of its own.
func finish_cut(h,host,panel,frame,n):
	if host.kind!="pillar" or not panel.has("lines"): return
	var grid:Vector3i=panel.grid
	if panel.lines.size()<3 or (panel.rows.size()==1 and panel.lines.size()<grid.x*grid.z): return
	var connected=panel.lines.size()<grid.x*grid.z
	var seen={}
	for line in panel.lines:
		for y in grid.y:
			var start=Vector3i(line.x,y,line.y)
			if seen.has(start) or panel.voids.has(start): continue
			var group:Array[Vector3i]=[start]
			seen[start]=true
			var ends=0
			var i=0
			while i<group.size():
				var cell=group[i]
				i+=1
				if cell.y==0: ends|=1
				if cell.y==grid.y-1: ends|=2
				for offset in STEPS:
					var v=cell+offset
					if not inside(v,grid) or seen.has(v) or panel.voids.has(v): continue
					if not panel.lines.has(Vector2i(v.x,v.z)):
						ends=3
						continue
					seen[v]=true
					group.append(v)
			if ends==3: connected=true
			if ends==0:
				for v in group: release_cell(h,host,panel,frame,v,n)
	if not connected:
		host.severed=true
		host.bias=-n*Vector3(.32,0.,.32)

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
		if not panel.has("lines"): panel.lines={}
		panel.lines[Vector2i(cell.x,cell.z)]=true
		host.section_loss=maxf(host.get("section_loss",0.),fraction)
		host.integrity=minf(host.get("integrity",1.),1.-fraction)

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
	var natural=panel.get("natural",false)
	var grid=panel.grid
	var origin=panel.get("origin",Vector3.ZERO)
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
			var code=Vector3(vertex)+origin
			var chipped=hewn(vertex,grid) if natural else corner(vertex,grid)
			var noise=Vector3(sin(code.dot(Vector3(61,23,17))),sin(code.dot(Vector3(11,31,13))),sin(code.dot(Vector3(17,7,5))))
			var pull=.61 if natural else .39+.19*absf(noise.x)
			var shift=(sum*(pull/count)+noise*(.104 if natural else .072))/Vector3(grid)
			if vertex.y==0 or vertex.y==grid.y: shift.y=0.
			# Keep the rim inside the original shell. A missing neighbor
			# draws solid shared corners away from a rectangular silhouette.
			if not natural:
				for a in 3:
					var bound=.24/grid[a]
					var center=float(vertex[a])/grid[a]-.5
					chipped[a]=clampf(chipped[a]+shift[a],center-bound,center+bound)
				rim[vertex]=chipped.clampf(-.5,.5)
			else: rim[vertex]=chipped+shift
	return rim

func jagged(a,b,va,vb,grid,origin):
	var code=Vector3(va+vb)+origin
	var edge=(b-a)*Vector3(grid)
	var noise=Vector3(sin(code.dot(Vector3(11,17,31))),sin(code.dot(Vector3(17,7,13))),sin(code.dot(Vector3(31,29,19))))
	# Use cell units, even for a long, thin wall. The offset is
	# orientation independent so faces meet at the exact same point.
	var offset=noise.slide(edge.normalized())*minf(.101,edge.length()*.123)/Vector3(grid)
	if va.y==vb.y and (va.y==0 or va.y==grid.y): offset.y=0.
	return ((a+b)*.5+offset).clampf(-.5,.5)

func rebuild(panel):
	rebuilt+=1
	var natural=panel.get("natural",false)
	var rim=chipped_rim(panel)
	var origin=panel.get("origin",Vector3.ZERO)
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
					# Fracture planes do not converge at identical cell centers. The
					# recess and its mineral tone are fixed in the original course.
					var shades=PackedColorArray()
					var face_color=Color.WHITE
					if broken:
						var code=Vector3(c)+origin+Vector3(step)*.5
						var grain=sin(code.dot(Vector3(29.3,17.1,43.7)))
						var skew=sin(code.dot(Vector3(15.7,6.1,21.1)))
						mid+=(quad[1]-quad[3])*(.078*grain)+(quad[0]-quad[2])*(.062*skew)
						var recess=(.111+.087*skew) if inner else (.043+.034*grain)
						if inner or axis!=1: mid-=Vector3(step)*recess/grid[axis]
						# Encode shallow, pale shoulders and darker interior
						# facets in the same stream as the chipped cladding.
						if inner: face_color=Color(.49,1.,1.,.52+grain*.092)
						var lip=Color(.105,1.,1.,.71+grain*.047) if axis!=1 else Color.WHITE
						var cavity=Color(.36,1.,1.,.6+grain*.075)
						var contour=[]
						for i in 4:
							var j=(i+1)%4
							contour.append(quad[i])
							var split=rim.has(keys[i]) or rim.has(keys[j])
							if inner:
								shades.append(cavity)
								shades.append(cavity)
							else:
								shades.append(lip if rim.has(keys[i]) else Color.WHITE)
								shades.append(lip if split else Color.WHITE)
							if split:
								contour.append(jagged(quad[i],quad[j],keys[i],keys[j],grid,origin))
							else: contour.append((quad[i]+quad[j])*.5)
						quad=contour
						# contact_cell groups four triangles per lookup entry.
						panel.facets.append(Vector3(c))
					else: st.set_color(Color.WHITE)
					for i in quad.size():
						var j=(i+1)%quad.size()
						var norm=(quad[i]-mid).cross(quad[j]-mid).normalized()
						for k in [-1,j,i]:
							var p=mid if k<0 else quad[k]
							if broken: st.set_color(face_color if k<0 else shades[k])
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
