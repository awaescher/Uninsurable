extends RefCounted
## Each diffuser, sign or light strip is a separate hit surface, with its own
## draw instance. A light follows the nearest emitter on the same host only.
const BRIGHT=["lagoon","window","frost","opal","lamp","exit","amber","signal","button"]
var total=0
var dark=0
var metal_count=0

# Keep each housing with its own diffuser instead of leaving isolated
# strips of trim in the wall batch after a failure.
func casing(host,first):
	var parts=host.parts.slice(first)
	host.parts.resize(first)
	if not host.has("casings"): host.casings={}
	for a in parts:
		if a[0] in BRIGHT: host.parts.append(a)
	host.casings[first]=parts.filter(func(a):return a[0] not in BRIGHT)

func install(h):
	for host in h.sections.values():
		if host.kind=="light":
			total+=1
			continue
		if host.kind in ["halo","hanger"] or (host.kind=="glass" and not host.has("pane")): continue
		var lights=[]
		var kept=[]
		var strips=[]
		for index in host.parts.size():
			var part=host.parts[index]
			var tr=part[2]
			var size=tr.basis.get_scale().abs()
			if h.layout==1 and host.kind=="pillar" and part[0] in ["bronze","slate"] and size.y>1.5:
				strips.append(part)
				continue
			var trim=host.kind in ["bay","roof","wall","frame","desk","lift"] and part[0] in ["iron","slate","bronze","alloy"]
			var longest=size[size.max_axis_index()]
			var cross_section=size.x*size.y*size.z/longest
			trim=trim and longest>.27 and cross_section<.031 and cross_section>.00023
			if not part[0] in BRIGHT and not trim:
				kept.append(part)
				continue
			var orientation=tr.basis.orthonormalized()
			var fitting=h.section("trim" if trim else "light",tr.origin,size.max(Vector3.ONE*(.019 if trim else .042)),.38,orientation.get_euler())
			fitting.parts.append(part)
			if host.get("casings",{}).has(index):
				fitting.casing=host.casings[index]
				fitting.parts.append_array(fitting.casing)
			fitting.mount=host.id
			fitting.cover=part[0]
			fitting.thin=host.get("thin",false) or part[0] in ["window","frost","opal","lamp"]
			fitting.body.collision_layer=32
			h.depend(fitting,[host.id])
			if not host.has("fittings"): host.fittings=[]
			host.fittings.append(fitting.id)
			if trim: metal_count+=1
			else:
				lights.append(fitting)
				total+=1
		host.parts=kept
		if not strips.is_empty():
			# Keep these in the existing batch. A removable tail preserves the
			# indices of every collision panel on standing and fallen posts.
			host.trim_start=kept.size()
			host.anchors={}
			for i in kept.size():
				if h.structure_model.faces.masonry.slab(kept[i]): host.anchors[i]=[]
			host.parts.append_array(strips)
		host.erase("casings")
		if lights.is_empty(): continue
		for node in host.body.get_children():
			if not (node is Light3D or node is Label3D): continue
			var selected
			var best=INF
			for f in lights:
				if node is Label3D and f.cover!="exit": continue
				var distance=node.global_position.distance_squared_to(f.p)
				if distance<best:
					best=distance
					selected=f
			if selected!=null: node.reparent(selected.body,true)

func outage(h,s,p,n,chain):
	dark+=1
	for node in s.body.get_children():
		if node is Light3D: node.light_energy=0.
		node.visible=false
	var powered=s.cover!="window"
	h.game.effects.outage(p,n,powered)
	for part in s.get("casing",[]): h.game.effects.drop_part(s,part,s.body.basis.z)
	if powered and not chain and h.sections.has(s.mount) and randf()<.31:
		var conductor=metal_near(h,h.sections[s.mount],p)
		if conductor!=null: h.game.effects.bridge(p,conductor)
	h.game.stat("glass")
	if chain or not powered or not h.sections.has(s.mount): return
	var host=h.sections[s.mount]
	var fx=h.game.effects
	if host.kind in ["bay","wall","pillar"]:
		var out=host.body.basis.z
		if host.kind=="pillar":
			var v=(p-host.p)*Vector3(1,0,1)
			out=Vector3.RIGHT*signf(v.x) if absf(v.x)>absf(v.z) else Vector3.BACK*signf(v.z)
		h.structure_model.faces.strike(h,host,p,out,1.36,false,"lamp")
		fx.powder.impact(p,out,out,1.2)
	elif host.kind=="roof":
		var closest
		var distance=INF
		for id in h.dependents.get(host.id,[]):
			if not h.sections.has(id): continue
			var other=h.sections[id]
			if other.kind!="ceiling": continue
			var d=other.p.distance_squared_to(p)
			if d<distance:
				distance=d
				closest=other
		if closest:
			var q=closest.body.to_local(p)
			q=q.clamp(-closest.size*.43,closest.size*.43)
			q.z=closest.size.z*.5
			var site=closest.body.to_global(q)
			h.structure_model.faces.strike(h,closest,site,Vector3.DOWN,1.4,false,"lamp")
			closest.hp-=1.5
			fx.ceiling_rain(site,.52)
			if closest.hp<=0.: h.remove_section(closest.id,site,Vector3.DOWN,false)

