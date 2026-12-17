extends Node3D
var hall
var camera:Camera3D
var mirror:SubViewport
var mirror_cam:Camera3D
var env:Environment
var quality=2
var quality_auto=true
var ultra_over_budget=false
var indirect=0
var hw_query=false
var hw_pipeline=false
var retention=1
var keep_traces=true
var theme=0
var sound
var effects
var warmed_up=false
var tester=false
var frame=0

func _ready():
	seed(1628)
	initialize()
	camera=Camera3D.new()
	camera.near=.023
	camera.far=96.
	camera.fov=71
	add_child(camera)
	camera.current=true
	mirror=SubViewport.new()
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	mirror.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	mirror.handle_input_locally=false
	mirror.gui_disable_input=true
	add_child(mirror)
	mirror_cam=Camera3D.new()
	camera.cull_mask=preload("res://src/render_layers.gd").EYE
	mirror_cam.cull_mask=preload("res://src/render_layers.gd").MIRROR
	mirror_cam.near=.075
	mirror_cam.far=85.
	mirror.add_child(mirror_cam)
	mirror_cam.current=true
	get_viewport().size_changed.connect(resize)
	resize()
	build()
	setup_hud()
	add_child(photo)
	photo.setup(self)

func resize():
	if not is_instance_valid(mirror): return
	var sz=Vector2(get_viewport().get_visible_rect().size)
	if get_window().size.y>0: sz=Vector2(get_window().size)
	var ratio=SCALES[effective] if scale_id==AUTO else 1.
	mirror.size=Vector2i(sz*[.22,.33,.5,.68][quality]*ratio).max(Vector2i(16,16))

func build():
	sound.set_room(layout)
	hall=preload("res://src/hall.gd").new()
	add_child(hall)
	hall.make(self,mirror.get_texture(),theme)
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=hall.void_color
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=[Color("94afc8"),Color("eed9cb"),Color("7390ac"),Color("8ca7da")][theme]
	env.ambient_light_energy=room_ambient()
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.08
	env.tonemap_white=4.4
	env.glow_enabled=true
	env.glow_normalized=true
	env.glow_bloom=.018
	env.glow_intensity=.48
	env.glow_strength=1.08
	env.glow_hdr_threshold=1.48
	env.ssao_enabled=quality>=1
	env.ssao_radius=.73
	env.ssao_intensity=2.65
	env.ssao_power=1.85
	env.ssao_detail=.75
	env.fog_enabled=true
	env.fog_light_color=[Color("81a4ac"),Color("d9b791"),Color("394855"),Color("7587af")][theme]
	env.fog_light_energy=.44
	env.fog_density=.00145 if theme==0 else .0054
	# Don't fill an exposed shaft with the haze of the full camera far plane.
	env.fog_sky_affect=.16
	env.volumetric_fog_sky_affect=.16
	env.volumetric_fog_enabled=quality>=2
	env.volumetric_fog_density=.013 if theme!=2 else .033
	env.volumetric_fog_albedo=Color("abb9bf")
	env.volumetric_fog_length=48.
	env.volumetric_fog_ambient_inject=.14
	if theme==0:
		# Keep the air clear in shadow. Light shafts come from the windows.
		env.fog_light_color=Color("759495") if layout==0 else Color("8c9fb3")
		env.ambient_light_color=Color("87a9ad") if layout==0 else Color("9bb3cd")
		env.volumetric_fog_density=.0072 if layout==0 else .0082
		env.glow_intensity=.41
		env.tonemap_exposure=1.16
		env.tonemap_white=5.8
	if layout==2:
		env.ambient_light_color=[Color("5395ac"),Color("bf9773"),Color("577d96"),Color("809fce")][theme]
		env.fog_light_color=Color("326978")
		env.volumetric_fog_density=.0095 if theme!=2 else .022
		env.glow_intensity=.52
		env.tonemap_exposure=1.06
	if hall.fitout: hall.fitout.atmosphere(hall,env)
	env.adjustment_enabled=true
	env.adjustment_contrast=1.09
	camera.environment=env
	mirror_cam.environment=env.duplicate()
	mirror_cam.environment.ssao_enabled=false
	mirror_cam.environment.volumetric_fog_enabled=false
	mirror_cam.environment.glow_enabled=false
	hall.set_quality(quality)

func reflect():
	mirror_cam.fov=camera.fov
	mirror_cam.global_position=camera.global_position*Vector3(1,-1,1)
	if hall and hall.spa: mirror_cam.global_position.y+=2.*hall.spa.SURFACE
	var flip=Basis.from_scale(Vector3(1,-1,1))
	mirror_cam.global_basis=flip*camera.global_basis*flip


const ROOMS=["MAP_LOBBY","MAP_ATRIUM","MAP_SPA","MAP_OFFICE","EDEN","MAP_ARCHIVE","NEON"]
const MODES=["MODE_ESCAPE","MODE_SANDBOX","MODE_HORDE"]
const THEMES=["THEME_JADE","THEME_GOLD","THEME_EMERGENCY","THEME_MOON"]
const DIFFICULTY=["LEVEL_CINEMA","LEVEL_INTENSE","LEVEL_EXTREME"]
const QUALITIES=["OPT_FAST","OPT_MID","OPT_HIGH","OPT_ULTRA"]
const PREVIOUS_QUALITY=2
const PREVIOUS_SCALE=4
const PLAYER=preload("res://src/player.gd")
const SCALES=[.50,.59,.67,.77,.85,1.]
var state="menu"
var layout=0
var mode=0
var difficulty=0
var languages=preload("res://src/languages.gd").new()
var bindings=preload("res://src/bindings.gd").new()
var selection=0
var scale_id=AUTO
var auto_fps=30
var effective=4
var last_draw=0
var frame_ms=.0
var measured=0
var stable_windows=0
var cooldown=.0
const AUTO=6

