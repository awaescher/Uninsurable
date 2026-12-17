extends Node
## Loaded only in the staged simulation. All input is delivered through Godot's
## existing input map. Rendering is performed by Unreal, including photo captures.
const Scene=preload("res://src/ue_geometry.gd")
var geo=Scene.new()
var peer=StreamPeerTCP.new()
var active=false
var session=""
var line=""
var waiting=false
var column_review=false
var lift_review=false
var lift_visitor
var wardrobe_review=false
var last_pose=""
var review_frame=0
var posts=[]
var last_room=0
var scene_time=0.
var cursor=Vector2.ZERO
var resolution=Vector2i(1600,900)
var display_known=false
var frame_ms=16.67
var fullscreen=false
var toggle_window=false
var photo=false
var open_folder=false
var lights={}
var ambient_energy=-1.
var buf=StreamPeerBuffer.new()
var rays=0
var reflections=0
var photo_paths=false
var lighting=0
var look_received=0
var look_confirmed=0
var view_pitch=0.
var view_gain=0.
var movement_budget=0
var movement_time=0
var physics_steps=0

func confirm_look(player):
	look_confirmed=look_received
	view_pitch=player.pitch
	view_gain=player.look_scale()

func load_lighting(game,opt):
	if OS.has_feature("windows"): game.auto_fps=60
	rays=clampi(int(opt.get("ue_rays",0)),0,2)
	reflections=clampi(int(opt.get("ue_reflections",0)),0,3)
	photo_paths=opt.get("ue_photo_paths",false) or game.indirect==3
	# Previously Light Paths requested Lumen during play and PT in photos.
	game.indirect=clampi(game.indirect,0,2)

func save_lighting(opt):
	opt.ue_rays=rays
	opt.ue_reflections=reflections
	opt.ue_photo_paths=photo_paths

func lighting_options(ui):
	if lighting&16:
		ui.option(tr("OPT_UE_RT"),[tr("OPT_AUTO"),tr("OPT_ON"),tr("OPT_OFF")][rays],"ue_rt",476,726,752)
	ui.option(tr("OPT_MIRROR"),[tr("OPT_AUTO"),tr("OPT_UE_SSR"),tr("OPT_UE_LUMEN"),tr("OPT_UE_CACHE")][reflections],"ue_reflections",534,726,752)
	ui.option(tr("ACT_PHOTO")+"  ·  "+tr("OPT_PATHS"),tr("OPT_ON" if photo_paths else "OPT_OFF"),"ue_paths",592,726,752)

func active_lighting():
	var direct=tr("OPT_UE_MEGA") if lighting&4 else tr("OPT_UE_RT" if lighting&8 else "OPT_UE_VSM")
	return direct+"   ·   "+tr("OPT_UE_LUMEN" if lighting&1 else "OPT_STANDARD")

func active_reflections():
	if lighting&32: return tr("OPT_UE_CACHE")
	return tr("OPT_UE_LUMEN" if lighting&2 else "OPT_UE_SSR")

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	process_priority=150
	process_physics_priority=150
	var port=0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--link="): port=int(arg.substr(7))
		if arg.begins_with("--session="): session=arg.substr(10)
	wardrobe_review="--ue-wardrobe" in OS.get_cmdline_user_args()
	column_review="--ue-column" in OS.get_cmdline_user_args()
	lift_review="--ue-lift" in OS.get_cmdline_user_args() and "--ue-review" in OS.get_cmdline_user_args()
	active=port>0 and session.length()==32
	set_physics_process(active and OS.has_feature("windows") and not "--ue-review" in OS.get_cmdline_user_args())
	if not active:
		set_process(false)
		return
	geo.particles.native_slivers=not "--ue-cpu-sprays" in OS.get_cmdline_user_args()
	geo.particles.compare_slivers="--ue-check-sprays" in OS.get_cmdline_user_args()
	get_tree().node_added.connect(track)
	get_tree().node_removed.connect(untrack)
	if peer.connect_to_host("127.0.0.1",port)!=OK: get_tree().quit(1)

