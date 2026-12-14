extends RefCounted
## Finite Voronoi cells clipped to a building module. Shapes are cached by size.
var shared={}
var rng=RandomNumberGenerator.new()
# Millimetre keys avoid re-generating the same hulls for rotated courses.
func _init():
	for section in [Vector3(1.716,1.591,1.716),Vector3(1.315,1.587,1.315),Vector3(1.47,1.591,1.47),Vector3(1.107,1.591,1.107)]:
		get_pieces(section)
		get_pieces(section*Vector3(1.,.46,1.))
	for section in [Vector3(3.2,.38,3.2),Vector3(1.599,.239,1.599),Vector3(3.189,1.59,.288),Vector3(1.591,1.59,.296),Vector3(1.556,1.59,.829)]:
		get_pieces(section)

func get_pieces(size):
	var key=Vector3i((size*1000.).round())
	if shared.has(key): return shared[key]
	size=Vector3(key)*.001
	rng.seed=1771+hash(key)
	var source=[]
	for axis in 3:
		var n=Vector3.ZERO
		n[axis]=1.
		var a=Vector3.ZERO
		a[(axis+1)%3]=1.
		var b=n.cross(a)
		for s in [1.,-1.]:
			var face=[]
			for p in [-a-b,a-b,a+b,-a+b]:
				face.append((n*s+p)*size*.5)
			if s<0.: face.reverse()
			source.append([face,true])
	var seeds=[]
	var count=17 if size[size.min_axis_index()]>.68 else (13 if size.length()>2.4 else 9)
	for i in count:
		seeds.append(size*Vector3(rng.randf_range(-.47,.47),rng.randf_range(-.47,.47),rng.randf_range(-.47,.47)))
	var pieces=[]
	for i in count:
		var polygons=source
		for j in count:
			if j==i: continue
			var normal=(seeds[j]-seeds[i]).normalized()
			var middle=(seeds[i]+seeds[j])*.5
			polygons=clip(polygons,normal,normal.dot(middle))
		pieces.append(mesh(polygons,size))
	shared[key]=pieces
	return pieces

func clip(polygons,n,dist):
	var next=[]
	var rim=[]
	for f in polygons:
		var verts=[]
		var prev=f[0].back()
		var a=n.dot(prev)-dist
		for p in f[0]:
			var b=n.dot(p)-dist
			if (a>0.)!=(b>0.):
				var crossing=prev.lerp(p,a/(a-b))
				verts.append(crossing)
				var fresh=true
				for point in rim:
					if point.distance_squared_to(crossing)<.0000001: fresh=false
				if fresh: rim.append(crossing)
			if b<=0.: verts.append(p)
			a=b
			prev=p
		if verts.size()>=3: next.append([verts,f[1]])
	if rim.size()>=3:
		var center=Vector3.ZERO
		for p in rim: center+=p
		center/=rim.size()
		var u=(rim[0]-center).normalized()
		var v=n.cross(u)
		rim.sort_custom(func(a,b):
			var x=a-center
			var y=b-center
			return atan2(x.dot(v),x.dot(u))<atan2(y.dot(v),y.dot(u)))
		next.append([rim,false])
	return next

func mesh(polygons,size):
	var points=PackedVector3Array()
	var center=Vector3.ZERO
	for f in polygons:
		for p in f[0]:
			points.append(p)
			center+=p
	center/=points.size()
	var shape=ConvexPolygonShape3D.new()
	for i in points.size(): points[i]=(points[i]-center)*.84
	shape.points=points
	shape.margin=.008
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Erode shared corners and edge midpoints by position, never by face.
	# Equal points on adjacent facets must meet even after the cut.
	var depth=minf(.064,size[size.min_axis_index()]*.16)
	for f in polygons:
		var verts=f[0]
		var centroid=Vector3.ZERO
		for p in verts: centroid+=p
		centroid=centroid/verts.size()-center
		var c=eroded(centroid,depth*(.13 if f[1] else .92))
		for i in verts.size():
			var a=verts[i]-center
			var b=verts[(i+1)%verts.size()]-center
			var tip_a=eroded(a,depth)
			var tip_b=eroded(b,depth)
			var edge=eroded((a+b)*.5,depth*.77)
			var left=eroded((a+centroid)*.5,depth*.32)
			var right=eroded((b+centroid)*.5,depth*.32)
			facet(st,tip_a,edge,left,f[1])
			facet(st,edge,tip_b,right,f[1])
			facet(st,left,right,c,f[1])
			facet(st,edge,right,left,f[1])
	# Fracture cells recur across many bays. Retain one CPU source per
	# cached cell instead of downloading vertex buffers at each collapse.
	var data=st.commit_to_arrays()
	var mesh_data=ArrayMesh.new()
	mesh_data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return [center,mesh_data,shape,data]

func eroded(p,depth):
	var noise=sin(p.dot(Vector3(38.1,23.7,51.3)))
	return p*.974-p.normalized()*minf(p.length()*.19,depth*(.76+.55*noise))

func facet(st,a,b,c,exterior):
	var n=(b-a).cross(c-a)
	if n.length_squared()<1.e-12: return
	st.set_normal(n.normalized())
	# Same cut mask as masonry.rebuild. No scan or finish baked into the mesh.
	st.set_color(Color.WHITE if exterior else Color(.52,1.,1.,.51))
	for p in [c,b,a]: st.add_vertex(p)
