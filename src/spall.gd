extends RefCounted
## Only an impacted cladding panel leaves its MultiMesh batch. Each box face
## has coarse patches. Only the patches under a scar acquire dense geometry.
const CHIP_SPAN=3.5
const GRID=8
const SIDE=GRID+1
const AXES=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const STONE=["night","walnut","sand","clay","paperwall","travertine","soffit","granite","smoked","grey","limestone","concrete_side","black","marble","onyx","slate","bronze","concrete"]
var dirty={}
var masonry=preload("res://src/masonry.gd").new()
var detached=0
var dents=0
var rng=RandomNumberGenerator.new()
var indices=PackedInt32Array()
var rear_fan=PackedInt32Array()
var jitter=PackedVector2Array()
var open_cells=0
var cladding_hits=0
var breakouts=0
var last_share=0.
var core_hits=0
var floor_hits=0
var floor_loose=0

func _init():
	rng.seed=6933
	for y in SIDE:
		for x in SIDE:
			jitter.append(Vector2(rng.randf_range(-.34,.34) if x>0 and x<GRID else 0.,rng.randf_range(-.34,.34) if y>0 and y<GRID else 0.))
			if x<GRID and y<GRID:
				var a=x+y*SIDE
				if rng.randf()<.5: indices.append_array(PackedInt32Array([a,a+SIDE,a+1,a+1,a+SIDE,a+SIDE+1]))
				else: indices.append_array(PackedInt32Array([a,a+SIDE,a+SIDE+1,a,a+SIDE+1,a+1]))

	# An unpunctured back is planar. Keep all perimeter samples for
	# neighboring perforations but connect them to a single center.
	for i in GRID:
		for side in 4:
			var a=[i,GRID+i*SIDE,SIDE*SIDE-1-i,(GRID-i)*SIDE][side]
			rear_fan.append_array(PackedInt32Array([(SIDE*SIDE)>>1,a,a+[1,SIDE,-1,-SIDE][side]]))

