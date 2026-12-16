extends CharacterBody3D
# All stats are fictional arcade units.
const SLOW_RATE=.19/3.
const ADLER=7
const HASTE=1.28
var force_field=false
var dive_focus=0.
var body_time=0.
var stair_offset=0.
func time_rate():
	if game.field.active:
		return SLOW_RATE if not game.field.held.is_empty() or down(KEY_CTRL) or always_on else .38
	return SLOW_RATE if slow else 1.
const NAMES=["ARGOS","AUREUS","ARGOS  /  DUO","WESPE","WESPE  /  DUO","DONNER","KOMET","ADLER  /  CHROME","AUREUS  /  DUO","ADLER  /  DUO","KOBALT","NOVA","KURIER","TITAN","ZYKLON","DORN"]
const MODEL=[0,5,0,2,2,3,4,6,5,6,7,8,10,11,12,10]
const CADENCE=[.165,.34,.096,.073,.052,.145,.106,.435,.21,.269,.64,1.08,.395,.082,.026,.81]
const POWER=[1.54,3.41,1.35,.93,.84,8.4,2.1,5.25,2.58,4.27,6.6,1.,10.,5.1,2.41,5.25]
const CAP=[16,8,32,36,64,2,30,6,16,12,7,3,5,200,600,1]
const KICK=[.67,1.22,.66,.37,.45,3.25,.59,1.64,1.19,1.31,2.65,.47,1.85,1.34,0.,1.95]
const NOVA=11
const KURIER=12
const TITAN=13
const ZYKLON=14
const DORN=15
const FUSE=1.65
const SLOTS=[0,3,1,7,6,5,10,KURIER,TITAN,ZYKLON]
const PAIRS={0:2,3:4,1:8,7:9}
const DIGIT=[1,3,1,2,2,6,5,4,3,4,7,"G",8,9,0,"-"]
# Indexed by visual model, including the two unassigned model IDs.
const SOUND=["argos","","wespe","donner","komet","aureus","adler","storm","nova","","kurier","titan","zyklon"]
var cooking=false
var mouse_latched=false
var cook_mouse=false
var remaining=0.
const DONNER=5
const KOBALT=10
const HOLD_INTERVAL=.5
var hold_delay=0.
var shake_peak=0.
var shake_life=0.
var shake_span=1.
var back_pressure=0.
var vibration_phase=0.
const ADLER_RELOAD=1.04
var reload_duration=ADLER_RELOAD
var plume=preload("res://src/plume.gd").new()
var action=preload("res://src/prop_motion.gd").new()
var throw_delay=0.
var windup=0.
var throwing_hand
var quick=false
var pump_time=0.
var spool=0.
var game
var view
var aim=0.
var pitch=0.
var yaw=0.
var lean=0.
var height=1.65
var bob=0.
var impulse=Vector3.ZERO
var recoil_rate=Vector3.ZERO
var recoil_angle=Vector3.ZERO
var foot_force=0.
var falling=0.
var running=0.
var high_speed=0.
var roll=0.
var sway=Vector2.ZERO
var speed=0.
# In slow motion the room runs at 6.3%. Give the player a readable
# ballistic arc on the traversal clock, independent of the look controls.
const DIVE_LIFT=8.15
const GRAVITY=19.8
const DIVE_TIME=2.*DIVE_LIFT/GRAVITY
const DIVE_SPEED=9.6
var dash=0.
var dive_age=0.
var dive_pose=0.
var dive_steer=Vector3.ZERO
var slide=0.
var dash_dir=Vector3.ZERO
var wall=0.
var wall_time=0.
var wall_normal=Vector3.ZERO
var focus=100.
var slow=false
var hp=100.
var hurt_time=0.
var last_step=0.
var equip=0
var hands=[]
var cooldown=0.
var reload_time=0.
var swap=0.
var shots=0
var ammo=CAP.duplicate()
var field_pressed=false
var field_down=false
var queued_jump=false
var jump_buffer=.0
var vault=preload("res://src/vault.gd").new()
var queued_slide=false
var queued_fire=false
var hit_time=0.
var flash_time=0.
var flash:OmniLight3D
var torch:SpotLight3D
var always_on=false
var coat
var moving=false
var stunned=0.
var locked=false
var crouch=false
var shape
var rig=preload("res://src/rig.gd").new()
var avatar
var gadget_light
var models=[]
var restore_lag=0.
var last_ground=0.
var dive_recovery=0.

