extends RefCounted
## Local pose controller for the shared 21-joint skin.
var skin:MeshInstance3D
var skeleton:Skeleton3D
var id={}
var root:Node3D
var kind:int
var phase:float
var trauma=0.
var dynamics={}
var joints={}
var detached={}
var cuts={}
static var variants={}
static var sliding:PhysicsMaterial
static var cloth_contact:PhysicsMaterial
var rag_time=0.
var prop
var layer=1
var rest={}
var last_height=0.

func bind(node,role,manager):
	root=node
	root.rotation.y=PI
	kind=role
	phase=randf()
	layer=4 if kind==4 else 16
	skeleton=root.find_children("*","Skeleton3D",true,false)[0]
	skin=root.find_children("*","MeshInstance3D",true,false)[0]
	skin.layers=layer
	for idx in skeleton.get_bone_count():
		var key=skeleton.get_bone_name(idx)
		id[key]=idx
		rest[key]=skeleton.get_bone_global_rest(idx).origin
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/skin.gdshader")
	mat.set_shader_parameter("wool",preload("res://art/pbr/poly_wool_herringbone_Diffuse.jpg"))
	mat.set_shader_parameter("weave",preload("res://art/pbr/poly_wool_herringbone_nor_gl.jpg"))
	mat.set_shader_parameter("threads",preload("res://art/pbr/poly_wool_herringbone_arm.jpg"))
	leather_maps(mat)
	mat.set_shader_parameter("noise_map",preload("res://art/mineral.png"))
	mat.set_shader_parameter("veins",preload("res://art/verde.png"))
	mat.set_shader_parameter("phase",phase)
	skin.material_override=mat
	manager.hall.bounce.bind(mat)
	if kind==0 or kind==1:
		prop=Node3D.new()
		skeleton.add_child(prop)
		var asset=load("res://art/arc%d.glb"%(12 if heavy else 2 if kind==1 else 0)).instantiate()
		prop.add_child(asset)
		if heavy:
			rotor=asset.find_child("Rotor",true,false)
			for side in ["R","L"]:
				var arm=attach("UpperArm"+side)
				slice(arm,Vector3(0,-.055,0),Vector3(.191,.18,.227),manager.hall.materials.iron,true)
				slice(arm,Vector3(0,-.062,.105),Vector3(.131,.034,.029),manager.hall.materials.signal)
		var gauntlet=asset.find_child("Gauntlet",true,false)
		gauntlet.visible=false
		var support=asset.find_child("Support",true,false)
		if support: support.visible=false
		asset.position=Vector3(-.018,-.015,.064)
		asset.rotation.x=0.
		for m in asset.find_children("*","MeshInstance3D",true,false): m.layers=layer
		slice(prop,Vector3(-.02,-.018,.142),Vector3(.079,.093,.233),manager.hall.materials.iron)
		slice(prop,Vector3(-.02,-.02,.261),Vector3(.027,.033,.01),manager.hall.materials.signal)
		if paired:
			offhand=prop.duplicate()
			skeleton.add_child(offhand)

# Share only the prop geometry with the visitor's reflected/photo avatar.
# The hands belong to the skeleton. Never copy a first-person sleeve.
func visitor_loadout(hands):
	for old in [prop,offhand]:
		if is_instance_valid(old): old.free()
	prop=null
	offhand=null
	paired=hands.size()==2
	for h in hands:
		var holder=Node3D.new()
		skeleton.add_child(holder)
		if prop==null: prop=holder
		else: offhand=holder
		for source in h.node.get_child(0).find_children("*","MeshInstance3D",true,false):
			if source==h.light or source.name in ["Support","Gauntlet","LoadingGlove"]: continue
			var copy=MeshInstance3D.new()
			copy.mesh=source.mesh
			copy.layers=layer
			holder.add_child(copy)
			copy.transform=source.transform