func strike(h,s,p,n,wear,scatter,style="",part_index=-1,source=Vector3.ZERO):
	var selected
	var outer=-INF
	var uv
	var face
	if n.length_squared()<.75: return ""
	for index in s.parts.size():
		if part_index>=0 and part_index!=index: continue
		var a=s.parts[index]
		if not a[0] in STONE or (a.size()>3 and a[3].loose): continue
		var t=a[2]
		t.origin+=s.body.position-s.p
		var size=t.basis.get_scale().abs()
		var basis=t.basis.orthonormalized()
		var v=basis.transposed()*n
		var axis=v.abs().max_axis_index()
		if masonry.slab(a):
			var q=basis.transposed()*(p-t.origin)
			if absf(q.x)>size.x*.5+.021 or absf(q.y)>size.y*.5+.021: continue
			# Erode the same skin even when the ray entered on a thin edge
			# or from the exposed back. Preserve the true incident normal for FX.
			var separation=absf(q.z)-size.z*.5
			if part_index<0 and (separation>.315 or -separation<outer): continue
			outer=-separation
			selected=a
			face=5
			uv=Vector2(q.x/size.x+.5,q.y/size.y+.5).clampf(.012,.988)
			continue
		if absf(v[axis])<.98 and part_index<0 and not s.get("natural",false): continue
		var normal=AXES[axis]*signf(v[axis])
		var r=AXES[(axis+1)%3]
		var up=normal.cross(r)
		var q=basis.transposed()*(p-t.origin)
		var local=q/size
		var x=local.dot(r)+.5
		var y=local.dot(up)+.5
		if x<-.004 or x>1.004 or y<-.004 or y>1.004: continue
		if size.dot(r.abs())<.18 or size.dot(up.abs())<.18: continue
		var offset=size[axis]*.5-q.dot(normal)
		if s.kind in ["pillar","wall","bay","wreck"] and a[0]!="concrete_side": continue
		if s.kind in ["pillar","wall","bay","wreck","core"]: offset=-absf(offset)
		if part_index<0 and (offset<-.39 or offset<outer): continue
		outer=offset
		selected=a
		face=axis*2+int(v[axis]>0.)
		uv=Vector2(x,y).clampf(0.,1.)
	if selected==null: return ""
	if s.kind in ["pillar","wall","wreck","bay"]:
		h.expose_core(s)
		masonry.split(s)
	if selected.size()==3:
		var inst=MeshInstance3D.new()
		inst.material_override=h.materials[selected[0]]
		var origin=h.part_origin(s.get("original",s),selected)
		inst.set_instance_shader_parameter("stone_origin",h.game.effects.anchor(origin))
		inst.layers=2 if selected[0] in ["black","concrete"] else 1
		inst.transform=Transform3D(s.body.basis,s.p).affine_inverse()*selected[2]
		s.body.add_child(inst)
		selected.append({"node":inst,"origin":origin,"size":selected[2].basis.get_scale().abs(),"sides":{},"wear":0.,"loose":false})
		h.hide_part(selected)
	var panel=selected[3]
	var owner=s.get("original",s)
	var index=owner.parts.find(selected)
	if owner.get("shapes",{}).has(index): panel.collider=owner.shapes[index]
	panel.wear+=wear*(1.39 if h.spa else 1.)
	var t=selected[2]
	t.origin+=s.body.position-s.p
	var base=(.031 if scatter else .052)*rng.randf_range(.85,1.21)
	if not scatter: base*=sqrt(wear)
	base*=1.+minf(.7,panel.wear*.032)
	var deep=clampf(base*.47,.009,.071)
	var radius=base
	var core=selected[0]=="concrete_side"
	if core:
		radius*=1.24
		deep=minf(.26,deep*4.9)
		panel.core=true
		var backing=s.get("original",s)
		backing.core_loss=backing.get("core_loss",0.)+wear
	var axis=face>>1
	var dim=Vector2(panel.size[(axis+1)%3],panel.size[(axis+2)%3])
	var patch=PackedVector2Array()
	var thickness=minf(minf(.022,deep*.65),panel.size[axis]*.49)
	var tile=(masonry.slab(selected) or selected[0]=="soffit") and face==5
	var paving=selected[0]=="black" and face==3 and s.kind=="floor"
	var brittle=selected[0] not in ["slate","bronze"]
	if tile and style not in ["fine","lamp"]: cladding_hits+=1
	if paving and style!="fine": floor_hits+=1
	var broad=(tile and cladding_hits%(2 if h.spa else 3)==0) or (paving and (floor_hits%3==0 or wear>1.45))
	if style=="fine": broad=false
	if style in ["cleave","deep","heavy","burst","nova","lamp","rim","corner","return_edge"] and (tile or paving): broad=true
	var exposed=false
	var damage=panel.sides.get(face,{})
	var cutter=h.game.effects.cutting
	if tile:
		exposed=cutter.depth_at(damage,uv)>=panel.size[axis]-.0005
		h.expose_core(s)
	panel.finish=selected[0]
	panel.veneer=tile or paving
	panel.skin=3 if paving else 5
	if paving:
		panel.deck_id=s.id
		panel.fx=h.game.effects
		s.paving=panel
		if style=="crush":
			panel.fx.release_facing(s,selected,true)
			panel.loose=true
			panel.node.hide()
			dirty.erase(panel.node.get_instance_id())
			paving_collision(panel,null)
			if s.has("anchors"): h.fittings.loss(h,s,0)
			floor_loose+=1
			return selected[0]
	if selected[0]=="concrete_side":
		core_hits+=1
		var host=s.get("original",s)
		if host.kind in ["pillar","wreck","bay","wall"]:
			h.game.effects.concrete_fall(p,n,wear)
			# Only actual contact with an exposed pillar counts. Keep
			# the secondary pass behind a breaking tile at its old strength.
			var direct=s.kind=="pillar" and (part_index>=0 or s.get("natural",false)) and style not in ["fine","corner","return_edge","deep","nova"]
			var incident=n if source.is_zero_approx() else source
			masonry.cut(h,host,panel,t,p,n,wear,incident if direct else Vector3.ZERO)
			if panel.get("natural",false) or not panel.voids.is_empty():
				dirty[panel.node.get_instance_id()]=panel
				return selected[0]
	if broad:
		var area=rng.randf_range(.074,.131) if paving else (rng.randf_range(.18,.32) if h.spa else rng.randf_range(.107,.196))
		if style=="cleave": area=rng.randf_range(.46,.51)
		if style=="burst": area=rng.randf_range(.5,.58) if wear>1.3 else rng.randf_range(.38,.46)
		if style=="deep": area=.63
		if style=="heavy": area=.31
		if style=="nova": area=.235
		if style=="rim": area=rng.randf_range(.17,.27)
		if style=="lamp": area=.275
		if style in ["corner","return_edge"]: area=rng.randf_range(.074,.115)
		patch=cutter.breakout(dim,uv*dim,area)
		if tile and style in ["corner","return_edge","cleave","burst"]:
			# Carry the scar through the narrow side of the slab. The
			# irregular clipped polygon and the debris share the same rim.
			var edge=int(uv.x>.5)
			if absf(uv.x-edge)*dim.x<.32:
				var p0=Vector2(edge,uv.y)*dim
				for corner in [p0+Vector2(0.,.135),p0-Vector2(0.,.135),uv*dim+Vector2(-.055 if edge else .055,0.)]:
					patch.append(corner.clamp(Vector2.ZERO,dim))
				patch=Geometry2D.convex_hull(patch)
				patch.remove_at(patch.size()-1)
		last_share=cutter.measure(patch)/(dim.x*dim.y)
		breakouts+=1
		if style=="burst":
			var axis2=Vector2.from_angle(rng.randf()*TAU)
			var mid=0.
			for corner in patch: mid+=axis2.dot(corner)/patch.size()
			for sign_value in [-1.,1.]:
				var piece=cutter.clip(patch,axis2*sign_value,mid*sign_value)
				if piece.size()>=3: h.game.effects.shear(t,n,piece,face,panel.size[axis],selected[0],panel.origin,damage)
		else: h.game.effects.shear(t,n,patch,face,panel.size[axis],selected[0],panel.origin,damage)
	elif brittle:
		var reach=base*CHIP_SPAN*(1.46 if not tile and rng.randf()<.26 else .79)
		if core:
			reach=minf(.49,radius*5.31)
			thickness=minf(.115,deep*.76)
		patch=cutter.flake(dim,uv*dim,reach)
		if not tile and not paving and not core and reach>base*4. and patch.size()>=3 and panel.get("last_peel",-1.)<h.clock-.05:
			panel.last_peel=h.clock
			h.game.effects.shear(t,n,patch,face,thickness,selected[0],panel.origin)
	if selected[0] in ["bronze","slate"]:
		h.game.effects.metal_contact(p,n)
	# Large secondary breaks get a coarser cut on pristine paving only.
	# Preserve the grid on every later hit so scars and collision agree.
	if paving and style=="rim" and not panel.sides.has(face):
		panel.sides[face]={"dims":Vector2i((dim/.39).ceil()),"cuts":{}}
	stamp(panel,face,uv,radius,deep,patch,thickness,broad)
	# A strike in a breached triangle acts on the concrete as well. Limit this
	# second visual pass to the backing. The structural loss is evaluated once.
	if paving and broad:
		var concrete=s.parts.filter(func(a): return a[0]=="concrete")
		if not concrete.is_empty(): strike(h,{"parts":concrete,"body":s.body,"p":s.p,"kind":"core","original":s},p,n,wear,scatter)
	if style!="return_edge" and (exposed or broad) and s.kind in ["bay","pillar","wall","wreck"]:
		var backing=s.parts.filter(func(a): return a[0]=="concrete_side")
		if not backing.is_empty():
			var inner={"parts":backing,"body":s.body,"p":s.p,"kind":"core","original":s}
			strike(h,inner,p,n,wear*.87,scatter)
			if exposed: h.game.sound.surface("concrete_side",p,wear,scatter,h.clock)
	dents+=1
	var area_lost=panel.get("loss",0.)
	if paving and (panel.wear>6. or area_lost>.31):
		panel.loose=true
		panel.node.visible=false
		dirty.erase(panel.node.get_instance_id())
		paving_collision(panel,null)
		h.game.effects.lift_paving(t,panel,uv)
		if s.has("anchors"): h.fittings.loss(h,s,0)
		floor_loose+=1
		return selected[0]
	if tile and s.kind!="ceiling" and (panel.wear>(7.5 if s.kind=="bay" else 11.5) or (area_lost>.39 and panel.wear>2.3) or area_lost>.59):
		rebuild(panel)
		panel.loose=true
		panel.node.visible=false
		dirty.erase(panel.node.get_instance_id())
		masonry.sync(panel)
		h.fittings.loss(h,owner,index)
		h.game.effects.peel(t,t.basis.z.normalized(),panel,face)
		detached+=1
		return selected[0]
	if tile and owner.has("anchors"): h.fittings.loss(h,owner,index,panel)
	dirty[panel.node.get_instance_id()]=panel
	return selected[0]

