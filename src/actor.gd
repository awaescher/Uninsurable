extends CharacterBody3D
var game
var attention=preload("res://src/attention.gd").new()
var motion=Vector3.ZERO
var windup=.0
var reach=.0
var behaviour=preload("res://src/behaviour.gd").new()
var kind=0
var variant
var rig=preload("res://src/rig.gd").new()
var ground=preload("res://src/ground.gd").new()
var credited=false
var dead=false
var incapacitated=false
var down_at=-1.
var settled=false
var age=0.
var stagger=0.
var cooldown=0.
var speed=0.
var phase=0.
var death_time=0.
var dir=Vector3.ZERO
var last=Vector3.ZERO
var voice=0.
var timbre=1.
var spotted=false
var aim=.0
var pain=0.
var monster=false
var crouch=0.
var warn
var beam
var steps=0.
var path_cd=0.
var waypoint=Vector3.ZERO
var engaged=false
var left=false
var death_yaw=0.
var arrived=0.
var recoil_velocity=Vector3.ZERO
var footstep=0.
var pursuing=true
var gait_speed=0.
var burst_left=0
var burst_index=0
var exposed_time=0.
var focus_point=Vector3.ZERO
var last_sight=Vector3.ZERO
var impact_allowed=false
var sequences=0
var flashes=0
var last_zone=""
var silhouette=preload("res://src/silhouette.gd").new()
var props_glow
var event_offset=Vector3.ZERO
var startle_cd=.0
var duck=.0
var sidestep=.0
var stride_bias=1.
var intent=Vector3.ZERO
var step_offset=.0
var pooled=false
var impact_side=.0
var repelled=false
var pins=0

func startle(point,shock):
	startle_cd=1.13+phase*.18
	duck=.57 if shock else .33
	sidestep=1. if to_local(point).x<0. else -1.
	if behaviour.state=="show" and behaviour.timer>.24:
		behaviour.remaining=minf(behaviour.remaining,.18)
	elif behaviour.state=="rest":
		behaviour.remaining+=.23
	if shock: cooldown=maxf(.27,cooldown)

func setup(manager,k,p):
	game=manager
	kind=k
	monster=kind>=2
	collision_layer=2
	collision_mask=1|64
	position=p
	phase=randf()*TAU
	stride_bias=.92+.16*absf(sin(phase))
	floor_snap_length=.26
	cooldown=randf_range(1.02,2.38)
	speed=[2.5,1.97,2.17,4.05][k]*[.91,1.,1.16][game.difficulty]
	if not monster:
		speed=[2.42,2.31,2.72,1.64][behaviour.role]*[.96,1.,1.09][game.difficulty]
	var hit=CollisionShape3D.new()
	hit.shape=CapsuleShape3D.new()
	hit.shape.radius=.367
	hit.shape.height=1.86 if k!=3 else 1.45
	hit.position.y=hit.shape.height*.5
	add_child(hit)
	variant=game.actors[k].instantiate()
	add_child(variant)
	rig.heavy=not monster and behaviour.role==3
	rig.paired=not monster and behaviour.role==2
	rig.bind(variant,kind,game)
	warn=OmniLight3D.new()
	warn.omni_range=2.3
	warn.light_energy=0.
	warn.light_color=Color("ff4f1b")
	warn.light_volumetric_fog_energy=.046
	warn.position=Vector3(0,1.4,-.92)
	if not monster:
		props_glow=MeshInstance3D.new()
		props_glow.mesh=SphereMesh.new()
		props_glow.material_override=game.effects.materials.trace
		event_offset=Vector3(-.02,-.018,.67 if rig.heavy else .39 if k==1 else .335)
		props_glow.position=rig.costume_transform()*Vector3(0.,-.003,.65 if rig.heavy else .39 if k==1 else .267)
		props_glow.visible=false
		props_glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.prop.add_child(props_glow)
	add_child(warn)
	rotation.y=atan2(p.x,p.z) if absf(p.z)>9. else PI
	voice=randf_range(.2,2.3)
	timbre=[1.016,.86,.948,.803][behaviour.role]+game.sound.voices.rng.randf_range(-.023,.024)
	left=randf()>.5
	animate(0.,0.)