func setup(manager):
	game=manager
	view=game.camera
	collision_layer=8
	collision_mask=1|64
	floor_snap_length=.26
	shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.34
	shape.shape.height=1.8
	shape.position.y=.9
	add_child(shape)
	position=Vector3(3.45 if game.layout==3 else .89 if game.layout==0 else 0.,.034,16.86)
	avatar=load("res://art/visitor.glb").instantiate()
	add_child(avatar)
	rig.bind(avatar,4,game)
	flash=OmniLight3D.new()
	flash.light_color=Color("ffaf5d")
	flash.omni_range=5.1
	flash.light_volumetric_fog_energy=.03
	flash.light_energy=0.
	add_child(flash)
	gadget_light=OmniLight3D.new()
	gadget_light.light_cull_mask=8
	gadget_light.light_color=Color("d8eaf9")
	gadget_light.light_energy=.17
	gadget_light.omni_range=1.3
	gadget_light.light_specular=.52
	gadget_light.light_volumetric_fog_energy=0.
	add_child(gadget_light)
	torch=SpotLight3D.new()
	torch.light_color=Color("d6edff")
	torch.spot_range=23.
	torch.spot_angle=29.
	torch.spot_attenuation=1.28
	torch.light_energy=4.65
	torch.light_volumetric_fog_energy=.064
	torch.shadow_enabled=game.quality>=1
	torch.visible=game.theme==2
	torch.light_cull_mask=1|2
	add_child(torch)
	for i in 13: models.append(null if i in [1,9] else load("res://art/arc%d.glb"%i))
	throwing_hand=models[8].instantiate()
	add_child(throwing_hand)
	for m in throwing_hand.find_children("*","MeshInstance3D",true,false):
		m.layers=8
		preload("res://src/view_materials.gd").dress(m)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	throwing_hand.visible=false
	switch_to(game.selection)
	camera_step(.1)

# Local exit centers of the arc meshes, in imported model coordinates.
# The flash and the visible path sample the same animated socket.
const EXITS=[
	Vector3(0,.021,.268),Vector3(0,.024,.335),Vector3(0,.032,.394),
	Vector3(.032,.021,.744),Vector3(0,.036,.591),Vector3(0,.024,.359),
	Vector3(0,.037,.429),Vector3(0,.025,.988),Vector3.ZERO,Vector3.ZERO,
	Vector3(0,.027,.698),Vector3(0,.038,.643),Vector3(.102,0,.65)]

func switch_to(slot):
	if cooking or windup>0.: return
	back_pressure=0.
	shake_life=0.
	hold_delay=0.
	queued_fire=false
	flash_time=0.
	flash.light_energy=0.
	for h in hands:
		h.node.hide()
		h.node.queue_free()
	hands.clear()
	equip=posmod(slot,NAMES.size())
	pump_time=0.
	spool=0.
	for i in (2 if equip in PAIRS.values() else 1):
		var wrapper=Node3D.new()
		add_child(wrapper)
		var model=models[MODEL[equip]].instantiate() if i==0 else load("res://art/arc%d_left.glb"%MODEL[equip]).instantiate()
		wrapper.add_child(model)
		model.rotation.y=PI
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			mesh.layers=8
			preload("res://src/view_materials.gd").dress(mesh)
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var piece=model.find_child("Shroud",true,false)
		if equip==DORN: preload("res://src/stakes.gd").dress(model)
		var glint=MeshInstance3D.new()
		glint.mesh=QuadMesh.new()
		var flare=ShaderMaterial.new()
		flare.shader=preload("res://shaders/flare.gdshader")
		glint.material_override=flare
		glint.position=EXITS[MODEL[equip]]
		if equip==DORN: glint.position.y=preload("res://src/stakes.gd").REST.y
		var mount=piece
		if MODEL[equip]==12: mount=model.find_child("Rotor",true,false)
		glint.layers=8
		glint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mount.add_child(glint)
		glint.visible=false
		var guide=model.find_child("AimPlane",true,false)
		var support=model.find_child("Support",true,false)
		if support and equip in PAIRS.values(): support.hide()
		hands.append({"support":support,"guide":guide,"tip":model.find_child("AimTip",true,false),"rotor":model.find_child("Rotor",true,false),"slider":model.find_child("Slider",true,false),"node":wrapper,"part":piece,"side":1 if i==0 else -1,"kick":0.,"rate":0.,"light":glint})
	rig.visitor_loadout(hands,MODEL[equip])
	action.bind(self,hands[0])
	swap=.26
	reload_time=0.
	cooldown=.2
	if equip==DORN and ammo[DORN]==0: refill()
	if game.state=="live": game.sound.play("handle",-10)