func visitor_pose(field,look_pitch):
	# The original visitor mesh faces local +Z, so its screen-right wrist
	# is the one named L by the generator.
	var raised=field.active or field.amount>.44
	field.world_glove.visible=raised
	prop.visible=not raised
	if offhand: offhand.visible=not raised
	skeleton.set_bone_pose_scale(id.WristL,Vector3.ONE*(.04 if raised else 1.))
	if not raised: return
	turn("UpperArmR",.06,-.12,-.05)
	turn("ElbowR",-.39)
	turn("ShoulderL",0.,.04,0.)
	turn("UpperArmL",-1.69-look_pitch*.7,-.12,.25)
	turn("ElbowL",-.31-look_pitch*.25,.18,-.13)
	var wrist=skeleton.global_transform*skeleton.get_bone_global_pose(id.WristL)
	var basis=root.global_basis*Basis.from_euler(Vector3(-look_pitch,PI,-.13))
	var origin=wrist.origin+basis*Vector3(-.011,.092,-.041)
	field.world_glove.global_transform=Transform3D(basis.scaled_local(Vector3.ONE*.92),origin)

static func leather_maps(mat):
	mat.set_shader_parameter("leather",preload("res://art/pbr/fabric_leather_01_Diffuse.jpg"))
	mat.set_shader_parameter("hide_normal",preload("res://art/pbr/fabric_leather_01_nor_gl.jpg"))
	mat.set_shader_parameter("hide_arm",preload("res://art/pbr/fabric_leather_01_arm.jpg"))

func attach(key):
	var bone=BoneAttachment3D.new()
	skeleton.add_child(bone)
	bone.bone_name=key
	return bone

func slice(parent,off,size,material,round_shape=false):
	var mi=MeshInstance3D.new()
	mi.mesh=SphereMesh.new() if round_shape else BoxMesh.new()
	mi.scale=size
	if round_shape: mi.scale.y*=.5
	mi.material_override=material
	mi.position=off
	mi.layers=layer
	parent.add_child(mi)

func turn(b,x=0.,y=0.,z=0.):
	skeleton.set_bone_pose_rotation(id[b],Quaternion.from_euler(Vector3(x,y,z)))

var heading=Vector3.BACK
var travel=0.
var kick=0.
var kick_speed=0.
var twist=0.
var flinch=Vector3.ZERO
var take_aim=1.
var rag_source=Vector3.ZERO
var paired=false
var offhand
var heavy=false
var rotor
var bank=0.
var glance=0.
var rag_force=0.
var hit_at=Vector3.ZERO
var limb_map={}
var torso_hit=0.
var elapsed=0.

func recoil():
	kick_speed=minf(17.5,kick_speed+15.)

var contact_bone=""
var driven_bone=""
var stains=[]

func hit(point,direction,power,bone=""):
	contact_bone=bone
	hit_at=point
	rag_source=direction
	rag_force=min(156.,43.+power*24.)
	var local=skeleton.global_transform.affine_inverse()*point
	var impulse=skeleton.global_basis.inverse()*direction
	twist=clampf(-local.x*2.7+impulse.x*.27,-.88,.88)
	flinch=impulse*min(1.2,.39+.2*power)
	torso_hit=clampf((local.y-.75)*1.3,0.,1.16)

func travel_step(dt,velocity,attack_weight):
	var local=skeleton.global_basis.inverse()*velocity
	local.y=0.
	var pace=local.length()
	# Integrate actual horizontal displacement. A stopped body cannot march in place.
	if pace>.02:
		heading=heading.lerp(local.normalized(),1.-exp(-dt*17.))
		travel+=dt*pace*TAU/lerpf(1.38,2.38,clampf((pace-1.6)*.32,0.,1.))
	elapsed+=dt
	kick_speed+=(-kick*310.-kick_speed*22.)*dt
	kick=clampf(kick+kick_speed*dt,-.14,.45)
	twist*=exp(-dt*6.4)
	flinch*=exp(-dt*5.7)
	take_aim=move_toward(take_aim,attack_weight,dt*4.9)

