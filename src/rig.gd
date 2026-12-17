extends RefCounted
## Local pose controller for the shared 21-joint skin.
var skin:MeshInstance3D
var face:MeshInstance3D
var likeness=-1
const TONES=["bc8264","c99074","b87b59","79442d","ad7052","be825c"]
const HEADS=[
	preload("res://art/portrait_0.glb"),preload("res://art/portrait_1.glb"),
	preload("res://art/portrait_2.glb"),preload("res://art/portrait_3.glb"),
	preload("res://art/portrait_4.glb"),preload("res://art/portrait_5.glb")]

var skeleton:Skeleton3D
var id={}
var root:Node3D
var kind:int
var phase:float
var trauma=0.
var speech=0.
var dynamics={}
var joints={}
var detached={}
var cuts={}
static var variants={}
static var sliding:PhysicsMaterial
static var cloth_contact:PhysicsMaterial
var rag_time=0.
var prop
# The close-up artwork is exaggerated for the camera. All visible bodies,
# including reflections and the photo avatar, share one size per model.
const WORLD_SIZE={0:.66,2:.59,3:.72,4:.72,5:.60,6:.54,7:.69,8:.49,10:.71,11:.70,12:.65}
var wardrobe=0
var layer=1
var rest={}
var last_height=0.

func cast_face(active):
	if kind==4: return 2
	# Keep the visitor unique. Spread the other identities evenly across
	# live actors, giving different uniforms different first choices.
	var order=[0,1,5,3,4] if kind==0 else [3,4,0,1,5]
	var start=mini(int(phase*3.),2) if kind==0 else (0 if phase<.5 else 1)
	var counts=[0,0,0,0,0,0]
	for actor in active:
		if is_instance_valid(actor) and actor.rig.likeness>=0: counts[actor.rig.likeness]+=1
	var choice=order[start]
	for i in order.size():
		var candidate=order[(start+i)%order.size()]
		if counts[candidate]<counts[choice]: choice=candidate
	return choice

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
	mat.set_shader_parameter("phase",phase)
	if kind in [0,1,4]:
		# Independent heads keep facial detail out of all the garment variants.
		# Reuse the animation seed, without consuming the encounter RNG.
		likeness=cast_face(manager.enemies)
		var portrait=HEADS[likeness].instantiate()
		attach("Head").add_child(portrait)
		face=portrait.find_children("*","MeshInstance3D",true,false)[0]
		face.layers=layer
		face.material_override=mat
		mat.set_shader_parameter("complexion",Color(TONES[likeness]))
		mat.set_shader_parameter("portrait_atlas",preload("res://art/portraits.png"))
		mat.set_shader_parameter("visitor_face",preload("res://art/visitor_face.png"))
	skin.material_override=mat
	manager.hall.bounce.bind(mat)
	if kind==0 or kind==1:
		prop=Node3D.new()
		skeleton.add_child(prop)
		wardrobe=12 if heavy else 2 if kind==1 else 0
		var asset=load("res://art/arc%d.glb"%wardrobe).instantiate()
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
		asset.transform=costume_transform()
		for m in asset.find_children("*","MeshInstance3D",true,false):
			m.layers=layer
			if m.visible: preload("res://src/view_materials.gd").dress(m)
		if paired:
			offhand=prop.duplicate()
			skeleton.add_child(offhand)

func costume_transform():
	# Resize about the hand, not the origin of the exported mesh. The
	# holder itself must remain unscaled when a new animation replaces it.
	var size=WORLD_SIZE[wardrobe]
	var center=Vector3(0.,-.047,.033)
	var origin=Vector3.ZERO if kind==4 else Vector3(-.018,-.006,.063)
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),origin+center*(1.-size))

# Share only the prop geometry with the visitor's reflected/photo avatar.
# The hands belong to the skeleton. Never copy a first-person sleeve.
var loaded_bolt
func visitor_loadout(hands,model):
	loaded_bolt=null
	wardrobe=model
	var frame=costume_transform()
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
			if source.name=="SteelBolt": loaded_bolt=copy
			preload("res://src/view_materials.gd").dress(copy)
			copy.layers=layer
			holder.add_child(copy)
			copy.transform=frame*source.transform

