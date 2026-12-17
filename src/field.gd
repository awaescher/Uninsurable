extends Node3D
## Rendering and collision use a single trajectory in world space.
const LOBBY_LENGTH=38.4
const INNER_RADIUS=2.
const GOLDEN_ANGLE=2.39996323
var g
var shots=[]
var held=[]
var active=false
const REQUIRED=3
var charge=0
var armed=false
var stakes=preload("res://src/stakes.gd").new()
var amount=0.
var age=0.
var clock=0.
const CATCH_SPEED=16.5
const FLIGHT_SCALE=1.4
var palm
var world_glove
var body_mesh
var band_mesh
var trail_mesh
var trail_material
var stones=[]
var caught=0
var returned=0
var contacts=0
var fired=0
var rebounds=0
var skims=0
const HARD=["pillar","floor","wall","bay","ceiling","lift","frame"]
const SKIM_LIMIT=.42
var skip_rng=RandomNumberGenerator.new()
var gap=[0,0]
var rebound=0.
var rng=RandomNumberGenerator.new()

func setup(manager):
	g=manager
	add_child(stakes)
	rng.seed=12363
	if g.tester: skip_rng.seed=66017
	else: skip_rng.randomize()
	for i in 2: gap[i]=skip_rng.randi_range(5,10)
	for material in g.hall.materials.values():
		if material is ShaderMaterial and material.shader==preload("res://shaders/onyx.gdshader") and material not in stones:
			stones.append(material)
	palm=preload("res://art/palm.glb").instantiate()
	add_child(palm)
	for mesh in palm.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.layers=8
		preload("res://src/view_materials.gd").dress(mesh)
	world_glove=palm.find_child("Palm",true,false).duplicate()
	world_glove.layers=4
	world_glove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	world_glove.hide()
	add_child(world_glove)
	palm.hide()
	var copper=StandardMaterial3D.new()
	copper.albedo_color=Color("df9752")
	copper.metallic=.87
	copper.roughness=.21
	copper.emission_enabled=true
	copper.emission=Color("713a14")
	# Spun copper with a rounded front and a recessed black heel.
	var lathe=SurfaceTool.new()
	lathe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=[Vector2(.0,-.027),Vector2(.008,-.027),Vector2(.011,-.029),
		Vector2(.013,-.027),Vector2(.013,-.023),Vector2(.011,-.022),Vector2(.011,-.020),
		Vector2(.013,-.019),Vector2(.013,.006),Vector2(.012,.012),Vector2(.0095,.019),
		Vector2(.005,.025),Vector2(.0,.026)]
	copper.vertex_color_use_as_albedo=true
	for i in 20:
		var theta=TAU*float(i)/20.
		for j in range(1,rings.size()):
			for k in [0,2,1,2,3,1]:
				var angle=theta+float(k%2)*TAU/20.
				var q=rings[j-1+(k>>1)]
				lathe.set_color(Color(.18,.15,.13) if j==1 or j in [5,6] else Color.WHITE)
				lathe.add_vertex(Vector3(sin(angle)*q.x,q.y,cos(angle)*q.x))
	lathe.generate_normals()
	body_mesh=lathe.commit()
	body_mesh.surface_set_material(0,copper)
	var line=copper.duplicate()
	line.emission=Color("ffcd77")
	line.emission_energy_multiplier=.59
	band_mesh=CylinderMesh.new()
	band_mesh.top_radius=.0133
	band_mesh.bottom_radius=.0133
	band_mesh.height=.0019
	band_mesh.radial_segments=18
	band_mesh.material=line
	trail_mesh=QuadMesh.new()
	trail_material=ShaderMaterial.new()
	trail_material.shader=preload("res://shaders/wake.gdshader")

func launch(origin,dir,power,hostile=false,injury=0.,scatter=false,style="",show=true,primary=true):
	var shot={"p":origin,"start":origin,"v":dir.normalized(),"power":power,
		"hostile":hostile,"injury":injury,"scatter":scatter,"style":style,"distance":0.,
		"passed":{},"through":[],"body":null,"trail":null,"phase":rng.randf_range(0.,TAU),"sent":false}
	shot.draw=show
	shot.primary=primary
	fired+=1
	if style=="stake" or active or g.player.slow or g.photo.advancing: shots.append(shot)
	else: advance(shot,RANGE)

const RANGE=56.
const RUBBLE=preload("res://src/rubble_body.gd")

func visuals(shot):
	if shot.body or not shot.draw: return
	var body=MeshInstance3D.new()
	body.mesh=stakes.bolt_mesh() if shot.style=="stake" else body_mesh
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visible=false
	add_child(body)
	var band=MeshInstance3D.new()
	band.mesh=band_mesh
	band.position.y=-.016
	band.visible=shot.style!="stake"
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(band)
	var trail=MeshInstance3D.new()
	trail.mesh=trail_mesh
	trail.material_override=trail_material
	trail.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	trail.visible=false
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	shot.body=body
	shot.trail=trail