func key(keycode):
	match keycode:
		KEY_SPACE: queued_jump=true
		KEY_ALT: queued_slide=true
		KEY_F: field_pressed=true
		KEY_MINUS:
			if equip!=DORN: switch_to(DORN)
		KEY_R: refill()
		KEY_T:
			torch.visible = not torch.visible
			game.sound.play("switch",-13)
		KEY_G: throw_nova()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0:
			var slot=SLOTS[9 if keycode==KEY_0 else keycode-KEY_1]
			if slot==equip and PAIRS.has(slot): slot=PAIRS[slot]
			if slot!=equip: switch_to(slot)

func refill():
	if not cooking and windup<=0. and reload_time<=0 and ammo[equip]<CAP[equip]:
		reload_duration=.92 if equip==5 else 1.18 if equip==KURIER else 2.*ADLER_RELOAD if equip==DORN else ADLER_RELOAD
		reload_time=reload_duration
		game.sound.play("handle",-7,.88)

func look_scale():
	return game.sensitivity*lerp(1.,.61,aim)

func look(mouse):
	var d=mouse*look_scale()
	yaw-=d.x
	pitch=clamp(pitch-d.y,-1.47,1.47)
	sway=(sway+d*.13).limit_length(.055)

func noise(radius):
	for actor in game.enemies:
		if is_instance_valid(actor) and not actor.inactive():
			actor.attention.listen(actor,position,radius)