func animate(t,steps,pace,stagger,attack=0.,special=0.):
	var monster=kind in [2,3]
	var low=kind==3
	var crouch=1. if low else special
	var run=min(1.,pace*.49)
	var sprint=min(1.,max(0.,(pace-1.5)*.51))
	var stride=sin(steps)*run
	var breath=sin(t*(3.28+phase*.75)+phase*TAU)*(1.-sprint)
	var balance=sin(steps+.36)*run+breath*.14
	var twitch=(sin(26*t+phase)*.078+sin(7*t+phase)*.105) if monster else 0.
	var tilt=(.36 if low else (.19 if monster else .071))+.12*sprint
	var h=-.014-.037*run-.027*cos(2*steps)*run-.2*crouch-.068*stagger
	var drop=.9 if kind==4 else 1.
	skeleton.set_bone_pose_position(id.Pelvis,rest.Pelvis+Vector3(.033*balance,h*drop+.006*breath,.02*stride))
	var lean=flinch.x*.27
	var recoil_bend=flinch.z*torso_hit
	turn("Pelvis",0.,stride*.117,-.061*stride)
	turn("Spine",tilt+.23*recoil_bend+.22*crouch,-stride*.22+twist*.42,twitch*.43-lean*.47+bank*.7)
	turn("Chest",tilt*.53+.33*recoil_bend+sin(t*3.)*.017+attack*.24-kick*.19,-stride*.12+twist*.52,-twitch*.31-lean+bank*.3)
	turn("Neck",-tilt*.54+recoil_bend*.11,stride*.093,twitch)
	turn("Head",-tilt*.66+recoil_bend*.35+twitch-.19*crouch,glance+.037*sin(t*2.1+phase*TAU)+twist*.21,twitch+lean*.73)
	for side in [-1.,1.]:
		var k="R" if side>0. else "L"
		var swing=stride*side
		# Solve the thigh and shin as a pair. The sole stays flat during stance.
		var phase_k=steps+(0. if side>0 else PI)
		var cycle=fposmod(phase_k,TAU)/TAU
		var forward=1.-4.*cycle if cycle<.5 else -cos((cycle-.5)*TAU)
		var off_ground=sin((cycle-.5)*TAU) if cycle>=.5 else 0.
		var hip=skeleton.get_bone_global_pose(id["Thigh"+k]).origin
		var target=Vector3(side*.142,.126+off_ground*run*(.154+.101*sprint),.014*side)
		target+=heading*run*forward*(.174+.11*sprint)
		if low: target.z+=.14
		var axis=target-hip
		var distance=clampf(axis.length(),.265,.768)
		var bend=Vector3(0.,0.,1.)
		bend=(bend-axis.normalized()*bend.dot(axis.normalized())).normalized()
		var along=(.4*.4-.369*.369+distance*distance)/(2.*distance)
		var knee=hip+axis.normalized()*along+bend*sqrt(max(.0,.16-along*along))
		var thigh=Quaternion((rest["Knee"+k]-rest["Thigh"+k]).normalized(),hip.direction_to(knee))
		var shin=Quaternion((rest["Foot"+k]-rest["Knee"+k]).normalized(),knee.direction_to(target))
		var pelvis=skeleton.get_bone_pose_rotation(id.Pelvis)
		skeleton.set_bone_pose_rotation(id["Thigh"+k],pelvis.inverse()*thigh)
		skeleton.set_bone_pose_rotation(id["Knee"+k],thigh.inverse()*shin)
		skeleton.set_bone_pose_rotation(id["Foot"+k],shin.inverse()*Quaternion.from_euler(Vector3(off_ground*run*.52,-side*.079,0.)))
		turn("Toe"+k,-.24*off_ground)
		turn("Shoulder"+k,.06*swing,-side*.124-.106*swing,side*(kick*.06-.043*swing))
		if monster:
			turn("UpperArm"+k,-.58+swing*.83-twitch-attack*.91-.18*crouch,.21*side,-.11*side)
			turn("Elbow"+k,-.57-.4*swing-.14*stagger,side*.09,.03*side)
			turn("Wrist"+k,.14+sin(t*8.+side)*.13,0.,-side*.12)
		else:
			var ready=take_aim
			var upper=lerpf(.015+swing*.69,-.974+swing*.099,ready)
			var elbow=lerpf(-1.28-.28*swing,-.721-.04*swing,ready)
			turn("UpperArm"+k,upper-.25*kick+stagger*.27,-side*.198*ready,-side*(.128+ready*.149))
			turn("Elbow"+k,elbow-kick*.51-.19*stagger,-side*.164*ready,-.094*side*ready)
			turn("Wrist"+k,.138-.26*kick,side*.48*ready)
	if rotor: rotor.rotation.z=elapsed*3.1+travel*.32+kick*.41
	if prop:
		var hand=skeleton.get_bone_global_pose(id.WristR)
		var between=(hand.origin+skeleton.get_bone_global_pose(id.WristL).origin)*.5
		prop.position=hand.origin.lerp(between,0. if paired else take_aim)+Vector3(.02,.052,.025-kick*.082)
		prop.rotation=Vector3(-stagger*.32-.71*kick+.64*(1.-take_aim),twist,.06*stride)
		if paired:
			offhand.position=skeleton.get_bone_global_pose(id.WristL).origin+Vector3(-.018,.052,.025-kick*.058)
			offhand.rotation=prop.rotation+Vector3(.048*sin(t*4.),-.081,-.037)

