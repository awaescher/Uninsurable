extends RefCounted
## Planar cuts in the measured coordinate system of the original stone face.
## Visuals retain their original normalized box coordinates on every fragment.
const AXES=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const EDGE=Color(.1,1.,1.,.64)
const BACKING=Color(.52,1.,1.,.49)
var rng=RandomNumberGenerator.new()

func _init():
	rng.seed=40183

func clip(poly,n,c):
	var out=PackedVector2Array()
	var a=poly[-1]
	var da=n.dot(a)-c
	for b in poly:
		var db=n.dot(b)-c
		if (da>0.)!=(db>0.): out.append(a.lerp(b,da/(da-db)))
		if db<=0.: out.append(b)
		a=b
		da=db
	return out

func perimeter(dim):
	return PackedVector2Array([Vector2.ZERO,Vector2(dim.x,0),dim,Vector2(0,dim.y)])

func partition(dim,impact,split):
	var rect=perimeter(dim)
	if split:
		var n=Vector2(rng.randf_range(-.37,.37),1.)
		var d=n.dot(dim*.5)+rng.randf_range(-.09,.09)
		return [clip(rect,n,d),clip(rect,-n,-d)]
	var points=[]
	# Offset sites keep the pieces irregular while avoiding sliver-sized cells.
	for j in 4:
		for i in 2:
			var uv=Vector2((i+rng.randf_range(.15,.83))*.5,(j+rng.randf_range(.13,.88))*.25)
			points.append((uv*dim).lerp(impact,.16))
	var parts=[]
	for a in points:
		var cell=rect
		for b in points:
			if a==b: continue
			cell=clip(cell,b-a,(b-a).dot((a+b)*.5))
		if cell.size()>=3: parts.append(cell)
	return parts

# Shear a thin wedge away from the finish. Its footprint is clipped to the
# selected tile so that the scar and the falling piece share a boundary.
func flake(dim,point,r):
	var poly=perimeter(dim)
	var reach=Vector2(r*1.04,r*.66)
	var center=point+Vector2(rng.randf_range(-.62,.62)*r,rng.randf_range(-.48,.48)*r)
	if minf(point.y,dim.y-point.y)<minf(point.x,dim.x-point.x): reach=Vector2(reach.y,reach.x)
	for i in 7:
		var n=Vector2.from_angle(i*TAU/7.+rng.randf_range(-.19,.19))
		if poly.size()<3: break
		poly=clip(poly,n,n.dot(center)+(n*reach).length()*rng.randf_range(.60,1.04))
	return poly

func depth_at(surface,uv):
	if surface.is_empty(): return 0.
	var xy=Vector2i((uv.clampf(0.,1.)*Vector2(surface.dims)*8.).round())
	var block=Vector2i(xy.x>>3,xy.y>>3).min(surface.dims-Vector2i.ONE)
	var field=surface.cuts.get(block)
	if field==null: return 0.
	var local=xy-block*8
	var i=local.x+local.y*9
	if surface.has("lip") and surface.lip.has(block):
		return maxf(field[i],surface.lip[block][i])
	return field[i]

func piece(poly,size,face,thickness,surface={},fractured=false):
	return publish(geometry(poly,size,face,thickness,surface,fractured))

# A broken paving tile has several independent, densely sampled faces.
# Workers read the same frozen damage field and fill disjoint result slots.
# Keep scene, physics and rendering objects on the caller's thread.
func build_cell(i:int,parts:Array,polys:Array,size:Vector3,face:int,thickness:float,surface:Dictionary,fractured:bool):
	parts[i]=geometry(polys[i],size,face,thickness,surface,fractured)

func pieces(polys:Array,size:Vector3,face:int,thickness:float,surface:Dictionary,fractured:bool):
	var parts:=[]
	parts.resize(polys.size())
	if polys.size()>=2 and not surface.is_empty() and OS.get_processor_count()>2:
		var work:=build_cell.bind(parts,polys,size,face,thickness,surface,fractured)
		var task:=WorkerThreadPool.add_group_task(work,polys.size(),-1,true,"Panel cuts")
		WorkerThreadPool.wait_for_group_task_completion(task)
	else:
		for i in polys.size(): build_cell(i,parts,polys,size,face,thickness,surface,fractured)
	for i in parts.size(): parts[i]=publish(parts[i])
	return parts

