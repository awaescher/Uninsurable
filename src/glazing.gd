extends RefCounted
## Keep a triangulation per damaged pane. The visual mesh and the collision
## surface are rebuilt from the same surviving cells, in both directions.
var rng=RandomNumberGenerator.new()
var punctures=0
var released=0
var shattered=0
# A broken roof can release over a hundred panes at once. Allow full
# convex bodies for isolated breaks, then use the existing instanced
# fragment simulation. A pane itself is always cut at full resolution.
var moving_glass=0.
var last_break=0.
var cascades=0

func _init(): rng.seed=53712

# Sloping tops of the gable windows use the real outline from the first
# frame. Keep the same plane and coordinate system for cracks and shards.
func profile(h,s):
	var half=s.size*.5
	var pts=PackedVector3Array([Vector3(-half.x,-half.y,0.),Vector3(half.x,-half.y,0.),
		Vector3(half.x,s.profile.y-half.y,0.),Vector3(-half.x,s.profile.x-half.y,0.)])
	var hull=ConvexPolygonShape3D.new()
	var cloud=PackedVector3Array()
	for v in pts:
		cloud.append(v+Vector3.BACK*half.z)
		cloud.append(v-Vector3.BACK*half.z)
	hull.points=cloud
	s.body.get_child(0).shape=hull
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [0,2,1,0,3,2]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(pts[k])
	s.face=MeshInstance3D.new()
	s.face.mesh=st.commit()
	s.face.material_override=h.materials.pane
	s.face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.body.add_child(s.face)
	# Suppress the rectangular instance before the batch is baked.
	h.batches.pane[s.parts[0][1]]=Transform3D(Basis.IDENTITY,Vector3(0.,-40.,0.))

func make_cells(s,center,spill=false):
	var dim=Vector2(s.size.x,s.size.y)
	var sites=PackedVector2Array()
	var spacing=.31 if spill else .182
	var cols=ceili(dim.x/spacing)
	var rows=ceili(dim.y/spacing)
	for y in rows+1:
		for x in cols+1:
			var p=Vector2(x,y)
			if x>0 and x<cols: p.x+=rng.randf_range(-.37,.37)
			if y>0 and y<rows: p.y+=rng.randf_range(-.37,.37)
			var v=dim*p/Vector2(cols,rows)
			if spill or v.distance_to(center)>.29 or x==0 or x==cols or y==0 or y==rows: sites.append(v)
	if center.x>.02 and center.y>.02 and center.x<dim.x-.02 and center.y<dim.y-.02: sites.append(center)
	for i in (0 if spill else 17):
		var angle=i*TAU/17.+rng.randf_range(-.132,.132)
		for r in [.082,.159,.248,.365,.54]:
			var v=center+Vector2.from_angle(angle+rng.randf_range(-.053,.053))*r*rng.randf_range(.85,1.12)
			if v.x>.015 and v.y>.015 and v.x<dim.x-.015 and v.y<dim.y-.015: sites.append(v)
	if s.has("profile"):
		var inside=PackedVector2Array()
		for q in sites:
			var top=lerpf(s.profile.x,s.profile.y,q.x/dim.x)
			if q.y<top-.002 or is_equal_approx(q.y,dim.y):
				inside.append(Vector2(q.x,minf(q.y,top)))
		sites=inside
		s.face.queue_free()
	var index=Geometry2D.triangulate_delaunay(sites)
	var cells=[]
	for i in range(0,index.size(),3):
		var a=sites[index[i]]
		var b=sites[index[i+1]]
		var c=sites[index[i+2]]
		var area=(b-a).cross(c-a)*.5
		if absf(area)<.000003: continue
		var tri=PackedVector2Array([a,b,c] if area>0. else [a,c,b])
		cells.append([tri,(a+b+c)/3.,absf(area)])
	s.glazing={"left":cells,"hits":0,"cracks":[],"lost":0.}
	s.face=MeshInstance3D.new()
	s.face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.body.add_child(s.face)

# Follow undamaged edges inward from the perimeter. A sliver touching
# only a vertex cannot carry a sheet of glass.
func attached(cells,dim,deleted,profile_top=null):
	var edges={}
	var queue=[]
	var stays={}
	for cell in cells:
		var tri=cell[0]
		for k in 3:
			var a=tri[k]
			var b=tri[(k+1)%3]
			edges[Vector4(a.x,a.y,b.x,b.y)]=cell
			var mid=(a+b)*.5
			var top=dim.y if profile_top==null else lerpf(profile_top.x,profile_top.y,mid.x/dim.x)
			if minf(minf(mid.x,dim.x-mid.x),minf(mid.y,top-mid.y))<.0001 and not stays.has(cell[1]):
				queue.append(cell)
				stays[cell[1]]=true
	while not queue.is_empty():
		var tri=queue.pop_back()[0]
		for k in 3:
			var a=tri[k]
			var b=tri[(k+1)%3]
			var mate=edges.get(Vector4(b.x,b.y,a.x,a.y))
			if mate and not stays.has(mate[1]):
				stays[mate[1]]=true
				queue.append(mate)
	var kept=[]
	for cell in cells:
		if stays.has(cell[1]): kept.append(cell)
		else: deleted.append(cell)
	return kept

