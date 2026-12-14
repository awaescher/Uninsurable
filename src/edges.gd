extends RefCounted
## Connect an exposed outer edge across two cladding faces. Interior tile
## seams never qualify. All dimensions are local to the section.
const WIDTH=.20
var breaks=0
var passages=0

func facing(h,s,point,n):
	for i in s.parts.size():
		var a=s.parts[i]
		if not h.structure_model.faces.masonry.slab(a) or (a.size()>3 and a[3].loose): continue
		var frame=a[2]
		if frame.basis.z.normalized().dot(n)<.97: continue
		var q=frame.affine_inverse()*point
		if absf(q.x)<.54 and absf(q.y)<.505 and absf(q.z)<1.9: return i
	return -1

func plan(h,s,p,n,d):
	if s.kind not in ["pillar","wall","bay","wreck"]: return {}
	var b=s.body.global_basis
	var local=b.transposed()*n
	var face=local.abs().max_axis_index()
	if face==1 or absf(local[face])<.97: return {}
	var side=2-face
	var q=s.body.to_local(p)
	var half=s.size*.5
	var gap=half[side]-absf(q[side])
	if gap>WIDTH+.0001 or gap<-.014 or absf(q[face])<half[face]-.112: return {}
	var entry=facing(h,s,p,n)
	if entry<0: return {}
	var edge=b[side]*signf(q[side])
	var depth=maxf(.0,half[face]-absf(q[face]))
	var vertex=p+edge*gap+n*depth
	var along=d.dot(edge)
	var length=maxf(0.,gap)/maxf(along,.0001)
	var cross_side=along>.001 and length<=.34 and depth-length*d.dot(n)<=.28
	var distance=clampf(depth-length*d.dot(n),.071,.249) if cross_side else .115
	var other=vertex-n*distance
	if cross_side: other.y=p.y+d.y*length
	var outward=edge
	var target=s
	var exit=facing(h,s,other,outward)
	if exit<0:
		# Wall ends can belong to a second, perpendicular section.
		# Reject a continuation of the same flat wall at a section seam.
		var probe=h.game.ray(vertex+edge*.065+n*.24,vertex+edge*.065-n*.19,1)
		if not probe.is_empty() and probe.normal.dot(n)>.94: return {}
		var adjacent=h.game.ray(other+edge*.32,other-edge*.25,1)
		if not adjacent.is_empty() and adjacent.collider.has_meta("section"):
			var id=adjacent.collider.get_meta("section")
			if id!=s.id and h.sections.has(id) and h.sections[id].kind in ["wall","bay","pillar"]:
				target=h.sections[id]
				other=adjacent.position
				exit=facing(h,target,other,outward)
		if exit<0 and s.kind in ["wall","bay"] and half[face]<.24:
			target=s
			outward=-n
			other=vertex-edge*.089-n*s.size[face]
			exit=facing(h,s,other,outward)
			if not cross_side and d.dot(n)<-.8:
				length=(2.*half[face]-depth)/-d.dot(n)
				var at=p+d*length
				if (vertex-at).dot(edge)<WIDTH and (vertex-at).dot(edge)>=0.:
					other=at
					cross_side=true
	if exit<0: return {}
	return {"id":s.id,"entry":entry,"p":p,"n":n,"outward":outward,"other":other,
		"target":target.id,"exit":exit,"go":cross_side and target.id==s.id,"end":p+d*length if cross_side else other}

func apply(h,edge,power,scatter,source):
	if not h.sections.has(edge.target): return false
	var faces=h.structure_model.faces
	var target=h.sections[edge.target]
	var chip=faces.strike(h,target,edge.other,edge.outward,.52,scatter,"return_edge",edge.exit)
	if chip=="": return false
	breaks+=1
	h.game.effects.spall(edge.other,edge.outward,clampf(power*.38,.44,1.08),scatter,source,chip)
	if not h.sections.has(edge.id): return false
	var host=h.sections[edge.id]
	# Remove the actual corner cells, without adding a second wear event
	# to the whole section. Rebuilt visuals and physics use the same voids.
	for a in host.parts:
		if a[0]!="concrete_side": continue
		if a.size()==3:
			# The core is recessed on first exposure. Project onto its
			# nearest corner even if the entry point is outside its box.
			var frame=a[2]
			var nearest=frame*(frame.affine_inverse()*edge.p).clampf(-.492,.492)
			faces.strike(h,host,nearest,edge.n,.28,false,"fine",host.parts.find(a))
		if a.size()<4 or not a[3].has("grid") or a[3].loose: continue
		var panel=a[3]
		var dim=Vector3(panel.grid)
		for j in 9:
			var point=edge.p.lerp(edge.end,j/8.)
			var uv=a[2].affine_inverse()*point+Vector3.ONE*.5
			if uv.y<.0 or uv.y>1.: continue
			var cell=Vector3i((uv.clampf(0.,.9999)*dim).floor())
			faces.masonry.release_cell(h,host,panel,a[2],cell,edge.n)
		faces.masonry.finish_cut(h,host,panel,a[2],edge.n)
		faces.dirty[panel.node.get_instance_id()]=panel
		if host.get("severed",false): h.remove_section(host.id,edge.p,edge.n,false)
		break
	if edge.go: passages+=1
	return edge.go

# Only the first pillar can receive a deep cut. Walk the actual section
# and remove a band of core cells along the ray, including oblique paths.
var tunnels=0
func bore(h,s,p,n,d):
	var local=s.body.to_local(p)
	var dir=s.body.global_basis.transposed()*d
	var length=INF
	var axis=-1
	for i in 3:
		if absf(dir[i])<.0001: continue
		var distance=(signf(dir[i])*s.size[i]*.5-local[i])/dir[i]
		if distance<length:
			length=distance
			axis=i
	if length<=.01 or axis==1 or axis<0: return false
	var end=p+d*length
	var outward=s.body.global_basis[axis]*signf(dir[axis])
	var faces=h.structure_model.faces
	for a in s.parts:
		if a[0]!="concrete_side": continue
		var frame=a[2]
		if a.size()==3 or not a[3].has("grid"):
			var nearest=frame*(frame.affine_inverse()*p).clampf(-.492,.492)
			faces.strike(h,s,nearest,n,.27,false,"fine",s.parts.find(a))
		if a.size()<4 or not a[3].has("grid"): return false
		var panel=a[3]
		var grid=panel.grid
		for x in grid.x:
			for z in grid.z:
				for y in grid.y:
					var cell=Vector3i(x,y,z)
					var site=frame*((Vector3(cell)+Vector3.ONE*.5)/Vector3(grid)-Vector3.ONE*.5)
					var nearest=Geometry3D.get_closest_point_to_segment(site,p,end)
					if site.distance_squared_to(nearest)>.077: continue
					faces.masonry.release_cell(h,s,panel,frame,cell,n if site.distance_to(p)<length*.5 else outward)
		faces.masonry.finish_cut(h,s,panel,frame,n)
		faces.dirty[panel.node.get_instance_id()]=panel
		var exit=facing(h,s,end,outward)
		if exit>=0:
			var chip=faces.strike(h,s,end,outward,1.3,false,"deep",exit)
			h.game.effects.spall(end,outward,1.5,false,-d,chip)
		tunnels+=1
		if s.get("severed",false): h.remove_section(s.id,p,n,false)
		return true
	return false
