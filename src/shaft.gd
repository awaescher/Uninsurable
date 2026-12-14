extends RefCounted
# Collapse around the broken foot. Integrate angular acceleration about an edge,
# then hand the individual courses back to the same material damage system.
var carrier
var pieces=[]
var length
var radius
var bottom
var base
var axis
var direction
var speed=.122
var angle=0.
var age=0.
var landing=[]
var original

var settle_first=false
var settled=false
var stump=0.
var bounce_time=0.
var slide_time=0.
var surface_y=0.
var offset=0.
var wet_time=0.
var moving_shapes=[]

func prepare(fx,stack,bias,settle=false):
	var h=fx.game.hall
	pieces=stack
	original=(stack.front().p+stack.back().p)*.5
	length=stack.size()*1.6
	radius=stack.front().size.x*.5
	base=Vector3(original.x,0.,original.z)
	bottom=original.y-length*.5
	settle_first=settle
	stump=maxf(.0,bottom-1.6) if settle else .0
	surface_y=bottom
	var inward=Vector3.LEFT*signf(original.x)
	var preferred=(inward*.74+bias.limit_length(.36)).normalized()
	var best=-INF
	# Search for a clear landing corridor. The central aisle is usually open.
	for index in 24:
		var candidate=Vector3.RIGHT.rotated(Vector3.UP,TAU*index/24.)
		var score=candidate.dot(preferred)
		for j in stack.size():
			var center=base+candidate*(.8+1.6*j+(radius*2.15 if stump>.01 else 0.))
			if absf(center.x)>8.4 or absf(center.z)>18.2 or h.floor_below(center)<0: score-=10.
			for previous in fx.shafts:
				var end=previous.base+previous.direction*previous.length
				if Geometry3D.get_closest_point_to_segment(center,previous.base,end).distance_to(center)<radius*2.35: score-=6.
			for id in fx.wrecks:
				if h.sections.has(id) and h.sections[id].p.distance_to(center)<radius*2.16: score-=6.
			for id in h.encounters.posts:
				if not h.sections.has(id): continue
				var post=h.sections[id].p*Vector3(1,0,1)
				if post.distance_to(base)<.1: continue
				if post.distance_to(center)<radius*2.35: score-=5.
		if score>best:
			best=score
			direction=candidate
	axis=Vector3.UP.cross(direction).normalized()
	carrier=AnimatableBody3D.new()
	carrier.sync_to_physics=false
	carrier.collision_layer=1
	carrier.collision_mask=0
	carrier.position=original
	carrier.set_meta("shaft",true)
	fx.add_child(carrier)
	for section in stack:
		var visuals=Node3D.new()
		carrier.add_child(visuals)
		visuals.position=section.p-original
		# Transfer the actual damaged surfaces along with the render meshes.
		# An opening must stay open in motion as well as after landing.
		var shapes=[]
		for child in section.body.get_children():
			if child is CollisionShape3D and not child.disabled:
				child.reparent(carrier,true)
				shapes.append([child,child.position])
			if child is MultiMeshInstance3D or child is MeshInstance3D:
				child.reparent(visuals,true)
		for a in section.parts:
			if a.size()>3: continue
			var mesh=MeshInstance3D.new()
			mesh.mesh=h.batches[a[0]].mesh
			mesh.material_override=h.materials[a[0]]
			if mesh.material_override is ShaderMaterial: mesh.set_instance_shader_parameter("stone_origin",fx.anchor(a[2].origin))
			mesh.transform=a[2].translated(-section.p)
			visuals.add_child(mesh)
		landing.append(visuals)
		moving_shapes.append(shapes)
	fx.game.sound.at("bisect",base+Vector3.UP*1.6,.6,.54,true)

