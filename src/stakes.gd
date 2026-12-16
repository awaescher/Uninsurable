extends Node3D
## A single steel prop goes from the hand to the flight path and the wall.
## Only the final wall contact constrains a joint.
const SPEED=21.*3.5
const REST=Vector3(0.,.056,.442)
const LENGTH=.50
const RADIUS=.025
static var steel
var anchors=[]
var loose=[]

# Cross-sections in the prop's XZ plane. Negative Z is the face seen
# from above in the hand pose. Flat faces keep the cut steel edges crisp.
static func facet(tool,a,b,c,color):
	var normal=(c-a).cross(b-a)
	if normal.length_squared()<1.e-14: return
	tool.set_normal(normal.normalized())
	tool.set_color(color)
	for point in [a,b,c]: tool.add_vertex(point)

static func strip(tool,from,to,colors,tilt=0.):
	var ends=[]
	for row in [from,to]:
		var points=[]
		var bevel=row[5]
		var x=row[3]
		var z=row[4]
		for corner in [Vector2(-x+bevel,-z),Vector2(x-bevel,-z),Vector2(x,-z+bevel),Vector2(x,z-bevel),
				Vector2(x-bevel,z),Vector2(-x+bevel,z),Vector2(-x,z-bevel),Vector2(-x,-z+bevel)]:
			points.append(Vector3(row[1]+corner.x,row[0]+tilt*corner.x,row[2]+corner.y))
		ends.append(points)
	var low=ends[0]
	var high=ends[1]
	for i in 8:
		var j=(i+1)%8
		var tint=colors[i%colors.size()]
		facet(tool,low[i],low[j],high[i],tint)
		facet(tool,high[i],low[j],high[j],tint)
		if i>0 and i<7:
			facet(tool,low[0],low[j],low[i],colors[0])
			facet(tool,high[0],high[i],high[j],colors[0])

static func bolt_mesh():
	if steel: return steel
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark=Color("202e38")
	var iron=Color("526575")
	var edge=Color("c5d5dc")
	var amber=Color("ffad21")
	var faces=[iron,edge,dark,iron]
	# Recessed spine, a split squared tail and two swept shoulder plates.
	strip(tool,[-.193,0,0,.017,.016,.004],[.141,0,0,.017,.016,.004],faces)
	for side in [-1,1]:
		var x=.016*side
		strip(tool,[-.25,x,0,.009,.025,.004],[-.174,x,0,.009,.022,.004],[dark,edge,iron,edge])
		strip(tool,[-.228,x,-.024,.006,.001,.0005],[-.182,x,-.0215,.006,.001,.0005],[amber])
		strip(tool,[-.18,.019*side,0,.006,.021,.003],[.094,.012*side,0,.006,.015,.003],faces)
	strip(tool,[-.181,0,-.015,.009,.005,.002],[.117,0,-.015,.005,.005,.002],[dark,iron])
	for i in 3:
		var y=-.149+.026*i
		strip(tool,[y,0,-.020,.012,.001,.0005],[y+.013,0,-.020,.012,.001,.0005],[amber],-.55)
	# Broad, flat facets converge on a single point. No rounded caps.
	strip(tool,[.084,0,0,.017,.016,.004],[.132,0,0,.025,.021,.010],[dark,edge,iron,edge])
	strip(tool,[.132,0,0,.025,.021,.010],[.25,0,0,0.,0.,0.],[edge,iron,Color("869caf"),iron])
	steel=tool.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.metallic=.67
	mat.roughness=.32
	mat.emission_enabled=true
	mat.emission=Color("afcde2")
	mat.emission_energy_multiplier=.012
	steel.surface_set_material(0,mat)
	return steel