# Only dirty decal transforms cross the bridge. Static marks never need
# another packet. Growing pools and moving door leaves follow their hosts.
var new_marks={}
var mobile_marks={}
var growing_marks={}
var removed_marks=[]
var mark_pose={}

func write_marks(game,reset):
	if reset:
		mark_pose.clear()
		removed_marks.clear()
		new_marks.clear()
		mobile_marks.clear()
		growing_marks.clear()
		for node in game.hall.find_children("*","Decal",true,false): track(node)
	for id in removed_marks:
		buf.put_u8(26)
		buf.put_u32(id & 0xffffffff)
	removed_marks.clear()
	for id in new_marks:
		var decal=new_marks[id]
		var parent=decal.get_parent()
		var section=game.hall.sections.get(parent.get_meta("section",-1))
		if parent is RigidBody3D or (section and (section.kind=="lift" or section.get("mount",-1) in game.hall.doors)):
			mobile_marks[id]=decal
		elif not decal.has_meta(&"growing"): write_mark(id,decal)
		# A stationary pool only needs updates until it reaches its full size.
		else: growing_marks[id]=decal
	new_marks.clear()
	var finished=[]
	for id in growing_marks:
		var decal=growing_marks[id]
		write_mark(id,decal)
		if not decal.has_meta(&"growing"): finished.append(id)
	for id in finished: growing_marks.erase(id)
	for id in mobile_marks: write_mark(id,mobile_marks[id])

func write_mark(id,decal):
	var pose=decal.global_transform
	var b=pose.basis
	var size=decal.size
	pose.basis=Basis(b.x*size.x,-b.z*size.z,b.y*size.y)
	if mark_pose.get(id)==pose: return
	mark_pose[id]=pose
	buf.put_u8(25)
	buf.put_u32(id & 0xffffffff)
	buf.put_u8(int(decal.has_meta(&"pool")))
	Scene.write_transform(buf,pose)

func track(node):
	if node is Decal: new_marks[node.get_instance_id()]=node
	if node is Light3D: lights[node.get_instance_id()]=node

func untrack(node):
	if node is Decal:
		var id=node.get_instance_id()
		new_marks.erase(id)
		mobile_marks.erase(id)
		growing_marks.erase(id)
		if mark_pose.erase(id): removed_marks.append(id)
	if node is Light3D: lights.erase(node.get_instance_id())

func hud_corner():
	var size=Vector2(resolution)
	var scale=minf(size.x/1600.,size.y/900.)
	return (size/scale+Vector2(1600,900))*.5 if scale>0. else Vector2(1600,900)