func stamp(panel,face,uv,radius,depth,patch=PackedVector2Array(),thickness=0.,breakout=false):
	var axis=face>>1
	var dim=Vector2(panel.size[(axis+1)%3],panel.size[(axis+2)%3])
	var blocks=Vector2i((dim/.19).ceil()).max(Vector2i.ONE)
	if not panel.sides.has(face): panel.sides[face]={"dims":blocks,"cuts":{}}
	else: blocks=panel.sides[face].dims
	var cuts=panel.sides[face].cuts
	var count=blocks*GRID
	var span=Vector2(count)
	var step=dim/span
	var limit=panel.size[axis]*(1. if panel.veneer else .88)
	var center=uv*span
	var bounds=Vector2.ONE*radius*1.35/step
	var start=Vector2i((center-bounds).floor()).max(Vector2i.ZERO)
	var end=Vector2i((center+bounds).ceil()).min(count)
	for corner in patch:
		start=start.min(Vector2i((corner/step).floor())).max(Vector2i.ZERO)
		end=end.max(Vector2i((corner/step).ceil())).min(count)
	var core_r=radius*.87
	var removed=0
	# Keep the edge profile separate from structural wear. A chipped
	# border cannot count as another impact or change a later breakout.
	var notch=panel.veneer and face==panel.skin
	var perimeter=PackedInt32Array()
	var width=count.x+1
	var mask=PackedByteArray()
	if notch: mask.resize(width*(count.y+1))
	for y in range(start.y,end.y+1):
		for x in range(start.x,end.x+1):
			var coord=Vector2(x,y)
			var sample=coord*step
			var d=sample.distance_to(uv*dim)/core_r
			var sheared=patch.size()>0 and Geometry2D.is_point_in_polygon(sample,patch)
			if not sheared and d>rng.randf_range(.85,1.3): continue
			var dent=thickness*rng.randf_range(.47,1.04) if sheared else 0.
			if d<1.17: dent=maxf(dent,depth*rng.randf_range(.82,1.)*(1.-.33*d))
			if dent<.0005: continue
			if breakout and sheared and panel.veneer and panel.skin==5 and y>0 and y<count.y: dent=limit
			elif x==0 or x==count.x or y==0 or y==count.y: dent=0.
			elif breakout and sheared: dent=limit
			var new_hole=false
			for by in range(maxi(0,(y-1)>>3),mini(blocks.y-1,y>>3)+1):
				for bx in range(maxi(0,(x-1)>>3),mini(blocks.x-1,x>>3)+1):
					var key=Vector2i(bx,by)
					if not cuts.has(key):
						var field=PackedFloat32Array()
						field.resize(SIDE*SIDE)
						cuts[key]=field
					var k=(y-by*GRID)*SIDE+x-bx*GRID
					var prior=cuts[key][k]
					var loss=dent+prior
					if panel.veneer and loss>=.034: loss=limit
					elif not panel.veneer: loss=minf(.59 if panel.get("core",false) else .094,loss)
					cuts[key][k]=minf(limit,loss)
					if prior<limit and loss>=limit: new_hole=true
			if new_hole:
				removed+=1
				if notch:
					var slot=y*width+x
					mask[slot]=1
					perimeter.append(slot)
	if not perimeter.is_empty():
		chip_edge(panel.sides[face],perimeter,mask,width,limit,panel.get("origin",Vector3.ZERO))
	panel.loss=panel.get("loss",0.)+float(removed)/(count.x*count.y)