func dispose(s):
	if s.body:
		s.body.queue_free()
		s.trail.queue_free()
		s.body=null
		s.trail=null

func display(s,p,dir,length,still=0.):
	visuals(s)
	if not s.body: return
	var eye=p.direction_to(g.camera.global_position)
	var side=dir.cross(eye)
	if side.length_squared()<.0001: side=dir.cross(Vector3.UP if absf(dir.y)<.96 else Vector3.RIGHT)
	side=side.normalized()
	var axis=side.cross(dir).normalized()
	var basis=Basis(side,dir,axis)
	s.body.visible=true
	# Avoid a giant disc in the first few frames of first-person flight.
	var size=1.+still*.26
	if not s.hostile and not s.sent:
		size=lerpf(.32,1.,smoothstep(.0,1.46,s.distance))
	if s.style=="stake":
		# Reveal the shaft as it leaves the hand. Its tip must never
		# lead the swept collision point, even on the first slow tick.
		var shown=minf(stakes.LENGTH,s.distance)
		s.body.transform=Transform3D(basis.scaled_local(Vector3(1.,shown/stakes.LENGTH,1.)),p-dir*shown*.5)
	else: s.body.transform=Transform3D(basis.scaled_local(Vector3.ONE*size),p)
	s.trail.visible=length>.006
	s.trail.transform=Transform3D(basis.scaled_local(Vector3(.155,length,.01)),p-dir*length*.5)
	s.trail.set_instance_shader_parameter("phase",s.phase+clock*3.)
	s.trail.set_instance_shader_parameter("still",still)
	s.trail.set_instance_shader_parameter("hostile",float(s.hostile))
	s.trail.set_instance_shader_parameter("gold",float(s.style in ["gold","reflected"]))

# Exact crosshair depth, including the same pose test as a direct path.
# No nearest-target search. Only the center ray uses this point.
func view_point(camera):
	var eye=camera.global_position
	return first_point(eye,eye-camera.global_basis.z*RANGE)

func visible_start(eye,tip):
	# Viewmodels can overlap scenery. Never spawn on the far side.
	var clear=first_point(eye,tip)
	if clear==tip: return tip
	return eye.move_toward(clear,maxf(0.,eye.distance_to(clear)-.02))

func first_point(eye,end):
	var wall=g.ray(eye,end,1|32)
	if not wall.is_empty(): end=wall.position
	var hits=g.contacts_along(eye,end,{},eye.distance_to(end))
	return end if hits.is_empty() else hits.front().position

func fan_point(camera,index,total,center,spin):
	if index==0: return center
	var close_count=roundi(total*.2)
	var theta=index*GOLDEN_ANGLE+spin
	var offset=Vector2.from_angle(theta)
	if index<=close_count:
		offset*=INNER_RADIUS*sqrt((index-.45)/close_count)
	else:
		var t=(index-close_count-.5)/(total-1-close_count)
		# An elliptical annulus keeps the familiar width and leaves a gap
		# around the inner group even on the short, vertical axis.
		offset*=Vector2(2.42,2.24)+Vector2(7.85,4.06)*sqrt(t)
	return camera.global_transform*Vector3(offset.x,offset.y,-LOBBY_LENGTH)

func add_frag():
	charge=mini(REQUIRED,charge+1)

func arm():
	if charge<REQUIRED or active: return
	charge=0
	armed=true
	switch(true)

func switch(on):
	if on==active: return
	active=on
	age=0.
	if on:
		g.sound.play("suspend",-5.)
		g.thump(.13,.21,.11)
		return
	if armed:
		armed=false
		var wave=preload("res://src/shockwave.gd").new()
		add_child(wave)
		wave.burst(g)
		if held.is_empty():
			repulse()
			return
	if held.is_empty():
		g.sound.play("rise",-11.,1.16)
		return
	var camera=g.player.view
	var center=view_point(camera)
	var spin=held.front().phase
	# Pick the captured path with the least parallax for the central one.
	var nearest=0
	var best=INF
	for i in held.size():
		var local=camera.to_local(held[i].p)
		var d=Vector2(local.x,local.y).length_squared()
		if d<best:
			best=d
			nearest=i
	var first=held[nearest]
	held[nearest]=held[0]
	held[0]=first
	for index in held.size():
		var s=held[index]
		var point=fan_point(camera,index,held.size(),center,spin)
		s.v=s.p.direction_to(point)
		if s.v.is_zero_approx(): s.v=-camera.global_basis.z
		s.hostile=false
		s.sent=true
		s.power=g.player.POWER[g.player.ADLER]
		s.style="cleave"
		s.scatter=false
		s.injury=0.
		s.distance=0.
		s.start=s.p
		s.passed.clear()
		s.through.clear()
		s.corner=false
		if g.player.slow or g.photo.advancing: shots.append(s)
		else:
			advance(s,RANGE)
			dispose(s)
		returned+=1
	held.clear()
	repulse()