func step(dt):
	var raw=dt/Engine.time_scale
	var real=min(raw,.056)
	# Hands and their spring response use real seconds while the world,
	# traversal, throwing motion and recovery keep simulation time.
	var acting=real*HASTE if slow else dt
	body_time+=dt
	# Decide once per press. Holding the call button cannot spend the field,
	# and a third kill during a rejected hold cannot arm it unexpectedly.
	var catch_down=down(KEY_F)
	if field_pressed or (catch_down and not field_down):
		if game.can_call_lift(): game.call_lift()
		elif not cooking and windup<=0.: game.field.arm()
	field_down=catch_down
	field_pressed=false
	var holding=((catch_down and game.field.armed) or force_field) and not cooking and windup<=0.
	var pressed_mouse=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not pressed_mouse: mouse_latched=false
	if cooking:
		var pressed=pressed_mouse if cook_mouse else down(KEY_G)
		if not pressed or remaining<=.245+dt:
			cooking=false
			windup=.215
			throw_delay=CADENCE[NOVA]
		else: remaining-=dt
	# The hold interval is real input time, independent of bullet time.
	hold_delay=maxf(0.,hold_delay-real)
	shake_life=maxf(0.,shake_life-real)
	plume.advance(maxf(dt,real*.36))
	back_pressure=move_toward(back_pressure,0.,real*9.)
	vibration_phase+=real*TAU*32.
	if holding and not game.field.active: game.field.switch(true)
	throw_delay=maxf(0.,throw_delay-dt)
	if pump_time>0.:
		var old=pump_time
		pump_time=maxf(0.,pump_time-acting)
		if old>.29 and pump_time<=.29: game.sound.play("slide",-5.,.97)
	hurt_time=max(0.,hurt_time-real)
	hit_time=max(0.,hit_time-real)
	cooldown=max(-.01,cooldown-acting)
	swap=max(0.,swap-acting)
	flash_time=max(0.,flash_time-acting)
	restore_lag=max(0.,restore_lag-real)
	dive_recovery=max(0.,dive_recovery-dt)
	if reload_time>0.:
		var before=reload_time
		reload_time=maxf(.0,reload_time-acting)
		action.cues(self,before)
		if reload_time<=0.:
			ammo[equip]=CAP[equip]
			game.sound.play("handle",-8.,1.12)
	if focus<=.1: locked=true
	if focus>18: locked=false
	dive_focus=maxf(.0,dive_focus-real)
	var want=holding or ((down(KEY_CTRL) or dive_focus>0. or always_on) and not locked)
	if slow!=want:
		slow=want
		if game.field.active: pass
		elif slow: game.sound.play("sink",-5.)
		else: game.sound.play("rise",-9.,1.2)
	if slow:
		if not game.field.active and game.mode!=1: focus=max(0.,focus-6.1*real)
		game.stat("time",real)
	else:
		focus=min(100.,focus+real*9.)
	if restore_lag<=0.: hp=min(100.,hp+real*8.2)
	var move_dt=dt
	var look_basis=Basis(Vector3.UP,yaw)
	var axis=Vector2(float(down(KEY_D))-float(down(KEY_A)),float(down(KEY_S))-float(down(KEY_W))).limit_length()
	var wish=look_basis*Vector3(axis.x,0,axis.y)
	moving=wish.length_squared()>.1
	var run=down(KEY_SHIFT) and moving
	var grounded=is_on_floor()
	last_ground=.085 if grounded else max(0.,last_ground-move_dt)
	lean=move_toward(lean,float(down(KEY_E))-float(down(KEY_Q)),dt*6.6)
	aim=move_toward(aim,float(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and reload_time<=0 and not holding and not cooking),real*7.9)
	if queued_jump and slow and not vault.active and dash<=0. and last_ground>0. and dive_recovery<=0.:
		queued_jump=false
		jump_buffer=0.
		dash_dir=wish if moving else -look_basis.z
		dash=DIVE_TIME
		dive_age=0.
		dive_steer=Vector3.ZERO
		dive_focus=.53
		last_ground=0.
		slide=0.
		velocity=dash_dir*DIVE_SPEED+Vector3.UP*DIVE_LIFT
		game.sound.play("sink",-9.,1.29)
		game.stat("dive")
	if queued_slide and moving and grounded and slide<=0. and dash<=0.:
		slide=.72
		dash_dir=wish
		game.sound.at("shard",position,-13,.45)
		game.stat("slide")
	queued_slide=false
	wall=0.
	if grounded: wall_time=0.
	if not grounded and not vault.active and run and dash<=0. and wall_time<1.38 and axis.y<0:
		for side in [-1,1]:
			var start=position+Vector3.UP
			var h=game.ray(start,start+look_basis.x*side*.73,1)
			if not h.is_empty() and abs(h.normal.y)<.2:
				wall=side
				wall_normal=h.normal
				wall_time+=move_dt
				game.stat("wall",move_dt)
				break
	# Coyote time runs on the world clock. A short pre-landing key press
	# uses real input time, so slow motion cannot queue a jump for seconds.
	jump_buffer=maxf(.0,jump_buffer-raw)
	if queued_jump and velocity.y<=.0 and dash<=.0: jump_buffer=.12
	if queued_jump or jump_buffer>.0:
		if queued_jump and wall!=0.:
			velocity=wall_normal*4.8+Vector3.UP*6.-look_basis.z*6.
			wall_time=1.5
			wall=0.
			jump_buffer=.0
		elif last_ground>0. and dash<=0. and not vault.active:
			if not (grounded and run and axis.y<0. and slide<=.0 and not down(KEY_C) and vault.begin(self,wish)):
				velocity.y=6.7
			slide=0.
			last_ground=0.
			jump_buffer=.0
		queued_jump=false
	if dash>0. or dive_pose>0.:
		move_dt=maxf(dt,raw*.52)
	if dash>0.:
		dive_age+=move_dt
		# A turn nudges the trajectory without replacing takeoff momentum.
		# Looking around with the mouse alone never changes the heading.
		var correction=wish.slide(dash_dir)*2.65+dash_dir*minf(0.,wish.dot(dash_dir))*1.9
		dive_steer=dive_steer.move_toward(correction,move_dt*13.)
		dash=maxf(.01,DIVE_TIME-dive_age)
	slide=max(0.,slide-move_dt)
	var fast=dash>0. or slide>0.
	crouch=fast or (down(KEY_C) and not vault.active)
	if not crouch and shape.shape.height<1.8:
		crouch=not game.ray(position+Vector3.UP*.88,position+Vector3.UP*1.83,1).is_empty()
	var target=1. if crouch else 1.8
	if shape.shape.height!=target:
		shape.shape.height=target
		shape.position.y=target*.5
	var walk=8.9 if run else 5.35
	if crouch: walk=3.12
	var target_vel=wish*walk*lerp(1.,.69,aim)
	if dash>0.: target_vel=dash_dir*DIVE_SPEED+dive_steer
	elif slide>0.: target_vel=dash_dir*(6.+slide*6.)
	target_vel+=look_basis.z*back_pressure
	var accel=95. if fast else (48. if grounded else 17.)
	velocity.x=move_toward(velocity.x,target_vel.x,move_dt*accel)
	velocity.z=move_toward(velocity.z,target_vel.z,move_dt*accel)
	velocity.y-=move_dt*GRAVITY
	if wall!=0.: velocity.y=max(-.78,velocity.y)
	if vault.active: vault.guide(self,move_dt)
	var before=position
	var requested=Vector2(velocity.x,velocity.z).length()
	if not grounded: falling=maxf(falling,-velocity.y)
	# move_and_slide integrates the world's physics delta internally.
	floor_snap_length=.025 if dash>0. else .26
	velocity*=move_dt/dt
	stair_offset=minf(.42,stair_offset+preload("res://src/footing.gd").move(self,dt))
	velocity*=dt/move_dt
	if dash>0. and (is_on_floor() or dive_age>DIVE_TIME+.26):
		dash=0.
		dive_recovery=.3
		velocity.x*=.45
		velocity.z*=.45
	if dash>0.:
		dive_pose=smoothstep(.0,.17,dive_age)
	else:
		dive_pose=move_toward(dive_pose,0.,move_dt*5.7)
	# Count metres actually travelled after sliding and stair correction.
	# Depenetration, dives and air time cannot generate walking cadence.
	var motion=((position-before)*Vector3(1.,.0,1.)/move_dt).limit_length(requested)
	speed=motion.length()
	var walking=grounded and is_on_floor() and not fast
	rig.travel_step(move_dt,(motion if walking else Vector3.ZERO)+Vector3.UP*velocity.y,1.)
	running=move_toward(running,clampf(speed*.156,0.,1.) if walking or wall!=0. else 0.,move_dt*5.)
	high_speed=move_toward(high_speed,float(run and not fast and aim<.1)*smoothstep(1.,6.,speed),move_dt*6.)
	if walking or wall!=0.:
		bob+=speed*move_dt*lerpf(2.59,1.64,high_speed)
		if bob-last_step>PI:
			last_step+=PI
			foot_force=.75
			noise(12. if run else 6.)
			game.sound.foot(game,self,-9.8 if run else -12.,1.075 if run else .965)
	if not grounded and is_on_floor():
		if falling>1.3:
			noise(11.)
			game.thump(clampf(falling*.048,.09,.55),.21,.109)
			foot_force=.45
			last_step=bob
			game.sound.foot(game,self,-6.8,.81)
		falling=0.
	if position.y< -2.35 or abs(position.x)>10.25 or abs(position.z)>20.65:
		game.finish(false,"END_ABYSS")
		return
	camera_step(move_dt,acting)
	if not holding and game.field.active: game.field.switch(false)
	if windup>0.:
		remaining-=dt
		windup=maxf(0.,windup-dt)
		if windup<=0.:
			throwing_hand.visible=false
			game.effects.launch_nova(view.global_transform,quick,maxf(.01,remaining))
			game.sound.play("switch",-4.,1.43)
			impulse.x+=.013*game.shake
			swap=.25
			if equip==NOVA and ammo[NOVA]==0: refill()
	if queued_fire or (pressed_mouse and not mouse_latched):
		var ready=not holding and not cooking and windup<=0. and reload_time<=0. and swap<=.07
		var second=equip==DONNER and ammo[DONNER]==1
		if ready and cooldown<=0. and (queued_fire or hold_delay<=.00001):
			queued_fire=false
			fire()
		else:
			# Buffer only a fresh second click, even if it ended between ticks.
			queued_fire=queued_fire and ready and second and cooldown>0.