static func dress(model):
	# Remove the previous carrier and its contents from both camera poses.
	for key in ["Carrier","Token0","Token1","Token2","Token3","Token4"]:
		model.find_child(key,true,false).free()
	var bed=BoxMesh.new()
	bed.size=Vector3(.013,.053,.47)
	var metal=StandardMaterial3D.new()
	metal.albedo_color=Color("18384a")
	metal.metallic=.68
	bed.material=metal
	var trim=BoxMesh.new()
	trim.size=Vector3(.004,.002,.378)
	var light=StandardMaterial3D.new()
	light.albedo_color=Color("89fbff")
	light.emission_enabled=true
	light.emission=Color("14bfcf")
	light.emission_energy_multiplier=2.2
	trim.material=light
	for sign_x in [-1,1]:
		for shape in [bed,trim]:
			var rail=MeshInstance3D.new()
			rail.mesh=shape
			rail.position=Vector3(.031*sign_x,REST.y+(-.021 if shape==bed else .006),.421)
			model.add_child(rail)
	var bolt=MeshInstance3D.new()
	bolt.name="SteelBolt"
	bolt.mesh=bolt_mesh()
	bolt.rotation.x=PI*.5
	bolt.position=REST
	model.add_child(bolt)
	for label in ["AimPlane","AimTip"]:
		model.find_child(label,true,false).position.y=REST.y+.037

# Sweep the connected pose as one unit for the impact, then let
# Jolt handle the hanging pose or the unsupported fall.
const CARRY_SPEED=6.45*3.5
const CLEARANCE_MARGIN=.025
const EXPOSED=LENGTH-.035
const SETBACK=.145

func catch_body(s,hit):
	var a=hit.collider
	if a.pins>0 or not a.rig.cuts.is_empty(): return
	var bone=hit.bone
	if bone.begins_with("Shoulder"): bone="UpperArm"+bone.right(1)
	if not a.rig.dynamics.has(bone): return
	var body=a.rig.dynamics[bone][0]
	# The front surface faces the player. Place the pivot inside the
	# struck segment, on the same trajectory, never beyond its centre.
	var inset=clampf((body.global_position-hit.position).dot(s.v),0.,.15)
	s.struck=a
	a.pins+=1
	s.pin={"actor":a,"bone":bone,"start":hit.position,"local":body.to_local(hit.position+s.v*inset),"distance":0.}
	for record in a.rig.dynamics.values():
		var rb=record[0]
		rb.freeze=true
		rb.linear_velocity=Vector3.ZERO
		rb.angular_velocity=Vector3.ZERO

func contact(pin):
	return pin.actor.rig.dynamics[pin.bone][0].to_global(pin.local)

func in_reach(pin,s):
	var a=pin.actor
	if not is_instance_valid(a) or not a.rig.cuts.is_empty(): return false
	var delta=s.p-contact(pin)
	if delta.slide(s.v).length_squared()>.115*.115: return false
	if delta.length_squared()<=.42*.42: return true
	# A hand can reach the wall first. Keep the original limb attached
	# only while the exposed shaft still overlaps its physical capsule.
	var body=a.rig.dynamics[pin.bone][0]
	var col=body.get_child(0)
	var capsule=col.shape
	var tail=s.p-s.v*EXPOSED
	var point=col.to_local(tail)
	var half=capsule.height*.5-capsule.radius
	point.y-=clampf(point.y,-half,half)
	if point.length_squared()>capsule.radius*capsule.radius: return false
	pin.local=body.to_local(tail)
	return true

func clearance(rig,axis,step):
	# Sweep only the next movement. A door or a falling slab can change
	# the path between impact and arrival, especially in slow motion.
	var space=get_world_3d().direct_space_state
	var probe=PhysicsShapeQueryParameters3D.new()
	probe.collision_mask=1|4
	var room=step+CLEARANCE_MARGIN
	for key in rig.dynamics:
		# Allow shoes to skim over floor seams.
		var shape=rig.dynamics[key][0].get_child(0)
		probe.shape=shape.shape
		probe.transform=shape.global_transform
		if key.begins_with("Foot"): probe.transform.origin.y+=.08
		probe.motion=axis*room
		if key.begins_with("Knee") or key.begins_with("Foot"):
			probe.motion.y=maxf(0.,probe.motion.y)
		room*=space.cast_motion(probe)[0]
		if room<.01: break
	return clampf(room-CLEARANCE_MARGIN,0.,step)