func input_row(row,game):
	var s=row.split(" ")
	match s[0]:
		"A":
			waiting=false
			frame_ms=clampf(float(s[1]),.5,999.)
			var output:=Vector2i(int(s[2]),int(s[3]))
			if output.x>0 and output.y>0 and (not display_known or output!=resolution):
				# The native viewport owns the actual window. Reconcile once,
				# after the first real dimensions arrive, never on a resize.
				if not display_known and game.fullscreen_preference!=-1 and not game.records.memory:
					toggle_window=(game.fullscreen_preference==1)!=(s[4]=="1")
				resolution=output
				display_known=true
				# The first packet has no viewport dimensions. Once known, start
				# near four million internal pixels, then use measured feedback.
				if game.scale_id==game.AUTO:
					var index:int=game.SCALES.size()-1
					while index>0 and output.x*output.y*pow(game.SCALES[index],2)>4200000:
						index-=1
					game.effective=index
					game.set_resolution()
					game.resize()
			# One sample per acknowledged frame. The headless simulation can
			# tick many times before the renderer finishes the current view.
			elif game.state in ["menu","live"]: game.sample_window(frame_ms)
			fullscreen=s[4]=="1"
			if s.size()>=7:
				game.hw_query=s[5]=="1"
				game.hw_pipeline=s[6]=="1"
			if s.size()>=8: lighting=int(s[7])
			if s.size()>=9: game.bindings.after_zero_label=int(s[8])
		"W":
			if "--ue-review" in OS.get_cmdline_user_args() and game.state=="live" and game.hall.spa:
				game.hall.spa.water.impact(game.hall,Vector3(1.,0.,7.),2.3,"blast")
		"H":
			if "--ue-review" in OS.get_cmdline_user_args() and game.state=="pause": game.go_menu()
		"D":
			if "--ue-review" in OS.get_cmdline_user_args() and game.state=="live": game.demo_break()
		"Portrait":
			# The default P view hides much of the silhouette behind the shoulder.
			if wardrobe_review and game.state=="photo" and s.size()==2:
				var close=s[1]=="face"
				var body=game.player
				var frame=Basis(Vector3.UP,body.yaw)
				var target=body.global_position+frame*(Vector3(0,1.58,0) if close else Vector3(0,1.31,-.42))
				game.camera.fov=32. if close else 42.
				game.camera.global_position=target+frame*(Vector3(.34,.04,-.82) if close else Vector3(-1.81,.18,-.95))
				game.camera.look_at(target)
				game.photo.yaw=game.camera.rotation.y
				game.photo.pitch=game.camera.rotation.x
				game.photo.hints=false
				print("Wardrobe portrait ",s[1])
		"Q":
			stop(game)
		"K":
			var k=InputEventKey.new()
			k.pressed=s[1]=="1"
			k.keycode=OS.find_keycode_from_string(s[2])
			k.physical_keycode=k.keycode
			Input.parse_input_event(k)
		"M":
			var m=InputEventMouseMotion.new()
			cursor=Vector2(float(s[1]),float(s[2]))
			m.position=cursor
			m.global_position=cursor
			m.screen_relative=Vector2(float(s[3]),float(s[4]))
			m.relative=m.screen_relative
			Input.parse_input_event(m)
			if s.size()==6:
				# read_input flushes this batch before the next physics step.
				look_received=int(s[5])
		"B":
			# Menu clicks carry their own position, even before the first
			# hover or when several events arrive between scene updates.
			if s.size()>=5:
				# A double-click on Start can race the capture transition.
				if s[1]=="1" and game.state in ["live","photo"]: return
				cursor=Vector2(float(s[3]),float(s[4]))
			var b=InputEventMouseButton.new()
			b.position=cursor
			b.global_position=cursor
			b.pressed=s[1]=="1"
			b.button_index=int(s[2])
			# Headless display drivers can rescale or discard absolute input.
			# Keep release events flowing if a held button opens a menu.
			if b.pressed and game.state not in ["live","photo"]:
				game.overlay.click(cursor,b.button_index)
			else:
				Input.parse_input_event(b)
		"P":
			game.photo.writing=false
			game.photo.notice=tr("PHOTO_SAVED") if s[1]=="1" else tr("PHOTO_FAILED")
			game.photo.timeout=2.4

func stop(game):
	set_process(false)
	set_physics_process(false)
	posts.clear()
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	geo=null
	lights.clear()
	game.shutdown()

func read_input(game):
	if peer.get_available_bytes()>0:
		line+=peer.get_string(peer.get_available_bytes())
		var rows=line.split("\n")
		line=rows[rows.size()-1]
		for i in rows.size()-1: input_row(rows[i],game)
		Input.flush_buffered_events()

# One authoritative clock, even while the renderer waits on a frame.
# Keep the wave centres in simulation metres, just like bath_water.gdshader.
func write_motion(water):
	buf.put_u8(22)
	buf.put_float(water.clock if water else scene_time)
	buf.put_u8(water.waves.size() if water else 0)
	var flow=water.surface.get_shader_parameter("flows") if water else null
	write_four(flow if flow is Vector4 else Vector4.ZERO)
	if water:
		for wave in water.waves: write_four(wave)

