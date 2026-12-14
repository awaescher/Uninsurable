extends RefCounted
# Test the whole character capsule against a raised step and the landing.
# A low chip may be crossed, but a character cannot pass through a tall
# pile, a wall behind it or a low ceiling.
const KNEE=.46
static func move(actor,dt):
	var v=actor.velocity
	var grounded=actor.is_on_floor()
	var from=actor.global_transform
	actor.move_and_slide()
	if not grounded or v.y>.05 or not actor.is_on_wall(): return .0
	var motion=Vector3(v.x,0.,v.z)*dt
	if motion.length_squared()<.00000001: return .0
	var rubble=false
	for i in actor.get_slide_collision_count():
		var contact=actor.get_slide_collision(i)
		var other=contact.get_collider()
		if other is CollisionObject3D and other.collision_layer&64 and contact.get_normal().dot(motion)<-.00001:
			rubble=true
			break
	if not rubble: return .0
	var lift=Vector3.UP*(KNEE+.004)
	if actor.test_move(from,lift): return .0
	var raised=from.translated(lift)
	if actor.test_move(raised,motion): return .0
	var down=KinematicCollision3D.new()
	if not actor.test_move(raised.translated(motion),-lift-Vector3.UP*.012,down): return .0
	# The rounded foot can graze an edge higher than its centre moves.
	# Check the actual support point to reject a tall vertical face.
	if down.get_position().y-from.origin.y>KNEE+.001 or down.get_normal().y<.075: return .0
	var distance=lift.y+down.get_travel().y
	if distance<=.0001 or distance>KNEE: return .0
	var floor_body=down.get_collider()
	if not floor_body is CollisionObject3D or not floor_body.collision_layer&64: return .0
	var old=actor.position.y
	actor.global_position=from.origin+motion+Vector3.UP*(distance+.0005)
	actor.velocity=Vector3(v.x,0.,v.z)
	actor.apply_floor_snap()
	return maxf(.0,actor.position.y-old)
