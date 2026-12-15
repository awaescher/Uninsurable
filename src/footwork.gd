extends RefCounted
## One contact in world space. Only the animated skeleton follows this target.
## The character capsule and the ragdoll keep their own physics.
const SOLE=.113
var side:float
var key:String
var foot=Vector3.ZERO
var orient=Quaternion.IDENTITY
var toe=.0
var lift=.0
var height=.0
var pitch=.0
var anchor=Vector3.ZERO
var bearing=.0
var swinging=false
var pivot=.0
var ready=false
var probe_at=Vector3.ZERO
var sampled=Vector3.INF
var sample_time=.0
var ground=.0
var surface=.0
var normal=Vector3.UP
var surface_normal=Vector3.UP
var on_stairs=false
var ramp_height=.0
var slope=.0

func _init(sign_x):
	side=sign_x
	key="R" if side>0. else "L"

func plan(rig,frame,cycle,move,sprint,crouch,limp,can_adjust):
	var width=.159+(.035 if rig.heavy else .021 if rig.kind==1 else .0)+crouch*.042
	var lateral=rig.heading.x
	var half_span=.5*rig.stance*rig.stride_length
	var clearance=absf(lateral)*(half_span-.022)
	width=lerpf(width,.103+crouch*.016+clearance,move)
	var step_z=(.105+.029*rig.phase)*(1.-move)+.033*lateral*move
	var neutral=Vector3(side*width,0.,-side*step_z+crouch*.049)
	var yaw=side*(.141+.057*crouch-.094*move+.21*limp)+lateral*move*.26
	var heading=rig.heading*move
	var swing=clampf((cycle-rig.stance)/(1.-rig.stance),0.,1.)
	var contact=neutral+heading*(half_span-cycle*rig.stride_length)
	var target=frame*contact
	var facing=rig.body_yaw+yaw
	var idle=rig.stride_load<.09 or rig.still
	if idle:
		target=frame*neutral
		swing=.0
	if not ready or rig.airborne>0.:
		anchor=target
		bearing=facing
		swinging=false
		pivot=.0
		ground=frame.origin.y
		surface=ground
		normal=Vector3.UP
		surface_normal=normal
		sampled=Vector3.INF
		on_stairs=false
		ready=rig.airborne==0.
	if (idle and swinging) or (not idle and pivot>0.):
		# Start a recovery from the actual previous pose, including when
		# a planted turn is interrupted by the first stride.
		anchor=frame*Vector3(foot.x,0.,foot.z)
		bearing=rig.body_yaw+Basis(orient).get_euler().y
		swinging=false
	if idle:
		# Follow a turn with two small steps. The other foot carries the
		# weight until this one lands. A small head turn needs no step.
		var drift=anchor-target
		var angle=absf(angle_difference(bearing,facing))
		if pivot>0. or (can_adjust and (angle>.38 or drift.x*drift.x+drift.z*drift.z>.011)):
			pivot+=rig.pose_dt*(5.6+4.4*absf(rig.turn_load))
			if pivot>=1.:
				pivot=.0
				anchor=target
				bearing=facing
		swing=pivot
	else:
		pivot=.0
		if swing>0.:
			# Predict the landing over the remaining part of the stride.
			# Retarget while in flight, never drag a planted sole around
			# when the body changes its heading or brakes.
			target=frame*(neutral+heading*(half_span+(1.-cycle)*rig.stride_length))
		elif swinging:
			anchor=target
			bearing=facing
		swinging=swing>0.
	var recovery=smoothstep(.0,1.,swing)
	var local=frame.basis.transposed()*(anchor.lerp(target,recovery)-frame.origin)
	# If the body is spun or displaced abruptly, the ankles cannot cross
	# through one another or pull the legs beyond their physical reach.
	var hip=Vector3(.108*side,0.,0.)
	local.y=.0
	local=hip+(local-hip).limit_length(.435)
	local.x=side*maxf(.062,local.x*side)
	probe_at=target if swing>.34 else frame*local
	yaw=clampf(angle_difference(rig.body_yaw,lerp_angle(bearing,facing,recovery)),-.84,.84)
	lift=sin(PI*swing)
	var flight=lift*(.67+.33*cos(PI*swing))
	var roll=move*(.67*flight-.14*lift-.39*lift*smoothstep(.57,.84,swing))*(1.-limp*.8)
	var rise=move*flight*(.117+.152*sprint)*(1.-limp*.79)+maxf(.0,roll)*.067
	if idle: rise=.061*lift
	# A sudden stop against scenery does not snap a raised foot to the ground.
	var dt=rig.pose_dt
	height=move_toward(height,rise,dt*(2.1+sprint*1.35)) if idle else rise
	pitch=move_toward(pitch,roll,dt*6.4) if idle else roll
	local.y=SOLE+height
	if rig.airborne>0.:
		local=local.lerp(Vector3(side*.138,.27-.058*side,.17*side-.14*crouch),rig.airborne)
		pitch=lerpf(pitch,.39-.25*side,rig.airborne)
	foot=local
	orient=Quaternion.from_euler(Vector3(pitch,yaw,.068*limp))
	toe=-.32*lift*move

func needs_probe():
	return ready and (sample_time<=0. or sampled.distance_squared_to(probe_at)>.018)

func probe(space,base_y):
	# Ignore characters, particles and walls. The capsule can climb rubble
	# up to knee height. The feet can land at two different levels.
	sampled=probe_at
	sampled.y=base_y
	var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(
			sampled+Vector3.UP*.466,sampled-Vector3.UP*.36,1|64))
	sample_time=.27
	surface=base_y
	surface_normal=Vector3.UP
	on_stairs=false
	if not hit.is_empty() and hit.normal.y>.65:
		surface=hit.position.y
		surface_normal=hit.normal
		if hit.collider.has_meta(&"treads"):
			var nearest=INF
			for top in hit.collider.get_meta(&"treads"):
				var distance=absf(top.x-hit.position.z)
				if distance>top.z+.003 or distance>=nearest: continue
				nearest=distance
				surface=top.y
				surface_normal=Vector3.UP
				on_stairs=true
				ramp_height=hit.position.y
				slope=-hit.normal.z/hit.normal.y

func conform(frame,dt):
	sample_time-=dt
	if not ready: return
	# Settle both uphill and downhill contacts by the time the foot
	# takes the weight. The swing arc below keeps the heel clear.
	var speed=4.5+lift*3. if on_stairs else 2.5+lift*2.
	ground=move_toward(ground,surface,dt*speed)
	normal=normal.lerp(surface_normal,1.-exp(-dt*19.))
	var up=frame.basis.transposed()*normal
	orient=Quaternion(Vector3.UP,Vector3.UP.lerp(up,.74*(1.-lift)).normalized())*orient
	var support=ground
	if on_stairs and lift>.0:
		# The landing ray can already be several steps ahead of the
		# ankle. Follow the incline between contacts, clearing the edges.
		var incline=ramp_height+slope*((frame*foot).z-sampled.z)
		support=lerpf(ground,incline+.16,smoothstep(.03,.62,lift))
	foot.y+=clampf(support-frame.origin.y,-.226,.425)