func write_four(v: Vector4):
	buf.put_float(v.x)
	buf.put_float(v.y)
	buf.put_float(v.z)
	buf.put_float(v.w)

func write_look():
	buf.put_u32(look_confirmed)
	buf.put_float(view_pitch)
	buf.put_float(view_gain)

# During a collapse Godot may run eight physics ticks before its next idle
# callback. Send real poses from those ticks without scanning the room, HUD,
# batches or lights. Only a full scene ACK can unlock the next burst.
func _physics_process(_dt):
	physics_steps+=1
	if movement_budget<=0 or physics_steps<2: return
	var now:=Time.get_ticks_usec()
	# Don't fill the socket faster than the viewport can consume it.
	if now-movement_time<maxf(19000.,frame_ms*1300.): return
	var game=get_tree().current_scene
	if not is_instance_valid(game) or game.state!="live" or not is_instance_valid(game.hall) \
			or last_room!=game.hall.get_instance_id() or game.camera.cull_mask!=geo.last_mask:
		return
	buf.clear()
	buf.put_u32(0)
	buf.put_u8(255) # reserved, ray mode 3 is never a full frame
	Scene.write_transform(buf,game.camera.global_transform)
	write_look()
	buf.put_float(game.camera.fov)
	geo.append_movement(buf)
	buf.put_u8(0)
	buf.seek(0)
	buf.put_u32(buf.get_size()-4)
	movement_time=now
	movement_budget-=1
	if peer.put_data(buf.data_array)!=OK: stop(game)