# Local +Z is the visitor's gaze. Rotate about the hips towards the
# actual velocity, allowing a side or backward dive while aiming forward.
func dive(player):
	var amount=player.dive_pose
	var course=(player.dash_dir*player.DIVE_SPEED+player.dive_steer).normalized()
	var along=root.global_basis.inverse()*course
	var axis=Vector3.UP.cross(along).normalized()
	var arc=clampf(player.dive_age/player.DIVE_TIME,0.,1.)
	var pivot=skeleton.get_bone_pose_position(id.Pelvis)
	skeleton.set_bone_pose_position(id.Pelvis,pivot.lerp(Vector3(0.,.5,0.),amount))
	pose_joint(id.Pelvis,Quaternion(axis,1.31+arc*.39),amount)
	pose_joint(id.Spine,Quaternion(axis,-.105),amount)
	pose_joint(id.Chest,Quaternion(axis,-.09),amount)
	# Counter the trunk tilt with the neck and eyes, not the entire spine.
	pose_joint(id.Neck,Quaternion(axis,-.38),amount)
	pose_joint(id.Head,Quaternion(axis,-.48)*Quaternion(Vector3.RIGHT,-player.pitch*.48),amount)
	for side in [-1.,1.]:
		var suffix="R" if side>0. else "L"
		var bend=.31+.23*side*sin(arc*PI+.55)+.35*smoothstep(.72,1.,arc)
		pose_joint(id["Thigh"+suffix],Quaternion.from_euler(Vector3(-bend*.42,0.,side*.15)),amount)
		pose_joint(id["Knee"+suffix],Quaternion(Vector3.RIGHT,bend),amount)
		pose_joint(id["Foot"+suffix],Quaternion(Vector3.RIGHT,.54-bend*.38),amount)
		pose_joint(id["Toe"+suffix],Quaternion.IDENTITY,amount)

func visitor_pose(field,look_pitch,extension=0.):
	# The original visitor mesh faces local +Z, so its screen-right wrist
	# is the one named L by the generator.
	var raised=field.active or field.amount>.44
	field.world_glove.visible=raised
	prop.visible=not raised
	if offhand: offhand.visible=not raised
	skeleton.set_bone_pose_scale(id.WristL,Vector3.ONE*(.04 if raised else 1.))
	if not raised: return
	if extension<1.:
		pose_joint(id.UpperArmR,Quaternion.from_euler(Vector3(.06,-.12,-.05)),1.-extension)
		pose_joint(id.ElbowR,Quaternion(Vector3.RIGHT,-.39),1.-extension)
		pose_joint(id.ShoulderL,Quaternion(Vector3.UP,.04),1.-extension)
		pose_joint(id.UpperArmL,Quaternion.from_euler(Vector3(-1.69-look_pitch*.7,-.12,.25)),1.-extension)
		pose_joint(id.ElbowL,Quaternion.from_euler(Vector3(-.31-look_pitch*.25,.18,-.13)),1.-extension)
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
var incline=.0
var tucked=.0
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

var stride_length=1.38
var stance=.5
var stride_load=.0
var airborne=.0

const Foot=preload("res://src/footwork.gd")
var feet=[Foot.new(1.),Foot.new(-1.)]
var pose_dt=.0
var still=true
var previous_position=Vector3.INF
var body_yaw=.0
var turn_load=.0
var shoulder_turn=.0
var fall_speed=.0
var landing=.0
var compression=.0
var momentum=Vector3.ZERO
var weight=Vector3.ZERO
var hip_drop=.0
var duck_pose=.0
var next_foot=0
var probe_delay=.0