func repulse():
	rebound=1.
	g.sound.foreground_sound("repulse",-1.45,.95)
	g.thump(.89,1.,.23)
	g.player.impulse.x+=.057*g.shake

# Only stop a real incoming path when its swept segment reaches the
# field before touching any collider. Preserve the projectile and mesh.
func collect(s,travel):
	if not active or not s.hostile: return false
	var eye=g.player.view.global_position
	var gap=eye-s.p
	var approach=gap.dot(s.v)
	if approach<=0.: return false
	var radius=1.09+.45*(.5+.5*sin(s.phase))
	var disc=radius*radius-gap.length_squared()+approach*approach
	if disc<0.: return false
	var entry=maxf(0.,approach-sqrt(disc))
	if entry>travel: return false
	var point=s.p+s.v*entry
	if not g.ray(point,eye,1|32).is_empty(): return false
	s.distance+=entry
	s.p=point
	s.age=0.
	held.append(s)
	caught+=1
	if held.size()<=4 or held.size()%5==0: g.sound.play("catch",-9.,1.+.04*(held.size()%6))
	return true

func actor_contact(s,hit):
	var object=hit.collider
	s.passed[object.get_instance_id()]=true
	contacts+=1
	var kind="close" if s.scatter and s.start.distance_to(hit.position)<=4. else "direct"
	if s.style=="heavy": kind="heavy"
	if s.style=="stake": kind="stake"
	if object.dead:
		if g.elapsed-object.last_feedback>=.054:
			object.rig.push(hit.position,s.v,minf(31.,6.2*s.power),hit.bone)
		object.feedback(hit.position,s.v,s.power,hit.bone,kind)
	else:
		object.impact(hit.position,s.v,s.power,hit.zone,hit.bone,kind)
		g.player.hit_time=.116
	if kind=="stake":
		stakes.catch_body(s,hit)
		return
	s.power*=.92 if s.style=="cleave" or s.sent else .69

# The two streams have independent pacing. One ticket per action, so
# a multi-part effect cannot spend the entire gap on the same frame.
func can_rebound(s,kind,n):
	if kind not in HARD: return false
	if s.style=="gold": return true
	if s.style in ["reflected","skim","fine"] or s.sent or not s.primary: return false
	if n.length_squared()<.9 or absf(s.v.dot(n))>SKIM_LIMIT: return false
	var channel=int(s.hostile)
	gap[channel]-=1
	if gap[channel]>0: return false
	gap[channel]=skip_rng.randi_range(5,10)
	return true

func redirect(s,n):
	var gold=s.style=="gold"
	if gold: rebounds+=1
	else: skims+=1
	s.style="reflected" if gold else "skim"
	s.power*=.76 if gold else .61
	s.p+=n*.012
	s.v=s.v.bounce(n)
	s.through.clear()
	s.corner=false
	s.leg=s.distance
	if gold:
		g.effects.metal_contact(s.p,n,8)
		g.sound.at("ring_out",s.p,-8.,1.41)
	else:
		g.sound.at("skim",s.p,-4.,skip_rng.randf_range(.91,1.08))
	for i in (9 if gold else 5):
		var kick=s.v*(4.+i*2.)
		if not gold: kick+=n*(.25+.34*i)
		g.effects.chunk(s.p,kick,Vector3(.024,.024,.065) if gold else Vector3(.016,.016,.047),"spark",.14 if gold else .105)