# Fracture shoulders follow the missing cells, including holes that meet
# across patch borders. Neighboring blocks share the same shoulder samples.
# Rows of pale chips narrow and widen without consuming any gameplay RNG.
func chip_edge(surface,edge:PackedInt32Array,mask:PackedByteArray,width:int,limit:float,origin:Vector3):
	if not surface.has("lip"): surface.lip={}
	var dims:Vector2i=surface.dims
	var phase=origin.dot(Vector3(13.71,7.53,4.27))
	var cap=minf(.021,limit*.29)
	var height=dims.y*GRID
	for slot in edge:
		var y=slot/width
		var x=slot%width
		if x>0 and x<width-1 and y>0 and y<height and mask[slot-1] and mask[slot+1] and mask[slot-width] and mask[slot+width]: continue
		var width_noise=sin(x*.63+y*.29+phase)+.61*sin(y*1.38-x*.46+phase)
		var reach=3 if width_noise>.84 else (2 if width_noise>-.48 else 1)
		for dir in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var q=Vector2i(x,y)
			for i in reach:
				q+=dir
				if q.x<=0 or q.y<=0 or q.x>=width-1 or q.y>=height or mask[q.y*width+q.x]: break
				var noise=sin(q.x*61.7+q.y*25.63+phase)
				var amount=cap*(.70+.29*noise)*(1.-float(i)/reach)
				for by in range((q.y-1)>>3,(q.y>>3)+1):
					for bx in range((q.x-1)>>3,(q.x>>3)+1):
						var key=Vector2i(bx,by)
						var k=q.x-bx*GRID+(q.y-by*GRID)*SIDE
						if not surface.cuts.has(key):
							var pristine=PackedFloat32Array()
							pristine.resize(SIDE*SIDE)
							surface.cuts[key]=pristine
						if not surface.lip.has(key):
							var shelf=PackedFloat32Array()
							shelf.resize(SIDE*SIDE)
							surface.lip[key]=shelf
						surface.lip[key][k]=maxf(surface.lip[key][k],amount)