# When a downward impact brings the hips closer to the floor, flex the
# knees instead of pushing the feet through the floor. Use the same joint
# pivots as Jolt so reactivating the ragdoll does not stretch either link.
func flex_legs(rig,direction):
	for side in ["L","R"]:
		var thigh=rig.dynamics["Thigh"+side]
		var shin=rig.dynamics["Knee"+side]
		var foot=rig.dynamics["Foot"+side]
		var shoe=foot[0]
		var floor_hit=get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(shoe.global_position+Vector3.UP*.52,shoe.global_position-Vector3.UP*.09,1))
		if floor_hit.is_empty(): continue
		var lift=floor_hit.position.y+.082-shoe.global_position.y
		if lift<=0.: continue
		var hip=thigh[0].to_global(-thigh[1])
		var knee=shin[0].to_global(-shin[1])
		var ankle=shoe.to_global(-foot[1])
		var upper=knee-hip
		var lower=ankle-knee
		var goal=ankle+(Vector3.UP-direction.slide(Vector3.UP)*1.75)*lift
		var axis=hip.direction_to(goal)
		var d=clampf(hip.distance_to(goal),.36,upper.length()+lower.length()-.001)
		var along=(upper.length_squared()-lower.length_squared()+d*d)/(2.*d)
		var bend=rig.root.global_basis.z.slide(axis).normalized()
		var mid=hip+axis*along+bend*sqrt(maxf(0.,upper.length_squared()-along*along))
		goal=hip+axis*d
		turn_link(thigh,hip,upper,mid-hip)
		turn_link(shin,mid,lower,goal-mid)
		shoe.global_position+=goal-ankle

func turn_link(record,start,previous,next):
	var rb=record[0]
	var frame=Basis(Quaternion(previous.normalized(),next.normalized()))*rb.global_basis
	rb.global_transform=Transform3D(frame,start+frame*record[1])

func carry(s):
	var pin=s.pin
	var a=pin.actor
	if is_instance_valid(a) and a.rig.cuts.is_empty():
		var step=pin.start.distance_to(s.p)-SETBACK-pin.distance
		if step>0.:
			var travel=clearance(a.rig,s.v,step)
			var shift=s.v*travel
			for record in a.rig.dynamics.values():
				record[0].global_position+=shift
			if shift.y<0.: flex_legs(a.rig,s.v)
			pin.distance+=travel
	if not in_reach(pin,s):
		release_pin(pin)
		s.erase("pin")

func brake(pin,limit):
	if not is_instance_valid(pin.actor): return
	for record in pin.actor.rig.dynamics.values():
		var rb=record[0]
		rb.freeze=false
		rb.gravity_scale=1.
		rb.linear_velocity=rb.linear_velocity.limit_length(limit)
		rb.angular_velocity=rb.angular_velocity.limit_length(2.)
		rb.sleeping=false

func release_pin(pin):
	if pin.is_empty(): return
	if pin.has("anchor"):
		pin.anchor.free()
		if is_instance_valid(pin.actor):
			var body=pin.actor.rig.dynamics[pin.bone][0]
			body.mass=pin.mass
			for state in pin.damping:
				state[0].linear_damp=state[1]
				state[0].angular_damp=state[2]
	var a=pin.actor
	if is_instance_valid(a):
		a.pins-=1
		a.rig.rag_time=0.
		brake(pin,1.5)