func _process(_dt):
	physics_steps=0
	peer.poll()
	if peer.get_status()==StreamPeerTCP.STATUS_CONNECTING: return
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
		stop(get_tree().current_scene)
		return
	if not session.is_empty():
		peer.set_no_delay(true)
		peer.put_data(session.to_ascii_buffer())
		session=""
	var game=get_tree().current_scene
	if not is_instance_valid(game) or not is_instance_valid(game.hall): return
	if game.simulating() or game.state=="menu": scene_time+=_dt
	read_input(game)
	if not is_processing() or waiting or not is_instance_valid(game.hall): return
	if lift_review:
		review_frame+=1
		if review_frame==36 and game.state=="live":
			game.player.position=Vector3(-.69,.04,-15.08)
			game.player.pitch=.12
			game.field.charge=game.field.REQUIRED
		if review_frame==100:
			print("Lift dent ",game.hall.doors.any(func(id):return game.hall.sections[id].has("metal")))
		if review_frame==125 and game.state=="live":
			game.effects.contacts.apply(game.effects,Vector3(.68,1.56,-18.05),Vector3.FORWARD,3.8,true)
		if review_frame==655 and game.state=="live":
			game.player.yaw=PI
			game.player.pitch=0.
		if review_frame==706 and game.state=="live":
			lift_visitor=game.spawn(0,Vector3(0,.04,-19.17))
			lift_visitor.speed=0.
			lift_visitor.cooldown=90.
		if review_frame==765 and is_instance_valid(lift_visitor): lift_visitor.position=Vector3(3.,.04,-15.)
		if review_frame in [54,400,558,648,700,756,810,980,1033]:
			print("Lift fixture ",review_frame," ",game.state," ",game.lift_action()," open ",game.hall.open_amount," won ",game.won," charge ",game.field.charge)
	if column_review:
		review_frame+=1
		if game.state=="live": review_column(game)
	if wardrobe_review and game.state=="live":
		if last_pose=="": game.field.charge=game.field.REQUIRED
		var pose="open" if game.field.palm.visible else ("quick" if game.player.throwing_hand.visible else str(game.player.equip))
		if pose!=last_pose:
			print("Wardrobe pose ",pose)
			last_pose=pose
	var reset=last_room!=game.hall.get_instance_id()
	last_room=game.hall.get_instance_id()
	buf.clear()
	buf.put_u32(0)
	var flags=int(reset) | int(toggle_window)<<1 | int(photo)<<2 | int(game.overlay.page!="home")<<3 | int(open_folder)<<4
	buf.put_u8(flags | rays<<5 | int(photo_paths and not game.photo.advancing)<<7)
	open_folder=false
	toggle_window=false
	photo=false
	buf.put_u8(game.layout)
	buf.put_u8(game.quality)
	buf.put_u8(game.indirect | reflections<<2)
	buf.put_float(game.SCALES[game.effective])
	buf.put_utf8_string(game.state)
	Scene.write_transform(buf,game.camera.global_transform)
	buf.put_float(game.camera.fov)
	buf.put_float(game.player.hurt_time if game.state=="live" else 0.)
	buf.put_float(Engine.time_scale)
	if reset: scene_time=0.
	write_motion(game.hall.spa.water if game.hall.spa else null)
	geo.append_frame(game,buf,reset)
	write_marks(game,reset)
	# The room and time of day are rebuilt together. A quality change
	# can also rebalance the indirect component without rebuilding the room.
	var env=game.env
	if reset or ambient_energy!=env.ambient_light_energy:
		ambient_energy=env.ambient_light_energy
		buf.put_u8(21)
		buf.put_u32(env.ambient_light_color.to_rgba32())
		buf.put_float(ambient_energy)
		buf.put_u32(env.fog_light_color.to_rgba32())
		buf.put_u32(env.volumetric_fog_albedo.to_rgba32())
		buf.put_float(game.mirror_cam.environment.volumetric_fog_density)
	for l in lights.values():
		if not l.is_visible_in_tree() or l.light_energy<=.001: continue
		var eye_fill=l.light_cull_mask==8
		if eye_fill and (not (game.camera.cull_mask & 8) or not l is OmniLight3D): continue
		buf.put_u8(20)
		buf.put_u32(l.get_instance_id() & 0xffffffff)
		var area:Vector2=l.get_meta("luminous_area",Vector2.ZERO)
		var panel=area.x>0. and game.quality>=2
		buf.put_u8(3 if panel else 1 if l is SpotLight3D else 2 if l is DirectionalLight3D else 0)
		var pose=l.global_transform
		# The original Lobby spots toe inward. The rectangular diffuser
		# itself stays parallel to its housing, even when the roof falls.
		if panel and game.layout==0:
			pose=l.get_parent().global_transform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),
				Vector3(sign(l.position.x)*.784,-.42,0.))
		Scene.write_transform(buf,pose)
		buf.put_u32(l.light_color.to_rgba32())
		buf.put_float(l.light_energy)
		buf.put_float(l.spot_range if l is SpotLight3D else l.omni_range if l is OmniLight3D else 0.)
		buf.put_float(l.spot_angle if l is SpotLight3D else 0.)
		buf.put_float(l.light_size)
		# Preserve the authorship of key lights, reflected fill and the two
		# projector masks in hall.transom without transporting texture data.
		var window=l.light_projector!=null
		var profile=(1 if game.layout==0 else 2) if window else (3 if l.has_meta("caustic") else 0)
		# Bit 7 isolates the camera's soft fill from room lighting. The
		# normal light ID also removes it when photo mode hides layer 8.
		buf.put_u8(0x80 if eye_fill else (int(l.shadow_enabled) | (profile<<1)))
		buf.put_float(l.light_specular)
		buf.put_float(l.light_volumetric_fog_energy)
		if panel:
			buf.put_float(area.x)
			buf.put_float(area.y)
	game.overlay.emit_hud()
	if game.state=="live":
		buf.put_u8(23)
		write_look()
	buf.put_u8(0)
	buf.seek(0)
	buf.put_u32(buf.get_size()-4)
	if peer.put_data(buf.data_array)!=OK: stop(game)
	waiting=true
	movement_time=Time.get_ticks_usec()
	movement_budget=3 if game.state=="live" else 0
	if column_review or wardrobe_review or lift_review:
		# Keep exactly one simulation step per packet for this fixture.
		# Input rows can precede the ACK or cross TCP packet boundaries.
		var limit=Time.get_ticks_msec()+60000
		while waiting and is_processing():
			peer.poll()
			if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec()>limit:
				stop(game)
				return
			if peer.get_available_bytes()==0:
				OS.delay_msec(1)
				continue
			read_input(game)

