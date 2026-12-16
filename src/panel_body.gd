extends RigidBody3D
## A glancing toe contact can start the fall. Break only on an actual
## compression event, measuring the velocity at the contacting edge.
signal fractured(tile,point,speed)
signal struck(actor)
signal touched(point,speed,mass_hit)
var last_touch:=-1.
var struck_ids={}
var previous_v:=Vector3.ZERO
var previous_w:=Vector3.ZERO
var broken:=false
var age:=0.
var plate
var origin:Vector3
var face:int

func _integrate_forces(state:PhysicsDirectBodyState3D):
	if broken: return
	age+=state.step
	var strongest:=0.
	var point:=Vector3.ZERO
	var contacts:=state.get_contact_count()
	var center:=state.transform.origin if contacts else Vector3.ZERO
	for i in contacts:
		var other:=state.get_contact_collider_object(i)
		if other is CharacterBody3D and other.has_method("impact"):
			var id=other.get_instance_id()
			var area=plate.size.x*plate.size.y*(1.-plate.get("loss",0.))
			if not struck_ids.has(id) and previous_v.y< -3. and area>.79:
				struck_ids[id]=true
				call_deferred("emit_signal","struck",other)
			continue
		if not (other is StaticBody3D or other is RigidBody3D): continue
		var p:=state.get_contact_local_position(i)
		var n:=state.get_contact_local_normal(i)
		var vel:Vector3=previous_v+previous_w.cross(p-center)
		var closing:=-(vel-state.get_contact_collider_velocity_at_position(i)).dot(n)
		if closing>1.2 and other is RigidBody3D and other.freeze and other.has_method("wake"):
			other.call_deferred("wake")
		var response:=state.get_contact_impulse(i).length()/mass
		var speed:=maxf(closing,response)
		if speed>strongest:
			strongest=speed
			point=p
	previous_v=state.linear_velocity
	previous_w=state.angular_velocity
	if age>.055 and strongest>1.55:
		broken=true
		call_deferred("emit_signal","fractured",self,point,strongest)
	elif age>.055 and strongest>.46 and age-last_touch>.11:
		last_touch=age
		touched.emit(point,strongest,mass)