func load_graphics(opt):
	# Older builds saved even untouched defaults on entering a room. Migrate
	# just that pair, then remember explicit choices, including that same pair.
	var old_defaults=opt.get("quality",PREVIOUS_QUALITY)==PREVIOUS_QUALITY and opt.get("scale",PREVIOUS_SCALE)==PREVIOUS_SCALE
	quality_auto=opt.get("quality_auto",old_defaults)
	quality=2 if quality_auto else clampi(opt.get("quality",PREVIOUS_QUALITY),0,3)
	scale_id=AUTO if old_defaults and not opt.has("quality_auto") else clampi(opt.get("scale",AUTO),0,AUTO)

func choose_quality(direction):
	ultra_over_budget=false
	var choice=posmod((QUALITIES.size() if quality_auto else quality)+direction,QUALITIES.size()+1)
	quality_auto=choice==QUALITIES.size()
	quality=2 if quality_auto else choice
	apply_quality()

# Use wall time, independent of bullet time or the duration of a physics tick.
# Rising quality needs three consecutive fast windows. Downshift earlier.
func sample_window(ms:float):
	if not quality_auto and scale_id!=AUTO: return
	frame_ms+=ms
	measured+=1
	cooldown=maxf(.0,cooldown-ms)
	if frame_ms<620. or measured<5 or cooldown>0.: return
	var mean=frame_ms/measured
	measured=0
	frame_ms=.0
	var last=effective
	var fast=auto_fps==60
	var limit=17.4 if fast else 30.8
	stable_windows=stable_windows+1 if mean<(13.7 if fast else 21.) else 0
	# Keep the higher debris budget and all shadow-casting fixtures in Auto.
	# Only try Ultra with ample headroom at the requested resolution.
	if quality_auto:
		if quality==3 and mean>limit:
			ultra_over_budget=true
			quality=2
			apply_quality()
			return
		if quality==2 and not ultra_over_budget and (scale_id!=AUTO or effective==5) and stable_windows>=3 and mean<12.:
			quality=3
			apply_quality()
			return
	if scale_id!=AUTO: return
	if mean>limit: effective=maxi(0,effective-(2 if mean>(26. if fast else 45.) else 1))
	elif stable_windows>=3: effective=mini(5,effective+1)
	if effective==last: return
	stable_windows=0
	cooldown=880.
	set_resolution()
	resize()

func set_resolution():
	var vp=get_viewport()
	var up=effective<5
	vp.scaling_3d_mode=(Viewport.SCALING_3D_MODE_FSR2 if quality>=2 and scale_id==AUTO else Viewport.SCALING_3D_MODE_FSR) if up else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale=SCALES[effective]
	vp.fsr_sharpness=.35
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if vp.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2 else Viewport.SCREEN_SPACE_AA_FXAA

var sensitivity=.0022
var shake=1.
var player
var actors=[]
var enemies=[]
var overlay
var records=preload("res://src/records.gd").new()
var wave=0
var wait_wave=0.
var called=false
var opened=false
var closing=false
var lift_time=0.
var score=0
var elapsed=0.
var combo=0
var streak=0.
var cue=""
var cue_time=0.
var title=""
var reason=""
var notice=""
var notice_time=0.
var menu_time=0.
var last_style=""
var last_points=0
var style_time=0.
var graph=AStarGrid2D.new()
var dirty=true
var checks=preload("res://src/checks.gd").new()
var exit_code=0
var test_type=""
var show_fps=false
var fullscreen_preference=-1
var vibration=true
var field
var photo=preload("res://src/photo.gd").new()
var full_feedback=true
var bench=[]
var last_usec=0
var starting_health=true
var capture_dir=""
var survived=0
var won=false