# Exercise many independent deformations before the closest pillar opens.
# Synthetic contacts use the real cladding, steel, debris and support code.
func review_column(game):
	var hall=game.hall
	if posts.is_empty():
		seed(7023)
		game.effects.gravel.seed=718
		game.shake=0.
		game.player.position=Vector3(3.76,.04,9.68)
		game.player.yaw=-.58
		game.player.pitch=.26
		for s in hall.sections.values():
			if s.kind=="pillar" and s.p.x>5. and s.p.z<=7.3 and s.p.z>=-7.3: posts.append(s)
	var i=review_frame-85
	if i>=0 and i%3==0 and i/3<posts.size():
		var post=posts[i/3]
		if not hall.sections.has(post.id): return
		for n in [Vector3.BACK,Vector3.LEFT]:
			var side=Vector3.UP.cross(n)
			for x in [-.48,.48]:
				var center=post.p+n*.914+side*x
				hall.hit(post.id,center,n,5.25,false,"cleave",n)
				if not hall.sections.has(post.id): return
				hall.expose_core(post)
				hall.rebar.reveal(post,center,n)
				hall.rebar.reveal(post,post.p+n*.83+Vector3.UP*x,n)
		hall.structure_model.faces.flush()
	if review_frame in [143,310]:
		print("Column fixture ",review_frame," bends ",hall.rebar.bends," deposits ",game.effects.deposits.count)
	if review_frame==310:
		# Outside the timed interval. Check the actual meshes passed to Unreal.
		var limit=0.
		var rest=hall.rebar.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for section in posts:
			if not is_instance_valid(section.get("steel")): continue
			for bar in section.steel.get_children():
				if not bar is MeshInstance3D: continue
				var deformed=bar.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var basis=bar.global_basis
				for j in deformed.size():
					limit=maxf(limit,(basis*(deformed[j]-rest[j])).length())
		print("Column displacement ",limit)

func point(v):
	buf.put_float(v.x)
	buf.put_float(v.y)

func word(pos,text,fs,color,bold,width):
	buf.put_u8(30)
	point(pos)
	buf.put_u32(color.to_rgba32())
	buf.put_float(fs)
	buf.put_float(width)
	buf.put_u8(int(bold))
	buf.put_utf8_string(text)

func draw_rect(rect,color):
	buf.put_u8(31)
	point(rect.position)
	buf.put_u32(color.to_rgba32())
	point(rect.size)

func draw_line(a,b,color,thickness,_aa):
	buf.put_u8(32)
	point(a)
	buf.put_u32(color.to_rgba32())
	point(b)
	buf.put_float(thickness)

func draw_arc(c,r,a,b,count,color,thickness,aa):
	var last=c+Vector2.from_angle(a)*r
	for i in range(1,count+1):
		var next=c+Vector2.from_angle(lerpf(a,b,float(i)/count))*r
		draw_line(last,next,color,thickness,aa)
		last=next

func draw_circle(c,r,color):
	draw_rect(Rect2(c-Vector2.ONE*r,Vector2.ONE*2*r),color)

func draw_polyline(pts,color,thickness,aa):
	for i in range(1,pts.size()): draw_line(pts[i-1],pts[i],color,thickness,aa)