func down(code): return Input.is_physical_key_pressed(game.bindings.keys[code])

func camera_step(dt,handling=-1.):
	if handling<0.: handling=dt
	var horizontal=Basis(Vector3.UP,yaw)
	avatar.rotation.y=yaw+PI
	rig.animate(body_time,rig.travel,speed,hurt_time,0.,1. if crouch else 0.,self if dive_pose>0. else null)
	rig.visitor_pose(game.field,pitch,dive_pose)
	foot_force*=exp(-dt*13.)
	recoil_rate+=(-recoil_angle*341.-recoil_rate*27.)*handling
	recoil_angle+=recoil_rate*handling
	stair_offset*=exp(-dt*12.7)
	var eye_target=.74 if crouch else 1.65
	if dash>0.: eye_target=lerpf(1.65,.64,dive_pose)
	height=lerp(height,eye_target,min(dt*12.5,1.))
	roll=lerp(roll,-lean*.19+wall*.23+dash_dir.dot(horizontal.x)*dive_pose*.32,min(dt*11.,1.))
	view.fov=lerp(72.,51.,aim)+min(1.,speed/10.)*4.+dash*8.
	var p=position+Vector3.UP*(height-stair_offset+(.029*sin(2*bob)*running-.023*foot_force-.102*rig.compression)*game.shake)
	var offset=horizontal.x*lean*.51+dash_dir*dive_pose*.51
	if offset.length_squared()>.00001:
		var h=game.ray(p,p+offset,1)
		if not h.is_empty(): offset*=max(0.,(p.distance_to(h.position)-.1)/offset.length())
	view.global_position=p+offset
	view.rotation=Vector3(pitch+impulse.x,yaw+impulse.y,roll+impulse.z)+recoil_angle
	if shake_life>0. and game.shake>0.:
		# Roll and short translations leave the forward axis stable. Mix
		# two rates to avoid an apparently still image at 30 or 60 FPS.
		var strength=game.shake*shake_peak*smoothstep(0.,1.,shake_life/shake_span)
		var phase=vibration_phase
		var twist=.73*sin(phase)+.36*sin(.61*phase+.41)
		view.rotation.z+=twist*.032*strength
		var jitter=Vector3(sin(.77*phase),cos(phase)+.37*sin(.49*phase),0.)
		view.global_position+=view.global_basis*jitter*.010*strength
	view.rotation.z+=.012*sin(bob)*running*(1.-aim)*game.shake
	impulse*=exp(-handling*12.6)
	sway*=exp(-dt*9.5)
	var v=view.global_transform
	gadget_light.global_position=v*Vector3(-.24,.18,.04)
	torch.global_transform=v.translated_local(Vector3(-.16,-.06,0.))
	var sweep=0. if cooking else 1.-windup/.215
	throwing_hand.visible=(cooking or windup>0.) and quick
	if throwing_hand.visible:
		var hand_pos=Vector3(-.242+.14*sweep,-.195+.115*sin(sweep*2.),-.485-.18*sweep*sweep)
		var orientation=Basis.from_euler(Vector3(.29-.57*sweep,PI-.13,-.34+.42*sweep))
		throwing_hand.global_transform=v*Transform3D(orientation.scaled_local(Vector3.ONE*.39),hand_pos*.39)
	for hand in hands:
		hand.rate+=(-529.*hand.kick-32.*hand.rate)*handling
		hand.kick=clampf(hand.kick+hand.rate*handling,-.29,1.94 if equip==5 else 1.67)
		var s=hand.side
		# With the field or a quick gesture up, no spare left sleeve
		# should enter the camera, including the edges of a wide view.
		var replaced=throwing_hand.visible and (s<0. or (hands.size()==1 and hand.support!=null))
		hand.node.visible=not replaced and game.field.amount<.42
		var r=hand.kick
		var weight=float(MODEL[equip] in [2,3,4,7,10,11,12])
		var progress=1.-reload_time/reload_duration
		var motion=sin(PI*progress) if reload_time>0. and equip not in [5,KURIER,DORN] else 0.
		var pos=Vector3((.212+weight*.012)*s,-.184-weight*.024,-.389+weight*.064)
		# Only the largest foreground silhouettes need more space. Blend back
		# to the common close view below without changing the lens or the art.
		match MODEL[equip]:
			2: pos+=Vector3(.022*s,-.019,-.05)
			8: pos+=Vector3(.038,-.029,-.086)
			11: pos+=Vector3(.014,-.012,-.03)
			12: pos+=Vector3(.049,-.038,-.096)
		if hands.size()==1 and MODEL[equip] in [0,5,6]:
			# Frame the two wrists together, preserving the existing camera guides.
			pos=Vector3(.17,-.163,-.408)
		var sight=aim*aim*(3.-2.*aim)
		var cycle=bob+(PI if s<0. else 0.)
		var life=body_time*2.7
		pos+=Vector3(.032*sin(cycle)*running-.34*sway.x+.0024*sin(life),.027*cos(2.*bob)*running-.32*sway.y-.017*foot_force+.003*cos(life),.04*cos(cycle)*running)* (1.-aim*.84)
		pos+=Vector3(-.031*s,-.053,.009)*high_speed
		pos+=Vector3(0.,r*.036-motion*.158-swap*.78,-.016+motion*.082+r*.099)
		var rot=Vector3(.052+r*.276-.91*swap-motion*.39,.112*s*(1.-aim)+motion*.47*s,-s*(.064+.51*motion+.06*r+.45*dash))
		rot+=Vector3(.072*sin(cycle),.056*s*cos(cycle),.081*cos(cycle))*running*(1.-aim)
		rot+=Vector3(-.124,.22*s,-.21*s)*high_speed
		# A model-space marker places the top pixel of the in-game guide on
		# the camera axis. The other prop shifts clear of the sight picture.
		if hand.guide and sight>.0:
			var datum=hand.guide.position.y
			var distance=.39 if MODEL[equip] in [0,1,5,6] else .427
			var aligned=Vector3(0.,-datum,-distance+r*.052)
			if s<0.: aligned=Vector3(-.278,-.199+r*.034,-.41)
			pos=pos.lerp(aligned,sight)
			rot=rot.lerp(Vector3(.047*r,0.,-.017*r) if s>0. else Vector3(.057+r*.132,-.13,.14),sight)
		if equip in [5,KURIER,DORN]:
			var show_reload=smoothstep(.04,.31,progress)*(1.-smoothstep(.72,1.,progress))
			pos+=Vector3(-.135,.038,.018)*show_reload
			rot+=Vector3(-.24,.32,-.16 if equip==5 else .21)*show_reload
			action.pose(self,hand,progress)
		if windup>0. and not quick and equip==NOVA:
			pos+=Vector3(-.083*sweep,.075*sin(sweep*PI),.075*sin(sweep*PI)-.17*sweep*sweep)
			rot.x+=.64*sin(sweep*PI)-.21*sweep
		elif throwing_hand.visible: pos.y-=.095
		pos.y-=smoothstep(.0,.42,game.field.amount)*.51
		rot.x-=game.field.amount*.42
		hand.node.global_transform=v*Transform3D(Basis.from_euler(rot).scaled_local(Vector3.ONE*.39),pos*.39)
		if hand.rotor:
			spool=move_toward(spool,1. if flash_time>0. else .0,handling*4.)
			hand.rotor.rotate_z(handling*spool*27.)
		if hand.slider:
			var travel=.55-pump_time
			var cycle_z=-.083*(smoothstep(.085,.259,travel)-smoothstep(.297,.518,travel))
			hand.slider.position.z=cycle_z
			hand.support.position.z=cycle_z
		if equip not in [5,KURIER,DORN]: hand.part.position.z=-r*.043
	update_flash()