func geometry(poly:PackedVector2Array,size:Vector3,face:int,thickness:float,surface:Dictionary,fractured:bool):
	var axis=face>>1
	var norm=AXES[axis]*(1. if face%2 else -1.)
	var right=AXES[(axis+1)%3]
	var up=norm.cross(right)
	var dim=Vector2(size[(axis+1)%3],size[(axis+2)%3])
	var center=Vector2.ZERO
	var area=0.
	for i in poly.size():
		center+=poly[i]
		area+=poly[i].cross(poly[(i+1)%poly.size()])
	center/=float(poly.size())
	var mid=norm*(size[axis]-thickness)*.5+right*(center.x-.5*dim.x)+up*(center.y-.5*dim.y)
	var points=PackedVector3Array()
	var samples=PackedVector2Array()
	var rough_split=fractured and surface.is_empty()
	for i in poly.size():
		var a=poly[i]
		var b=poly[(i+1)%poly.size()]
		var offset=right*(a.x-center.x)+up*(a.y-center.y)
		for sign_value in [-1.,1.]:
			points.append(offset*.981+norm*sign_value*maxf(.007,thickness*.48))
		var segments=1 if surface.is_empty() else maxi(1,ceili(a.distance_to(b)/.031))
		# Preserve factory edges. Nick the fresh split inward, keeping the
		# original panel coordinates on the remaining polished surface.
		var mid_edge=(a+b)*.5
		var cut=rough_split and minf(mid_edge.x,minf(mid_edge.y,minf(dim.x-mid_edge.x,dim.y-mid_edge.y)))>.001
		if cut: segments=maxi(1,ceili(a.distance_to(b)/.047))
		for j in segments:
			var q=a.lerp(b,j/float(segments))
			if cut and j>0:
				var wear=.012+.011*sin(q.dot(Vector2(86.1,129.3)))
				q=q.move_toward(center,minf(wear,q.distance_to(center)*.12))
			samples.append(q)
	var rim=samples.size()
	if not surface.is_empty():
		var bounds=Rect2(poly[0],Vector2.ZERO)
		for a in poly: bounds=bounds.expand(a)
		var y=bounds.position.y+.021
		while y<bounds.end.y:
			var x=bounds.position.x+.021
			while x<bounds.end.x:
				if Geometry2D.is_point_in_polygon(Vector2(x,y),poly): samples.append(Vector2(x,y))
				x+=.031
			y+=.031
	else: samples.append(center)
	# A fresh break has no depth field to sample. Preserve the same centre
	# fan, jagged perimeter and hard edge normals with shared face vertices.
	if rough_split:
		var fan=fresh_fan(samples,dim,right,up,norm,norm*thickness/size[axis])
		return [fan,points,mid,area]
	var front=PackedVector3Array()
	var rear=PackedVector3Array()
	var tint=PackedColorArray()
	var through=PackedByteArray()
	for p in samples:
		var uv=p/dim
		var deep=depth_at(surface,uv)
		through.append(int(deep>=thickness-.0005))
		var base=right*(uv.x-.5)+up*(uv.y-.5)+norm*.5
		front.append(base-norm*deep/size[axis])
		rear.append(base-norm*thickness/size[axis])
		tint.append(Color(1.,1.,1.,1.-clampf(deep*21.+(.17 if deep>0. else 0.),0.,1.)))
	var tris=Geometry2D.triangulate_delaunay(samples)
	if not surface.is_empty():
		var data:=scarred(tris,samples,through,front,rear,tint,rim,norm,right,up,fractured)
		return [] if data.is_empty() else [data,points,mid,area]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid=false
	for i in range(0,tris.size(),3):
		var a=tris[i]
		var b=tris[i+1]
		var c=tris[i+2]
		if through[a] and through[b] and through[c]: continue
		solid=true
		if (samples[b]-samples[a]).cross(samples[c]-samples[a])<0.:
			var swap=c
			c=b
			b=swap
		st.set_normal(norm)
		for k in [a,c,b]:
			st.set_color(tint[k])
			st.add_vertex(front[k])
		# Use the same triangle cut on both faces, even when a shard lands face down.
		st.set_color(BACKING if fractured else EDGE)
		st.set_normal(-norm)
		for k in [a,b,c]: st.add_vertex(rear[k])
	if not solid: return []
	st.set_color(EDGE)
	for i in rim:
		var j=(i+1)%rim
		var axis_vec=(right*(samples[j].x-samples[i].x)+up*(samples[j].y-samples[i].y))
		st.set_normal(axis_vec.cross(norm).normalized())
		for p in [front[i],front[j],rear[i],rear[i],front[j],rear[j]]: st.add_vertex(p)
	return [st.commit_to_arrays(),points,mid,area]