func travel_step(dt,velocity,attack_weight):
	pose_dt=dt
	var flat=Vector3(velocity.x,0.,velocity.z)
	var pace=flat.length()
	still=pace<.17
	stride_load=move_toward(stride_load,smoothstep(.08,.54,pace),dt*6.2)
	# A lost floor or a fall off a broken ledge releases both planted
	# feet. Absorb the landing with knees first, then recover the torso.
	var actor=root.get_parent()
	var lifted=actor is CharacterBody3D and not actor.is_on_floor() and (airborne>0. or absf(velocity.y)>1.)
	if lifted:
		fall_speed=maxf(fall_speed,-velocity.y)
	elif fall_speed>0.:
		landing=smoothstep(1.7,6.,fall_speed)
		fall_speed=.0
	compression=move_toward(compression,landing,dt*(12. if landing>compression else 3.8))
	landing=maxf(.0,landing-dt*3.)
	airborne=move_toward(airborne,1. if lifted else 0.,dt*7.)
	# A short lag in the centre of mass gives acceleration and braking
	# opposite postures. Measure in world space, including changes in course.
	momentum=momentum.lerp(flat,1.-exp(-dt*8.))
	weight=weight.lerp((flat-momentum).limit_length(1.),1.-exp(-dt*13.))
	if not still and not lifted:
		var local=skeleton.global_basis.transposed()*flat
		var goal=local.normalized()
		heading=goal if stride_load<.16 else heading.lerp(goal,1.-exp(-dt*17.))
		var lateral=absf(heading.x)
		var step_size=.5+.34*smoothstep(.15,1.43,pace)+minf(2.7,.26*pace)
		step_size*=1.-lerpf(.28,.14,smoothstep(2.3,5.,pace))*lateral
		step_size*=.959+.082*phase
		stride_length=lerpf(stride_length,step_size,1.-exp(-dt*16.)) if stride_load>.16 else step_size
		stance=minf(.56,(.637-.217*lateral)/stride_length)
		travel+=dt*pace*TAU/stride_length
	elapsed+=dt
	kick_speed+=(-kick*310.-kick_speed*22.)*dt
	kick=clampf(kick+kick_speed*dt,-.14,.45)
	twist*=exp(-dt*6.4)
	flinch*=exp(-dt*5.7)
	take_aim=move_toward(take_aim,attack_weight,dt*4.9)

# Solve the chain in character space. The end frame is independent of the
# bends above it, keeping a planted foot flat and both wrists on one pose.
func pose_chain(parent,first,second,tip,target,pole,rotation,amount=1.):
	var origin=skeleton.get_bone_global_pose(id[first]).origin
	var a=rest[second]-rest[first]
	var b=rest[tip]-rest[second]
	var span=target-origin
	var axis=span.normalized()
	var distance=clampf(span.length(),absf(a.length()-b.length())+.012,a.length()+b.length()-.004)
	var forward=(a.length_squared()-b.length_squared()+distance*distance)*.5/distance
	var bend=(pole-axis*axis.dot(pole)).normalized()
	var mid=axis*forward+bend*sqrt(maxf(0.,a.length_squared()-forward*forward))
	var upper=Quaternion(a.normalized(),mid.normalized())
	var lower=Quaternion(b.normalized(),(axis*distance-mid).normalized())
	pose_joint(id[first],parent.inverse()*upper,amount)
	pose_joint(id[second],upper.inverse()*lower,amount)
	pose_joint(id[tip],lower.inverse()*rotation,amount)

func pose_joint(index,rotation,amount):
	if amount<1.:
		rotation=skeleton.get_bone_pose_rotation(index).slerp(rotation,amount)
	skeleton.set_bone_pose_rotation(index,rotation)

func plan_feet(rhythm,move,sprint,crouch,ragged):
	var frame=skeleton.global_transform
	var yaw=frame.basis.get_euler().y
	var reset=previous_position.distance_squared_to(frame.origin)>.81
	if reset:
		turn_load=.0
		hip_drop=.0
		probe_delay=.0
		for leg in feet: leg.ready=false
	elif pose_dt>0.:
		var rate=angle_difference(body_yaw,yaw)/pose_dt
		turn_load=lerpf(turn_load,clampf(rate*.32,-1.,1.),1.-exp(-pose_dt*10.))
	body_yaw=yaw
	previous_position=frame.origin
	for i in 2:
		var leg=feet[i]
		var cycle=fposmod(rhythm+PI*i,TAU)/TAU
		var limp=1. if kind==2 and leg.side==ragged else 0.
		leg.plan(self,frame,cycle,move,sprint,crouch,limp,feet[1-i].pivot==0.)
	# Reuse a contact until it moves or its support might have changed.
	# Stagger left and right rays, at most one every 45 ms per character.
	probe_delay-=pose_dt
	if probe_delay<=0. and pose_dt>0.:
		if not feet[next_foot].needs_probe(): next_foot=1-next_foot
		if feet[next_foot].needs_probe():
			feet[next_foot].probe(skeleton.get_world_3d().direct_space_state,frame.origin.y)
			next_foot=1-next_foot
			probe_delay=.045
	for leg in feet: leg.conform(frame,pose_dt)
	return frame.basis.transposed()*weight