func update_flash():
	var live_hand=hands[(shots-1)%hands.size()]
	for h in hands: h.light.visible=flash_time>0. and h==live_hand
	var pulse=flash_time/.053
	flash.light_energy=plume.intensity(MODEL[equip])*pulse*pulse
	if flash_time>0.:
		live_hand.light.set_instance_shader_parameter("pulse",pulse)
		live_hand.light.set_instance_shader_parameter("seed_angle",shots*2.39)
		flash.global_position=live_hand.light.global_position+live_hand.light.global_basis.z.normalized()*.078

func throw_nova(mouse=false):
	if cooking or windup>0. or throw_delay>0. or game.field.active or (equip==NOVA and reload_time>0.): return
	if ammo[NOVA]<=0:
		if equip==NOVA: refill()
		else: game.say("HUD_EMPTY",1.3)
		return
	ammo[NOVA]-=1
	quick=equip!=NOVA
	cook_mouse=mouse
	mouse_latched=mouse
	cooking=true
	remaining=FUSE
	game.sound.play("switch",-8.,1.55)

func vibrate(peak,duration):
	shake_peak=peak
	shake_span=duration
	shake_life=duration

func fire():
	if equip==NOVA:
		throw_nova(true)
		return
	if ammo[equip]<=0:
		refill()
		return
	if equip==10: pump_time=.55
	ammo[equip]-=1
	var hand=hands[shots%hands.size()]
	shots+=1
	noise(22.)
	cooldown+=CADENCE[equip]
	match equip:
		DONNER:
			hold_delay=HOLD_INTERVAL if ammo[equip]==1 else 0.
			vibrate(1.38,.235)
		KOBALT: vibrate(1.10,.195)
		TITAN: vibrate(.72,.162)
		ZYKLON:
			back_pressure=minf(1.64,back_pressure+.69)
			vibrate(1.16,.155)
	hand.kick+=.26*KICK[equip]
	hand.rate+=KICK[equip]*31.
	recoil_rate+=Vector3(1.34,.13*hand.side,-.46*hand.side)*KICK[equip]*game.shake
	if equip!=ZYKLON: rig.recoil()
	var buzz=.59 if equip==ZYKLON else KICK[equip]
	game.thump(.3*buzz,.66*buzz,.054+.03*buzz)
	if equip==5: hand.light.position.x=.032 if ammo[equip]%2 else -.032
	plume.emit(self,hand.light,MODEL[equip],shots,hand.side)
	flash_time=.053
	update_flash()
	impulse+=Vector3(.017,randf_range(-.013,.013),-.014*hand.side)*KICK[equip]*(1.-.4*aim)*game.shake
	var sound_id=SOUND[MODEL[equip]]
	var level=1.5 if equip in [5,7,9,10,KURIER] else (.1 if equip==TITAN else -1.25)
	game.sound.foreground_sound(sound_id,level,.86 if slow else 1.)
	var eye=view.global_position
	var origin=game.field.visible_start(eye,hand.light.global_position) if slow or equip==DORN else eye
	var multi=equip in [5,10]
	for i in (10 if multi else 1):
		var spread=(.089 if multi else .013)*(1.-aim*.68)
		var dir=-view.global_basis.z
		if i>0:
			dir=(dir+view.global_basis.x*randf_range(-spread,spread)+view.global_basis.y*randf_range(-spread,spread)).normalized()
		var style="cleave" if equip in [7,9] else ("burst" if i<2 else "fine") if multi else ""
		if equip in [1,8]: style="gold"
		if equip==KURIER: style="deep"
		if equip==TITAN: style="heavy"
		if equip==DORN: style="stake"
		var start=origin
		if slow or equip==DORN:
			var point=game.field.first_point(eye,eye+dir*game.field.RANGE)
			var depth=eye.distance_to(point)
			# Shorten a clipped viewmodel's path before a close surface.
			if (start-eye).dot(dir)>=depth-.015:
				start=eye+dir*(depth*.65)
			if depth>.0001: dir=start.direction_to(point)
		game.field.launch(start,dir,POWER[equip],false,0.,multi,style,i<5,i==0)
	if equip not in [5,DORN]: game.effects.chunk(view.global_transform*Vector3(.34*hand.side,-.09,-.42),view.global_basis*Vector3(2.4*hand.side,2.2,.97),Vector3(.019,.019,.052),"gold",6.)
	if ammo[equip]<=0:
		if equip==KURIER: game.sound.play("ring_out",-.25,1.)
		refill()

func injure(amount):
	if game.mode==1 or game.state!="live": return
	hp=max(0.,hp-amount)
	game.thump(.72,.34,.15)
	restore_lag=3.9
	hurt_time=.47
	game.sound.play("hit",-7.,.46)
	impulse.x+=.029*game.shake
	if hp<=0: game.finish(false,"END_SIGNAL")