func animate(dt,move):
	var taking_cover=behaviour.state in ["rest","hide"]
	rig.tucked=move_toward(rig.tucked,1. if taking_cover else .0,dt*5.7)
	var braced=not taking_cover and (not pursuing or burst_left>0 or (cooldown<.48 and (attention.looking or exposed_time>0.)))
	rig.travel_step(dt,motion,1. if braced else 0.)
	if not monster and game.field.active and braced:
		rig.take_aim=move_toward(rig.take_aim,1.,game.field.action_delta(dt)*3.)
	steps=rig.travel
	gait_speed=lerp(gait_speed,move,1.-exp(-dt*18.))
	if steps-footstep>PI:
		footstep=steps
		if is_on_floor(): game.sound.foot(game,self,-14.5,.8 if monster else 1.)
	var flinch=smoothstep(.0,.24,duck)
	rig.glance=attention.lead
	rig.shoulder_turn=attention.shoulder
	if not monster:
		rig.bank=behaviour.lean+sidestep*.18*flinch
		rig.glance+=sin(age*2.1+phase)*.046+sidestep*.24*flinch
	rig.animate(age,steps,gait_speed,stagger,reach,maxf(crouch,flinch*.73))

func tick(dt):
	age+=dt
	if inactive():
		if rig.simulate(dt,game.keep_traces or ground.active or pins>0):
			ground.stop(self)
			queue_free()
			return
		var pelvis=rig.dynamics.Pelvis[0]
		if not settled and pelvis.position.y<.56 and pelvis.linear_velocity.y>-.6:
			settled=true
			game.sound.at("impact_low",pelvis.position,-5.,.84)
		if not pooled and settled and rig.trauma>0. and game.full_feedback and rig.rag_time>.68:
			var chest=rig.dynamics.Chest[0]
			if chest.sleeping or chest.linear_velocity.length_squared()<.48:
				pooled=game.effects.contacts.pool(game.effects,chest.global_position,rig.trauma,monster)
		if incapacitated and rig.rag_time>.68:
			rig.breathe(age,phase)
		ground.tick(self,dt)
		return
	startle_cd=maxf(.0,startle_cd-dt)
	duck=maxf(.0,duck-dt)
	var visible_now=attention.perceive(self,dt)
	var target=game.player.position if visible_now else behaviour.known_position(self)
	var delta=target-position
	var d=delta.length()
	var flat=(delta*attention.FLAT).normalized()
	var goal=Vector3.ZERO
	path_cd-=dt
	var stairs=attention.stairs(self,dt,target)
	if stairs!=null or monster:
		behaviour.sense(self,dt,visible_now)
		pursuing=true
		crouch=move_toward(crouch,.0,dt*4.)
		if stairs!=null:
			goal=stairs
		else:
			goal=hunt(dt,visible_now,flat,d)
	else:
		goal=behaviour.route(self,dt,visible_now,flat,d)
	goal=attention.space(self,goal*attention.FLAT,dt,stairs!=null) if age>=.078 else Vector3.ZERO
	stagger=max(0.,stagger-dt*3.)
	var gait=stride_bias
	if kind==2: gait*=1.+.22*sin(steps+phase)
	if kind==3: gait*=1.+.11*cos(steps*2.+phase)+(.19 if visible_now and d<4. else 0.)
	if not monster:
		gait=stride_bias*(1.+.069*cos(steps*2.+phase)+.045*sin(age*3.+phase))
		if duck>0.: gait*=.69
	# Check a new sound before committing to another step. A familiar
	# sequence of footsteps must not keep stopping a moving character.
	if attention.notice>0. and not visible_now and not behaviour.searching and behaviour.memory<=0.:
		gait*=.25
	var wanted=goal.limit_length()*speed*gait*(1.-stagger)
	var brake=wanted.dot(intent)<intent.length_squared()
	var acceleration=16. if kind==3 else 7.6 if rig.heavy else 9.4
	intent=intent.move_toward(wanted,dt*acceleration*(1.63 if brake else 1.))
	velocity=intent
	velocity+=recoil_velocity
	recoil_velocity*=exp(-dt*7.7)
	velocity.y=last.y-15.6*dt
	last=velocity
	var before=position
	preload("res://src/footing.gd").move(self,dt)
	# Count motion after sliding. A blocked character should hold its
	# stance, and physics depenetration should not count as a full stride.
	motion=((position-before)*attention.FLAT/dt).limit_length((last*attention.FLAT).length())
	motion.y=velocity.y
	if is_on_floor(): last.y=0.
	if is_on_wall(): arrived+=dt
	else: arrived=max(0.,arrived-dt)
	if position.y< -2. or abs(position.x)>10. or (abs(position.z)>21. and not game.hall.cabin.in_bounds(position)):
		die(Vector3.DOWN,true)
		return
	var focus=target if visible_now else behaviour.focus(self)
	attention.orient(self,dt,focus,motion)
	var incline=-atan2(focus.y-position.y,maxf(1.,d))
	rig.incline=move_toward(rig.incline,clampf(incline,-.53,.56),dt*2.7)
	animate(dt,(motion*attention.FLAT).length())
	# Stillstand slows movement while the encounter keeps its cadence.
	var action_dt=game.field.action_delta(dt) if not monster else dt
	cooldown-=action_dt
	voice-=dt
	if monster and voice<0:
		voice=randf_range(3.,7.)
		game.sound.voices.monster(self,"hunt")
	if monster:
		reach_step(dt,visible_now,flat,d)
	else:
		action_step(action_dt,visible_now)

