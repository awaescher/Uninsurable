extends RigidBody3D
## Use the contact velocity of the rotating edge as well as impulse per
## unit mass. Ignore continuous pressure from bodies already at rest.
signal landed(pos,kind,speed,mass_hit)
var material_kind=0
var prior=Vector3.ZERO
var spin=Vector3.ZERO
var ready_in=.0
var initial=true

func _integrate_forces(state):
	ready_in-=state.step
	var strength=.0
	var point=Vector3.ZERO
	if ready_in<=0.:
		for i in state.get_contact_count():
			var n=state.get_contact_local_normal(i)
			var p=state.get_contact_local_position(i)
			var rel=prior+spin.cross(p-state.transform.origin)-state.get_contact_collider_velocity_at_position(i)
			var value=maxf(-rel.dot(n),state.get_contact_impulse(i).length()/mass)
			# A newly spawned piece may intersect its parent at release.
			if initial and n.y<.35: continue
			if value>strength:
				point=p
				strength=value
	prior=state.linear_velocity
	spin=state.angular_velocity
	initial=false
	if strength>.48:
		ready_in=.093
		landed.emit(point,material_kind,strength,mass)
