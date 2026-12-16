extends RefCounted
## Sectional arcade model in dimensionless units. This is not a building solver.
## Keep surface wear independent of the load paths to the slab above.
const SOLID=["pillar","wall","bay","floor","roof","lift"]
const N=7
var rests={}
var threshold={}
var faces=preload("res://src/spall.gd").new()

func connect_structure(h):
	var caps=[]
	var slab=[]
	for s in h.sections.values():
		if s.kind=="floor": slab.append(s)
		if s.kind in ["wall","bay","pillar"] and s.p.y>6.9: caps.append(s)
	for s in h.sections.values():
		if s.kind=="pillar" and s.p.y<1.6:
			# Fractional footprint over every intersected floor plate.
			var weights={}
			# A wider hidden plinth transfers compression past the finish joints.
			var base=s.size+Vector3(.68,0,.68)
			for tile in slab:
				var half=(base+tile.size)*.5
				var x=minf(minf(base.x,tile.size.x),half.x-absf(s.p.x-tile.p.x))
				var z=minf(minf(base.z,tile.size.z),half.z-absf(s.p.z-tile.p.z))
				if x>.001 and z>.001: weights[tile.id]=x*z
			anchor(h,s.id,weights,.39)
		elif s.kind=="roof" and not h.spa and not h.fitout:
			# Nearby caps and perimeter walls share the slab. Distance attenuates
			# each reaction. Do not start a domino chain between adjacent spans.
			var weights={}
			for top in caps:
				var v=(s.p-top.p)*Vector3(1,0,1)
				var d2=v.length_squared()
				if d2>100.: continue
				var scale=1. if top.kind=="pillar" else .28
				weights[top.id]=scale/(.83+d2)
			anchor(h,s.id,weights,.31)

func anchor(h,id,weights,fraction):
	if weights.is_empty(): return
	var total=0.
	for value in weights.values(): total+=value
	h.depend(h.sections[id],weights.keys())
	rests[id]=weights
	threshold[id]=fraction*total

func supported(h,id):
	if not h.supports.has(id): return true
	if rests.has(id):
		var total=0.
		for support in rests[id]:
			if h.sections.has(support): total+=rests[id][support]
		return total+.00001>=threshold[id]
	for support in h.supports[id]:
		if h.sections.has(support): return true
	return false

func apply_hit(h,s,pos,n,energy,scatter,fracture_style,source_dir,part_index):
	var load=clampf(sqrt(energy/1.54),.42,1.52)
	# Multiple sub-impacts carry a share of the same event, even across seams.
	var wear=load*(.155 if scatter else 1.)
	if fracture_style=="burst":
		wear=1.42 if energy>7. else 1.12
		load=2.24 if energy>7. else 1.89
	elif fracture_style=="heavy":
		load=1.85
		wear=1.92
	elif fracture_style=="deep":
		load=2.48
		wear=2.8
	if s.kind=="light": return true
	if s.kind in SOLID or s.kind=="wreck":
		var chip=faces.strike(h,s,pos,n,wear,scatter,fracture_style,part_index,source_dir)
		if chip=="":
			h.game.effects.mark(s.body,pos,n,randf_range(.065,.11)*load*1.08)
		h.game.effects.spall(pos,n,load,scatter,source_dir,chip)
		h.game.sound.surface(s.kind if chip=="" else chip,pos,load,scatter,h.clock)
		if s.kind=="wreck" or ((h.spa or h.fitout) and s.kind=="roof"):
			s.hp-=wear
			return s.hp<=0.
		# A missing facade cannot break a standing post. Only the visible
		# core grid can sever it. Blast loads are handled separately.
		if s.kind=="pillar": return s.get("severed",false)
		return erode(s,pos,wear)
	# Furniture and glass are separate from the building frame.
	var rate={"halo":1.25,"glass":1.45,"frame":.32,"seat":.54,"desk":.27}.get(s.kind,.45)
	s.hp-=wear*rate
	if s.hp<=0.: return true
	h.game.effects.mark(s.body,pos,n,randf_range(.06,.13)*load*1.08)
	if s.kind in ["frame","seat","halo"]:
		h.game.effects.metal_contact(pos,n)
	else: h.game.effects.chips(pos,n,load,scatter)
	h.game.sound.surface(s.kind,pos,load,scatter,h.clock)
	return false

# Surface wear of walls and slabs. Posts use the actual grid exclusively.
func erode(s,pos,wear,hits:int=1):
	if s.kind=="pillar": return s.get("severed",false)
	var q=(s.body.to_local(pos)/s.size+Vector3.ONE*.5).clampf(0.,.9999)
	var band=0
	var uv=Vector2(q.x,q.z) if s.kind in ["floor","roof"] else Vector2(q.x,q.y)
	if s.kind in ["wall","bay"] and s.size.z>s.size.x: uv.x=q.z
	if not s.has("slices"): s.slices={}
	if not s.slices.has(band):
		var cells=PackedFloat32Array()
		cells.resize(N*N)
		s.slices[band]=cells
	var plane:PackedFloat32Array=s.slices[band]
	var resistance:float={"floor":1.27,"roof":3.25,"bay":1.62,"wall":1.55,"lift":1.46}[s.kind]
	var site:Vector2=uv*N
	# All contacts along one shaft impact hit the same location. Keep the
	# original summation and tie order, but project the grid just once.
	var distances:=PackedFloat64Array()
	distances.resize(N*N)
	for i in N*N:
		distances[i]=Vector2(i%N+.5,floori(i/float(N))+.5).distance_squared_to(site)
	var limit:=.33 if s.kind in ["roof","floor"] else .47
	for contact in hits:
		var nearest:=-1
		var distance:=INF
		var loss:=0.
		for i in N*N:
			if plane[i]<.999 and distances[i]<distance:
				distance=distances[i]
				nearest=i
			loss+=plane[i]
		if nearest<0: return true
		var delta:=minf(1.-plane[nearest],wear/(resistance*(1.+distance*.022)))
		plane[nearest]+=delta
		loss+=delta
		var fraction:=1.-loss/float(N*N)
		s.integrity=minf(s.get("integrity",1.),fraction)
		if fraction<limit: return true
	return false

func shock(s):
	# A second event or pre-existing critical damage can finish a weakened post.
	if s.get("shaken",false) or s.get("integrity",1.)<.56: return true
	s.shaken=true
	s.core_loss=maxf(7.,s.get("core_loss",0.))
	s.integrity=minf(.41,s.get("integrity",1.))
	return false
