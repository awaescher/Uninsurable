extends Node
## Diffuse light probes. Two segments on Ultra, five in path mode.
## The renderer only refreshes transport in response to scene changes.
const ORIGIN=Vector3(-9.6,-1.6,-19.2)
const SIZE=Vector3i(48,42,96)
const CELL=.4
var view
var surface
var field
var grid
var hall
var revision=-1
var next=0.
var door_step=-1
var running=false
var field_ready=false
var amount=0.
var writes=0
var available=false
var samples=48
var paths=false
var hardware
var sent=-1
var dirty=false

func _exit_tree():
	if hardware: hardware.close()

func backend():
	if not running: return tr("OPT_STANDARD")
	if not paths: return tr("GI_RAYS")
	if hardware and not hardware.failed and hardware.texture: return "Ray Query · "+tr("GI_SEGMENTS")
	return tr("GI_PATHS")+" · "+tr("GI_SEGMENTS")

func setup(h):
	hall=h
	available=DisplayServer.get_name()!="headless"
	if not available: return
	field=Image.create_empty(48*42,96,false,Image.FORMAT_RGBA8)
	grid=ImageTexture.create_from_image(field)
	view=SubViewport.new()
	view.size=Vector2i(512,14)
	view.disable_3d=true
	view.use_hdr_2d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.gui_disable_input=true
	add_child(view)
	surface=ColorRect.new()
	surface.size=Vector2(view.size)
	surface.material=ShaderMaterial.new()
	surface.material.shader=preload("res://shaders/probe_trace.gdshader")
	surface.material.set_shader_parameter("field",grid)
	view.add_child(surface)

func bind(mat):
	if not available: return
	mat.set_shader_parameter("bounce_strength",amount if field_ready else 0.)
	var tex=view.get_texture() if running else null
	if running and paths and hardware and hardware.texture and not hardware.failed:
		tex=hardware.texture
	mat.set_shader_parameter("bounce_grid",tex)

func configure(enable,high):
	if not available: return
	running=enable
	paths=enable and hall.game.indirect==3
	if paths and not hardware and hall.game.hw_query and RenderingServer.get_current_rendering_driver_name()=="vulkan":
		hardware=preload("res://src/path_cache.gd").new()
		hardware.ready_callback=published
	samples=144 if paths else (96 if high else 48)
	amount=(.32 if hall.theme==2 else .72) if running else 0.
	bind_all()
	if running:
		trace()
		# A reflection probe can capture a face before the HDR viewport
		# has drawn its first light grid, then keep those pixels indefinitely.
		if not field_ready and not RenderingServer.frame_post_draw.is_connected(first_light):
			RenderingServer.frame_post_draw.connect(first_light,CONNECT_ONE_SHOT)

func first_light():
	field_ready=true
	if running: bind_all()

func published():
	if not paths or not running: return
	if hardware.failed:
		print("Light cache: using voxel fallback")
		trace()
	elif hardware.signature!=sent:
		dirty=true
	bind_all()

func bind_all():
	for key in hall.materials:
		var mat=hall.materials[key]
		if mat is ShaderMaterial and mat.shader==preload("res://shaders/onyx.gdshader"): bind(mat)
	for a in hall.game.enemies+hall.game.fallen:
		if is_instance_valid(a): bind(a.rig.skin.material_override)
	if is_instance_valid(hall.game.player): bind(hall.game.player.rig.skin.material_override)
	var fx=hall.game.effects
	if is_instance_valid(fx) and not fx.is_queued_for_deletion() and fx.materials.has("loose_marble"): bind(fx.materials.loose_marble)

func fill_box(center,size,color):
	var p=(center-ORIGIN)/CELL
	var half=size/(CELL*2.)
	var extent=Vector3(SIZE)-Vector3.ONE
	var lo=Vector3i((p-half+Vector3.ONE*.46).floor().clamp(Vector3.ZERO,extent))
	var hi=Vector3i((p+half-Vector3.ONE*.46).floor().clamp(Vector3.ZERO,extent))
	for i in 3:
		if hi[i]<lo[i] or size[i]<CELL:
			lo[i]=clampi(floori(p[i]),0,SIZE[i]-1)
			hi[i]=lo[i]
	for y in range(lo.y,hi.y+1):
		field.fill_rect(Rect2i(lo.x+48*y,lo.z,hi.x-lo.x+1,hi.z-lo.z+1),color)

func trace():
	sent+=1
	dirty=false
	var query=paths and hardware!=null and not hardware.failed
	var voxel=not query or not hardware.texture
	var poses:Array[Transform3D]=[]
	var finishes=PackedColorArray()
	if voxel: field.fill(Color(0,0,0,0))
	var lamps=[]
	for s in hall.sections.values():
		if s.kind=="fitout" and s.parts.is_empty(): continue
		if s.kind=="light":
			lamps.append(s)
		elif s.kind in ["pillar","wall","floor","roof","bay","desk","lift","wreck","seat","fitout"]:
			var refl=Color(.22,.31,.26,.23) if hall.theme==0 else Color(.39,.36,.33,.23)
			if s.kind=="floor": refl=Color(.2,.3,.28,.23)
			if s.kind=="roof": refl=Color(.48,.53,.52,.23)
			var extent=s.size
			if hall.office and s.kind in ["floor","wall","fitout"]: refl=Color(.36,.235,.14,.23)
			var b=s.body.basis
			if voxel:
				extent=b.x.abs()*s.size.x+b.y.abs()*s.size.y+b.z.abs()*s.size.z
				fill_box(s.body.position,extent,refl)
			if query:
				poses.append(Transform3D(b.scaled_local(s.size),s.body.position))
				finishes.append(refl)
	for s in lamps:
		var tint=hall.materials[s.cover].emission
		var strength=clampf(hall.materials[s.cover].emission_energy_multiplier*.39,.18,1.)
		var b=s.body.basis
		var extent=b.x.abs()*s.size.x+b.y.abs()*s.size.y+b.z.abs()*s.size.z
		var power=Color(tint.r*strength,tint.g*strength,tint.b*strength,1.)
		if voxel: fill_box(s.body.position,extent,power)
		if query:
			poses.append(Transform3D(b.scaled_local(s.size.max(Vector3.ONE*.065)),s.body.position))
			finishes.append(power)
	if query: hardware.queue(poses,finishes,sent)
	if voxel:
		grid.update(field)
		surface.material.set_shader_parameter("samples",samples)
		surface.material.set_shader_parameter("segments",5 if paths else 2)
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
	revision=hall.destroyed
	door_step=int(hall.open_amount*4.)
	next=hall.clock+.24
	writes+=1

func tick():
	if running and hall.clock>=next and (dirty or revision!=hall.destroyed or door_step!=int(hall.open_amount*4.)): trace()