func fasten(s):
	if not s.has("pin"): return {}
	var pin=s.pin
	s.erase("pin")
	if not in_reach(pin,s):
		release_pin(pin)
		return {}
	# Arrest the whole pose before joining the live contact to the world.
	# Starting both pivots at the same point avoids any constraint snap.
	brake(pin,.65)
	# A light wrist otherwise has to carry the entire hanging pose.
	# Reduce the mass contrast while supported and restore it on release.
	var body=pin.actor.rig.dynamics[pin.bone][0]
	pin.mass=body.mass
	body.mass=maxf(body.mass,4.)
	pin.damping=[]
	for record in pin.actor.rig.dynamics.values():
		var rb=record[0]
		pin.damping.append([rb,rb.linear_damp,rb.angular_damp])
		rb.linear_damp=3.5
		rb.angular_damp=6.
		rb.gravity_scale=.68
	var joint=PinJoint3D.new()
	add_child(joint)
	joint.global_position=contact(pin)
	joint.node_a=joint.get_path_to(body)
	pin.anchor=joint
	return pin

# The facing can spawn inside the ragdoll at the impact point. Keep
# that new debris from wedging the struck pose against the solid wall.
func separate_fragment(node,actor):
	if not node is RigidBody3D or not (node.collision_layer&4): return
	for record in actor.rig.dynamics.values():
		node.add_collision_exception_with(record[0])

func hit_wall(g,s,hit,rim):
	var actor=s.get("struck")
	if not is_instance_valid(actor): return g.hall.surface_hit(hit,s.power,s.scatter,"cleave",-s.v,rim)
	var separate=separate_fragment.bind(actor)
	g.effects.child_entered_tree.connect(separate)
	var passage=g.hall.surface_hit(hit,s.power,s.scatter,"cleave",-s.v,rim)
	g.effects.child_entered_tree.disconnect(separate)
	return passage

func lodge(s,hit,id):
	var pin=fasten(s)
	var shaft=MeshInstance3D.new()
	shaft.mesh=bolt_mesh()
	add_child(shaft)
	var length=.41
	if not pin.is_empty(): length=clampf((hit.position-contact(pin)).dot(s.v)+.01,length,EXPOSED)
	shaft.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,s.v)),hit.position-s.v*(length-LENGTH*.5))
	var mount={"id":id,"pos":hit.position,"normal":hit.normal,"shaft":shaft,
		"pin":pin,"check":true,"host":hit.collider,"frame":hit.collider.global_transform}
	anchors.append(mount)
	if not hit.collider.has_user_signal(&"surface_changed"): hit.collider.add_user_signal(&"surface_changed")
	hit.collider.connect(&"surface_changed",mark_changed.bind(shaft.get_instance_id()))

func mark_changed(id):
	for mount in anchors:
		if mount.shaft.get_instance_id()==id: mount.check=true

func supported(g,mount):
	var host=mount.host
	if not is_instance_valid(host) or not g.hall.sections.has(mount.id): return false
	if not host.global_transform.is_equal_approx(mount.frame): return false
	if not mount.check: return true
	mount.check=false
	# Re-query after fracture, including a hole in a still-standing section.
	# Exclude unrelated geometry behind the wall.
	var h=g.ray(mount.pos+mount.normal*.06,mount.pos-mount.normal*.32,1|32)
	return not h.is_empty() and h.collider==host

func drop(mount):
	release_pin(mount.pin)
	var shaft=mount.shaft
	var rb=RigidBody3D.new()
	rb.collision_layer=0
	rb.collision_mask=1|4
	rb.continuous_cd=true
	rb.transform=shaft.transform
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=RADIUS
	shape.shape.height=LENGTH
	rb.add_child(shape)
	add_child(rb)
	shaft.reparent(rb)
	rb.angular_velocity=Vector3(1.,.2,1.)
	loose.append(rb)

func tick(g):
	for i in range(anchors.size()-1,-1,-1):
		if not supported(g,anchors[i]):
			drop(anchors[i])
			anchors.remove_at(i)
	for i in range(loose.size()-1,-1,-1):
		if loose[i].position.y< -8.:
			loose[i].queue_free()
			loose.remove_at(i)
