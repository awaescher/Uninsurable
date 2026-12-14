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
var last_room=0
var cursor=Vector2.ZERO
var resolution=Vector2i(1600,900)
var frame_ms=16.67
var fullscreen=false
var toggle_window=false
var photo=false
var open_folder=false
var lights={}
var buf=StreamPeerBuffer.new()

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	process_priority=150
	var port=0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--link="): port=int(arg.substr(7))
		if arg.begins_with("--session="): session=arg.substr(10)
	active=port>0 and session.length()==32
	if not active:
		set_process(false)
		return
	get_tree().node_added.connect(track)
	get_tree().node_removed.connect(untrack)
	if peer.connect_to_host("127.0.0.1",port)!=OK: get_tree().quit(1)

func track(node):
	if node is Light3D: lights[node.get_instance_id()]=node

func untrack(node):
	if node is Light3D: lights.erase(node.get_instance_id())

func input_row(row,game):
	var s=row.split(" ")
	match s[0]:
		"A":
			waiting=false
			frame_ms=clampf(float(s[1]),.5,999.)
			resolution=Vector2i(int(s[2]),int(s[3]))
			fullscreen=s[4]=="1"
			if s.size()>=7:
				game.hw_query=s[5]=="1"
				game.hw_pipeline=s[6]=="1"
		"H":
			if "--ue-review" in OS.get_cmdline_user_args() and game.state=="pause": game.go_menu()
		"D":
			if "--ue-review" in OS.get_cmdline_user_args() and game.state=="live": game.demo_break()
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
		"B":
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
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	geo=null
	lights.clear()
	game.shutdown()

func _process(_dt):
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
	if peer.get_available_bytes()>0:
		line+=peer.get_string(peer.get_available_bytes())
		var rows=line.split("\n")
		line=rows[rows.size()-1]
		for i in rows.size()-1: input_row(rows[i],game)
		Input.flush_buffered_events()
	if not is_processing() or waiting or not is_instance_valid(game.hall): return
	var reset=last_room!=game.hall.get_instance_id()
	last_room=game.hall.get_instance_id()
	buf.clear()
	buf.put_u32(0)
	buf.put_u8(int(reset) | int(toggle_window)<<1 | int(photo)<<2 | int(game.overlay.page!="home")<<3 | int(open_folder)<<4)
	open_folder=false
	toggle_window=false
	photo=false
	buf.put_u8(game.layout)
	buf.put_u8(game.quality)
	buf.put_u8(game.indirect)
	buf.put_float(game.SCALES[game.effective])
	buf.put_utf8_string(game.state)
	Scene.write_transform(buf,game.camera.global_transform)
	buf.put_float(game.camera.fov)
	buf.put_float(game.player.hurt_time if game.state=="live" else 0.)
	buf.put_float(Engine.time_scale)
	geo.append_frame(game,buf,reset)
	for l in lights.values():
		if not l.is_visible_in_tree() or l.light_energy<=.001 or l.light_cull_mask==8: continue
		buf.put_u8(20)
		buf.put_u32(l.get_instance_id() & 0xffffffff)
		buf.put_u8(1 if l is SpotLight3D else 2 if l is DirectionalLight3D else 0)
		Scene.write_transform(buf,l.global_transform)
		buf.put_u32(l.light_color.to_rgba32())
		buf.put_float(l.light_energy)
		buf.put_float(l.spot_range if l is SpotLight3D else l.omni_range if l is OmniLight3D else 0.)
		buf.put_float(l.spot_angle if l is SpotLight3D else 0.)
		buf.put_float(l.light_size)
		buf.put_u8(int(l.shadow_enabled))
	game.overlay.emit_hud()
	buf.put_u8(0)
	buf.seek(0)
	buf.put_u32(buf.get_size()-4)
	if peer.put_data(buf.data_array)!=OK: stop(game)
	waiting=true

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