func initialize():
	state="menu"
	var args=OS.get_cmdline_user_args()
	tester="--capture" in args or "--smoke" in args or "--benchmark" in args
	test_type="bench" if "--benchmark" in args else ("test" if "--smoke" in args else "image")
	if "--reel" in args:
		tester=true
		test_type="reel"
	if test_type=="bench" and tester:
		get_window().borderless=true
		get_window().size=Vector2i(3840,2160)
		get_window().position=Vector2i.ZERO
	records.read(tester)
	var opt=records.settings
	languages.setup(opt.get("language",""))
	# Keep launch choices by stable ID. A new profile starts in the Lobby.
	layout=maxi(0,ROOMS.find(opt.get("room","")))
	mode=maxi(0,MODES.find(opt.get("mode","")))
	theme=maxi(0,THEMES.find(opt.get("theme","")))
	show_fps=opt.get("show_fps",false)
	fullscreen_preference=clampi(opt.get("fullscreen",-1),-1,1)
	if not records.memory and fullscreen_preference!=-1 and DisplayServer.get_name()!="headless":
		var flags=OS.get_cmdline_args()
		if not ("--windowed" in flags or "--fullscreen" in flags or "-w" in flags or "-f" in flags):
			get_window().mode=Window.MODE_FULLSCREEN if fullscreen_preference==1 else Window.MODE_WINDOWED
	selection=0
	if "--atrium" in args: layout=1
	if "--spa" in args: layout=2
	if "--office" in args: layout=3
	if "--eden" in args: layout=4
	if "--archive" in args: layout=5
	if "--neon" in args: layout=6
	if "--district" in args or "--winter" in args: mode=1
	if "--thermal" in args or "--bath" in args or "--studio-tour" in args: mode=1
	if "--fixtures" in args or "--feel" in args or "--skim" in args or "--core" in args or "--arsenal" in args or "--ability" in args or "--studio" in args or "--contact" in args or "--echo" in args or "--piles" in args or "--debris" in args or "--flight" in args or "--response" in args: mode=1
	load_graphics(opt)
	if tester:
		# Scripted captures and benchmarks retain their fixed reference profile.
		quality_auto=false
		quality=PREVIOUS_QUALITY
		scale_id=PREVIOUS_SCALE
	indirect=opt.get("indirect",0)
	var rd=RenderingServer.get_rendering_device()
	if rd:
		hw_query=rd.has_feature(RenderingDevice.SUPPORTS_RAY_QUERY)
		hw_pipeline=rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
		if tester: print("GPU ",rd.get_device_name()," / Ray Query ",hw_query," / RT Pipeline ",hw_pipeline)
	retention=opt.get("retention",1)
	sensitivity=opt.get("sensitivity",.0022)
	vibration=opt.get("vibration",true)
	full_feedback=opt.get("full_feedback",true)
	shake=opt.get("shake",1.)
	bindings.restore(opt.get("keys",{}))
	difficulty=opt.get("difficulty",0)
	if "--dark" in args:
		theme=2
		mode=2
	if "--play" in args: mode=0
	if "--aftermath" in args or "--powder" in args or "--ash" in args or "--broken-lift" in args: mode=1
	if ("--material-test" in args or "--dust-test" in args or "--review" in args or "--field" in args or "--feedback" in args) and test_type=="reel": mode=1
	if "--gold" in args: theme=1
	if "--blue" in args: theme=3
	for a in args:
		if a.begins_with("--gi="): indirect=clampi(int(a.trim_prefix("--gi=")),0,3)
		if a.begins_with("--quality="):
			quality_auto=false
			quality=clampi(int(a.trim_prefix("--quality=")),0,3)
		if a.begins_with("--scale="): scale_id=clampi(int(a.trim_prefix("--scale=")),0,AUTO)
		if a=="--auto-scale": scale_id=AUTO
		if tester and a.begins_with("--slot="): selection=clampi(int(a.trim_prefix("--slot=")),0,PLAYER.NAMES.size()-1)
	sound=preload("res://src/sound.gd").new()
	sound.quiet=tester and test_type=="test"
	add_child(sound)
	sound.voices.level(opt.get("voices",1.))
	sound.music=opt.get("music",true)
	sound.set_volume(opt.get("output",.79))
	for name_id in ["usher","sentinel","hollow","feral"]:
		actors.append(load("res://art/"+name_id+".glb"))
	graph.region=Rect2i(-12,-24,24,48)
	graph.cell_size=Vector2(.8,.8)
	graph.offset=Vector2(.4,.4)
	graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()

func setup_hud():
	overlay=preload("res://src/ui.gd").new()
	overlay.game=self
	add_child(overlay)
	apply_quality()
	if not tester:
		var warm=preload("res://src/fx.gd").new()
		add_child(warm)
		warm.setup(self)
		warm.prepare_pipeline(true)
		warmed_up=true
	if tester and not "--menu" in OS.get_cmdline_user_args(): start()
	else: menu_view(0.)

func update_retention():
	keep_traces=retention==2 or (retention==1 and quality>=2)
	if not keep_traces and is_instance_valid(effects): effects.trim()

func set_volumes(active):
	env.volumetric_fog_enabled=quality>=2 or active
	env.volumetric_fog_density=mirror_cam.environment.volumetric_fog_density if quality>=2 else 0.
	mirror_cam.environment.volumetric_fog_enabled=active and quality==3

func room_ambient():
	if layout>=4: return [.28,.34,.158][layout-4]*[1.,1.14,.42,.88][theme]
	if layout==3: return [.49,.44,.112,.32][theme]
	if layout==2: return [.084,.118,.069,.081][theme]
	if theme==0: return .104 if layout==0 else .128
	return [.27,.34,.144,.29][theme]

func apply_quality():
	if is_instance_valid(effects): effects.spark_quality(quality)
	update_retention()
	if scale_id!=AUTO: effective=scale_id
	frame_ms=0.
	cooldown=0.
	last_draw=0
	stable_windows=0
	measured=0
	set_resolution()
	set_volumes(is_instance_valid(effects) and not effects.is_queued_for_deletion() and not effects.powder.clouds.is_empty())
	env.ssao_enabled=quality>=1
	env.ssil_enabled=quality>=2
	env.ssil_radius=3.8
	env.ssil_intensity=1.42 if theme==0 else 1.93
	env.ssil_sharpness=.76
	var ultra=quality==3
	var bounced=indirect>=2 or (indirect==0 and ultra)
	env.ssr_enabled=ultra
	env.ssr_max_steps=96
	env.ssr_depth_tolerance=.105
	env.ssao_detail=.94 if ultra else .75
	env.volumetric_fog_temporal_reprojection_enabled=ultra
	env.volumetric_fog_temporal_reprojection_amount=.76
	env.ambient_light_energy=room_ambient()*(.75 if bounced else 1.)
	hall.bounce.configure(bounced,ultra)
	hall.set_quality(quality)
	resize()