# Reuse the two vertices of a depth sample on every incident triangle.
# Don't emit unused samples inside holes, which would inflate the bounds.
# Side walls have their own normals, with four vertices per edge.
func scarred(tris:PackedInt32Array,samples:PackedVector2Array,through:PackedByteArray,
		front:PackedVector3Array,rear:PackedVector3Array,tint:PackedColorArray,rim:int,
		norm:Vector3,right:Vector3,up:Vector3,fractured:bool)->Array:
	var slots:=PackedInt32Array()
	slots.resize(samples.size())
	slots.fill(-1)
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var order:=PackedInt32Array()
	var back:=BACKING if fractured else EDGE
	for i in range(0,tris.size(),3):
		var a:=tris[i]
		var b:=tris[i+1]
		var d:=tris[i+2]
		if through[a] and through[b] and through[d]: continue
		if (samples[b]-samples[a]).cross(samples[d]-samples[a])<0.:
			var tmp:=b
			b=d
			d=tmp
		for k in range(i,i+3):
			var s:=tris[k]
			if slots[s]>=0: continue
			slots[s]=v.size()
			v.append(front[s])
			v.append(rear[s])
			n.append(norm)
			n.append(-norm)
			c.append(tint[s])
			c.append(back)
		order.append(slots[a])
		order.append(slots[d])
		order.append(slots[b])
		order.append(slots[a]+1)
		order.append(slots[b]+1)
		order.append(slots[d]+1)
	if order.is_empty(): return []
	for i in rim:
		var j:=(i+1)%rim
		var delta:=samples[j]-samples[i]
		var side:=(right*delta.x+up*delta.y).cross(norm).normalized()
		var edge:=v.size()
		v.append(front[i])
		v.append(front[j])
		v.append(rear[i])
		v.append(rear[j])
		for k in 4:
			n.append(side)
			c.append(EDGE)
		order.append(edge)
		order.append(edge+1)
		order.append(edge+2)
		order.append(edge+2)
		order.append(edge+1)
		order.append(edge+3)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=c
	data[Mesh.ARRAY_INDEX]=order
	return data

func fresh_fan(samples:PackedVector2Array,dim:Vector2,right:Vector3,up:Vector3,norm:Vector3,depth:Vector3):
	var rim:=samples.size()-1
	var back:=rim+1
	var count:=back*2+rim*4
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var order:=PackedInt32Array()
	v.resize(count)
	n.resize(count)
	c.resize(count)
	c.fill(EDGE)
	order.resize(rim*12)
	for i in back:
		var uv:=samples[i]/dim
		v[i]=right*(uv.x-.5)+up*(uv.y-.5)+norm*.5
		v[back+i]=v[i]-depth
		n[i]=norm
		n[back+i]=-norm
		c[i]=Color.WHITE
		c[back+i]=BACKING
	for i in rim:
		var j:=(i+1)%rim
		var delta:=samples[j]-samples[i]
		var side:=(right*delta.x+up*delta.y).cross(norm).normalized()
		var edge:=back*2+4*i
		v[edge]=v[i]
		v[edge+1]=v[j]
		v[edge+2]=v[back+i]
		v[edge+3]=v[back+j]
		for k in 4: n[edge+k]=side
		var flip:=delta.cross(samples[rim]-samples[i])<0.
		var b:=rim if flip else j
		var d:=j if flip else rim
		var f:=6*i
		order[f]=i
		order[f+1]=d
		order[f+2]=b
		order[f+3]=back+i
		order[f+4]=back+b
		order[f+5]=back+d
		f+=6*rim
		order[f]=edge
		order[f+1]=edge+1
		order[f+2]=edge+2
		order[f+3]=edge+2
		order[f+4]=edge+1
		order[f+5]=edge+3
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_COLOR]=c
	data[Mesh.ARRAY_INDEX]=order
	return data

func publish(result:Array):
	if result.is_empty(): return {}
	var data:Array=result[0]
	var shape=ConvexPolygonShape3D.new()
	shape.points=result[1]
	shape.margin=.0015
	# Keep the original triangle order, including all cut edges. The
	# submission queue releases the CPU arrays as soon as the page is built.
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return {"mid":result[2],"mesh":mesh,"shape":shape,"area":absf(result[3])*.5,"surface":data}

func measure(poly):
	var area=0.
	for i in poly.size(): area+=poly[i].cross(poly[(i+1)%poly.size()])
	return absf(area)*.5

# Keep one end close to the impact, even on the edge of a slab. Grow an
# irregular convex hull until its clipped area matches the requested share.
func breakout(dim,point,share):
	var poly=perimeter(dim)
	var radius=sqrt(dim.x*dim.y*share/PI)
	var center=point.clamp(Vector2.ONE*radius*.68,dim-Vector2.ONE*radius*.68)
	var orientation=rng.randf()*TAU
	var directions=[]
	for i in 9:
		var n=Vector2.from_angle(orientation+i*TAU/9.+rng.randf_range(-.14,.14))
		var r=(n.rotated(-orientation)*Vector2(1.23,.81)).length()*rng.randf_range(.73,1.18)
		directions.append([n,r])
	for trial in 5:
		poly=perimeter(dim)
		for a in directions:
			var bound=maxf(a[0].dot(center)+radius*a[1],a[0].dot(point)+.015)
			poly=clip(poly,a[0],bound)
		if absf(measure(poly)/(dim.x*dim.y)-share)<.002: break
		radius*=sqrt(share*dim.x*dim.y/measure(poly))
	return poly