func fit_pelvis(origin):
	# A downhill foot needs room to extend. Lower the pelvis only as much
	# as the leg requires, then recover smoothly once both feet are clear.
	var drop=.0
	var pelvis=skeleton.get_bone_pose_rotation(id.Pelvis)
	for leg in feet:
		var hip=origin+pelvis*(rest["Thigh"+leg.key]-rest.Pelvis)
		var span=hip-leg.foot
		var reach=sqrt(maxf(.0,.765*.765-span.x*span.x-span.z*span.z))
		drop=maxf(drop,span.y-reach)
	hip_drop=maxf(minf(drop,.22),hip_drop-pose_dt*1.35)
	skeleton.set_bone_pose_position(id.Pelvis,origin-Vector3.UP*hip_drop)

func step_leg(leg,move,crouch,limp):
	var k=leg.key
	var knee=Vector3(leg.side*(.15+.24*crouch+.22*limp)+heading.x*move*.4,.0,1.)
	pose_chain(skeleton.get_bone_pose_rotation(id.Pelvis),"Thigh"+k,"Knee"+k,"Foot"+k,leg.foot,knee,leg.orient)
	turn("Toe"+k,leg.toe)

func hands(t,swing,move,crouch,stagger,breath,flight=null):
	# A shared target keeps the hands together even under torso twist.
	# The shoulders carry the load, with a different lead on each side.
	var ready=smoothstep(.0,1.,take_aim)
	var chest=skeleton.get_bone_global_pose(id.Chest)
	var pivot=chest*Vector3(.0,.171,.0)
	var guard=1.-ready
	# The shoulders carry the arms as a unit, with a shorter arc when
	# braced. The hands lag behind the hips by a fraction of a stride.
	var carry=move*sin(travel+(PI if phase>.5 else .0)-.58)*guard
	var pitch=.52*guard-.71*kick-.32*stagger+.056*carry+incline*ready+.39*tucked
	var cant=.037*swing+.26*bank+.021*sin(t*2.7+phase*TAU)
	var center=pivot+Vector3(.025+.031*guard-.019*swing,-.029-.204*guard-.025*move+.054*kick+.007*breath,.454-.159*guard-.062*kick-.047*crouch)
	center+=Vector3(.034*carry,.018*carry,-.027*carry)
	# Tilt the reach from the shoulders. Draw the elbows in when a
	# character ducks back behind the edge of a pillar.
	center=pivot+Basis(Vector3.RIGHT,incline*ready)*(center-pivot)
	center+=Vector3(.031,-.024,-.104)*tucked
	if kind==1: center+=Vector3(.032,-.039,-.042)
	if flight:
		# Reach in view space even as the shoulders roll onto one side.
		var lift=maxf(.0,flight.dash_dir.dot(Basis(Vector3.UP,flight.yaw).z))
		var reach=Basis(Vector3.RIGHT,-flight.pitch)*Vector3(.025,.025+.31*lift,.56)
		center=center.lerp(pivot+reach,flight.dive_pose)
		pitch=lerpf(pitch,-flight.pitch-.71*kick,flight.dive_pose)
	var long_pose=wardrobe in [3,4,7,10,11,12]
	if long_pose:
		center+=Vector3(.052,-.15,-.186) if wardrobe==12 else Vector3(.055,-.065,-.145)
	for side in [-1.,1.]:
		var k="R" if side>0. else "L"
		var beat=side*swing
		turn("Shoulder"+k,.03*beat,-side*(.176+.085*ready)-.068*swing,side*(kick*.14-.08*guard-.026*beat))
		var shoulder=skeleton.get_bone_global_pose(id["Shoulder"+k]).basis.get_rotation_quaternion()
		var target=center+Vector3(.037*side,.012*side,-.014*side)
		if paired:
			target+=Vector3(side*(.132+.059*guard),-.065*guard-.029*side,.071*beat-.014*side)
		elif long_pose:
			var reach=.19 if wardrobe in [4,11,12] else .245
			target+=Vector3(.016*side,-.015,(reach if side<0. else .0)-.022)
		var rot=Quaternion.from_euler(Vector3(-PI*.5+pitch,-side*(.136 if paired else .246),cant-side*.062))
		var pole=Vector3(side*(.35+.31*ready+.065*side),-1.,-.39)
		pose_chain(shoulder,"UpperArm"+k,"Elbow"+k,"Wrist"+k,target,pole,rot)
	if rotor: rotor.rotation.z=elapsed*3.1+travel*.32+kick*.41
	if prop:
		var hand=skeleton.get_bone_global_pose(id.WristR)
		var other=skeleton.get_bone_global_pose(id.WristL)
		prop.rotation=Vector3(pitch,twist,cant)
		prop.position=hand.origin if paired or long_pose else (hand.origin+other.origin)*.5
		var grip=Vector3(.0,.104,.033) if kind==4 else Vector3(.018,.11,-.03)
		prop.position+=prop.basis*grip
		if paired:
			offhand.rotation=prop.rotation+Vector3(.048*sin(t*4.),-.081,-.037)
			offhand.position=other.origin+offhand.basis*grip