func menu_view(dt):
	menu_time+=dt
	camera.position=Vector3(-2.51+sin(menu_time*.19)*.44,1.27+.14*sin(menu_time*.23),10.85+cos(menu_time*.14)*.79)
	camera.rotation=Vector3(.138+.008*cos(menu_time*.19),.157+.035*sin(menu_time*.17),-.025)
	camera.fov=65.
	if layout==0:
		camera.position=Vector3(-3.78+.21*sin(menu_time*.19),1.25,8.94+cos(menu_time*.15)*1.12)
		camera.rotation=Vector3(.066,.031+.033*sin(menu_time*.11),-.016)
	if hall.venue:
		hall.venue.preview(hall,dt,camera,menu_time)
	if hall.office:
		camera.position=Vector3(3.21+.28*sin(menu_time*.2),1.37,13.55+cos(menu_time*.155))
		camera.look_at(Vector3(2.,1.64,.8))
		camera.fov=57.
	if hall.spa:
		hall.spa.water.tick(hall,dt)
		camera.position=Vector3(1.33+sin(menu_time*.17)*.46,1.19,11.67)
		camera.look_at(Vector3(-.85,2.16,-3.))
		camera.fov=58.
	reflect()

func save_options():
	records.settings={
		"room":ROOMS[layout],"mode":MODES[mode],"theme":THEMES[theme],
		"language":languages.preference,"keys":bindings.keys.duplicate(),"sensitivity":sensitivity,
		"fullscreen":fullscreen_preference,"show_fps":show_fps,"full_feedback":full_feedback,
		"retention":retention,"quality":quality,"quality_auto":quality_auto,"scale":scale_id,
		"shake":shake,"vibration":vibration,"indirect":indirect,"voices":sound.voices.gain,
		"music":sound.music,"output":sound.output,"difficulty":difficulty}
	records.write()

func clean():
	sound.collapse_tail.stop()
	sound.falls.reset()
	sound.last_strike=-1.
	sound.voices.reset()
	Engine.time_scale=1.
	for a in enemies:
		if is_instance_valid(a): a.queue_free()
	enemies.clear()
	fallen.clear()
	for child in get_children():
		if child.has_method("impact"): child.queue_free()
	if is_instance_valid(effects): effects.queue_free()
	if is_instance_valid(player): player.queue_free()
	if is_instance_valid(hall):
		if hall.venue: hall.venue.close(hall)
		hall.visible=false
		hall.free()
	dirty=true
	build()
	apply_quality()

func go_menu():
	if state!="menu":
		store_score()
		state="menu"
		clean()
	overlay.page="home"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	menu_view(0.)
	save_options()

func start():
	if state!="menu": store_score()
	if state!="menu" or hall.theme!=theme or hall.layout!=layout: clean()
	save_options()
	records.reset()
	effects=preload("res://src/fx.gd").new()
	# The gravel generator is independent of the global benchmark seed.
	if tester and test_type=="bench": effects.gravel.seed=718
	add_child(effects)
	effects.setup(self)
	next_cleanup=0.
	field=preload("res://src/field.gd").new()
	effects.add_child(field)
	field.setup(self)
	if not warmed_up:
		effects.prepare_pipeline()
		warmed_up=true
	player=PLAYER.new()
	add_child(player)
	player.setup(self)
	lift_time=0.
	called=false
	opened=false
	closing=false
	won=false
	notice_time=0.
	style_time=0.
	score=0
	wave=0
	survived=0
	wait_wave=0.
	combo=0
	elapsed=0.
	streak=0.
	starting_health=true
	state="live"
	overlay.page="home"
	if not tester: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	sound.previous_group=-1.
	if mode!=1: next_wave()
	else: say("INTRO_WAVE",3.,bindings.name_for(KEY_N))
	reflect()

func pause_game():
	if state=="live":
		bindings.clear_buttons()
		state="pause"
		sound.voices.set_paused(true)
		for snd in sound.falls.players: snd.stream_paused=true
		overlay.page="home"
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		Engine.time_scale=0.
	elif state=="pause":
		sound.voices.set_paused(false)
		for snd in sound.falls.players: snd.stream_paused=false
		state="live"
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		Engine.time_scale=player.time_rate()
		save_options()

func score_key(): return "%d/%d/%d"%[layout,mode,difficulty]
func store_score():
	if mode!=1:
		records.highs[score_key()]=max(score,records.highs.get(score_key(),0))
	records.write()

func simulating():
	return state=="live" or (state=="photo" and photo.advancing)

func finish(success,why):
	if not simulating(): return
	if state=="photo": photo.finish(true)
	if tester: print("FINISH ",why," player ",player.position)
	won=success
	reason=why
	title="END_WIN" if success else "END_LOSS"
	if why=="END_ABYSS": stat("fall")
	if success:
		if mode==0:
			award(5000+max(0,6000-int(elapsed*60)),"STYLE_ESCAPE")
			stat("escape")
			if difficulty==2: stat("elite")
			if elapsed<60: stat("swift")
			if starting_health: stat("pristine")
		sound.play("chime")
	else: sound.play("collapse",-6.)
	store_score()
	state="over"
	sound.voices.reset()
	overlay.page="home"
	Engine.time_scale=0.
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func stat(key,value=1.): records.stat(key,value)
func award(points,style):
	last_points=int(points*(1.+min(4.,combo*.15)))
	last_style=style
	score+=last_points
	style_time=1.55
	records.stat("points",score,true)