func hunt(dt,visible_now,flat,d):
	if not visible_now or arrived>.18:
		return behaviour.path(self,behaviour.known_position(self),dt)
	# Feral approaches on an arc, Hollow closes with an uneven stride.
	# Let the normal route planner take over around gaps and furniture.
	var run=flat
	if kind==3:
		var side=1. if left else -1.
		run=(flat+flat.cross(Vector3.UP)*side*.37*smoothstep(1.7,5.5,d)).normalized()
	if game.hall.floor_below(position+run*1.1)<0:
		return behaviour.path(self,behaviour.known_position(self),dt)
	var stop=1.14 if kind==3 else 1.29
	return run*smoothstep(stop,stop+.62,d)

func reach_step(dt,visible_now,flat,d):
	# A visible anticipation, one contact, then a short recovery. Recheck
	# sight and facing at contact so the visitor can actually move away.
	var close=visible_now and d<1.88 and -basis.z.dot(flat)>.69 and stagger<.3
	if close:
		# Seeing through the glass does not mean an arm can reach through it.
		var shoulder=position+Vector3.UP*(.83 if kind==3 else 1.24)
		close=game.ray(shoulder,game.player.position+Vector3.UP,1|64).is_empty()
	if windup>0.:
		windup=maxf(.0,windup-dt)
		reach=move_toward(reach,1.,dt*6.8)
		if windup<=0.:
			if close: game.player.injure([6.,12.,18.][game.difficulty])
			cooldown=.78 if kind==3 else 1.03
	elif close and cooldown<=0.:
		windup=.19 if kind==3 else .29
		game.sound.voices.monster(self,"rush")
	else: reach=move_toward(reach,.0,dt*3.4)

func action_step(dt,visible_now):
	var paired_left=rig.paired and flashes%2==1
	var frame=(rig.offhand if paired_left else rig.prop).global_transform
	# Keep the visual light on the resized art without scaling simulation events.
	var point=frame*event_offset
	warn.global_position=frame*props_glow.position
	warn.light_energy=maxf(0.,warn.light_energy-dt*82.)
	props_glow.visible=warn.light_energy>2.
	if visible_now:
		if not spotted and age>.5:
			spotted=game.sound.voices.callout(self,"sight")
		exposed_time=.35
		last_sight=game.player.view.position
	else: exposed_time=maxf(0.,exposed_time-dt)
	if behaviour.state in ["hide","rest","step","seek"]:
		burst_left=0
		return
	if behaviour.state=="show" and not visible_now:
		burst_left=0
		return
	if not visible_now and exposed_time<=0.:
		burst_left=0
		return
	if burst_left==0 and (not visible_now or -basis.z.dot(((last_sight-position)*attention.FLAT).normalized())<.78): return
	if cooldown>0. or stagger>.27 or rig.take_aim<.89 or duck>.32: return
	if burst_left==0:
		sequences+=1
		burst_left=21 if behaviour.role==3 else randi_range(9,14) if rig.paired else randi_range(7,11) if kind==1 else randi_range(3,5)
		burst_index=0
		focus_point=last_sight
		impact_allowed=randf()<[.32,.52,.71][game.difficulty]
		# Alternate the visible action across the scenery, even in an empty lane.
		if visible_now and randf()<.32:
			var side=1. if randf()<.5 else -1.
			var step=4.8 if game.layout==0 else 6.4
			var row=clampf(roundf((last_sight.z-step*.5)/step)*step+step*.5,-12.,12.)
			if game.layout==2: row=clampf(roundf(last_sight.z/4.8)*4.8,-14.4,14.4)
			focus_point=Vector3(side*(5.52 if game.layout==0 else 4.8),randf_range(.89,2.52),row)
	var active=burst_index==0 and visible_now and impact_allowed and game.player.dash<=0.
	var endpoint=game.player.view.position if active else focus_point+Vector3(randf_range(-.91,.91),randf_range(-.56,.57),randf_range(-.72,.72))
	if not active and visible_now and endpoint.distance_to(game.player.view.position)<.72:
		endpoint.x+=1.38*(1. if left else -1.)
	if not active and randf()<.14:
		endpoint+=Vector3(randf_range(-2.3,2.3),randf_range(-1.,1.62),0.)
	# The raised field draws visible salvos back from scenery. Preserve
	# cover and collision, and never manufacture captures on the player.
	if game.field.active and visible_now and not active:
		endpoint=game.player.view.position+Vector3(randf_range(-.92,.92),randf_range(-.59,.59),randf_range(-.44,.44))
	var damage=[4.,7.,11.][game.difficulty] if active else .0
	if rig.paired and props_glow.get_parent()!=(rig.offhand if paired_left else rig.prop):
		props_glow.reparent(rig.offhand if paired_left else rig.prop,false)
	game.field.launch(point,point.direction_to(endpoint),1.69 if behaviour.role==3 else 1.05 if kind==1 else .82,true,damage)
	rig.recoil()
	warn.light_energy=5.1
	props_glow.visible=true
	props_glow.scale=Vector3(.113,.097,.171)*randf_range(.71,1.16)
	game.sound.distant(point,kind==1,game.player.slow)
	game.effects.chunk(point+Vector3(0,.01,0),global_basis*Vector3(1.48,1.34,.53),Vector3(.018,.014,.047),"gold",6.)
	burst_left-=1
	burst_index+=1
	flashes+=1
	if burst_left==0 and sequences%2==0: game.sound.voices.callout(self,"reload")
	cooldown=(.062 if behaviour.role==3 else randf_range(.076,.112) if kind==1 else randf_range(.124,.184)) if burst_left>0 else randf_range(1.06,1.89)*[1.23,.99,.78][game.difficulty]