func creature_arm(k,side,low,beat,ragged,attack,t):
	var drawn=side==ragged
	var reach=smoothstep(.12,.89,attack) if drawn else smoothstep(.19,1.,attack)
	var pulse=sin(t*7.7+phase*TAU+side)*.042
	var pitch=.03 if drawn else -.71
	var bend=-.28 if drawn else -.68
	if low:
		pitch=-.76+side*.19
		bend=-.77+side*.21
	pitch+=beat*(.77 if low else .31)+pulse
	bend-=beat*(.33 if low else .13)
	turn("Shoulder"+k,.094*beat,-.14*side-.12*beat,(-.23 if drawn else .087)*side+.18*side*reach)
	turn("UpperArm"+k,pitch,side*.14,side*.093)
	turn("Elbow"+k,bend,-.16*side,side*.1)
	turn("Wrist"+k,(.44 if drawn else .19)+pulse*2.9,side*.19,-side*(.25+.09*beat))
	if reach>0.:
		# Reach in character space so a crouched creature can still lift
		# its hands independently of its spine and avoid crossing wrists.
		var shoulder=skeleton.get_bone_global_pose(id["Shoulder"+k]).basis.get_rotation_quaternion()
		var origin=skeleton.get_bone_global_pose(id["UpperArm"+k]).origin
		var target=origin+Vector3(side*.067,(.136 if low else .024)+(.077 if drawn else -.074),.536)
		var rotation=Quaternion.from_euler(Vector3(-1.05+.085*side,-.074*side,-.14*side))
		pose_chain(shoulder,"UpperArm"+k,"Elbow"+k,"Wrist"+k,target,Vector3(side*.72,-.72,.0),rotation,reach)