func ruined(s,chain):
	if s.kind=="trim": return
	if s.kind in ["roof","pillar","wall"]: sound.voices.pressure(self,s.p,s.p,true)
	# Rebuild only for sections that can intersect the navigation samples.
	# High ceiling pieces, the trim and the light layer are ignored there.
	if s.kind not in ["light","trim"] and (s.kind=="floor" or s.p.y<=1.8 or s.p.y-s.size.length()*.5<=1.4):
		dirty=true
	stat("break")
	if s.kind in ["roof","pillar","desk","wall","floor"]:
		var intensity=1.-clampf(s.p.distance_to(camera.position)/17.,0.,1.)
		player.impulse+=Vector3(-.009,.003,.008)*intensity*shake
		if intensity>.21: thump(intensity*.58,.12,.162)
	stat(s.kind)
	if chain: stat("chain")
	if s.kind=="lift" or s.id==hall.cabin.deck:
		stat("lostlift")
		if mode==0 or called: finish(false,"END_DESTROYED")
	award(55 if not chain else 105,"STYLE_BREAK" if not chain else "STYLE_CHAIN")

func defeated(enemy,fell):
	if not simulating(): return
	if not enemy.repelled: field.add_frag()
	stat("kill")
	combo+=1
	streak=4.2
	records.stat("combo",combo,true)
	var style="STYLE_KILL"
	var points=350
	if fell:
		stat("drop")
		style="END_ABYSS"
		points+=550
	else:
		records.loadouts[player.equip]=true
		records.stat("variety",records.loadouts.size(),true)
	if player.slow:
		stat("slowkill")
		points+=170
		style="HUD_SLOW"
	if not player.is_on_floor():
		stat("airkill")
		points+=280
		style="STYLE_AIR"
	if player.dash>0.:
		stat("divekill")
		style="ACT_DIVE"
		points+=480
	elif player.wall!=0.:
		stat("wallkill")
		style="STYLE_WALL"
		points+=720
	elif player.slide>0.:
		stat("slidekill")
		style="STYLE_SLIDE"
		points+=330
	player.focus=min(100.,player.focus+9.)
	award(points,style)

var cue_arg=""
func say(line,life=2.2,arg=""):
	cue_arg=arg
	cue=line
	cue_time=life

func thump(low,high,duration):
	if tester or not vibration: return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad,clampf(high,0.,1.),clampf(low,0.,1.),duration)

func can_call_lift():
	return hall.lift_ok and not called and hall.cabin.at_door(player.position)

func lift_action():
	if can_call_lift(): return "ACT_LIFT"
	if opened and not closing and hall.cabin.retry==0. and hall.lift_ok and hall.cabin.inside(player.position):
		return "ACT_CLOSE"
	return ""

func use_lift():
	match lift_action():
		"ACT_LIFT": call_lift()
		"ACT_CLOSE":
			closing=true
			sound.play("chime")
		_: return closing or hall.cabin.retry>0.
	return true

func call_lift():
	if called or not hall.lift_ok: return
	if not can_call_lift():
		say("HUD_NEAR",1.3)
		return
	called=true
	lift_time=6. if mode==1 else [14.,21.,28.][difficulty]
	sound.play("chime")
	say("HUD_CALLED")
	if mode==0: stat("call")
	if mode!=1: next_wave()

func spawn(kind,p,role=0):
	var actor=preload("res://src/actor.gd").new()
	add_child(actor)
	actor.behaviour.role=role
	actor.setup(self,kind,p)
	enemies.append(actor)
	return actor

func next_wave():
	wave+=1
	var first=enemies.size()
	hall.encounters.wave(self)
	if enemies.size()>first:
		var a=enemies[first]
		if a.monster: sound.voices.monster(a,"hunt")
		else: sound.voices.callout(a,"arrival")
	wait_wave=0.
	if wave>1: say("UI_WAVE",1.34,"%02d"%wave)

func ray(a,b,mask):
	if a.distance_squared_to(b)<.000001: return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

# One nearest bone per actor, sorted before any hit changes a pose.
# A moving shot can span many physics ticks but never count a body twice.
func contacts_along(origin,end,passed,range_limit):
	var dir=origin.direction_to(end)
	var hits=[]
	for group in [enemies,fallen]:
		for actor in group:
			if not is_instance_valid(actor) or actor.is_queued_for_deletion() or passed.has(actor.get_instance_id()): continue
			var h={"distance":range_limit,"collider":null,"zone":""}
			actor.silhouette.cast(actor,origin,dir,h)
			if h.collider: hits.append(h)
	hits.sort_custom(func(a,b):return a.distance<b.distance)
	return hits

func next_point(a,b):
	if dirty:
		for x in range(-12,12):
			for z in range(-24,24):
				var cell=Vector2i(x,z)
				var p=Vector3(x*.8+.4,.69,z*.8+.4)
				graph.set_point_solid(cell,hall.floor_below(p)<0 or (hall.spa!=null and hall.spa.basin_at(p)) or not ray(p+Vector3.UP*.71,p-Vector3.UP*.56,1).is_empty())
		for s in hall.sections.values():
			if s.p.y>1.8 or s.kind in ["floor","trim","light"]: continue
			var half=(s.body.basis*s.size).abs()*.5+Vector3(.29,0,.29)
			for x in range(floori((s.p.x-half.x)/.8),ceili((s.p.x+half.x)/.8)):
				for z in range(floori((s.p.z-half.z)/.8),ceili((s.p.z+half.z)/.8)):
					if graph.is_in_bounds(x,z) and abs(x*.8+.4-s.p.x)<half.x and abs(z*.8+.4-s.p.z)<half.z:
						graph.set_point_solid(Vector2i(x,z))
		dirty=false
	var start_id=Vector2i(floori(a.x/.8),floori(a.z/.8))
	var end_id=Vector2i(floori(b.x/.8),floori(b.z/.8))
	if not graph.is_in_boundsv(start_id) or not graph.is_in_boundsv(end_id): return b
	if graph.is_point_solid(start_id): start_id=open_cell(start_id)
	if graph.is_point_solid(end_id): end_id=open_cell(end_id)
	var path=graph.get_point_path(start_id,end_id,true)
	if path.size()<2: return b
	return Vector3(path[1].x,0,path[1].y)

