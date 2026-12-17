extends RefCounted
## A short, interruptible last stand. Only the arm is animated over the ragdoll.
## The torso, contact points and the position in the room always follow Jolt.
var active=false
var delay=0.
var age=0.
var ready=0.
var recoil=0.
var flashes=0
var remaining=0
var cooldown=0.
var reacted=false
var last_view=Vector3.ZERO
var rng=RandomNumberGenerator.new()

func eligible(a,power):
	return not a.monster and not a.rig.heavy and a.last_zone in ["legs","arms"] and power<3.65

func begin(a,power,after_wave=false):
	if not after_wave:
		if not eligible(a,power): return
		if rng.randf()>=(.78 if a.last_zone=="legs" else .62): return
	active=true
	delay=rng.randf_range(2.45,3.8)
	remaining=rng.randi_range(3,5)

func stop(a):
	if not active: return
	active=false
	a.warn.visible=false
	a.props_glow.visible=false
	a.rig.prop.visible=false
	a.rig.restore_arm()
	a.credit(false)

func pose(a,target,dt):
	var rig=a.rig
	var sk=rig.skeleton
	var local=sk.global_transform.affine_inverse()
	var base=sk.global_transform*sk.get_bone_global_pose(rig.id.UpperArmR)
	var origin=base.origin
	var direction=origin.direction_to(target)
	var wrist=origin+direction*(.427-recoil*.064)+Vector3.UP*(.121+recoil*.026)
	var axis=origin.direction_to(wrist)
	var side=axis.cross(Vector3.UP).normalized()
	var pole=side*.82-Vector3.UP*.47
	pole=(pole-axis*pole.dot(axis)).normalized()
	var upper=(rig.rest.ElbowR-rig.rest.UpperArmR).length()
	var lower=(rig.rest.WristR-rig.rest.ElbowR).length()
	var reach=clampf(origin.distance_to(wrist),absf(upper-lower)+.014,upper+lower-.008)
	var along=(upper*upper-lower*lower+reach*reach)/(.002+2.*reach)
	var elbow=origin+axis*along+pole*sqrt(maxf(0.,upper*upper-along*along))
	if elbow.y<.103: elbow=origin+axis*along+side*sqrt(maxf(0.,upper*upper-along*along))
	wrist=origin+axis*reach
	var positions=[origin,elbow,wrist,wrist+direction*.1]
	var keys=["UpperArmR","ElbowR","WristR"]
	var transforms=[]
	for i in 3:
		var record=rig.dynamics[keys[i]]
		var rest=record[0].global_transform.translated_local(-record[1])
		var line=positions[i].direction_to(positions[i+1])
		var offset=rig.rest[keys[i+1]]-rig.rest[keys[i]] if i<2 else Vector3.FORWARD
		var b=Basis(Quaternion((rest.basis*offset).normalized(),line))*rest.basis
		transforms.append(rest.interpolate_with(Transform3D(b,positions[i]),ready))
	for i in 3:
		sk.set_bone_global_pose(rig.id[keys[i]],local*transforms[i])
	var point=transforms[2].origin
	rig.prop.visible=ready>.32
	rig.prop.global_transform=Transform3D(Basis.looking_at(-direction,Vector3.UP),point+Vector3.UP*.045)
	a.warn.global_position=a.props_glow.global_position
	a.warn.light_energy=move_toward(a.warn.light_energy,0.,dt*72.)
	a.props_glow.visible=a.warn.light_energy>1.
	return point

func tick(a,dt):
	if not active: return
	age+=dt
	if age<delay: return
	var g=a.game
	var center=a.rig.dynamics.Chest[0]
	if age>delay+7. or center.position.y<-.32:
		stop(a)
		return
	if center.position.y>.94 or center.linear_velocity.length()>2.2: return
	if not reacted:
		reacted=true
	var clear=g.hall.window_view(center.position+Vector3.UP*.16,g.player.view.position)
	if clear: last_view=g.player.view.position
	if not clear and ready<=0.:
		a.warn.light_energy=0.
		a.props_glow.visible=false
		a.rig.prop.visible=false
		return
	var target=last_view
	ready=move_toward(ready,1. if clear else 0.,dt*1.72)
	recoil*=exp(-dt*10.)
	cooldown-=g.field.action_delta(dt)
	var point=pose(a,target,dt)
	if remaining<=0:
		if cooldown<.42: stop(a)
		return
	if not clear or ready<.99 or cooldown>0.: return
	if not g.ray(point,target,1|32).is_empty(): return
	flashes+=1
	cooldown=rng.randf_range(.73,1.32)
	remaining-=1
	recoil=1.
	a.warn.visible=true
	a.warn.light_energy=4.8
	a.props_glow.visible=true
	a.props_glow.scale=Vector3(.087,.079,.13)
	var active_hit=rng.randf()<[.21,.33,.47][g.difficulty] and g.player.dash<=0.
	var end=target if active_hit else target+Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(-.86,.74),0.)
	end=point+point.direction_to(end)*44.
	g.field.launch(point,point.direction_to(end),.74,true,[3.,5.,8.][g.difficulty] if active_hit else 0.)
	g.sound.at("report0",point,-6.,.94)