# Only compare a light with its own local facing. Store the attachment
# points in the same UV chart used by spall, including rotated rear panels.
func bind_panels(h):
	for s in h.sections.values():
		if s.kind=="ceiling" and h.pendant.hanger>=0:
			attach(s,0,h.sections[h.pendant.hanger])
		if s.kind!="light": continue
		var host=h.sections[s.mount]
		if host.kind=="floor" and s.cover=="lagoon":
			host.anchors={0:[[s.id,Vector2(.5,.5)]]}
		elif host.kind=="roof":
			for id in h.dependents.get(host.id,[]):
				var tile=h.sections[id]
				if tile.kind=="ceiling": attach(tile,0,s)
		elif host.kind in ["bay","wall","pillar"]:
			for index in host.parts.size():
				if h.structure_model.faces.masonry.slab(host.parts[index]):
					attach(host,index,s)
			# The Lobby cornice projects below its row. The top of the
			# next facing down sits immediately behind the strip.
			if host.kind=="bay" and not s.has("support_count"):
				for below in h.supports.get(host.id,[]):
					var lower=h.sections.get(below)
					if lower==null or lower.kind!="bay": continue
					for i in lower.parts.size():
						if h.structure_model.faces.masonry.slab(lower.parts[i]):
							attach(lower,i,s)

func attach(host,index,s):
	var frame=host.parts[index][2]
	var basis=frame.basis.orthonormalized()
	var half=frame.basis.get_scale().abs()*.5
	var at=basis.transposed()*(s.p-frame.origin)
	var axes=basis.transposed()*s.body.basis.scaled_local(s.size*.5)
	var reach=axes.x.abs()+axes.y.abs()+axes.z.abs()
	# A wraparound strip also spans the faces on the far side of the post.
	if at.z<-.036 and at.z+reach.z<0.: return
	if at.z>(1.35 if s.get("pendant_strip",false) else .59): return
	if absf(at.x)>half.x+reach.x or absf(at.y)>half.y+reach.y+.004: return
	var contact=at.clamp(-half*.92,half*.92)/half
	var uv=Vector2(contact.x,contact.y)*.5+Vector2.ONE*.5
	if not host.has("anchors"): host.anchors={}
	if not host.anchors.has(index): host.anchors[index]=[]
	host.anchors[index].append([s.id,uv])
	s.support_count=s.get("support_count",0)+1

func release_strips(h,host,index,panel):
	var face=host.parts[index]
	# A whole shaft can transfer to the moving assembly with its skin intact.
	if panel==null and (face.size()==3 or not face[3].loose): return
	var frame=face[2]
	var inverse=frame.affine_inverse()
	for i in range(host.parts.size()-1,host.trim_start-1,-1):
		var strip=host.parts[i]
		var at=inverse*strip[2].origin
		if absf(at.x)>.51 or absf(at.z)>.5: continue
		if panel!=null:
			var uv=Vector2(clampf(at.x+.5,.012,.988),.5)
			if h.game.effects.cutting.depth_at(panel.sides.get(5,{}),uv)<panel.size.z-.0005: continue
		h.hide_part(strip)
		h.game.effects.drop_part(host,strip,frame.basis.z.normalized())
		host.parts.remove_at(i)
		if host.has("rest_origins"): host.rest_origins.remove_at(i)

func loss(h,host,index,panel=null):
	if not host.has("anchors") or not host.anchors.has(index): return
	if host.has("trim_start"): release_strips(h,host,index,panel)
	for entry in host.anchors[index]:
		if not h.sections.has(entry[0]): continue
		if panel!=null and h.game.effects.cutting.depth_at(panel.sides.get(5,{}),entry[1])<panel.size.z-.0005: continue
		var s=h.sections[entry[0]]
		h.remove_section(s.id,s.body.position,host.parts[index][2].basis.z.normalized(),true)

# No separate stone skin on doors, counters and metal housings. Only a
# contact inside the footprint of the fixture can damage its rear mount.
func contact(h,part,p,n):
	var host=h.sections.get(part.get("mount",part.id))
	if host==null: return
	for id in h.dependents.get(host.id,[]):
		var s=h.sections.get(id)
		if s==null or s.kind!="light": continue
		var gap=(s.body.to_local(p).abs()-s.size*.5).max(Vector3.ZERO)
		if gap.length()<(.25 if host.has("pane") else .127): h.remove_section(id,s.body.position,n,true)

# Search the actual local metal pieces only at the instant of an outage.
func metal_near(h,host,p):
	var target=null
	var best=.8
	for id in [host.id]+host.get("fittings",[]):
		var s=h.sections.get(id)
		if s==null or s.get("failing",false) or (id!=host.id and s.kind!="trim"): continue
		for a in s.parts:
			if a[0] not in ["iron","bronze","slate","alloy"]: continue
			var tr=a[2].translated(s.body.position-s.p)
			var local=tr.affine_inverse()*p
			var site=tr*local.clampf(-.5,.5)
			var d=p.distance_to(site)
			if d>.08 and d<best and site.y>.2:
				target=site
				best=d
	return target