func animate(t,steps,pace,stagger,attack=0.,special=0.,flight=null):
	if face:
		# Advance with the body clock so photo mode holds the eyelids too.
		var blink_at=fposmod(t+phase*2.83,3.83+phase*1.72)
		var blink=smoothstep(1.64,1.706,blink_at)-smoothstep(1.72,1.841,blink_at)
		var focus=.0009*sin(2.81*t+phase*TAU)+clampf(glance,-.14,.14)*.007
		var tense=clampf(kick*.19+stagger*.7+take_aim*.27+speech*.35,0.,1.)
		face.set_instance_shader_parameter("expression",Vector4(blink,focus,speech,tense))
	var monster=kind in [2,3]
	var low=kind==3
	duck_pose=move_toward(duck_pose,special,pose_dt*6.8) if pose_dt>0. else special
	var crouch=1. if low else duck_pose
	var move=smoothstep(.0,1.,stride_load) if elapsed>0. else smoothstep(.0,1.,pace)
	var sprint=smoothstep(1.37,4.2,pace)
	var rhythm=steps+(PI if phase>.5 else 0.)
	var stride=lerpf(cos(rhythm)*move,.6,airborne)
	var breath=sin(t*(3.28+phase*.75)+phase*TAU)*(1.-.45*sprint)
	# A brief look and return, independent of footfalls or breathing.
	var clock=fposmod(t*(.31+.094*phase)+phase,1.)
	var glance_beat=smoothstep(.28,.33,clock)-smoothstep(.41,.5,clock)
	var ragged=1. if phase>.5 else -1.
	var twitch=ragged*(.22*glance_beat+.023*sin(t*17.+phase*TAU)) if monster else 0.
	var tilt=(.33 if low else .228 if monster else .164 if kind==1 else .107)+.104*sprint+.17*crouch
	var transfer=plan_feet(rhythm,move,sprint,crouch,ragged)*(1.-airborne)
	var pivot=feet[1].lift-feet[0].lift
	var balance=cos(rhythm-PI*stance)*move*(1.-airborne)
	balance+=pivot*(1.-move)*.68
	tilt+=.102*transfer.z+.056*move*heading.z+.08*tucked
	var shift=(.017*breath+.022*ragged)*(1.-move)+.042*balance+.023*transfer.x
	var dip=move*(.05+.021*cos(2.*rhythm-1.1)+.014*maxf(absf(heading.x),sprint)+.027*crouch)
	dip+=.034*transfer.length()+.017*absf(pivot)*(1.-move)
	dip*=1.-airborne
	var h=-.035-dip-(.36 if kind==4 else .195)*crouch-.068*stagger+.004*breath
	if kind==2: h-=.063+.042*balance*ragged
	if kind==1: h-=.023
	h-=.116*compression
	tilt+=.16*compression
	var close_pass=move*shoulder_turn*(1.-airborne)
	var hip_yaw=-.235*turn_load-.103*stride*heading.z+.21*heading.x*move+(.24 if kind==1 else .14)*(1.-move)
	var hip_roll=-.054*balance+.029*ragged*(1.-move)
	var lean=flinch.x*.27
	var recoil_bend=flinch.z*torso_hit
	turn("Pelvis",0.,hip_yaw,hip_roll)
	fit_pelvis(rest.Pelvis+Vector3(shift,h,-.032*(1.-move)-.079*crouch+.024*transfer.z))
	var sway=twitch*.39-lean*.47+bank*.7-.117*transfer.x+.078*close_pass
	var yaw=.136*stride+twist*.42-.049*turn_load-.22*close_pass
	if kind==2: sway+=ragged*.11
	turn("Spine",tilt+.23*recoil_bend,yaw-.62*hip_yaw,sway)
	turn("Chest",tilt*.46+.27*incline+.33*recoil_bend-.018*breath+attack*.24-kick*.19,.28*yaw-.38*hip_yaw+twist*.52,-hip_roll*.55-lean+bank*.3)
	turn("Neck",-tilt*.61+.28*incline+recoil_bend*.11,-.68*yaw,.65*twitch)
	var attention=glance+ragged*glance_beat*(.051 if not monster else .21)
	turn("Head",-tilt*.79+.45*incline+recoil_bend*.35-.2*attack+.017*breath+twitch*.45,attention-.49*yaw+twist*.21,twitch+lean*.73-.21*bank)
	for leg in feet:
		step_leg(leg,move,crouch,1. if kind==2 and leg.side==ragged else 0.)
		if monster: creature_arm(leg.key,leg.side,low,stride*leg.side,ragged,attack,t)
	pose_dt=.0
	if monster:
		# Apply the opening in the animated head frame. The jaw, lower
		# teeth and surrounding tissue share weights from the sculpt.
		var grind=sin(t*(7.6 if low else 4.7)+phase*TAU)
		var opening=(.006*grind+.022*attack) if low else (-.008+.009*grind+.016*attack)
		opening+=speech*.012*(1.-.6*attack)
		var displacement=Vector3(.002*grind,-opening,-opening*.36)
		skin.set_instance_shader_parameter("mandible",skeleton.get_bone_global_pose(id.Head).basis*displacement)
	else:
		if flight: dive(flight)
		hands(t,stride,move,crouch,stagger,breath,flight)


func wound(high,power):
	trauma=min(1.,trauma+power*.18)
	skin.set_instance_shader_parameter("trauma",trauma)
	if face: face.set_instance_shader_parameter("trauma",trauma)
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
		var projected=Vector4(point.x,point.y,point.z,mark[2])
		skin.set_instance_shader_parameter("mark%d"%i,projected)
		if face: face.set_instance_shader_parameter("mark%d"%i,projected)

func ragdoll(velocity):
	if face: face.set_instance_shader_parameter("expression",Vector4(.94,0.,0.,0.))
	else: skin.set_instance_shader_parameter("mandible",Vector3.ZERO)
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

func simulate(dt):
	rag_time+=dt
	# Only discard a pose after it has fallen out of the playable world.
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