func wound(high,power):
	trauma=min(1.,trauma+power*.18)
	skin.set_instance_shader_parameter("trauma",trauma)
	if kind in [2,3]:
		var b=id.Head if high else id.Chest
		skeleton.set_bone_pose_scale(b,Vector3(1.,1.,1.-trauma*.093))

# Contacts follow animated surfaces through the transition to physics.
# Store offsets in the exact bone frame, independent of the camera.
func mark_contact(key,at,power):
	if not id.has(key): return
	var pose=skeleton.global_transform*skeleton.get_bone_global_pose(id[key])
	var radius=clampf(.065+power*.018,.082,.165)
	if key in ["Chest","Spine","Pelvis"]: radius*=1.24
	stains.push_front([id[key],pose.affine_inverse()*at,radius])
	if stains.size()>3: stains.pop_back()
	sync_stains()

func sync_stains():
	for i in stains.size():
		var mark=stains[i]
		var point=skeleton.global_transform*skeleton.get_bone_global_pose(mark[0])*mark[1]
		skin.set_instance_shader_parameter("mark%d"%i,Vector4(point.x,point.y,point.z,mark[2]))

func ragdoll(velocity):
	if prop: prop.visible=false
	if offhand: offhand.visible=false
	skeleton.force_update_all_bone_transforms()
	# The body transform is the bone pose plus a centre-of-mass offset.
	body("Pelvis","",Vector3(0,.058,0),.128,.29,5.8,velocity)
	body("Spine","Pelvis",Vector3(0,.1,0),.119,.235,5.,velocity)
	body("Chest","Spine",Vector3(0,.113,0),.163,.353,8.5,velocity)
	body("Neck","Chest",Vector3(0,.039,0),.055,.111,1.2,velocity)
	body("Head","Neck",Vector3(0,.133,.016),.108,.239,3.8,velocity)
	for side in ["L","R"]:
		body("UpperArm"+side,"Chest",(rest["Elbow"+side]-rest["UpperArm"+side])*.5,.071,.285,2.4,velocity)
		body("Elbow"+side,"UpperArm"+side,(rest["Wrist"+side]-rest["Elbow"+side])*.5,.058,.265,1.7,velocity)
		body("Wrist"+side,"Elbow"+side,Vector3(0,-.061,0),.053,.14,.87,velocity)
		body("Thigh"+side,"Pelvis",(rest["Knee"+side]-rest["Thigh"+side])*.5,.093,.382,5.2,velocity)
		body("Knee"+side,"Thigh"+side,(rest["Foot"+side]-rest["Knee"+side])*.5,.076,.368,3.4,velocity)
		body("Foot"+side,"Knee"+side,Vector3(0,-.048,.057),.073,.161,1.4,velocity)

	if rag_force>0.: push(hit_at,rag_source,rag_force,contact_bone)