func zone(p):
	var local=to_local(p)
	if not rig.dynamics.is_empty():
		var nearest=""
		var distance=INF
		for k in rig.dynamics:
			var d=rig.dynamics[k][0].position.distance_squared_to(p)
			if d<distance:
				distance=d
				nearest=k
		if nearest=="Head": return "head"
		if nearest.begins_with("Knee") or nearest.begins_with("Thigh") or nearest.begins_with("Foot"): return "legs"
		if nearest.begins_with("Wrist") or nearest.begins_with("UpperArm") or nearest.begins_with("Elbow"): return "arms"
		return "body"
	var y=local.y*(1.34 if kind==3 else 1.)
	if y>1.49 and absf(local.x)<.209: return "head"
	if y<.86: return "legs"
	if absf(local.x)>.226: return "arms"
	return "body"

func inactive():
	return dead or incapacitated

func leave_fight(direction,fell,inert,strength,kind_of_hit="direct"):
	if inactive(): return
	if not fell and not repelled: game.sound.voices.hurt(self)
	incapacitated=not inert
	dead=inert
	down_at=game.elapsed
	collision_layer=0
	warn.light_energy=0.
	warn.visible=false
	if props_glow: props_glow.visible=false
	burst_left=0
	dir=direction
	behaviour.post=-1
	var carry=clampf(1.98+.57*strength,1.98,5.04)
	var side=direction.cross(Vector3.UP).normalized()
	var sway=impact_side if absf(impact_side)>.21 else cos(phase+strength*.38)*.17
	var reaction=direction*carry+Vector3.UP*(.29 if last_zone=="legs" else .18)
	if last_zone=="legs": reaction=direction*carry*.50+side*sway*.75-Vector3.UP*.43
	elif last_zone=="arms": reaction=direction*carry*.76+side*sway*1.21
	else: reaction+=side*sway*.94
	if monster: reaction+=direction*(.24*strength)
	elif last_zone!="":
		# The local response leads. Keep some of the character's momentum.
		reaction*=.76
	# Add a common velocity to the whole pose, preserving the local reaction.
	if not fell and last_zone!="":
		if strength>=9.: reaction+=direction*7.7+Vector3.UP*2.7
		elif strength>=6.: reaction+=direction*(strength-4.)*.83+Vector3.UP*.94
		elif kind_of_hit=="heavy": reaction+=direction*1.6+Vector3.UP*.55
	if fell or direction==Vector3.DOWN: reaction=direction
	rig.rag_force=clampf(rig.rag_force,0.,54.+strength*4.)
	rig.ragdoll(velocity*(.46 if monster else .31)+reaction)
	if not fell and last_zone!="":
		var backed=false
		if not monster:
			var center=rig.dynamics.Chest[0].global_position
			backed=not game.ray(center,center+direction*1.47,1).is_empty()
		rig.react(last_zone,sway,strength,backed)
	if incapacitated: ground.begin(self,strength,kind_of_hit=="wave_return")
	if not ground.active: credit(fell)

