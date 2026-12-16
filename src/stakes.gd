extends Node3D
## A single steel prop goes from the hand to the flight path and the wall.
## The pin joins one moving body to the contact point. All other joints stay live.
const SPEED=21.
const REST=Vector3(0.,.115,.442)
const LENGTH=.50
const RADIUS=.025
static var steel
var anchors=[]
var loose=[]

static func bolt_mesh():
	if steel: return steel
	var lathe=SurfaceTool.new()
	lathe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(0,-.25),Vector2(.020,-.25),Vector2(RADIUS,-.245),
		Vector2(RADIUS,-.231),Vector2(.019,-.228),Vector2(.019,-.213),
		Vector2(RADIUS,-.21),Vector2(RADIUS,-.197),Vector2(.023,-.194),
		Vector2(.023,.132),Vector2(RADIUS,.135),Vector2(RADIUS,.16),
		Vector2(.019,.169),Vector2(.019,.188),Vector2(0,.25)]
	for i in 24:
		for j in range(1,profile.size()):
			var tint=Color("213342") if j in [4,5,6,12,13] else Color("4de6ff") if j in [7,11] else Color("b8c5cc")
			for k in [0,2,1,2,3,1]:
				var angle=TAU*(i+k%2)/24.
				var q=profile[j-1+(k>>1)]
				lathe.set_color(tint)
				lathe.add_vertex(Vector3(sin(angle)*q.x,q.y,cos(angle)*q.x))
	lathe.generate_normals()
	steel=lathe.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.metallic=.76
	mat.roughness=.24
	mat.emission_enabled=true
	mat.emission=Color("afcde2")
	mat.emission_energy_multiplier=.042
	steel.surface_set_material(0,mat)
	return steel

static func dress(model):
	# Remove the previous carrier and its contents from both camera poses.
	for key in ["Carrier","Token0","Token1","Token2","Token3","Token4"]:
		model.find_child(key,true,false).free()
	var bed=BoxMesh.new()
	bed.size=Vector3(.013,.032,.47)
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
			rail.position=Vector3(.031*sign_x,.094 if shape==bed else .111,.421)
			model.add_child(rail)
	var bolt=MeshInstance3D.new()
	bolt.name="SteelBolt"
	bolt.mesh=bolt_mesh()
	bolt.rotation.x=PI*.5
	bolt.position=REST
	model.add_child(bolt)
	for label in ["AimPlane","AimTip"]:
		model.find_child(label,true,false).position.y=.152

func catch_body(s,hit):
	var a=hit.collider
	if a.pins>0: return
	var bone=hit.bone
	if bone.begins_with("Shoulder"): bone="UpperArm"+bone.right(1)
	if not a.rig.dynamics.has(bone): return
	var body=a.rig.dynamics[bone][0]
	var anchor=AnimatableBody3D.new()
	anchor.sync_to_physics=false
	anchor.collision_layer=0
	anchor.collision_mask=0
	add_child(anchor)
	anchor.global_position=hit.position
	var joint=PinJoint3D.new()
	anchor.add_child(joint)
	joint.node_a=joint.get_path_to(anchor)
	joint.node_b=joint.get_path_to(body)
	a.pins+=1
	for record in a.rig.dynamics.values():
		record[0].sleeping=false
		record[0].linear_velocity=s.v*SPEED
		record[0].angular_velocity*=.14
	s.pin={"anchor":anchor,"actor":a,"bone":bone,"start":hit.position}

func carry(s):
	if not s.has("pin"): return
	# Leave room between the contact and the leading end of the bolt.
	var distance=maxf(0.,s.pin.start.distance_to(s.p)-.19)
	s.pin.anchor.global_position=s.pin.start+s.v*distance

func release_pin(pin):
	if pin.is_empty(): return
	pin.anchor.free()
	var a=pin.actor
	if is_instance_valid(a):
		a.pins-=1
		a.rig.rag_time=0.
		for record in a.rig.dynamics.values():
			record[0].sleeping=false

func lodge(s,hit,id):
	carry(s)
	var shaft=MeshInstance3D.new()
	shaft.mesh=bolt_mesh()
	add_child(shaft)
	shaft.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,s.v)),hit.position-s.v*.16)
	var mount={"id":id,"pos":hit.position,"normal":hit.normal,"shaft":shaft,
		"pin":s.get("pin",{}),"check":true,"host":hit.collider,"frame":hit.collider.global_transform}
	s.erase("pin")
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