func react(zone,variant,strength,backed=false):
	if kind<2:
		react_human(zone,variant,strength,backed)
		return
	# Transfer the moving pose to a different first beat for each reaction.
	var chest=dynamics.Chest[0]
	var pelvis=dynamics.Pelvis[0]
	var side=1. if variant>0. else -1.
	var rate=clampf(.66+strength*.25,.58,1.93)
	var twist_axis=root.global_basis.y*side
	if zone=="legs":
		pelvis.linear_velocity.y-=1.4
		chest.angular_velocity+=root.global_basis.x*(2.7*rate)
		dynamics["KneeR" if side>0. else "KneeL"][0].linear_velocity+=root.global_basis.z*1.8
	elif zone=="arms":
		chest.angular_velocity+=twist_axis*4.4*rate
		pelvis.angular_velocity-=twist_axis*1.63
	else:
		chest.angular_velocity+=root.global_basis.x*(-2.94*rate)+twist_axis*variant*2.72
		dynamics.Head[0].linear_velocity-=rag_source*.72
	for k in ["WristL","WristR"]:
		dynamics[k][0].linear_velocity+=Vector3.UP*(1.18+variant)+rag_source*(.4+rate)

# A common rotation across the upper body gives the hit a readable
# direction. The pelvis follows less, and the feet retain the old step.
func react_human(zone,variant,strength,backed):
	var axis=rag_source.normalized()
	var up=Vector3.UP
	var turn=up.cross(axis).normalized()
	var weight=smoothstep(.72,5.25,strength)
	var yaw=up*variant*(1.55+weight*1.73)
	var roll=turn*(1.82+weight*1.45)
	if zone=="legs":
		roll=-turn*(1.8+.84*weight)
		dynamics.Pelvis[0].linear_velocity.y-=1.12
		if driven_bone.ends_with("R") or driven_bone.ends_with("L"):
			dynamics["Knee"+driven_bone.right(1)][0].linear_velocity+=axis*1.26
	elif zone=="arms":
		roll*=.47
		yaw*=1.28
	elif zone=="head":
		roll*=1.34
	# When the back meets a wall the feet should slide out instead of
	# tucking under the torso and balancing it on the head.
	var side=signf(variant) if absf(variant)>.08 else (1. if phase>.5 else -1.)
	var slip=axis.cross(up)*side
	if backed:
		roll=roll*.61+axis*side*1.86
		for leg in ["L","R"]:
			for joint in ["Knee","Foot"]:
				var foot=dynamics[joint+leg][0]
				foot.linear_velocity-=axis*(1.85+weight*1.29)+slip*(.32 if joint=="Knee" else .68)
	for k in ["Pelvis","Spine","Chest","Neck","Head"]:
		var gain=.22 if k=="Pelvis" else .62 if k=="Spine" else 1.
		var part=dynamics[k][0]
		part.angular_velocity+=(roll+yaw)*gain
		part.linear_velocity+=axis*(.64+.57*weight)*gain
		if backed: part.linear_velocity+=slip*gain*1.84