func flush():
	for panel in dirty.values():
		if is_instance_valid(panel.node) and not panel.loose: rebuild(panel)
	dirty.clear()

func rebuild(panel):
	if panel.get("natural",false) or (panel.has("voids") and not panel.voids.is_empty()):
		masonry.rebuild(panel)
		return
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colours=PackedColorArray()
	var tris=PackedInt32Array()
	var holes=0
	for f in 6:
		if panel.veneer and f==panel.skin-1: continue
		var axis=f>>1
		var normal=AXES[axis]*(1. if f%2 else -1.)
		var right=AXES[(axis+1)%3]
		var up=normal.cross(right)
		if f<2 and panel.veneer and panel.skin==5 and panel.sides.has(5):
			var front=panel.sides[5]
			var count=front.dims.y*GRID
			var side_x=0 if f==0 else front.dims.x*GRID
			for i in count:
				var k=Vector2i(side_x,i)
				var block=Vector2i(k.x>>3,k.y>>3).min(front.dims-Vector2i.ONE)
				var cut=front.cuts.get(block)
				var local=k-block*8
				if cut!=null and minf(cut[local.x+local.y*9],cut[local.x+local.y*9+9])>=panel.size.z-.0005: continue
				var offset=vertices.size()
				var lo=normal*.5+Vector3.UP*(float(i)/count-.5)
				var hi=lo+Vector3.UP/float(count)
				for pt in [lo-up*.5,hi-up*.5,lo+up*.5,hi+up*.5]:
					vertices.append(pt)
					normals.append(normal)
					colours.append(Color.WHITE)
				tris.append_array(PackedInt32Array([offset,offset+2,offset+1,offset+1,offset+2,offset+3]))
			continue
		var surface=panel.sides.get(f,{"dims":Vector2i.ONE,"cuts":{}})
		var u:Vector3=right/float(surface.dims.x)
		var v:Vector3=up/float(surface.dims.y)
		# Every damaged block on this face has the same local sample grid.
		# Compute its offsets once, without resampling the fracture pattern.
		var offsets=PackedVector3Array()
		if not surface.cuts.is_empty():
			offsets.resize(SIDE*SIDE)
			for k in SIDE*SIDE:
				var xy=Vector2(k%SIDE,floori(k/float(SIDE)))+jitter[k]
				offsets[k]=(u*xy.x+v*xy.y)/float(GRID)
		var contrast=2.12 if panel.get("core",false) else 18.
		var thickness:float=panel.size[axis]
		for y in surface.dims.y:
			for x in surface.dims.x:
				var base=vertices.size()
				var origin=(normal-right-up)*.5+u*x+v*y
				var depths=surface.cuts.get(Vector2i(x,y))
				if depths==null:
					for point in [origin,origin+u,origin+v,origin+u+v]:
						vertices.append(point)
						normals.append(normal)
						colours.append(Color.WHITE)
					tris.append_array(PackedInt32Array([base,base+2,base+1,base+1,base+2,base+3]))
					if panel.veneer and f==panel.skin:
						for k in 4:
							vertices.append(vertices[base+k]-normal)
							normals.append(-normal)
							colours.append(Color(.1,1.,1.,.6))
						tris.append_array(PackedInt32Array([base+4,base+5,base+6,base+5,base+7,base+6]))
					continue
				var through=panel.veneer and f==panel.skin
				# An entire missing patch has no vertices, backing or collision.
				# Keep the edge patches at full resolution for the fractured rim.
				var punctured=false
				if through:
					var empty=true
					var limit=panel.size[axis]-.0005
					for depth in depths:
						if depth<limit: empty=false
						else: punctured=true
						if punctured and not empty: break
					if empty:
						holes+=1
						continue
				# Separate top and fractured vertices leave a hard rim even in
				# grazing light. A vanished triangle is absent on both faces.
				const STRIDE=SIDE*SIDE
				var next=base+STRIDE*(3 if through else 2)
				vertices.resize(next)
				normals.resize(next)
				colours.resize(next)
				var field:PackedFloat32Array=depths
				if through and surface.has("lip"):
					var shoulder=surface.lip.get(Vector2i(x,y))
					if shoulder!=null:
						field=field.duplicate()
						for j in STRIDE: field[j]=maxf(field[j],shoulder[j])
				for k in STRIDE:
					var pt:Vector3=origin+offsets[k]
					var depth=field[k]
					var top=base+k
					vertices[top]=pt
					normals[top]=normal
					colours[top]=Color.WHITE
					vertices[top+STRIDE]=pt-normal*depth/thickness
					normals[top+STRIDE]=normal
					var pale=.08 if depth<.003 else .52
					var cover=1.-clampf(.18+depth*contrast,0.,1.)
					if through and depth>.0:
						# Loose grit catches light on the shoulder. Keep even
						# the back of a torn tile above absolute black.
						pale=lerpf(.09,.52,clampf(depth*47.,0.,1.))
						cover=maxf(.19,cover)
					colours[top+STRIDE]=Color(pale,1.,1.,cover)
					if through:
						vertices[top+2*STRIDE]=pt-normal
						normals[top+2*STRIDE]=-normal
						colours[top+2*STRIDE]=Color(.1,1.,1.,.6)
				for z in range(0,indices.size(),3):
					var ia=indices[z]
					var ib=indices[z+1]
					var ic=indices[z+2]
					var cut=field[ia]>0. or field[ib]>0. or field[ic]>0.
					if through and minf(field[ia],minf(field[ib],field[ic]))>=thickness-.0005:
						holes+=1
						continue
					var start=base+(STRIDE if cut else 0)
					tris.append(start+ia)
					tris.append(start+ib)
					tris.append(start+ic)
					if punctured:
						tris.append(base+STRIDE*2+ia)
						tris.append(base+STRIDE*2+ic)
						tris.append(base+STRIDE*2+ib)
				if through and not punctured:
					for k in rear_fan: tris.append(base+STRIDE*2+k)
	if holes>0 and not panel.has("pierced"):
		open_cells+=1
		panel.pierced=true
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colours
	data[Mesh.ARRAY_INDEX]=tris
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	panel.node.mesh=mesh
	# Expand the exact same triangle list for Jolt before discarding the
	# CPU buffers. Mesh.get_faces() here forced a GPU readback per tile.
	if panel.has("pierced") and (panel.has("deck_id") or panel.has("collider")):
		var faces=masonry.collision_faces(vertices,tris)
		if panel.has("deck_id"): paving_collision(panel,faces)
		else: masonry.sync(panel,faces)

func paving_collision(panel,faces):
	var host=panel.node.get_parent()
	if not panel.has("collider"):
		# The original box is shared by all floor tiles. Replace only this one.
		var base=host.get_child(0)
		var lower=BoxShape3D.new()
		lower.size=Vector3(1.6,.24,1.6)
		base.shape=lower
		base.position.y=-.045
		panel.collider=CollisionShape3D.new()
		host.add_child(panel.collider)
		panel.collider.position=panel.node.position
	if faces==null:
		panel.collider.disabled=true
	else:
		var shell=ConcavePolygonShape3D.new()
		shell.set_faces(Transform3D(Basis.from_scale(panel.size),Vector3.ZERO)*faces)
		panel.collider.shape=shell
	panel.fx.deposits.resettle(panel.fx,panel.deck_id)