func credit(fell):
	if credited: return
	credited=true
	game.defeated(self,fell)

func repel(axis,return_fire):
	repelled=true
	leave_fight(axis,false,false,1.,"wave_return" if return_fire else "wave")
	var pivot=rig.dynamics.Pelvis[0].global_position
	var spin=Vector3.UP.cross(axis)*2.65+axis*sin(phase)*.93
	for record in rig.dynamics.values():
		var rb=record[0]
		rb.linear_velocity=axis*6.37+Vector3.UP*4.15+spin.cross(rb.global_position-pivot)
		rb.angular_velocity=spin

func knock_down(direction):
	leave_fight(direction,false,false,1.)

var last_feedback=-1.
func feedback(p,direction,power,bone,kind_of_hit="direct"):
	# Budget particles and sound once, but resolve every distinct joint.
	var beat=game.elapsed-last_feedback>=.054
	if beat:
		last_feedback=game.elapsed
		game.effects.contacts.apply(game.effects,p,direction,power,game.full_feedback,monster)
	var strong=power>=3.9
	if not game.full_feedback or bone.is_empty(): return
	if beat and not monster: rig.mark_contact(bone,p,power)
	if kind_of_hit=="stake": return
	if not strong and kind_of_hit not in ["close","nova"]: return
	var segment=""
	if bone=="Head": segment="Head"
	if bone.begins_with("Elbow") or bone.begins_with("Wrist"): segment="Elbow"+bone.right(1)
	if bone.begins_with("Knee") or bone.begins_with("Foot"): segment="Knee"+bone.right(1)
	if bone.begins_with("UpperArm") or bone.begins_with("Thigh"): segment=bone
	if bone.begins_with("Shoulder"): segment="UpperArm"+bone.right(1)
	if bone in ["Spine","Chest","Pelvis"] and kind_of_hit in ["close","nova"]: segment="Spine"
	var released=segment!="" and rig.release_segment(segment,direction)
	if kind_of_hit=="nova":
		# Close blasts can release multiple nearby chains in the same step.
		var nearby=[]
		for key in ["Head","UpperArmL","UpperArmR","ThighL","ThighR","ElbowL","ElbowR","KneeL","KneeR"]:
			if not rig.joints.has(key): continue
			var d=p.distance_squared_to(rig.dynamics[key][0].global_position)
			if d<.72*.72: nearby.append([d,key])
		nearby.sort_custom(func(a,b):return a[0]<b[0])
		for i in mini(2,nearby.size()):
			if rig.release_segment(nearby[i][1],direction): released=true
	if released:
		ground.stop(self)
		if beat: game.sound.at("snap",p,-6.,.74,true)

func impact(p,direction,power,contact_zone="",bone="",kind_of_hit="direct"):
	if dead: return
	var follow_up=incapacitated
	last_zone=zone(p) if contact_zone=="" else contact_zone
	var chest=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id.Chest)
	impact_side=clampf((p-chest.origin).dot(direction.cross(Vector3.UP).normalized())/.197,-1.,1.)
	rig.hit(p,direction,power,bone)
	recoil_velocity=direction*minf(8.7,power*1.7)
	stagger=minf(.79,.21*power)
	var high=last_zone=="head"
	rig.wound(high,power)
	var strength=clampf((power-.8)/4.45,0.,1.)
	if game.elapsed-last_feedback>=.054:
		game.sound.at("hit",p,-3.+strength*2.,.95-.23*strength)
	if follow_up:
		# Fragments of one event do not count as another player action.
		if monster or game.elapsed-last_feedback>=.054:
			rig.push(p,direction,minf(18.,power*7.),bone)
		if game.elapsed>down_at+.001 or kind_of_hit=="stake":
			ground.stop(self)
			incapacitated=false
			dead=true
			rig.rag_time=0.
		feedback(p,direction,power,bone,kind_of_hit)
		return
	game.sound.play("impact_low",-5.3+3.*strength,(.89 if game.player.slow else 1.)-.18*strength)
	game.thump(.44+.42*strength,.31+.36*strength,.07+.044*strength)
	leave_fight(direction,false,kind_of_hit=="stake" or high or power>=3.9 or (last_zone=="body" and power>=3.65),power,kind_of_hit)
	feedback(p,direction,power,bone,kind_of_hit)

func die(direction,fell):
	leave_fight(direction,fell,true,1.)