func push(point,direction,force,bone=""):
	var nearest=null
	if kind<2:
		driven_bone="UpperArm"+bone.right(1) if bone.begins_with("Shoulder") else bone
		if not dynamics.has(driven_bone):
			var dist=INF
			for key in dynamics:
				var d=point.distance_squared_to(dynamics[key][0].global_position)
				if d<dist:
					dist=d
					driven_bone=key
		if driven_bone.is_empty(): return
		var part=dynamics[driven_bone][0]
		var axis=direction.normalized()
		var speed=clampf(force/(part.mass+4.)*.83,.0,5.85)
		part.sleeping=false
		part.linear_velocity+=axis*speed
		var lever=(point-part.global_position).limit_length(.135)
		part.angular_velocity+=(lever.cross(axis)*speed*7.5).limit_length(3.9)
		return
	var distance=INF
	for piece in dynamics.values():
		var body_dist=point.distance_squared_to(piece[0].global_position)
		if body_dist<distance:
			distance=body_dist
			nearest=piece[0]
	if nearest:
		var lever=(point-nearest.global_position).limit_length(.127)
		var transferred=minf(force,nearest.mass*9.3+5.4)
		nearest.apply_impulse(direction.normalized()*transferred,lever)
		nearest.apply_torque_impulse(Vector3.UP.cross(direction)*min(1.45,transferred*.021))

func body(key,parent,offset,radius,height,mass_value,velocity):
	var index=id[key]
	var pose=skeleton.global_transform*skeleton.get_bone_global_pose(index)
	pose.basis=pose.basis.orthonormalized()
	var rb=RigidBody3D.new()
	rb.mass=mass_value
	rb.set_meta("puppet",root.get_parent().get_instance_id())
	rb.continuous_cd=true
	rb.collision_layer=16
	rb.collision_mask=1|4
	rb.linear_velocity=velocity+Vector3(randf_range(-.29,.29),randf(),randf_range(-.29,.29))
	rb.angular_velocity=Vector3(randf_range(-2.,2.),randf_range(-1.,1.),randf_range(-1.,1.))
	rb.angular_damp=1.48
	if kind<2:
		rb.linear_velocity=velocity
		rb.angular_velocity=Vector3.ZERO
		if not sliding:
			sliding=PhysicsMaterial.new()
			sliding.friction=.31
			cloth_contact=PhysicsMaterial.new()
			cloth_contact.friction=.68
		rb.physics_material_override=sliding if key.begins_with("Foot") or key.begins_with("Knee") else cloth_contact
		rb.angular_damp=3.45 if key in ["Spine","Chest","Neck","Head"] else 2.45
	rb.top_level=true
	var collider=CollisionShape3D.new()
	collider.shape=CapsuleShape3D.new()
	collider.shape.radius=radius
	collider.shape.height=height
	collider.quaternion=Quaternion(Vector3.UP,offset.normalized())
	rb.add_child(collider)
	root.add_child(rb)
	rb.global_transform=pose.translated_local(offset)
	dynamics[key]=[rb,offset]
	if parent!="":
		var joint
		var frame=pose.basis*Basis(Vector3.FORWARD,PI*.5)
		var knee=key.begins_with("Knee")
		if kind<2 and (knee or key.begins_with("Elbow")):
			# Hinge limits are relative to the pose at handoff.
			joint=HingeJoint3D.new()
			frame=pose.basis*Basis(Vector3.UP,PI*.5)
			joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
			var angle=skeleton.get_bone_pose_rotation(index).get_euler().x
			joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,minf(-.055,(-.045 if knee else -2.22)-angle))
			joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,maxf(.055,(1.89 if knee else .075)-angle))
		else:
			joint=ConeTwistJoint3D.new()
			if kind<2:
				var core=key in ["Spine","Chest","Neck","Head"]
				var extremity=key.begins_with("Foot") or key.begins_with("Wrist")
				joint.swing_span=.19 if core else .42 if extremity else .87
				joint.twist_span=.15 if core else .29 if extremity else .41
			else:
				joint.swing_span=.47 if key in ["Spine","Chest","Neck","Head"] else 1.12
				joint.twist_span=.36 if knee else .68
		joint.top_level=true
		root.add_child(joint)
		joint.global_transform=Transform3D(frame,pose.origin)
		joint.node_a=joint.get_path_to(dynamics[parent][0])
		joint.node_b=joint.get_path_to(rb)
		joints[key]=joint

