extends Node
## Only this node continues while the tree and physics servers are paused.
var g
var saved_pose:Transform3D
var saved_fov:float
var saved_mask:int
var saved_rate:float
var yaw=0.
var pitch=0.
var hints=true
var writing=false
var notice=""
var timeout=0.
var last_file=""
var directory="user://Photos"

func setup(manager):
	g=manager
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	if g.tester: directory="res://captures" if OS.has_feature("editor") else "user://captures"

func begin():
	if g.state!="live": return
	var eye=g.camera
	saved_pose=eye.global_transform
	saved_fov=eye.fov
	saved_mask=eye.cull_mask
	saved_rate=Engine.time_scale
	hints=true
	notice=""
	timeout=0.
	g.state="photo"
	g.get_tree().paused=true
	Engine.time_scale=1.
	g.overlay.lens.hide()
	eye.cull_mask=(saved_mask & ~8) | 4
	eye.fov=52.
	# Start over the shoulder. Pull in if a wall is behind the visitor.
	var aim=g.player.position+Vector3.UP*minf(g.player.height,1.31)
	var back=Basis(Vector3.UP,g.player.yaw)
	var start=aim+back*Vector3(.88,.53,2.38)
	var wall=g.ray(aim,start,1|32)
	if not wall.is_empty(): start=wall.position.lerp(aim,.12)
	var target=aim-back.z*.45
	if g.player.dash>0.:
		# Show the entire airborne silhouette, including a backward dive.
		target=g.player.position+Vector3.UP*.61
		var forward=g.player.dash_dir
		var side=forward.cross(Vector3.UP)
		if side.dot(back.z)>0.: side=-side
		var best=0.
		for sign_x in [1.,-1.]:
			var candidate=target+side*sign_x*2.7+forward*.96+Vector3.UP*.53
			wall=g.ray(target,candidate,1|32)
			if not wall.is_empty(): candidate=wall.position.lerp(target,.12)
			var distance=target.distance_squared_to(candidate)
			if distance>best:
				best=distance
				start=candidate
	eye.global_position=start
	eye.look_at(target)
	yaw=eye.rotation.y
	pitch=eye.rotation.x
	g.reflect()
	g.overlay.queue_redraw()

func finish():
	if g.state!="photo" or writing: return
	g.camera.global_transform=saved_pose
	g.camera.fov=saved_fov
	g.camera.cull_mask=saved_mask
	g.overlay.lens.show()
	g.state="live"
	Engine.time_scale=saved_rate
	g.reflect()
	g.overlay.queue_redraw()
	get_tree().paused=false
	if not g.tester: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _input(event):
	if g.state!="photo" or (g.tester and g.test_type=="reel"): return
	get_viewport().set_input_as_handled()
	if writing: return
	if event is InputEventMouseMotion:
		var delta=event.screen_relative*g.sensitivity*minf(1.,g.camera.fov/58.)
		yaw-=delta.x
		pitch=clampf(pitch-delta.y,-1.55,1.55)
		g.camera.rotation=Vector3(pitch,yaw,0.)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			g.camera.fov=clampf(g.camera.fov+(-2. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.),18.,98.)
	elif event is InputEventKey and event.pressed and not event.echo:
		var physical=event.physical_keycode if event.physical_keycode else event.keycode
		if event.keycode==KEY_ESCAPE or g.bindings.action(physical)==KEY_P:
			finish()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_F12]: capture()
		elif event.keycode==KEY_TAB: hints=not hints
		elif event.keycode==KEY_O and not g.tester:
			if DirAccess.make_dir_recursive_absolute(directory)==OK:
				OS.shell_open(ProjectSettings.globalize_path(directory))
		elif event.keycode==KEY_F11: g.toggle_window()
	g.overlay.queue_redraw()

func capture():
	if writing or g.state!="photo": return
	writing=true
	g.overlay.queue_redraw()
	# _input runs before the next redraw. Wait until the HUD-free frame
	# reaches the display before reading pixels.
	await RenderingServer.frame_post_draw
	var filename="Uninsurable-"+Time.get_datetime_string_from_system().replace(":","-")+"-"+str(Time.get_ticks_msec())+".png"
	var path=directory.path_join(filename)
	var result=DirAccess.make_dir_recursive_absolute(directory)
	if result==OK:
		var picture=get_viewport().get_texture().get_image()
		if picture!=null: result=picture.save_png(path)
		else: result=ERR_CANT_CREATE
	if result==OK:
		last_file=path
		notice=tr("PHOTO_SAVED")+"    /    "+filename
		print("Photo saved ",ProjectSettings.globalize_path(path))
	else:
		notice=tr("PHOTO_FAILED")+"    /    "+error_string(result)
	timeout=2.4
	writing=false
	g.overlay.queue_redraw()

func _process(dt):
	if g.state!="photo": return
	if not writing:
		var p=g.player
		var b=g.camera.global_basis
		var motion=b.x*(int(p.down(KEY_D))-int(p.down(KEY_A)))+b.z*(int(p.down(KEY_S))-int(p.down(KEY_W)))
		motion.y+=int(p.down(KEY_E))-int(p.down(KEY_Q))
		var speed=.64 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 9. if p.down(KEY_SHIFT) else 3.25
		if not (g.tester and g.test_type=="reel"):
			g.camera.global_position+=motion.limit_length(1.)*minf(dt,.07)*speed
		g.reflect()
		timeout-=dt
		g.overlay.queue_redraw()
	if g.tester: g.checks.photo_frame(g)