func tick(fx,dt):
	age+=dt
	if settle_first and not settled:
		# Lose the missing course vertically. Keep the shaft upright until
		# it strikes the surviving stump or floor, then let it overbalance.
		surface_y=maxf(stump,bottom-4.905*age*age)
		carrier.position=base+Vector3.UP*(surface_y+length*.5)
		if surface_y<=stump:
			settled=true
			var site=base+Vector3.UP*stump
			fx.game.sound.at("impact_low",site,.2,.65,true)
			fx.game.sound.at("bisect",site,-2.,.83,true)
			fx.game.thump(.38,.47,.16)
			fx.powder.impact(site,Vector3.UP,Vector3.UP,1.5)
			fx.splinter(site,Vector3.UP,26,false,false)
			speed=.21
		return false
	if settle_first and bounce_time<.085:
		bounce_time+=dt
		return false
	speed+=dt*(.40+5.12/maxf(length,2.4)*sin(angle))
	angle=minf(PI*.5,angle+dt*speed)
	if stump>.01:
		offset=radius*2.15*smoothstep(.04,1.05,angle)
		if offset>radius*(1.+cos(angle)):
			slide_time+=dt
		surface_y=maxf(0.,stump-4.905*slide_time*slide_time)
	elif not settle_first:
		surface_y=maxf(0.,bottom-4.905*age*age)
	carrier.basis=Basis(axis,angle)
	carrier.position=base+direction*offset+carrier.basis.y*(length*.5)+Vector3.UP*(surface_y+radius*sin(angle))
	if angle<PI*.5 or surface_y>.01: return false
	var h=fx.game.hall
	if h.spa:
		# A broken course over the pool settles to the bed. Its neighbours
		# on dry stone keep their own contact height.
		var sinking=false
		for i in landing.size():
			var point=landing[i].global_position
			var tile=h.floor_below(point)
			if not h.sections.has(tile) or not h.sections[tile].get("wet",false): continue
			if wet_time==0.: h.spa.water.impact(h,point,1.8,"debris")
			var bed=h.paving_height(point,tile)
			var depth=maxf(bed,-4.905*wet_time*wet_time)
			var down=carrier.basis.transposed()*Vector3.UP*depth
			landing[i].position=pieces[i].p-original+down
			for pair in moving_shapes[i]: pair[0].position=pair[1]+down
			if depth>bed: sinking=true
		wet_time+=dt
		if sinking: return false
	carrier.collision_layer=0
	for j in pieces.size():
		var old=pieces[j]
		var pose=landing[j].global_transform
		var point=pose.origin
		var id=h.floor_below(point)
		var wreck=h.section("wreck",point,old.size,10.,pose.basis.get_euler())
		for key in ["natural","cage","steel","aggregate","bent","steel_rest","grain_pos","trim_start","anchors"]:
			if old.has(key): wreck[key]=old[key]
		wreck.core_loss=old.get("core_loss",0.)
		var transform=pose.translated_local(-old.p)
		wreck.rest_origins=PackedVector3Array()
		wreck.rest_center=old.p
		for a in old.parts:
			wreck.rest_origins.append(a[2].origin)
			a[2]=transform*a[2]
			wreck.parts.append(a)
			if a.size()==3:
				h.batches[a[0]].set_instance_transform(a[1],a[2])
			elif not a[3].loose:
				a[3].node.reparent(wreck.body,true)
		for child in landing[j].get_children():
			if child is MultiMeshInstance3D: child.reparent(wreck.body,true)
		if old.has("shapes"): h.structure_model.faces.masonry.split(wreck)
		if id<0 or (pieces.size()>2 and j==pieces.size()-1):
			h.remove_section(wreck.id,point,Vector3.UP,true)
		else:
			h.depend(wreck,[id])
			if not h.dependents.has(id): h.dependents[id]=[]
			h.dependents[id].append(wreck.id)
			fx.wrecks.append(wreck.id)
			if wreck.core_loss==0. and not wreck.parts.any(func(a):return a.size()>3 and a[3].has("voids") and not a[3].voids.is_empty()):
				fx.deposits.cover(wreck,true)
			var n=-carrier.basis.x if carrier.basis.x.y<-.65 else carrier.basis.x if carrier.basis.x.y>.65 else carrier.basis.z*signf(carrier.basis.z.y)
			fx.aftershocks.append([wreck.id,point+n*radius+carrier.basis.y*.27,n])
		if id>=0:
			var c=Vector3(point.x,h.paving_height(point,id),point.z)
			# Damage is distributed along the contact line. A second load can
			# take out an already weakened span.
			for i in 18:
				if h.structure_model.erode(h.sections[id],c,1.52):
					h.remove_section(id,c,Vector3.UP,true)
					break
		fx.shower(point,Vector3.UP,false)
		fx.splinter(point,Vector3.UP,31,false,false)
	carrier.queue_free()
	var contact=base+direction*offset
	fx.slam(contact,contact+direction*length,radius)
	return true