# These are sealed, separately weighted garment sections made in Blender.
# The rest of the skin keeps the exact current pose and material.
func release_segment(key,direction):
	if kind>=4 or not joints.has(key) or not dynamics.has(key): return false
	var side=key.right(1)
	var arm=key.begins_with("Elbow") or key.begins_with("UpperArm")
	var whole=key.begins_with("UpperArm") or key.begins_with("Thigh")
	if not arm and not key.begins_with("Knee") and not whole and key not in ["Spine","Head"]: return false
	# Upper limbs are already separate islands. Lower segments and the
	# torso need a sealed variant, preserving the original bone palette.
	# Multiple cuts must coexist on one skin. Never replace an open seam
	# with the intact cloth from a different single-joint mesh.
	var variant="Multi" if key=="Head" or not cuts.is_empty() else key
	if not whole or variant=="Multi":
		var path="res://art/%s_%s.glb"%[["usher","sentinel","hollow","feral"][kind],variant]
		if not variants.has(path):
			var model=load(path).instantiate()
			var other=model.find_children("*","MeshInstance3D",true,false)[0]
			variants[path]=[other.mesh,other.skin]
			model.free()
		skin.mesh=variants[path][0]
		skin.skin=variants[path][1]
	skin.extra_cull_margin=15.
	var link=joints[key]
	link.node_b=NodePath()
	link.queue_free()
	joints.erase(key)
	cuts[key]=true
	# Affect only the newly released chain. Detached chains must not be
	# kicked again by an unrelated contact later in the round.
	for name in dynamics:
		var parent=id[name]
		while parent!=-1:
			var current=skeleton.get_bone_name(parent)
			if current==key:
				detached[name]=true
				var piece=dynamics[name][0]
				var spin=-1. if key.ends_with("R") else 1.
				piece.linear_velocity=piece.linear_velocity.limit_length(4.)+direction*3.1+Vector3.UP*.78
				piece.angular_velocity=Vector3(4.5,-1.7*spin,3.8*spin)
				piece.sleeping=false
				break
			if cuts.has(current): break
			parent=skeleton.get_bone_parent(parent)
	return true

func simulate(dt,keep=false):
	rag_time+=dt
	if not keep and rag_time>12.: return true
	if dynamics.Pelvis[0].global_position.y< -7.: return true
	if rag_time>2. and dynamics.Pelvis[0].sleeping:
		var at_rest=true
		for record in dynamics.values():
			if not record[0].sleeping:
				at_rest=false
				break
		if at_rest: return false
	var inv=skeleton.global_transform.affine_inverse()
	for key in dynamics:
		var record=dynamics[key]
		if detached.has(key) and record[0].position.y< -6.:
			record[0].freeze=true
		skeleton.set_bone_global_pose(id[key],inv*record[0].global_transform.translated_local(-record[1]))
	if not stains.is_empty(): sync_stains()
	return false

# Incapacitated actors stay on the physical pose. A tiny breathing motion is
# visual only and stops when the state changes. Never accumulate an offset.
func breathe(age,offset):
	var chest=dynamics.Chest
	var t=skeleton.global_transform.affine_inverse()*chest[0].global_transform.translated_local(-chest[1])
	var cycle=sin(age*3.24+offset)+.22*sin(age*6.48+offset)
	t.origin+=Vector3.UP*(.0039*cycle)
	skeleton.set_bone_global_pose(id.Chest,t)

func restore_arm():
	var inv=skeleton.global_transform.affine_inverse()
	for key in ["UpperArmR","ElbowR","WristR"]:
		var record=dynamics[key]
		skeleton.set_bone_global_pose(id[key],inv*record[0].global_transform.translated_local(-record[1]))