func opening(cell,point,r,phase):
	var v=cell[1]-point
	if v.length_squared()>r*r*5.2: return Geometry2D.is_point_in_polygon(point,cell[0])
	var a=v.angle()+phase
	var lobes=.98+.32*cos(3.*a)+.15*sin(7.*a)+.72*pow(maxf(0.,cos(5.*a+.46)),6.)
	return v.length()<r*lobes or Geometry2D.is_point_in_polygon(point,cell[0])

func strike(h,s,p,n,energy,scatter,collapse=false):
	var dir=s.body.basis.z
	if dir.dot(n)<0.: dir=-dir
	var dim=Vector2(s.size.x,s.size.y)
	var local=s.body.to_local(p)
	var point=(Vector2(local.x,local.y)+dim*.5).clamp(Vector2.ZERO,dim)
	var spill=false
	if h.layout==4:
		moving_glass=maxf(0.,moving_glass-(h.clock-last_break)*68.)
		last_break=h.clock
		spill=moving_glass>=156.
		if spill: cascades+=1
	if not s.has("glazing"):
		# Only simplify a sheet that is already completely unsupported.
		make_cells(s,point,spill and collapse)
		h.hide_part(s.parts[0])
	var sheet=s.glazing
	sheet.hits+=1
	collapse=collapse or sheet.hits>=5 or sheet.lost>dim.x*dim.y*.43
	var r=(.083 if scatter else .149)*clampf(sqrt(energy),.87,1.42)
	if sheet.hits>1: r*=1.+.28*sheet.hits
	var phase=rng.randf()*TAU
	var deleted=[]
	var remaining=[]
	for cell in sheet.left:
		if collapse or opening(cell,point,r,phase): deleted.append(cell)
		else: remaining.append(cell)
	if not collapse: remaining=attached(remaining,dim,deleted,s.get("profile"))
	for cell in deleted: sheet.lost+=cell[2]
	if not collapse and sheet.lost>dim.x*dim.y*.62:
		deleted.append_array(remaining)
		remaining.clear()
		collapse=true
	sheet.left=remaining
	deleted.sort_custom(func(a,b): return a[2]>b[2])
	var fx=h.game.effects
	if h.venue: h.venue.glass_changed(h,s,p,collapse or remaining.is_empty())
	var amount=0
	for cell in deleted:
		var xy=cell[1]-dim*.5
		var world=s.body.to_global(Vector3(xy.x,xy.y,0.))
		var vel=(world-p).normalized()*rng.randf_range(.14,1.17)-dir*rng.randf_range(.32,1.86)
		if not spill and amount<(23 if collapse else 9) and cell[2]>.00062:
			var part=fx.cutting.piece(cell[0],s.size,5,s.size.z)
			if part.is_empty(): continue
			var rb=fx.piece_body(part,s.body.transform.translated(-dir*(s.size.z+.028)),s.size,h.materials.crystal,s.p,s.size.z)
			rb.linear_velocity=vel
			rb.angular_velocity=Vector3(rng.randf()-.5,rng.randf()-.5,rng.randf()-.5)*12.
			rb.set_meta("glass",true)
			fx.keep_fragment(rb)
			amount+=1
			released+=1
		else:
			var size=sqrt(cell[2])
			fx.chunk(world,vel,Vector3(size,.015,size*1.41),"ice")
	if h.layout==4: moving_glass+=amount
	for i in (10 if spill else 58 if collapse else 29):
		var v=Vector3(rng.randf()-.5,rng.randf()-.35,rng.randf()-.5)*5.
		fx.chunk(p,v,Vector3(.022,.007,.051)*rng.randf_range(.32,1.38),"ice")
	h.game.sound.at("shatter" if collapse else "chinks",p,.3 if collapse else -4.,.88 if collapse else 1.19,true)
	if collapse or remaining.is_empty():
		shattered+=1
		h.game.stat("glass")
		return true
	punctures+=1
	sheet.cracks.append([point,r,phase])
	rebuild(h,s,dim)
	return false