func open_cell(index):
	for radius in [1,2,3]:
		for i in range(-radius,radius+1):
			for j in range(-radius,radius+1):
				var cell=index+Vector2i(i,j)
				if graph.is_in_boundsv(cell) and not graph.is_point_solid(cell): return cell
	return index

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not tester:
		bindings.clear_buttons()
		if state=="photo": photo.advance(false)
		elif state=="live": pause_game()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and records!=null:
		if state in ["live","pause","photo"]: store_score()
		if is_instance_valid(sound): save_options()

func toggle_fps():
	show_fps=not show_fps
	save_options()

func gameplay_press(id):
	if id==KEY_P:
		get_viewport().set_input_as_handled()
		photo.begin()
	elif id==bindings.FIRE: player.queued_fire=true
	elif id==bindings.PREV: player.switch_to(player.equip-1)
	elif id==bindings.NEXT: player.switch_to(player.equip+1)
	elif id==KEY_N and mode==1: next_wave()
	elif id==KEY_BACKSPACE and mode==1: start()
	else: player.key(id)

func _input(event):
	if not is_instance_valid(overlay) or state=="photo": return
	if tester and not (test_type=="test" and event is InputEventKey and event.keycode==KEY_P and "--studio" in OS.get_cmdline_user_args()): return
	if event is InputEventKey and event.pressed and not event.echo:
		var physical=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		if state!="live" and overlay.page=="languages":
			overlay.language_key(event.keycode)
			return
		if overlay.listening!=KEY_NONE:
			overlay.bind_key(physical)
			return
		match event.keycode:
			KEY_F11:
				toggle_window()
				return
			KEY_F3,KEY_F4:
				toggle_fps()
				return
			KEY_ESCAPE:
				if overlay.page!="home": overlay.command("back")
				elif state=="over": go_menu()
				elif state!="menu": pause_game()
				return
			KEY_ENTER,KEY_KP_ENTER:
				if state in ["menu","over"]: start()
				elif state=="pause": pause_game()
				return
		if state=="live": gameplay_press(bindings.action(physical))
		else: overlay.nav(event.keycode,event.shift_pressed or Input.is_key_pressed(KEY_SHIFT))
	elif event is InputEventMouseButton:
		if state=="live":
			var code=bindings.event_code(event)
			if event.pressed: gameplay_press(bindings.action(code))
		elif event.pressed: overlay.click(event.position,event.button_index)
	elif event is InputEventMouseMotion and state=="live":
		player.look(event.screen_relative)

func toggle_window():
	fullscreen_preference=int(get_window().mode!=Window.MODE_FULLSCREEN)
	get_window().mode=Window.MODE_FULLSCREEN if fullscreen_preference==1 else Window.MODE_WINDOWED
	save_options()

func _physics_process(dt):
	if not simulating() or dt<=0.: return
	var real=dt if photo.advancing else dt/max(.01,Engine.time_scale)
	player.step(dt)
	if not simulating(): return
	elapsed+=real
	sound.voices.tick(real,player.slow)
	if player.hp<100.: starting_health=false
	cue_time-=real
	style_time-=real
	notice_time-=real
	if notice_time<=0 and not records.notices.is_empty():
		notice=records.notices.pop_front()
		notice_time=2.7
	streak-=real
	if streak<=0.: combo=0
	if opened and hall.lift_ok: hall.cabin.check_door(self,dt)
	hall.tick(dt,opened and not closing)
	if not simulating(): return
	field.update(dt,real)
	effects.tick(dt)
	for i in range(enemies.size()-1,-1,-1):
		var a=enemies[i]
		if not is_instance_valid(a):
			enemies.remove_at(i)
			continue
		a.tick(dt)
		if a.inactive() and not a.ground.active:
			enemies.remove_at(i)
			fallen.append(a)
		if not simulating(): return
	for i in range(fallen.size()-1,-1,-1):
		var a=fallen[i]
		if is_instance_valid(a): a.tick(dt)
		if not is_instance_valid(a) or a.is_queued_for_deletion(): fallen.remove_at(i)
	if effects.clock>=next_cleanup:
		next_cleanup=effects.clock+.2
		retire_fallen()
		effects.retire_debris()
	if called and hall.lift_ok:
		lift_time=max(0.,lift_time-dt)
		if lift_time<=0 and not opened:
			opened=true
			sound.play("chime")
			cue_time=0.
		if closing and hall.open_amount==0.:
			finish(true,"END_REACHED")
			return
	if mode!=1 and enemies.is_empty() and (mode==2 or not opened):
		if wait_wave==0.:
			survived+=1
			if mode==2: stat("horde")
		wait_wave+=dt
		if wait_wave>2.65: next_wave()
	Engine.time_scale=photo.RATE if photo.advancing else player.time_rate()

var fallen=[]
const FALLEN_LIMIT=40
var next_cleanup=0.

func retire_fallen():
	if fallen.size()<=FALLEN_LIMIT: return
	# A last stand delays entry into fallen. Use the actual time of defeat
	# and give fresh hits and DORN attachments time to finish.
	var oldest=null
	for a in fallen:
		if a.pins>0 or a.ground.active or a.rig.rag_time<3. or elapsed-a.last_feedback<1.: continue
		# Same-tick falls enter this list in reverse spawn order.
		if oldest==null or a.down_at<=oldest.down_at: oldest=a
	if oldest!=null:
		fallen.erase(oldest)
		oldest.queue_free()

