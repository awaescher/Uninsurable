extends RigidBody3D
## Use the contact velocity of the rotating edge as well as impulse per
## unit mass. Ignore continuous pressure from bodies already at rest.
signal landed(pos,kind,speed,mass_hit)
signal dislodged
signal rest_changed
const SHOT_LAYER=128
var material_kind:=0
var prior:=Vector3.ZERO
var spin:=Vector3.ZERO
var ready_in:=.0
var initial:=true

# Only loose debris may settle. The suspended ring and whole panels still
# need their individual impact callbacks until they fracture.
var loose:=false
var quiet:=0.
var support:PhysicsBody3D
var rest_pose:Transform3D

func _integrate_forces(state:PhysicsDirectBodyState3D):
	var dt:=state.step
	ready_in-=dt
	var strength:=.0
	var point:=Vector3.ZERO
	# Only read the manifold during the sound/impact window or when
	# checking a quiet body's support. Cache the step and mass per body.
	var contacts:=-1
	if ready_in<=0.:
		contacts=state.get_contact_count()
	if contacts>0:
		var center:=state.transform.origin
		var weight:=mass
		for i in contacts:
			var n:=state.get_contact_local_normal(i)
			# A newly spawned piece may intersect its parent at release.
			if initial and n.y<.35: continue
			var p:=state.get_contact_local_position(i)
			var rel:Vector3=prior+spin.cross(p-center)-state.get_contact_collider_velocity_at_position(i)
			var closing:=-rel.dot(n)
			var value:=maxf(closing,state.get_contact_impulse(i).length()/weight)
			if closing>1.2:
				var other:=state.get_contact_collider_object(i)
				if other is RigidBody3D and other.freeze and other.get_script()==get_script():
					other.call_deferred("wake")
			if value>strength:
				point=p
				strength=value
	prior=state.linear_velocity
	spin=state.angular_velocity
	initial=false
	if strength>.48:
		ready_in=.093
		landed.emit(point,material_kind,strength,mass)
	if not loose: return

	# A pile can form one Jolt island. One moving chip would keep all
	# neighbours solving contacts at 90 Hz, even across a settled pile.
	if prior.length_squared()>.007 or spin.length_squared()>.09:
		if quiet>.1: call_deferred("emit_signal",&"dislodged")
		quiet=0.
		return
	check_rest(state,contacts,dt)

func check_rest(state:PhysicsDirectBodyState3D,contacts:int,dt:float):
	var pose:=state.transform
	if quiet==0. or pose.origin.distance_squared_to(rest_pose.origin)>.000225 \
			or pose.basis.x.dot(rest_pose.basis.x)<.998 or pose.basis.y.dot(rest_pose.basis.y)<.998:
		if quiet>.1: call_deferred("emit_signal",&"dislodged")
		rest_pose=pose
		quiet=0.
	quiet+=dt
	if quiet<.22: return
	if contacts<0: contacts=state.get_contact_count()
	for i in contacts:
		if state.get_contact_local_normal(i).y<.38: continue
		var base:=state.get_contact_collider_object(i)
		if base is StaticBody3D and base.has_meta(&"section"):
			var s=base.get_parent().sections.get(base.get_meta(&"section"))
			if s==null or s.kind not in ["floor","wreck","pillar","wall","bay"]: continue
		elif base is RigidBody3D and base.get_script()==get_script():
			if not base.loose or not (base.freeze or base.sleeping or base.quiet>.1): continue
			if base.support==self: continue
		else: continue
		settle.call_deferred(base.get_instance_id())
		break

func settle(base_id:int):
	# Fracture or a room switch can remove the base before this callback.
	if freeze or is_queued_for_deletion() or not is_instance_id_valid(base_id): return
	var base:=instance_from_id(base_id) as PhysicsBody3D
	if base.is_queued_for_deletion() or not base.collision_layer: return
	# Leave the exact same mesh and collider in the world. Watch both
	# removal and in-place changes of the surface carrying this piece.
	support=base
	support.tree_exiting.connect(wake)
	if support is RigidBody3D:
		support.dislodged.connect(wake)
	else:
		if not support.has_user_signal(&"surface_changed"): support.add_user_signal(&"surface_changed")
		support.connect(&"surface_changed",wake)
	linear_velocity=Vector3.ZERO
	angular_velocity=Vector3.ZERO
	freeze=true
	max_contacts_reported=0
	rest_changed.emit()

func wake():
	if not freeze or is_queued_for_deletion() or not is_inside_tree(): return
	if is_instance_valid(support):
		support.tree_exiting.disconnect(wake)
		if support is RigidBody3D: support.dislodged.disconnect(wake)
		else: support.disconnect(&"surface_changed",wake)
	support=null
	quiet=0.
	max_contacts_reported=3
	freeze=false
	sleeping=false
	rest_changed.emit()
	dislodged.emit()