# Decals do not project onto blended glass. Reuse the surviving triangles
# for a thin, masked colour layer, so a later hole also cuts the stain.
func stain(fx,s,hit,texture,size,upright=false):
	var node=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=texture
	mat.texture_repeat=false
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold=.43
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.45
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	s.body.add_child(node)
	var local=s.body.to_local(hit.position)
	var layer=[node,Vector2(local.x,local.y),size,signf(hit.normal.dot(s.body.basis.z)),upright]
	if not s.has("stains"): s.stains=[]
	s.stains.append(layer)
	fx.keep_mark(node)
	repaint(s,layer)

func repaint(s,layer):
	var node=layer[0]
	if not is_instance_valid(node): return
	var dim=Vector2(s.size.x,s.size.y)
	var cells
	if s.has("glazing"): cells=s.glazing.left
	else:
		var x=Vector2(dim.x,0)
		var y=Vector2(0,dim.y)
		cells=[[[Vector2.ZERO,x,dim]],[[Vector2.ZERO,dim,y]]]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for cell in cells:
		var a=cell[0]
		var mid=layer[1]+dim*.5
		var r=layer[2]*.5
		if not Rect2(a[0],Vector2.ZERO).expand(a[1]).expand(a[2]).intersects(Rect2(mid-Vector2.ONE*r,Vector2.ONE*r*2.)): continue
		for i in [0,2,1]:
			var v=a[i]-dim*.5
			var uv=(v-layer[1])/layer[2]+Vector2.ONE*.5
			if layer[4]: uv.y=1.-uv.y
			st.set_uv(uv)
			st.set_normal(Vector3.BACK*layer[3])
			st.add_vertex(Vector3(v.x,v.y,.011*layer[3]))
			count+=1
	node.visible=count>0
	if count: node.mesh=st.commit()

func rebuild(h,s,dim,fabric=false):
	for layer in s.get("stains",[]): repaint(s,layer)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(h.materials[s.parts[0][0]] if fabric else h.materials.pane)
	var shape=PackedVector3Array()
	var rim={}
	var lines=SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	lines.set_material(h.materials.flax if fabric else h.materials.fringe)
	for cell in s.glazing.left:
		var tri=cell[0]
		for k in [0,2,1]:
			var a=tri[k]
			var b=tri[(k+1)%3]
			var v=a-dim*.5
			var pt=Vector3(v.x,v.y,0.)
			st.set_uv(Vector2(a.x/dim.x,1.-a.y/dim.y))
			st.set_normal(Vector3.BACK)
			st.add_vertex(pt)
			shape.append(pt)
			# Shared edges are internal. Show only a few radial stress cracks on them.
			var key=Vector4(a.x,a.y,b.x,b.y)
			var reverse=Vector4(b.x,b.y,a.x,a.y)
			if not rim.has(reverse): rim[key]=[a,b]
			else:
				rim.erase(reverse)
				var mid=(a+b)*.5
				for scar in s.glazing.cracks:
					var v2=mid-scar[0]
					var d=v2.length()
					if d>scar[1]*6.4: continue
					var radial=absf(v2.normalized().dot(a.direction_to(b)))
					var f=d/scar[1]
					var score=cos(v2.angle()*9.+scar[2])
					if (radial>.92 and (score>-.08 or f<2.8)) or (f<2.19 and radial>.42) or absf(f-2.36)<.18 or (absf(f-3.1)<.25 and score>.24):
						edge(lines,a-dim*.5,b-dim*.5,(.00065+.00232*radial)*(1.-f/6.6))
						break
	for pair in rim.values():
		var a=pair[0]-dim*.5
		var b=pair[1]-dim*.5
		var offset=(a+b).abs()-dim
		if maxf(offset.x,offset.y)>-.0002:
			if not fabric: edge(lines,a,b,.0017)
			continue
		# A returned edge spans both faces. Its white highlight catches
		# the light even from an oblique angle.
		var v1=Vector3(a.x,a.y,.009)
		var v2=Vector3(b.x,b.y,.009)
		var thick=Vector3.FORWARD*(.018 if not fabric else .029)
		lines.set_normal(v1.direction_to(v2).cross(Vector3.BACK))
		for pt in [v1,v2,v1+thick,v2,v2+thick,v1+thick]: lines.add_vertex(pt)
		edge(lines,a,b,.0036 if not fabric else .0051)
	var mesh=st.commit()
	lines.commit(mesh)
	s.face.mesh=mesh
	var holes=ConcavePolygonShape3D.new()
	holes.backface_collision=true
	holes.set_faces(shape)
	s.body.get_child(0).shape=holes

func edge(st,a,b,width):
	var side=(b-a).orthogonal().normalized()*width
	var l=Vector3(a.x,a.y,.001)
	var r=Vector3(b.x,b.y,.001)
	var off=Vector3(side.x,side.y,0.)
	st.set_normal(Vector3.BACK)
	for v in [l-off,l+off,r-off,r-off,l+off,r+off]: st.add_vertex(v)