# Resolve thin surfaces in order, even when a time step ends inside one.
# Each excludes only its own body for this leg. No arbitrary layer count.
func advance(s,travel):
	var left=minf(travel,RANGE-s.distance)
	while left>.00001:
		var end=s.p+s.v*left
		var query=PhysicsRayQueryParameters3D.create(s.p,end,(9 if s.hostile else 1)|32|RUBBLE.SHOT_LAYER,s.through)
		var h=g.get_world_3d().direct_space_state.intersect_ray(query)
		var dest=end if h.is_empty() else h.position
		var span=left if h.is_empty() else s.p.distance_to(dest)
		if s.hostile:
			if collect(s,span if h.is_empty() else maxf(0.,span-.001)): return "held"
		else:
			if s.style!="stake" or s.passed.is_empty():
				for contact in g.contacts_along(s.p,end,s.passed,span):
					actor_contact(s,contact)
					if s.has("pin"):
						# End this fast flight step exactly at the first contact.
						s.distance+=s.p.distance_to(contact.position)
						if g.hall.spa: g.hall.spa.water.cross_surface(g.hall,s.p,contact.position,s.power)
						s.p=contact.position
						return "air"
					if s.style=="stake": break
			if s.draw and (not s.scatter or s.style=="burst") and span>.00001:
				g.sound.voices.pressure(g,s.p,dest)
		s.distance+=span
		if g.hall.spa: g.hall.spa.water.cross_surface(g.hall,s.p,dest,s.power)
		s.p=dest
		left-=span
		if h.is_empty(): break
		contacts+=1
		if h.collider==g.player:
			if s.injury>0.: g.player.injure(s.injury)
		elif h.collider is RUBBLE:
			# Loose pieces react once per shot without changing penetration.
			var rb=h.collider
			rb.wake()
			rb.apply_central_impulse(s.v*minf(3.*s.power,rb.mass*4.))
			s.through.append(h.rid)
			continue
		elif h.collider.has_meta("section"):
			var id=h.collider.get_meta("section")
			var surface=g.hall.sections.get(id)
			var style="cleave" if s.style=="stake" else s.style
			if surface and surface.get("thin",false):
				s.through.append(h.rid)
				g.hall.surface_hit(h,s.power,s.scatter,style,-s.v)
				continue
			if s.power<.4: return "done"
			var rim=not s.get("corner",false) and s.style!="fine"
			if s.style=="stake":
				if s.has("pin"): stakes.carry(s)
				if not stakes.hit_wall(g,s,h,rim) and g.hall.sections.has(id): stakes.lodge(s,h,id)
				return "done"
			var passage=g.hall.surface_hit(h,s.power,s.scatter,style,-s.v,rim)
			if passage:
				s.corner=true
				s.through.append(h.rid)
				s.power*=.68
				if s.style=="deep": s.style="heavy"
				continue
			var target=g.hall.sections.get(h.collider.get_meta("section"))
			if target and can_rebound(s,target.kind,h.normal):
				redirect(s,h.normal)
				continue
		return "done"
	return "done" if s.distance>=RANGE-.0001 else "air"

func action_delta(dt):
	return maxf(dt,dt/maxf(Engine.time_scale,.01)*.66) if active else dt

func update(dt,real):
	stakes.tick(g)
	clock+=real
	age+=real
	var prev=amount
	amount=move_toward(amount,float(active),real*(4.7 if active else 5.4))
	rebound=move_toward(rebound,0.,real*3.2)
	if amount>0. or prev>0.:
		for mat in stones:
			mat.set_shader_parameter("ripple",Vector2(amount,clock))
	palm.visible=amount>0. or rebound>.03
	if palm.visible:
		var a=smoothstep(.28,1.,amount)
		var pos=Vector3(.255-.049*a,-.58+.485*a+.004*sin(clock*2.7),-.29-.187*a-.108*rebound)
		var rot=Vector3(.35-.33*a-.26*rebound,.09,-.38+.27*a)
		palm.global_transform=g.player.view.global_transform*Transform3D(Basis.from_euler(rot).scaled_local(Vector3.ONE*.41),pos*.41)
	# Physics enters slow motion one tick before Engine.time_scale changes.
	# Avoid a full-speed first step on a simultaneous press.
	var slow=g.player.slow or g.photo.advancing
	var flight_dt=minf(dt,real*g.player.time_rate()) if slow and not g.photo.advancing else dt
	for i in range(shots.size()-1,-1,-1):
		var s=shots[i]
		var travel=real*CATCH_SPEED if active and s.hostile else flight_dt*(64. if s.sent else 35. if s.hostile else 54.)
		if slow: travel*=FLIGHT_SCALE
		var stake=s.style=="stake"
		if stake: travel=flight_dt*(stakes.CARRY_SPEED if s.has("pin") else stakes.SPEED)
		var result=advance(s,travel if stake or active or slow else RANGE)
		if s.has("pin"):
			if result=="air": stakes.carry(s)
			else: stakes.release_pin(s.pin)
		if result!="air":
			if result!="held": dispose(s)
			shots.remove_at(i)
			continue
		var tail=minf(s.distance-s.get("leg",0.),1.24 if slow or s.sent else 2.45)
		display(s,s.p,s.v,tail)
	for s in held:
		if s.age>=.115: continue
		s.age+=real
		# The body stays on its actual arrival line, even during free look.
		display(s,s.p,s.v,minf(.66,s.distance)*(1.-smoothstep(0.,.115,s.age)),1.)