func _process(dt):
	if (scale_id==AUTO or quality_auto) and state in ["menu","live"] and DisplayServer.get_name()!="headless":
		var now=Time.get_ticks_usec()
		if last_draw!=0 and now-last_draw<450000: sample_window((now-last_draw)*.001)
		last_draw=now
	else: last_draw=0
	frame+=1
	if state=="menu": menu_view(dt)
	if simulating():
		effects.render_flakes()
		sound.falls.advance(sound,dt/Engine.time_scale,player.slow)
		reflect()
	if state!="pause" and state!="over":
		sound.mix(dt/Engine.time_scale,state=="live" and (mode!=1 or layout==6),state=="live" and player.slow)
	else: sound.mix(.016,false,false)
	overlay.queue_redraw()
	if tester: test_frame()

func test_frame():
	var args=OS.get_cmdline_user_args()
	if "--winter" in args and layout==4:
		checks.winter(self,frame)
		return
	if "--district" in args and hall.venue:
		if test_type=="reel": checks.district_film(self,frame)
		else: checks.district_test(self,frame)
		return
	if "--studio-tour" in args and (hall.office or test_type=="reel"):
		if test_type=="reel": checks.office_reel(self,frame)
		else: checks.office_test(self,frame)
		return
	if "--thermal" in args:
		checks.thermal_test(self,frame)
		return
	if "--bath" in args:
		if test_type=="reel": checks.bath_reel(self,frame)
		else: checks.bath_test(self,frame)
		return
	if "--fixtures" in args:
		if test_type=="reel": checks.fixture_reel(self,frame)
		else: checks.fixture_test(self,frame)
		return
	if "--feel" in args:
		if test_type=="reel": checks.feel_reel(self,frame)
		else: checks.feel_test(self,frame)
		return
	if test_type=="image":
		if "--views" in args:
			checks.views(self,frame)
			return
		if frame==2 and state=="menu" and "--controls" in args: overlay.page="controls"
		if frame==2 and state=="live":
			if "--metal" in args:
				player.position=Vector3(-1.32,.02,-17.8)
				player.yaw=-.41
				player.pitch=-.19
				var item=hall.sections[hall.doors[0]]
				for delta in [Vector3(-.25,.27,0.),Vector3(.1,.41,0.),Vector3(.1,.41,0.)]:
					hall.hit(item.id,item.p+delta+Vector3.BACK*.22,Vector3.BACK,1.)
			if "--pane" in args:
				player.position=Vector3(2.56,.02,16.79)
				player.yaw=.12
				player.pitch=-.21
			if "--lights" in args:
				player.position=Vector3(6.88,.02,6.6)
				player.yaw=-.73
				player.pitch=.44
			if "--scars" in args:
				checks.scars(self, "--peel" in args)
			if "--rag" in args:
				enemies[0].impact(enemies[0].position+Vector3.UP,Vector3.FORWARD,12.)
			if "--study" in args:
				player.position=Vector3(-3.1,.03,10.48)
				player.yaw=.69
				player.pitch=-.084
			if "--wide" in args:
				player.position=Vector3(.32,.03,10.43)
				player.yaw=-.034
				player.pitch=.053
			if "--back" in args:
				player.position=Vector3(.22,.03,6.1)
				player.yaw=PI
				player.pitch=.06
			if "--face" in args:
				player.position=Vector3(-2.41,.03,8.52)
				player.yaw=-.08
				player.pitch=-.085
			if "--close" in args:
				player.position=Vector3(-2,0,9.43)
				player.yaw=.125
			if "--damage" in args:
				demo_break()
			if "--focus" in args: player.always_on=true
			if "--look" in args:
				player.position=Vector3(-2.3,.05,12.05)
				player.yaw=-.48
				player.pitch=.1
		if frame in [18,31] and "--pane" in args:
			var p=Vector3(2.43,1.39,15.503)+Vector3(-.224,-.188,0.)*int(frame==31)
			var r=ray(p+Vector3.BACK*.14,p-Vector3.BACK*.14,1)
			if not r.is_empty(): hall.hit(r.collider.get_meta("section"),p,Vector3.BACK,1.)
		if frame==22 and "--lights" in args:
			checks.strike_light(self,Vector3(9.1,3.21,4.8))
		if "--aftermath" in args: checks.aftermath_frame(self,frame)
		if "--powder" in args: checks.dust_view(self,frame,"--front" in args)
		if "--ash" in args: checks.collapse_view(self,frame)
		if "--broken-lift" in args: checks.lift_view(self,frame)
		if frame==(248 if "--ash" in args else 146 if "--broken-lift" in args else 288 if "--aftermath" in args else 130 if "--rag" in args else 36):
			if hall.bounce.running:
				var result=hall.bounce.view.get_texture().get_image()
				print("Probe light center ",result.get_pixel(264,2)," edge ",result.get_pixel(323,3))
			await RenderingServer.frame_post_draw
			save_frame("view.png")
			shutdown()
	elif test_type=="reel":
		if "--skim" in args: checks.skim_reel(self,frame)
		elif "--core" in args: checks.core_reel(self,frame)
		elif "--arsenal" in args: checks.arsenal_reel(self,frame)
		elif "--response" in args: checks.response_reel(self,frame)
		elif "--flight" in args: checks.flight_reel(self,frame)
		elif "--debris" in args: checks.debris_reel(self,frame)
		elif "--contact" in args: checks.contact_reel(self,frame)
		elif "--studio" in args: checks.studio(self,frame)
		elif "--field" in args: checks.field_view(self,frame)
		elif "--chaos" in args: checks.chaos(self,frame)
		elif "--dust-test" in args: checks.dust_reel(self,frame)
		elif "--feedback" in args: checks.feedback_view(self,frame)
		elif "--review" in args: checks.review(self,frame)
		elif "--material-test" in args: checks.lab(self,frame)
		elif "--action" in args: checks.action_reel(self,frame)
		else: checks.reel(self,frame)
	elif test_type=="bench":
		if "--piles" in args:
			checks.pile_bench(self,frame)
			return
		if "--debris" in args: checks.spray_bench(self,frame)
		elif "--stress" in args: checks.stress(self,frame)
		if frame in [48,158,181,206,244,298,342,440,540]:
			print("Trace ",frame," ",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.," ms physics, ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives, ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws, ",effects.deposits.count," settled, ",effects.flakes.size()," air, ",effects.fragments.size()," fragments, ",effects.powder.clouds.size()," clouds, ",hall.destroyed," destroyed")
		if frame==26:
			print("Readback ",get_viewport().get_texture().get_image().get_size()," size ",get_viewport().get_visible_rect()," time ",elapsed," state ",state)
			last_usec=Time.get_ticks_usec()
		if frame==46: last_usec=Time.get_ticks_usec()
		if frame>46:
			var now=Time.get_ticks_usec()
			bench.append((now-last_usec)*.001)
			if now-last_usec>37000: print("spike ",frame," ",(now-last_usec)*.001," ms")
			last_usec=now
			if frame==146 and not "--debris" in args:
				seed(9214)
				# Keep the observer clear of the second falling shaft. Ending the
				# run would freeze the simulation and invalidate the last phase.
				player.position=Vector3(-.84,.04,10.38)
				demo_break()
		if frame==(546 if "--long" in args else 346):
			var groups={}
			for rb in effects.fragments:
				var kind=str(rb.get_meta_list())
				groups[kind]=groups.get(kind,0)+1
			print("Bodies ",groups)
			print("elapsed ",elapsed," state ",state," breakage ",hall.destroyed, " bodies ",effects.bodies.size(), " draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			print("Piles at impact ",effects.deposits.rock_count," low ",effects.deposits.coarse_count," flying ",effects.flakes.size())
			print("Output ",get_window().size," | scale ",SCALES[effective]," | quality ",quality," | reflection ",mirror.size)
			for step in int(bench.size()/100):
				var times=bench.slice(step*100,step*100+100)
				times.sort()
				print("phase %d: %.2f fps  p50 %.2f ms  p95 %.2f ms  max %.2f ms"%[step,100000./times.reduce(func(sum,v):return sum+v,0.),times[50],times[95],times[99]])
			shutdown()
	elif test_type=="test":
		if "--studio" in args:
			if frame%3==1: checks.studio(self,1+int(frame/3))
		elif "--chaos" in args:
			if frame%3==1: checks.chaos(self,1+int(frame/3))
		elif "--core" in args: checks.core_test(self,frame)
		elif "--arsenal" in args: checks.arsenal_test(self,frame)
		elif "--ability" in args: checks.ability(self,frame)
		elif "--response" in args: checks.response_test(self,frame)
		elif "--flight" in args: checks.flight_test(self,frame)
		elif "--debris" in args: checks.debris_test(self,frame)
		elif "--echo" in args: checks.echo_test(self,frame)
		elif "--contact" in args: checks.contact_test(self,frame)
		elif "--ground" in args: checks.ground_test(self,frame)
		elif "--encounter" in args: checks.encounter(self,frame)
		else: checks.step(self,frame)

# Stress fixture only. Force a known support loss independently of surface wear.
func demo_break():
	for s in hall.sections.values():
		if s.kind=="pillar" and s.p.z>(6. if layout==0 else 9.) and s.p.x>3. and s.p.y<1.6:
			hall.remove_section(s.id,s.p,Vector3.LEFT,false)
		if s.kind=="desk" and s.p.z>12. and abs(s.p.x)<4.:
			hall.remove_section(s.id,s.p,Vector3.UP,false)
		if s.kind=="glass" and s.p.x<0 and s.p.z>14.:
			hall.remove_section(s.id,s.p,Vector3.RIGHT,false)


func shutdown():
	get_viewport().size_changed.disconnect(resize)
	set_process(false)
	set_physics_process(false)
	env.ssr_enabled=false
	env.ssil_enabled=false
	env.ssao_enabled=false
	# The dummy driver still drains on an audio thread. With fixed FPS
	# a quarter second of simulation can elapse in a few milliseconds.
	var drain_until=Time.get_ticks_msec()+(0 if sound.quiet else 280)
	sound.stop_all()
	if is_instance_valid(hall):
		if hall.venue: hall.venue.close(hall)
		hall.bounce.configure(false,false)
		for probe in hall.probes: probe.queue_free()
		hall.materials.black.set_shader_parameter("reflection",null)
		if hall.spa: hall.materials.water.set_shader_parameter("planar",null)
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(.28,true,false,true).timeout
	while Time.get_ticks_msec()<drain_until:
		await get_tree().process_frame
	get_tree().quit(exit_code)

func save_frame(file):
	var folder=ProjectSettings.globalize_path("res://captures" if OS.has_feature("editor") else "user://captures")
	if DirAccess.make_dir_recursive_absolute(folder)==OK:
		get_viewport().get_texture().get_image().save_png(folder.path_join(file))
