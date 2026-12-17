extends Node3D
## Modular architecture. A physical section owns its trim, signs and light sources.
## Draw batches are independent of structural dependencies and collision shapes.
var game
var materials = {}
var batches = {}
var sections = {}
var floor_ids = {}
var supports = {}
var dependents = {}
var structure_model=preload("res://src/structure.gd").new()
var roof_loss=0
var dropped_panels=0
var rebar=preload("res://src/reinforcement.gd").new()
var pending = {}
var metal=preload("res://src/metal.gd").new()
var pendant=preload("res://src/pendant.gd").new()
var encounters=preload("res://src/encounters.gd").new()
var glazing=preload("res://src/glazing.gd").new()
var fittings=preload("res://src/fittings.gd").new()
var fixtures = []
var doors = []
var cabin=preload("res://src/cabin.gd").new()
var next_id = 0
var lift_ok = true
var open_amount = 0.0
var clock = 0.0
var theme = 0
var layout=0
var spa
var office
var venue
var fitout
var wall_color: Color
var high_color: Color
var cube = BoxMesh.new()
var rounded: ArrayMesh
var probes=[]
var refresh={}
var last_refresh=0.
var unit_shapes = {}
var destroyed = 0
# HUD damage includes reactive trim and partial failures. An object can
# be hit repeatedly and subsequently lose support but counts only once.
var affected=0
func count_damage(s):
	if not s.has("counted"):
		s.counted=true
		affected+=1

var pillar_count = 0
var bounce=preload("res://src/bounce.gd").new()
var void_color: Color

func stone(key, colour, rough, metallic, veining, reflection = null):
	var m = ShaderMaterial.new()
	m.shader = preload("res://shaders/onyx.gdshader")
	m.set_shader_parameter("aggregate",preload("res://art/pbr/concrete_wall_006_Diffuse.jpg"))
	m.set_shader_parameter("mineral", preload("res://art/mineral.png"))
	m.set_shader_parameter("verde", preload("res://art/verde.png"))
	m.set_shader_parameter("tint", Color(colour))
	m.set_shader_parameter("foyer",layout==0)
	m.set_shader_parameter("granite",key in ["granite","grey"])
	var maps=["marble_01",4.8,1.43,.31]
	if key=="black": maps=["granite_tile",8.,9.2,.19]
	if key in ["granite","grey"]: maps=["granite_tile_03",3.63,5.23,.71]
	if key in ["bronze","slate","smoked"]: maps=["metal_plate_03",1.24,10.8,.26]
	if key=="concrete": maps=["concrete_wall_006",2.3,4.6,.72]
	for entry in [["albedo_pbr","Diffuse"],["normal_pbr","nor_gl"],["arm_pbr","arm"]]:
		m.set_shader_parameter(entry[0],load("res://art/pbr/"+maps[0]+"_"+entry[1]+".jpg"))
	if key in ["marble","onyx","black"]:
		m.set_shader_parameter("nero",true)
		m.set_shader_parameter("albedo_pbr",preload("res://art/pbr/Marble002_4K-JPG_Color.jpg"))
		m.set_shader_parameter("normal_pbr",preload("res://art/pbr/Marble002_4K-JPG_NormalGL.jpg"))
		m.set_shader_parameter("arm_pbr",preload("res://art/pbr/Marble002_4K-JPG_Roughness.jpg"))
		m.set_shader_parameter("fissures",preload("res://art/pbr/Marble002_4K-JPG_Displacement.jpg"))
		maps[1]=6.6 if key=="black" else 4.3
		maps[3]=.81 if key=="black" else 1.66
	m.set_shader_parameter("span",maps[1])
	m.set_shader_parameter("strength",maps[2])
	m.set_shader_parameter("detail",maps[3])
	m.set_shader_parameter("polish", rough)
	m.set_shader_parameter("metal", metallic)
	m.set_shader_parameter("vein", veining)
	m.set_shader_parameter("mirror", reflection != null)
	if reflection != null: m.set_shader_parameter("reflection", reflection)
	materials[key] = m

func surface(key, colour, metal = 0., rough = .42, glow = 0., alpha = 1.):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(colour)
	m.metallic = metal
	m.roughness = rough
	if glow > 0.:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	if alpha < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = alpha
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	materials[key] = m

func make(game_manager, reflection, variant_id):
	game = game_manager
	theme = variant_id
	layout=game.layout
	wall_color = [Color("bcf5cf"),Color("ffe1b2"),Color("ff4a30"),Color("afd4ff")][theme]
	high_color = [Color("d8ffdf"),Color("fff0d6"),Color("c0daec"),Color("e4f6ff")][theme]
	void_color = [Color("07141a"), Color("211519"),Color("08080c"),Color("0d1124")][theme]
	if layout==0 and theme==0:
		wall_color=Color("cbeadb")
		high_color=Color("fff3dc")
	elif layout==1 and theme==0:
		wall_color=Color("9ad4eb")
		high_color=Color("ffe5bd")
	stone("black","414843",.24,.31,1.,reflection)
	stone("marble","cdecc5",.245,.19,1.)
	stone("onyx","758e77",.21,.17,1.)
	stone("limestone","b3b0a1",.64,.02,.28)
	stone("bronze","b89766",.285,.74,.08)
	stone("slate","434d4b",.43,.41,.26)
	stone("concrete","6a6d65",.83,.08,.23)
	surface("rubble","938d82",.03,.86)
	surface("iron","172222",.63,.32)
	surface("coal","0c1316",.24,.56)
	surface("alloy","84918f",.79,.26)
	surface("amber","ffe2a6" if theme==0 else "ffb362",.14,.28,1.4 if theme==0 else 2.1)
	surface("opal",high_color,.06,.22,theme_energy()*1.53)
	surface("lamp",wall_color,.08,.32,theme_energy()*.91)
	surface("jade","195346",.28,.157,.61)
	surface("signal","ff5926",.08,.22,5.1)
	surface("glass","67b9b6",.55,.09,.0,.27)
	surface("crystal","b6e4da",.52,.092,.03,.64)
	surface("fringe","ddfff6",.28,.074,1.08)
	materials.fringe.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials.pane=ShaderMaterial.new()
	materials.pane.shader=preload("res://shaders/pane.gdshader")
	rounded=beveled_box()
	materials["inlay"]=materials["bronze"]
	if layout==2:
		spa=preload("res://src/spa.gd").new()
		spa.configure(self,reflection)
	if layout==3:
		office=preload("res://src/office.gd").new()
		office.configure(self)
		fitout=office
	if layout>=4:
		venue=[preload("res://src/eden.gd"),preload("res://src/archive.gd"),preload("res://src/neon.gd")][layout-4].new()
		fitout=venue
		venue.configure(self)
	ground()
	materials["concrete_side"]=materials.concrete
	if spa:
		spa.build(self)
	elif fitout:
		fitout.build(self)
	elif layout==0:
		lobby()
	else:
		envelope()
		structure()
		roof()
		eclipse()
		furnish()
	if venue and "--district" in OS.get_cmdline_user_args() and game.test_type=="test":
		venue.test_layers(self)
	diffusers()
	if not spa and layout!=4: attach_ceiling()
	encounters.build(self)
	cabin.build(self)
	fittings.install(self)
	if spa: spa.water.connect_bulbs(self)
	structure_model.connect_structure(self)
	for child in supports:
		for mount in supports[child]:
			if not dependents.has(mount): dependents[mount]=[]
			dependents[mount].append(child)
	fittings.bind_panels(self)
	bake_batches()
	reflection_volumes()
	add_child(bounce)
	bounce.setup(self)

func theme_energy():
	return [.99,1.,.28,.6][theme]

func section(kind, point, size, health, angle = Vector3.ZERO):
	next_id += 1
	var body = StaticBody3D.new()
	body.position = point
	body.rotation = angle
	body.set_meta("section",next_id)
	body.collision_mask = 0
	var hit = CollisionShape3D.new()
	if not unit_shapes.has(size):
		var bounds = BoxShape3D.new()
		bounds.size = size
		unit_shapes[size] = bounds
	hit.shape = unit_shapes[size]
	body.add_child(hit)
	add_child(body)
	sections[next_id] = {"id":next_id,"kind":kind,"body":body,"p":point,"size":size,"hp":health,"parts":[],"marks":[]}
	if kind=="pillar": sections[next_id].integrity=1.
	if kind in ["seat","glass","fitout"]: sections[next_id].thin=true
	return sections[next_id]

# The character capsule travels on a ramp. Record the actual flat tops
# on that same support so a broken span also loses its footholds.
func tread(s,center,size,key):
	part(s,s.body.to_local(center),size,key,-s.body.rotation)
	if not s.body.has_meta(&"treads"): s.body.set_meta(&"treads",[])
	var tops=s.body.get_meta(&"treads")
	tops.append(Vector3(center.z,center.y+size.y*.5,size.z*.5))

func part(s, off, size, key, angle = Vector3.ZERO):
	if not batches.has(key): batches[key] = []
	var list = batches[key]
	var tr = s.body.transform * Transform3D(Basis.from_euler(angle).scaled_local(size),off)
	s.parts.append([key,list.size(),tr])
	list.append(tr)

# Keep the exact original chart. A transform round trip can shift the atlas
# selection by one cell at integer boundaries, and a headless batch has no GPU data.
func part_origin(s,a):
	if a.size()>3: return a[3].origin
	if s.has("rest_origins"): return s.rest_origins[s.parts.find(a)]
	return a[2].origin

# Only rigid, opaque boxes on the same light layer can share a shadow
# buffer. Never substitute cutouts, two-sided surfaces or animated geometry.
func shares_shadow(node):
	if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON or node.layers!=1: return false
	if node.multimesh.mesh!=rounded and node.multimesh.mesh!=cube: return false
	var mat=node.material_override
	if mat is StandardMaterial3D:
		return mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and mat.cull_mode==BaseMaterial3D.CULL_BACK and not mat.next_pass and mat.billboard_mode==BaseMaterial3D.BILLBOARD_DISABLED
	return mat is ShaderMaterial and mat.shader==preload("res://shaders/onyx.gdshader")

func bake_batches():
	var shadow_batch=preload("res://src/section_batch.gd").new()
	var shadow_poses=[]
	for key in batches.keys():
		var transforms = batches[key]
		var mi = MultiMeshInstance3D.new()
		mi.name = key
		mi.layers = 2 if key in ["black","concrete","inlay"] else 1
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = rounded if key in ["marble","onyx","slate","bronze","limestone","black","jade","granite","grey"] else cube
		if key=="pane": mm.mesh=QuadMesh.new()
		if key=="reeds": mm.mesh=fitout.grass()
		if spa and spa.meshes.has(key): mm.mesh=spa.meshes[key]
		if venue and venue.meshes.has(key): mm.mesh=venue.meshes[key]
		if key=="cushion": mm.mesh=fitout.upholstery(false)
		if key=="backrest": mm.mesh=fitout.upholstery(true)
		if key in ["pencil","cup","coffee","wheel"]:
			mm.mesh=CylinderMesh.new()
			mm.mesh.height=1.
			mm.mesh.top_radius=.5
			mm.mesh.bottom_radius=.47
			mm.mesh.radial_segments=18
		if fitout and key in ["chalk","lacquer","ash","steel","petrol","coal","coral","pewter"]:
			mm.mesh=rounded
		if key=="water":
			mi.layers=preload("res://src/render_layers.gd").MIST
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm.mesh=PlaneMesh.new()
			mm.mesh.size=Vector2.ONE
			mm.mesh.subdivide_width=29
			mm.mesh.subdivide_depth=29
		mm.use_custom_data = materials[key] is ShaderMaterial and key!="pane"
		mi.multimesh = mm
		mi.material_override = materials[key]
		if key.begins_with("city_") or key in ["ray","glint","star","window","pane","glass","opal","lamp","amber","signal","black"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var split=transforms.size()>=144 and (mm.mesh==rounded or key in ["fern","gilt","filigree","wood","post","pipe","stem","rim"])
		var shared=shares_shadow(mi)
		if shared or split:
			var partition=preload("res://src/section_batch.gd").new()
			if shared: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			partition.build(self,mi,transforms,9.6 if split else 0.)
			if shared:
				partition.shadow=shadow_batch
				partition.shadow_offset=shadow_poses.size()
				shadow_poses.append_array(transforms)
			batches[key]=partition
			continue
		mm.instance_count=transforms.size()
		for i in transforms.size():
			var tr=transforms[i]
			mm.set_instance_transform(i,tr)
			if mm.use_custom_data: mm.set_instance_custom_data(i,Color(tr.origin.x,tr.origin.y,tr.origin.z,1.))
		add_child(mi)
		batches[key] = mm
	if not shadow_poses.is_empty():
		# Same extents and transforms. Only the shadow atlas omits the .009
		# edge bevel. Both cameras and the depth prepass keep the full mesh.
		var template=MultiMeshInstance3D.new()
		template.multimesh=MultiMesh.new()
		template.multimesh.mesh=cube
		template.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shadow_batch.build(self,template,shadow_poses,10.8,6.45)

func localize_signs():
	for sign_node in get_tree().get_nodes_in_group("translated_signs"):
		localize_sign(sign_node)

func localize_sign(label):
	var text=label.get_meta("prefix")+tr(label.get_meta("message"))
	label.text=text
	var measured=label.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size=label.get_meta("base_scale")*minf(1.,504./maxf(measured,1.))

func sign_at(s, words, off, height, ink = Color("ffe6af"),yaw = 0.,prefix=""):
	var label = Label3D.new()
	label.font_size = 108
	label.pixel_size = height / 108.
	if words.begins_with("MAP_") or words.begins_with("SIGN_"):
		label.font=preload("res://i18n/UninsurableUI.otf")
		label.set_meta("prefix",prefix)
		label.set_meta("message",words)
		label.set_meta("base_scale",label.pixel_size)
		label.add_to_group("translated_signs")
		localize_sign(label)
	else:
		label.text=words
	label.modulate = ink
	label.outline_size = 0
	label.position = off
	label.rotation.y = yaw
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.body.add_child(label)
	return label

func lamp(s, off, color, power, reach, shadow = false, spot = 0.):
	var light
	if spot > 0.:
		light = SpotLight3D.new()
		light.spot_angle = spot
		light.spot_range = reach
		light.spot_attenuation = .77
		light.rotation.x = -PI*.5
	else:
		light = OmniLight3D.new()
		light.omni_range = reach
		light.omni_attenuation = 1.3
	light.position = off
	light.light_color = color
	light.light_energy = power
	light.light_specular = .22 if spot>0 else .065
	light.shadow_enabled = shadow
	light.shadow_blur = 1.65
	light.light_size = .39 if spot>0 else .024
	light.light_volumetric_fog_energy = .36 if spot>0 else 0.
	s.body.add_child(light)
	fixtures.append([light,power,shadow])

# Give the glass an edge shadow and a broad glow above the strips.
# Local UVs keep the falloff stable in both the room and the mirror.
func diffusers():
	var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var u=(x+.5)/64.-1.
			var v=(y+.5)/64.-1.
			var d=maxf(absf(u),absf(v))
			var tube=exp(-4.3*pow(absf(u)-.48,2.))
			var power=(.77+.23*tube)*(.99-.29*d*d*d-.16*smoothstep(.88,1.,d))
			image.set_pixel(x,y,Color(power,power,power,1.))
	image.generate_mipmaps()
	var diffuser=ImageTexture.create_from_image(image)
	for key in ["frost","opal","window"]:
		if materials.has(key):
			var panel=materials[key]
			panel.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
			panel.albedo_color=panel.albedo_color.darkened(.52)
			panel.emission_texture=diffuser
			panel.albedo_texture=diffuser
			panel.emission_energy_multiplier*=1.08

# A single soft transmission mask per room, shared by the high windows.
# It only shapes the light. Real scene geometry still casts the shadows.
var transom_mask:ImageTexture
var transoms=[]

func transom(s,offset,focus):
	if theme==2: return
	if not transom_mask:
		var image=Image.create(128,128,false,Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var u=(x+.5)/64.-1.
				var v=(y+.5)/64.-1.
				var pane=(1.-smoothstep(.59,.93,absf(u)))*(1.-smoothstep(.67,.96,absf(v)))
				if layout==0:
					pane*=lerpf(.18,1.,smoothstep(.009,.058,absf(u)))
					pane*=lerpf(.27,1.,smoothstep(.007,.062,absf(absf(v)-.284)))
				else:
					pane*=lerpf(.25,1.,smoothstep(.04,.87,absf(sin(u*23.56))))
				image.set_pixel(x,y,Color(pane,pane,pane,1.))
		image.generate_mipmaps()
		transom_mask=ImageTexture.create_from_image(image)
	var tint=[Color("deefff"),Color("ffe7bf"),Color.BLACK,Color("abbfff")][theme]
	var brightness=23. if layout==0 else 18.
	if theme==0: brightness=156. if layout==0 else 132.
	lamp(s,offset,tint,brightness*theme_energy(),24. if layout==0 else 20.,true,15. if layout==0 else 18.)
	var beam=s.body.get_child(-1)
	beam.look_at(focus)
	beam.light_projector=transom_mask
	beam.light_specular=0. if layout==0 else .095
	beam.light_size=.19
	beam.shadow_blur=1.28
	beam.light_volumetric_fog_energy=.29 if layout==0 else .24
	transoms.append(beam)

func depend(s, anchor_ids):
	supports[s.id] = anchor_ids

func ground():
	for xi in range(-6,6):
		for zi in range(-12,12):
			var p = Vector3(xi*1.6+.8,-.165,zi*1.6+.8)
			if spa and spa.basin_at(p): p.y-=spa.BASIN
			var s = section("floor",p,Vector3(1.6,.33,1.6),7.)
			floor_ids[Vector2i(xi,zi)] = s.id
			part(s,Vector3(0,.122,0),Vector3(1.594,.086,1.594),"black")
			part(s,Vector3(0,-.045,0),Vector3(1.599,.239,1.599),"concrete")
			if spa: spa.deck(self,s,xi,zi)
			# Brass double line cut into the promenade.
			if layout==1 and (xi == -3 or xi == 2):
				for dist in [.61,.68]:
					part(s,Vector3(sign(p.x)*dist,.165,0),Vector3(.019,.003,1.599),"inlay")
			if layout==1 and zi in [-10,7] and abs(p.x)<4.:
				part(s,Vector3(0,.165,0),Vector3(1.599,.003,.035),"inlay")

# Look across transparent panes, but stop at frames, opaque sheets and
# fallen obstacles. Movement still collides with the glass itself.
func window_view(eye,target):
	var ignore=[]
	var space=get_world_3d().direct_space_state
	while true:
		var ray=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1|32|64,ignore))
		if ray.is_empty(): return true
		var section=sections.get(ray.collider.get_meta("section",-1))
		if not section or not section.has("pane") or section.get("opaque",false): return false
		ignore.append(ray.rid)
	return false

func floor_below(p:Vector3)->int:
	return floor_ids.get(Vector2i(floori(p.x/1.6),floori(p.z/1.6)),-1)

func paving_height(p:Vector3,key:int)->float:
	if not sections.has(key): return -.09
	var tile=sections[key]
	if tile.get("wet",false): return -spa.BASIN
	if not tile.has("paving"): return 0.
	var slab=tile.paving
	if slab.loose: return -.09
	var uv=Vector2(p.z-tile.p.z,p.x-tile.p.x)/1.594+Vector2.ONE*.5
	var dent=game.effects.cutting.depth_at(slab.sides[3],uv)
	return -minf(dent,.09)

func clad_wall(s,key):
	part(s,Vector3(0.,0.,-.056),Vector3(1.591,1.59,.296),"concrete_side")
	part(s,Vector3(0.,0.,.188),Vector3(1.59,1.59,.058),key)

func envelope():
	for side in [-1,1]:
		for i in 12:
			var z = (i-5.5)*3.2
			var prev = floor_below(Vector3(side*9.15,0,z+.4))
			var glazed = i%3!=0
			for j in 5:
				var p = Vector3(side*9.57,.8+j*1.6,z)
				var s = section("bay",p,Vector3(3.2,1.6,.42),4. if glazed else 6.,Vector3(0,-side*PI/2,0))
				depend(s,[prev])
				prev=s.id
				part(s,Vector3(0,0,-.061),Vector3(3.189,1.59,.288),"concrete_side")
				for half in [-1,1]:
					part(s,Vector3(.797*half,0,.176),Vector3(1.586,1.59,.058),"onyx" if j in [0,4] else "marble")
				for k in [-1,1]:
					part(s,Vector3(1.51*k,0,.26),Vector3(.12,1.6,.17),"bronze")
					part(s,Vector3(1.421*k,0,.25),Vector3(.042,1.6,.116),"iron")
				if j in [1,2,3]:
					if glazed:
						part(s,Vector3(0,0,.216),Vector3(2.78,1.6,.018),"lamp")
						for k in range(-7,8):
							part(s,Vector3(k*.187,0,.33),Vector3(.094,1.6,.11),"slate",Vector3(0,.42,0))
					else:
						for k in [-1,1]:
							for l in range(3):
								part(s,Vector3(k*(.87+.148*l),0,.235),Vector3(.045,1.6,.085),"bronze")
						if j==2: sign_at(s,"0%d" % (4-i/3),Vector3(0,0,.216),.79)
				else:
					part(s,Vector3(0,.65 if j==0 else -.65,.305),Vector3(3.2,.09,.19),"bronze")
					part(s,Vector3(0,.57 if j==0 else -.57,.296),Vector3(3.2,.031,.18),"lamp")
					if j==0:
						part(s,Vector3(0,-.58,.29),Vector3(3.2,.36,.15),"iron")
						part(s,Vector3(0,-.38,.29),Vector3(3.2,.03,.19),"alloy")
				if glazed and j==3 and side==1 and i in [5,7]:
					transom(s,Vector3(0,.27,.54),Vector3(-3.6,.33,z+3.82))
				if glazed and j==2:
					lamp(s,Vector3(0,.32,1.),wall_color,theme_energy()*2.9,6.8)
					if i in [2,5,8,11]:
						lamp(s,Vector3(0,1.42,.51),wall_color,theme_energy()*6.6,10.7,true,37.)
						var key=s.body.get_child(-1)
						key.rotation=Vector3(-.57,PI+.17*side,0.)
						key.light_size=.47
						if theme==0: key.light_specular=.095
						key.light_volumetric_fog_energy=.19
		for i in 12:
			var x=(i-5.5)*1.6
			var prev=floor_below(Vector3(x,0,side*18.5))
			for j in 5:
				var central=abs(x)<1.6 and j<2 and side<0
				var kind="lift" if central else "wall"
				var s=section(kind,Vector3(x,.8+j*1.6,side*19.17),Vector3(1.6,1.6,.44),9. if central else 5.,Vector3(0,PI if side>0 else 0.,0))
				depend(s,[prev])
				prev=s.id
				if central: part(s,Vector3.ZERO,Vector3(1.59,1.59,.435),"bronze")
				else: clad_wall(s,"marble")
				if central:
					doors.append(s.id)
					for k in 10: part(s,Vector3((k-4.5)*.157,0,.221),Vector3(.017,1.6,.009),"iron")
					part(s,Vector3(-sign(x)*.763,0,.225),Vector3(.016,1.6,.012),"amber")
				elif abs(x)>3.2:
					for k in [-1,1]:
						part(s,Vector3(k*.72,0,.24),Vector3(.042,1.6,.08),"bronze")
					if i in [1,3,8,10]:
						part(s,Vector3(0,0,.27),Vector3(.165,1.6,.104),"lamp")
						if j==2: lamp(s,Vector3(0,.1,1.04),wall_color,3.8*theme_energy(),6.)
				elif abs(x)>1.6:
					for k in 8: part(s,Vector3((k-3.5)*.172,0,.28),Vector3(.08,1.6,.19),"slate")
					part(s,Vector3(-sign(x)*.676,0,.376),Vector3(.067,1.6,.052),"amber")
					if j==1: lamp(s,Vector3(0,.1,.79),Color("ffb55c"),2.4,4.)
				if i==5 and j==2:
					sign_at(s,"A U R E L I A",Vector3(-side*.8,.21,.25),.42)
					sign_at(s,"↓    0 9    ↓" if side<0 else "MAP_ATRIUM",Vector3(-side*.8,-.35,.25),.24)
					part(s,Vector3(-side*.8,-.69,.29),Vector3(3.53,.042,.093),"amber")
					lamp(s,Vector3(-side*.8,-.78,.92),Color("ffd098"),3.,6.)
				if i==5 and j==3: sign_at(s,"IX",Vector3(-side*.8,.27,.25),1.25)
				if j==0 and not central: part(s,Vector3(0,-.62,.24),Vector3(1.6,.26,.13),"bronze")

var columns = {}
func structure():
	for side in [-1,1]:
		for row in 4:
			var x=4.8*side
			var z=(row-1.5)*6.4
			var prev=floor_below(Vector3(x+.26,0,z+.26))
			for j in 5:
				var p=Vector3(x,.8+1.6*j,z)
				var s=section("pillar",p,Vector3(1.42,1.6,1.42),6.)
				depend(s,[prev])
				prev=s.id
				part(s,Vector3.ZERO,Vector3(1.315,1.587,1.315),"concrete_side")
				for face in 4:
					var spin=Vector3(0,face*PI/2,0)
					var b=Basis.from_euler(spin)
					part(s,b*Vector3(0,0,.656),Vector3(1.304,1.587,.058),"onyx",spin)
					for side_trim in [-1,1]:
						part(s,b*Vector3(.567*side_trim,0,.666),Vector3(.028,1.6,.048),"bronze",spin)
						part(s,b*Vector3(.464*side_trim,0,.666),Vector3(.019,1.6,.025),"bronze",spin)
					part(s,b*Vector3(.654,0,.654),Vector3(.1,1.6,.1),"slate",Vector3(0,PI*.25,0))
					if j==1:
						var first=s.parts.size()
						part(s,b*Vector3(0,.5,.729),Vector3(.148,.59,.117),"bronze",spin)
						part(s,b*Vector3(0,.55,.796),Vector3(.079,.48,.044),"amber",spin)
						for ring in [-1,1]:
							part(s,b*Vector3(0,.55+ring*.192,.803),Vector3(.11,.027,.063),"bronze",spin)
						part(s,b*Vector3(0,.23,.736),Vector3(.23,.054,.21),"iron",spin)
						fittings.casing(s,first)
				if j==1:
					lamp(s,Vector3(-side*1.,.6,0),Color("ffe5ad"),.8,3.22)
					sign_at(s,"0 %d"%(row+1),Vector3(0,-.22,.697),.23)
				if j==0 or j==4:
					for tier in 5:
						var w = 1.82-tier*.088
						var yy = (.72-tier*.131)*(1 if j==4 else -1)
						part(s,Vector3(0,yy,0),Vector3(w,.133,w),"onyx" if tier%2==0 else "bronze")
					part(s,Vector3(0,.57 if j==4 else -.57,0),Vector3(1.747,.028,1.747),"lamp")
				else:
					part(s,Vector3(0,-.793,0),Vector3(1.331,.014,1.331),"bronze")
			columns[Vector2i(side,row)] = prev

func roof():
	for i in 6:
		for j in 12:
			var p=Vector3((i-2.5)*3.2,8.16,(j-5.5)*3.2)
			var s=section("roof",p,Vector3(3.2,.38,3.2),5.)
			depend(s,[columns[Vector2i(int(sign(p.x)),clampi(int(j/3),0,3))]])
			part(s,Vector3.ZERO,Vector3(3.185,.31,3.185),"coal")
			part(s,Vector3(0,-.21,0),Vector3(2.94,.101,2.88),"slate")
			part(s,Vector3(0,-.26,1.491),Vector3(3.2,.37,.185),"bronze")
			part(s,Vector3(0,-.39,1.491),Vector3(3.2,.185,.217),"onyx")
			for k in [-1,1]:
				part(s,Vector3(1.47*k,-.279,0),Vector3(.138,.37,3.2),"marble")
				part(s,Vector3(1.38*k,-.462,0),Vector3(.037,.045,3.16),"bronze")
			if i in [2,3,0,5]:
				part(s,Vector3(0,-.269,0),Vector3(2.52,.04,2.57),"opal")
				for k in range(-4,5): part(s,Vector3(k*.311,-.338,0),Vector3(.047,.116,2.65),"iron")
				for k in [-1,1]:
					part(s,Vector3(0,-.326,1.28*k),Vector3(2.6,.14,.12),"bronze")
				if i in [2,3] and j%2==i-2:
					lamp(s,Vector3(0,-.83,0),high_color,theme_energy()*(19.5 if j%3!=1 else 11.),11.25,true,38.)
					fixtures.back()[0].set_meta("luminous_area",Vector2(2.52,2.57))
			else:
				for k in range(-5,6): part(s,Vector3(k*.24,-.35,0),Vector3(.112,.19,3.2),"iron")
				for k in [-1,1]: part(s,Vector3(1.25*k,-.48,0),Vector3(.058,.034,3.2),"amber")

func eclipse():
	pendant.mount(self)
	for ring in 2:
		var frame=Basis(Vector3.UP,.38 if ring==0 else -.4)*Basis(Vector3.RIGHT,.29 if ring==0 else -.68)
		var r=2.24 if ring==0 else 1.79
		for i in 36:
			if i in [6,24]: continue
			var t=TAU*i/36.
			var rot=frame*Basis(Vector3.BACK,t)
			var p=Vector3(0,5.22,0)+rot*Vector3(0,r,0)
			var size=Vector3(TAU*r/36.,.154,.218)
			var s=section("halo",p,size,1.,rot.get_euler())
			part(s,Vector3.ZERO,size,"bronze")
			part(s,Vector3(0,0,.112),Vector3(size.x*.96,.058,.012),"amber")
			part(s,Vector3(0,-.082,0),Vector3(size.x,.021,.181),"amber")
			part(s,Vector3(0,0,-.112),Vector3(size.x*.96,.057,.012),"amber")
			if i%9==0 and ring==0: lamp(s,Vector3(0,-.35,0),Color("ffde90"),1.6,4.6)
			if i==0: pendant.suspend(self,s)
			pendant.register(s,ring,i)

func furnish():
	for side in [-1,1]:
		for z in [-12.8,-6.4,0.,6.4,12.8]:
			var p=Vector3(7.*side,.518,z)
			var s=section("desk",p,Vector3(1.37,1.04,3.8),4.)
			part(s,Vector3.ZERO,Vector3(1.21,.86,3.62),"marble")
			for k in [-1,1]:
				part(s,Vector3(0,k*.449,0),Vector3(1.34,.067,3.76),"bronze")
				part(s,Vector3(0,k*.5,0),Vector3(1.387,.06,3.82),"onyx")
			depend(s,[floor_below(p)])
			for off in [-1.,1.]:
				var f=pane(p+Vector3(0,1.38,off),1.96,1.697,PI*.5)
				depend(f,[s.id])

				for k in [-1,1]:
					part(f,Vector3(k*.958,0,0),Vector3(.036,1.697,.122),"bronze")
				for k in range(3): part(f,Vector3(0,-.05+k*.04,0),Vector3(1.93,.013,.1),"alloy")
		for z in [12.93,-13.7]:
			var p=Vector3(side*3.48,.615,z)
			var s=section("desk",p,Vector3(2.84,1.23,1.29),4.)
			depend(s,[floor_below(p)])
			part(s,Vector3.ZERO,Vector3(2.73,1.15,1.21),"onyx")
			part(s,Vector3(0,.554,0),Vector3(2.87,.122,1.35),"onyx")
			for rail in range(-13,14):
				if abs(rail)>7:
					part(s,Vector3(rail*.099,-.016,.624),Vector3(.048,.782,.038),"bronze")
			for band in [-1,1]:
				part(s,Vector3(0,.255*band,.609),Vector3(1.38,.014,.025),"bronze")
			for leaf in 6:
				part(s,Vector3(-.2+.013*leaf,.622+.008*leaf,.061),Vector3(.294,.008,.36),"limestone",Vector3(0,.04*leaf,0))
			part(s,Vector3(0,.417,0),Vector3(2.78,.036,1.25),"amber")
			part(s,Vector3(0,-.5,0),Vector3(2.76,.18,1.26),"bronze")
			sign_at(s,"A U R E L I A",Vector3(0,-.008,.61),.138)
			for k in [-1,1]:
				var t=section("light",p+Vector3(k*.95,.876,0),Vector3(.54,.51,.24),1.)
				t.mount=s.id
				t.cover="opal"
				depend(t,[s.id])
				part(t,Vector3(0,-.238,0),Vector3(.271,.044,.219),"onyx")
				part(t,Vector3(0,-.206,0),Vector3(.207,.024,.173),"bronze")
				part(t,Vector3(0,-.052,-.044),Vector3(.026,.314,.026),"bronze")
				part(t,Vector3(0,.096,-.043),Vector3(.476,.018,.025),"bronze")
				for tip in [-1,1]:
					part(t,Vector3(tip*.232,.155,-.027),Vector3(.019,.121,.026),"bronze")
				for stripe in range(-3,4):
					var a=stripe*.36
					part(t,Vector3(0,.116+.115*cos(a),.11*sin(a)),Vector3(.439,.014,.045),"jade",Vector3(a,0,0))
				part(t,Vector3(0,.141,0),Vector3(.369,.023,.174),"opal")
				lamp(t,Vector3(0,.064,.034),Color("ffeaad"),.59,1.65)
		for row in 4:
			var p=Vector3(side*2.15,1.44,14.4+row*.43)
			var s=pane(p,.41,2.88,PI*.5)
			part(s,Vector3(-.199,0,0),Vector3(.038,2.88,.125),"bronze")
			depend(s,[floor_below(p)])
			if row==0: part(s,Vector3(0,0,.222),Vector3(.044,2.81,.015),"amber")

func attach_ceiling():
	# Panels sit below the structural deck and above the existing lighting.
	stone("soffit","584539" if layout==5 else "191328" if layout==6 else "343b40" if office else ("52605b" if layout==0 else "907e6d"),.66 if office else .46,.17,.12)
	for base in sections.values():
		if base.kind!="roof": continue
		var distance=.22 if layout==0 else .265
		for i in [-1,1]:
			for j in [-1,1]:
				var center=base.p+Vector3(i*.758,-distance,j*.758)
				var s=section("ceiling",center,Vector3(1.508,1.508,.046),2.6,Vector3(PI*.5,0,0))
				s.body.collision_layer=32
				part(s,Vector3.ZERO,s.size,"soffit")
				depend(s,[base.id])
				for a in base.parts:
					if a[0] in ["lamp","frost","opal","amber"] and s.p.distance_to(a[2].origin)<1.36: s.hp=2.2

func drop_panel(s):
	var a=s.parts[0]
	var panel=a[3] if a.size()>3 else {"finish":a[0],"size":s.size,"sides":{},"loose":false}
	if panel.loose: return
	if a.size()==3: panel.node={"mesh":batches[a[0]].mesh}
	else:
		structure_model.faces.rebuild(panel)
		structure_model.faces.dirty.erase(panel.node.get_instance_id())
	panel.loose=true
	dropped_panels+=1
	game.effects.peel(a[2],Vector3.DOWN,panel,5)

var corners=preload("res://src/edges.gd").new()

func surface_hit(result,damage,scatter,style,source,check_edge=false):
	var body=result.collider
	var index=-1
	var owner=body.shape_find_owner(result.shape)
	var collision=body.shape_owner_get_owner(owner)
	if collision and collision.has_meta("panel_index"): index=collision.get_meta("panel_index")
	var id=body.get_meta("section")
	if style=="deep" and sections.has(id) and sections[id].kind=="pillar":
		hit(id,result.position,result.normal,damage,false,style,source,index)
		if not sections.has(id): return true
		return corners.bore(self,sections[id],result.position,result.normal,-source)
	var edge=corners.plan(self,sections[id],result.position,result.normal,-source) if check_edge and sections.has(id) else {}
	if not edge.is_empty():
		style="corner" if style not in ["burst","cleave","deep","heavy"] else style
		if edge.entry>=0: index=edge.entry
	hit(id,result.position,result.normal,damage,scatter,style,source,index)
	if edge.is_empty(): return false
	return corners.apply(self,edge,damage,scatter,source)

func hit(id,pos,normal,damage,scatter=false,fracture_style="",source_dir=Vector3.ZERO,part_index=-1):
	if not sections.has(id): return
	var s=sections[id]
	count_damage(s)
	if s.body.has_user_signal(&"surface_changed"): s.body.emit_signal(&"surface_changed")
	if venue and s.kind=="floor": venue.ripple(self,pos,damage,"impact")
	if s.kind=="fitout":
		fitout.strike(self,s,pos,normal,damage)
		return
	if s.kind=="ceiling":
		var wear=clampf(sqrt(damage/1.54),.42,1.52)*(.19 if scatter else 1.)
		var chip=structure_model.faces.strike(self,s,pos,normal,wear,scatter)
		game.effects.spall(pos,normal,wear,scatter,source_dir,chip)
		game.sound.surface("cement",pos,wear,scatter,clock)
		s.hp-=wear
		if s.hp<=0.: remove_section(id,pos,normal,false)
		return
	if s.kind in ["halo","hanger"]:
		if s.kind=="halo": pendant.disturb(self,s,pos,normal)
		remove_section(id,pos,normal,false)
		return
	if s.has("pane"):
		fittings.contact(self,s,pos,normal)
		if glazing.strike(self,s,pos,normal,damage,scatter):
			release_section(s,false)
		return
	if s.kind in ["desk","frame","lift","trim"]:
		fittings.contact(self,s,pos,normal)
	if s.kind=="trim" and sections.has(s.mount) and sections[s.mount].kind=="lift":
		var door=sections[s.mount]
		if metal.impact(self,door,pos,normal,damage,scatter): remove_section(door.id,pos,normal,false)
		if sections.has(id): remove_section(id,pos,normal,false)
		return
	if s.kind in ["frame","trim","lift"]:
		if metal.impact(self,s,pos,normal,damage,scatter): remove_section(id,pos,normal,false)
		return
	if structure_model.apply_hit(self,s,pos,normal,damage,scatter,fracture_style,source_dir,part_index):
		remove_section(id,pos,normal,false)

func expose_core(s):
	if spa and s.kind in ["pillar","wreck"]: return
	if s.kind in ["pillar","wreck"]: rebar.add_to(self,s)
	elif s.kind in ["bay","wall"]: rebar.add_wall(self,s)

func hide_part(a):
	batches[a[0]].set_instance_transform(a[1],Transform3D(Basis.IDENTITY, Vector3(0,-40,0)))

func remove_section(id,pos,normal,chain):
	if not sections.has(id): return
	var s=sections[id]
	if s.get("failing",false): return
	s.failing=true
	var stack=[]
	# A disconnected upper shaft falls as a single rigid assembly. Only
	# the failed course at the fracture plane breaks into small pieces.
	if s.kind=="pillar":
		for other in sections.values():
			if other.kind!="pillar" or other.p.y<s.p.y: continue
			if abs(other.p.x-s.p.x)>.01 or abs(other.p.z-s.p.z)>.01: continue
			if other.id!=id or chain: stack.append(other)
		stack.sort_custom(func(a,b): return a.p.y<b.p.y)
		if not stack.is_empty():
			game.effects.drop_shaft(stack,s.get("bias",Vector3.ZERO),s.get("severed",false))
			for part_s in stack: release_section(part_s,true)
	if sections.has(id):
		if s.kind=="hanger": pendant.detach(self,pos)
		elif s.kind=="fitout": fitout.release(self,s,pos,normal,chain)
		elif s.kind=="ceiling": drop_panel(s)
		elif s.has("pane"):
			glazing.strike(self,s,pos,normal,1.,false,true)
		elif s.kind=="light":
			fittings.outage(self,s,pos,normal,chain)
		else: game.effects.break_apart(s,pos,normal,chain)
		release_section(s,chain)

func release_section(s,chain,transfer=false):
	if spa and (s.kind=="pillar" or s.get("cover","")=="lagoon" or s.id in spa.water.sources): spa.water.dirty=true
	var id=s.id
	for i in probes.size():
		if abs(probes[i].position.z-s.p.z)<11.: refresh[i]=clock+.18
	for index in s.get("anchors",{}): fittings.loss(self,s,index)
	if venue: venue.lost_section(self,s)
	sections.erase(id)
	pending.erase(id)
	if not transfer:
		destroyed+=1
		count_damage(s)
	for part_data in s.parts: hide_part(part_data)
	for f in fixtures:
		if is_instance_valid(f[0]) and f[0].get_parent()==s.body: f[0].visible=false
	s.body.collision_layer=0
	s.body.queue_free()
	if s.kind=="wreck": game.effects.deposits.cover(s,false)
	if s.kind=="lift" or s.id==cabin.deck: lift_ok=false
	if s.kind=="pillar": pillar_count+=1
	if s.kind=="roof": roof_loss+=1
	if s.kind=="floor":
		if fitout: fitout.clear_tile(id)
		game.effects.deposits.lose_tile(id)
		floor_ids.erase(Vector2i(floori(s.p.x/1.6),floori(s.p.z/1.6)))
	if not transfer: game.ruined(s,chain)
	for child in dependents.get(id,[]):
		if not sections.has(child) or pending.has(child): continue
		if not structure_model.supported(self,child):
			if sections[child].kind in ["light","trim"]:
				remove_section(child,sections[child].body.position,normal_for_fitting(s),true)
				continue
			var deck=sections[child].kind=="roof"
			pending[child]=clock+(randf_range(.46,.79) if deck else randf_range(.16,.33))

func normal_for_fitting(host):
	if host.kind=="roof": return Vector3.DOWN
	if host.kind=="bay": return host.body.basis.z
	return (-host.p*Vector3(1.,0.,1.)).normalized()

func tick(dt,opened):
	clock+=dt
	if spa: spa.water.tick(self,dt)
	if fitout: fitout.tick(self,dt)
	bounce.tick()
	pendant.integrate(self,dt)
	structure_model.faces.flush()
	if not refresh.is_empty() and clock-last_refresh>.64 and game.quality>0:
		for i in refresh.keys():
			if refresh[i]<=clock:
				probes[i].position.x=-probes[i].position.x
				refresh.erase(i)
				last_refresh=clock
				break
	var work=0
	for id in pending.keys():
		if pending[id]<=clock and sections.has(id):
			remove_section(id,sections[id].p,Vector3.DOWN,true)
			work+=1
			if work>=3: break
	var target=1. if opened else 0.
	if lift_ok and open_amount!=target:
		open_amount=move_toward(open_amount,target,dt*.88)
		for id in doors:
			if not sections.has(id): continue
			var s=sections[id]
			var off=Vector3(sign(s.p.x)*open_amount*1.52,0,0)
			for child in [id]+s.get("fittings",[]):
				if not sections.has(child): continue
				var unit=sections[child]
				unit.body.position=unit.p+off
				for a in unit.parts:
					if unit.has("metal") and a in unit.metal.get("moved",unit.parts): continue
					if a.size()==3: batches[a[0]].set_instance_transform(a[1],a[2].translated(off))
	if theme==2:
		var pulse=.84+.16*cos(clock*2.7)
		materials.lamp.emission_energy_multiplier=pulse
		for i in fixtures.size():
			var f=fixtures[i]
			if is_instance_valid(f[0]) and f[0].visible:
				var flicker=.12 if f[2] and sin(clock*18.+i)*sin(clock*2.8)>.69 else 1.
				f[0].light_energy=f[1]*pulse*flicker

func set_quality(level):
	for probe in probes:
		probe.visible=level>0
		probe.intensity=.84 if level>=3 else .71
	for i in fixtures.size():
		var fixture=fixtures[i]
		if is_instance_valid(fixture[0]):
			fixture[0].shadow_enabled=fixture[2] and (level>=2 or (level==1 and i%2==0))

	# A beam without a shadow map would leak through the pillars.
	for beam in transoms:
		if is_instance_valid(beam): beam.visible=level>=2 and beam.light_energy>0.

func reflection_volumes():
	for bay in [-1,0,1]:
		var probe=ReflectionProbe.new()
		probe.position=Vector3(.035,3.55,bay*12.6)
		probe.size=Vector3(19.2,9.,15.4)
		probe.box_projection=true
		probe.interior=true
		probe.cull_mask=1
		probe.intensity=.71
		probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
		probe.max_distance=28.
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		add_child(probe)
		probes.append(probe)

func beveled_box():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirs=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for axis in 3:
		for side in [-1.,1.]:
			var normal=dirs[axis]*side
			var right=dirs[(axis+1)%3]
			var up=normal.cross(right)
			var steps=[-.5,-.491,.491,.5]
			for i in 3:
				for j in 3:
					for idx in [0,2,1,1,2,3]:
						var p=normal*.5+right*steps[i+idx%2]+up*steps[j+int(idx/2)]
						var core=p.clampf(-.491,.491)
						var n=(p-core).normalized()
						st.set_normal(n)
						st.add_vertex(core+n*.009)
	st.index()
	return st.commit()

# Lobby study. The grid retains the same physical spans as the atrium.
func lobby():
	stone("granite","557065" if theme!=3 else "455553",.248,.12,0.)
	stone("grey","b2ceb7",.38,.05,0.)
	surface("lacquer","102822",.43,.197)
	stone("smoked","163932",.24,.39,.04)
	surface("button","bbf8cb",.4,.34,1.)
	surface("exit","008359",.25,.25,.71)
	surface("frost",high_color,.0,.35,theme_energy()*(.61 if theme==3 else 1.76))
	surface("window",Color("d4eef5") if theme==0 else high_color,.0,.46,theme_energy()*.96)
	for side in [-1,1]:
		for i in 12:
			var z=(i-5.5)*3.2
			var prev=floor_below(Vector3(side*9.15,0,z+.41))
			for j in 5:
				var p=Vector3(side*9.57,.8+j*1.6,z)
				var s=section("bay",p,Vector3(3.2,1.6,.42),4.8,Vector3(0,-side*PI/2,0))
				depend(s,[prev])
				prev=s.id
				# Separate the facing from the recessed concrete throughout the bay.
				part(s,Vector3(0,0,-.061),Vector3(3.189,1.59,.288),"concrete_side")
				var dark_bay=(i%3!=0)
				if dark_bay and j<=1:
					for half in [-1,1]:
						part(s,Vector3(half*.735,0,.218),Vector3(1.465,1.59,.058),"smoked")
					for edge in [-1,1]:
						part(s,Vector3(1.48*edge,0,.297),Vector3(.059,1.6,.17),"alloy")
						part(s,Vector3(1.55*edge,0,.363),Vector3(.107,1.592,.281),"grey")
					part(s,Vector3(0,0,.25),Vector3(.014,1.6,.024),"iron")
				if j in [0,1] and not dark_bay:
					for k in [-1,1]:
						part(s,Vector3(.797*k,0,.24),Vector3(1.581,1.589,.082),"granite")
					if j==1:
						part(s,Vector3(0,.27,.39),Vector3(.31,.52,.24),"iron")
						part(s,Vector3(0,.34,.525),Vector3(.12,.085,.023),"button")
				if j>=2 and not dark_bay:
					for half in [-1,1]:
						part(s,Vector3(half*.797,0,.176),Vector3(1.586,1.589,.058),"granite")
				if j==0:part(s,Vector3(0,-.674,.294),Vector3(3.2,.245,.15),"onyx")
				if j==2:
					part(s,Vector3(0,-.638,.399),Vector3(3.2,.27,.41),"grey")
					part(s,Vector3(0,-.431,.321),Vector3(3.2,.149,.22),"iron")
					part(s,Vector3(0,-.28,.372),Vector3(3.2,.158,.32),"granite")
					if dark_bay:
						part(s,Vector3(0,-.787,.41),Vector3(2.47,.05,.106),"lamp")
						lamp(s,Vector3(0,-.94,.621),wall_color,theme_energy()*1.14,3.54)
				if j>=2 and dark_bay:
					var f=.32 if j==2 else 0.
					for half in [-1,1]:
						part(s,Vector3(half*.732,f,.213),Vector3(1.458,1.58-2.*f,.058),"smoked")
					for k in [-1,0,1]:
						part(s,Vector3(k*1.46,0,.271),Vector3(.06,1.599,.11),"slate")
					part(s,Vector3(0,.768,.269),Vector3(3.16,.045,.112),"slate")
					part(s,Vector3(0,-.072,.272),Vector3(2.94,.014,.025),"alloy")
				if j==3:
					var first=s.parts.size()
					part(s,Vector3(0,.204,.36),Vector3(1.52,.46,.184),"iron")
					part(s,Vector3(0,.207,.463),Vector3(1.421,.353,.054),"frost")
					for x in [-.57,-.19,.19,.57]: part(s,Vector3(x,.202,.496),Vector3(.021,.4,.03),"slate")
					fittings.casing(s,first)
					lamp(s,Vector3(0,.13,1.07),wall_color,theme_energy()*(1.55 if theme==0 else 2.2),6.52)
					if i%2==1:
						var power=(32. if side==1 else 10.) if theme==0 else 12.7
						lamp(s,Vector3(0,.12,.713),wall_color,theme_energy()*power,12.,true,43.)
						var project=s.body.get_child(-1)
						project.rotation=Vector3(-.72,PI-.12*side,0.)
						project.light_size=.47
						project.light_volumetric_fog_energy=.42
						if theme==0:
							# Rake the front of the stone courses from the right.
							project.look_at(Vector3(-.4,.15,z-4.1))
							project.light_color=Color("dfede6") if side==1 else Color("b0d7df")
							project.spot_angle=41.
							project.spot_attenuation=2.15
							project.spot_range=15.
							project.light_specular=.115
							project.light_size=.34
							project.light_volumetric_fog_energy=.22
		for i in 12:
			var x=(i-5.5)*1.6
			var prev=floor_below(Vector3(x,0,side*18.5))
			for j in 5:
				var central=abs(x)<1.6 and j<2 and side<0
				var s=section("lift" if central else "wall",Vector3(x,.8+j*1.6,side*19.17),Vector3(1.6,1.6,.44),9. if central else 4.7,Vector3(0,PI if side>0 else 0.,0))
				depend(s,[prev])
				prev=s.id
				var window=(abs(x)<1.6 or abs(x)>6.4 and abs(x)<8.) and j>=2
				if central: part(s,Vector3.ZERO,Vector3(1.592,1.593,.433),"lacquer")
				elif abs(x)>1.59 and abs(x)<3.05:
					part(s,Vector3(0,0,.196),Vector3(1.556,1.59,.829),"concrete_side")
					part(s,Vector3(0,0,.652),Vector3(1.556,1.59,.07),"granite")
					for side_trim in [-1,1]:
						part(s,Vector3(.794*side_trim,0,.401),Vector3(.441,1.59,.032),"granite",Vector3(0,side_trim*PI*.5,0))
					structure_model.faces.masonry.split(s)
				else: clad_wall(s,"granite")
				if window:
					part(s,Vector3(0,0,.245),Vector3(1.56,1.571,.036),"window")
					for k in [-1,0,1]:
						part(s,Vector3(k*.781,0,.284),Vector3(.024,1.6,.064),"iron")
					for k in [-1,1]:
						part(s,Vector3(0,k*.785,.284),Vector3(1.6,.029,.064),"iron")
					if j==3: lamp(s,Vector3(0,0,1.6),high_color,theme_energy()*2.1,6.52)
					if j==4 and i==5:
						var aim=Vector3(side*.54,.42,side*4.85)
						if theme==0: aim=Vector3(-3.55*side,.58,side*4.85)
						transom(s,Vector3(-side*.79,-.08,.46),aim)
				elif central:
					doors.append(s.id)
					part(s,Vector3(0,0,.241),Vector3(1.548,1.599,.055),"slate")
					part(s,Vector3(-sign(x)*.769,0,.271),Vector3(.024,1.6,.021),"alloy")
					part(s,Vector3(sign(x)*.747,0,.295),Vector3(.074,1.6,.086),"alloy")
					if j==1:
						part(s,Vector3(0,.635,.289),Vector3(1.6,.23,.091),"iron")
						part(s,Vector3(0,.621,.339),Vector3(1.6,.079,.023),"lamp")
				elif j==0:part(s,Vector3(0,-.675,.251),Vector3(1.6,.239,.102),"onyx")
				if j==2 and i==5:
					var center=-side*.8
					part(s,Vector3(center,-.599,.41),Vector3(1.17,.399,.093),"exit")
					sign_at(s,"SIGN_LIFT" if side<0 else "SIGN_EXIT",Vector3(center,-.608,.46),.237,Color.WHITE)
					lamp(s,Vector3(center,-.937,1.53),wall_color,theme_energy()*2.3,5.)
				if abs(x)>1.59 and abs(x)<3.05:
					if j==1 and side<0:
						part(s,Vector3(-.41*sign(x),-.486,.7),Vector3(.17,.51,.038),"iron")
						part(s,Vector3(-.41*sign(x),-.498,.724),Vector3(.078,.08,.019),"button")
		for row in 8:
			var p=Vector3(5.52*side,0.,(row-2.5)*4.8) if row<6 else Vector3(2.345*side,0.,12. if row==7 else -12.)
			var prev=floor_below(p+Vector3(.26,0,.26))
			for j in 5:
				var s=section("pillar",p+Vector3.UP*(.8+1.6*j),Vector3(1.83,1.6,1.83),6.)
				depend(s,[prev])
				prev=s.id
				part(s,Vector3.ZERO,Vector3(1.716,1.591,1.716),"concrete_side")
				for k in 4:
					var spin=Vector3(0,k*PI*.5,0)
					var b=Basis.from_euler(spin)
					for tile in [-1,1]:
						part(s,b*Vector3(tile*.452,0,.886),Vector3(.894,1.59,.058),"granite",spin)
					part(s,b*Vector3(0,-.797,.883),Vector3(1.8,.009,.041),"coal",spin)
				if j==0:
					part(s,Vector3(0,-.742,0),Vector3(1.859,.112,1.859),"onyx")
				if j==4:
					part(s,Vector3(0,.608,0),Vector3(1.923,.374,1.923),"granite")
			columns[Vector2i(side,row)]=prev
		waiting_area(side)
		for end in [-1,1]:
			var prev=floor_below(Vector3(6.*side,0,16.3*end))
			for j in 5:
				var s=section("wall",Vector3(6.76*side,.8+1.6*j,16.21*end),Vector3(5.61,1.6,.38),5.)
				depend(s,[prev])
				prev=s.id
				part(s,Vector3.ZERO,Vector3(5.60,1.594,.248),"concrete_side")
				for j_face in [-1,1]:
					for col in 4:
						part(s,Vector3((col-1.5)*1.4,0,.157*j_face),Vector3(1.394,1.59,.06),"granite",Vector3(0,PI if j_face<0 else 0.,0))
				for k in [-1,1]:
					part(s,Vector3(k*1.181,0,-.196*end),Vector3(.028,1.598,.028),"iron")
				if j in [1,2,3]:
					part(s,Vector3(0,0,-.205*end),Vector3(2.21,1.598,.043),"lacquer")
					part(s,Vector3(0,0,-.228*end),Vector3(.03,1.598,.031),"slate")
				if j==3:
					part(s,Vector3(0,.52,-.274*end),Vector3(2.18,.147,.124),"lamp")
					lamp(s,Vector3(0,.43,-1.23*end),wall_color,theme_energy()*5.,7.14)
		for row in [-1,1]:
			var pos=Vector3(side*3.989,0.,row*17.65)
			var prev=floor_below(pos)
			for j in 5:
				var s=section("wall",pos+Vector3.UP*(.8+1.6*j),Vector3(.41,1.6,2.994),4.)
				depend(s,[prev])
				prev=s.id
				part(s,Vector3.ZERO,Vector3(.282,1.585,2.983),"concrete_side")
				for j_face in [-1,1]:
					for col in [-1,1]:
						part(s,Vector3(.173*j_face,0,.744*col),Vector3(1.482,1.585,.058),"grey",Vector3(0,j_face*PI*.5,0))
				if j>=2:
					part(s,Vector3(-side*.215,0,0),Vector3(.028,1.533,2.93),"frost")
					for strip in range(-2,3):
						part(s,Vector3(-side*.242,0,.535*strip),Vector3(.03,1.564,.031),"slate")
	for i in 6:
		for j in 12:
			var p=Vector3((i-2.5)*3.2,8.16,(j-5.5)*3.2)
			var s=section("roof",p,Vector3(3.2,.38,3.2),5.)
			var row=clampi(roundi(p.z/4.8+2.5),0,5)
			if abs(p.x)<2. and abs(p.z)>10.: row=6 if p.z<0 else 7
			depend(s,[columns[Vector2i(int(sign(p.x)),row)]])
			part(s,Vector3.ZERO,Vector3(3.19,.32,3.19),"slate")
			part(s,Vector3(0,-.173,0),Vector3(3.03,.024,3.04),"lacquer")
			for k in [-1,1]:
				part(s,Vector3(1.532*k,-.243,0),Vector3(.109,.201,3.19),"iron")
				part(s,Vector3(0,-.241,k*1.545),Vector3(3.19,.191,.107),"iron")
			if i in [2,3]:
				var sx=-sign(p.x)
				part(s,Vector3(sx*.784,-.258,0),Vector3(1.48,.152,2.973),"iron")
				part(s,Vector3(sx*.784,-.347,0),Vector3(1.326,.048,2.84),"frost")
				for b in [-1,0,1]:
					part(s,Vector3(sx*.784,-.375,b*.947),Vector3(1.372,.031,.042),"slate")
				if j%2==i-2:
					lamp(s,Vector3(sx*.93,-.9,0),high_color,theme_energy()*(18. if j%3!=1 else 7.6),11.2,true,36.)
					var light=s.body.get_child(-1)
					light.set_meta("luminous_area",Vector2(1.326,2.84))
					light.rotation=Vector3(-1.48,.67*sign(p.x),0)
					light.light_volumetric_fog_energy=.21
					lamp(s,Vector3(sx*.784,-.68,0),high_color,theme_energy()*.86,3.8)
			elif i in [0,5]:
				part(s,Vector3(0,-.265,0),Vector3(.43,.079,2.4),"lamp")

func waiting_area(side):
	for z in [-12.85,-6.4,0.,6.4,12.85]:
		for j in [-1,0,1]:
			var p=Vector3(side*8.15,.447,z+j*.791)
			var s=section("seat",p,Vector3(.793,.899,.768),1.6,Vector3(0,-side*PI/2,0))
			depend(s,[floor_below(p)])
			part(s,Vector3(0,-.014,0),Vector3(.711,.118,.63),"lacquer")
			part(s,Vector3(0,.233,-.317),Vector3(.704,.473,.09),"lacquer",Vector3(-.17,0,0))
			for k in [-1,1]:
				part(s,Vector3(k*.338,-.267,.257),Vector3(.039,.378,.037),"alloy")
				part(s,Vector3(k*.338,-.19,-.275),Vector3(.038,.546,.039),"alloy")
				part(s,Vector3(k*.338,-.424,0),Vector3(.038,.035,.568),"alloy")
				part(s,Vector3(k*.344,.128,.021),Vector3(.05,.037,.532),"iron")
				part(s,Vector3(k*.341,.077,.263),Vector3(.039,.141,.032),"alloy")
	for z in [14.13,-14.13]:
		var p=Vector3(side*3.48,.585,z)
		var s=section("desk",p,Vector3(2.84,1.17,1.23),4.)
		depend(s,[floor_below(p)])
		part(s,Vector3.ZERO,Vector3(2.732,1.124,1.12),"slate")
		part(s,Vector3(0,.542,0),Vector3(2.84,.086,1.225),"alloy")
		for k in [-1,1]:
			part(s,Vector3(0,-.086,k*.561),Vector3(2.616,.747,.048),"lacquer")
			part(s,Vector3(0,-.111,k*.59),Vector3(2.756,.087,.033),"alloy")
			part(s,Vector3(.962*k,0,0),Vector3(.06,1.125,1.19),"alloy")
		for k in [-1,1]:
			var t=section("glass",p+Vector3(k*.835,.86,.007),Vector3(.541,.554,.501),1.)
			depend(t,[s.id])
			part(t,Vector3(0,-.238,.01),Vector3(.441,.079,.37),"iron")
			part(t,Vector3(0,.044,0),Vector3(.558,.46,.44),"slate")
			part(t,Vector3(0,.053,.224),Vector3(.488,.357,.026),"lacquer")
			for scan in 8:
				part(t,Vector3(-.043,.171-scan*.032,.242),Vector3(.312-fmod(scan*.07,.156),.005,.009),"button")
			for slot in 9:
				part(t,Vector3(0,.178-.024*slot,-.223),Vector3(.38,.009,.007),"iron")
		for n in 5:
			part(s,Vector3(-.17+n*.039,.592+.008*n,.018),Vector3(.21,.006,.292),"limestone",Vector3(0,.07*n,0))
	var gate=section("frame",Vector3(side*1.84,1.213,15.32),Vector3(.166,2.426,.572),3.)
	depend(gate,[floor_below(gate.p)])
	part(gate,Vector3.ZERO,gate.size,"iron")
	part(gate,Vector3(0,0,.284),Vector3(.113,2.377,.028),"alloy")
	part(gate,Vector3(0,.822,.305),Vector3(.04,.137,.018),"button")
	var lintel=section("frame",Vector3(.961*side,2.526,15.32),Vector3(1.919,.207,.587),2.)
	depend(lintel,[gate.id])
	part(lintel,Vector3.ZERO,lintel.size,"slate")
	part(lintel,Vector3(0,-.106,0),Vector3(1.45,.036,.145),"lamp")
	if side==1:
		var middle=section("frame",Vector3(0,1.213,15.32),Vector3(.174,2.426,.572),2.6)
		depend(middle,[floor_below(middle.p)])
		part(middle,Vector3.ZERO,middle.size,"iron")
		part(middle,Vector3(0,0,.286),Vector3(.131,2.378,.035),"alloy")
		for i in [-1,1]: part(middle,Vector3(i*.047,.876,.31),Vector3(.024,.125,.02),"button")
		pane(Vector3(0.,1.06,14.31),1.42,1.98,PI*.5)
	for i in 2:
		var cx=side*(2.43+i*1.04)
		var center=Vector3(cx,1.017,15.503)
		var window=pane(center,1.013,1.872,0.)
		var stanchion=section("frame",center+Vector3(side*.519,-.013,0),Vector3(.042,2.01,.082),1.)
		depend(stanchion,[floor_below(stanchion.p)])
		part(stanchion,Vector3.ZERO,stanchion.size,"alloy")
		part(stanchion,Vector3(0,-.931,0),Vector3(.164,.139,.177),"iron")
		depend(window,[stanchion.id,gate.id])
	pane(Vector3(1.864*side,.803,16.528),1.768,1.468,PI*.5)
	pane(Vector3(1.864*side,.803,14.3),1.434,1.468,PI*.5)

func pane(center,width,height,yaw):
	var s=section("glass",center,Vector3(width,height,.018),1.,Vector3(0.,yaw,0.))
	s.pane=true
	part(s,Vector3.ZERO,s.size,"pane")
	depend(s,[floor_below(s.p)])
	return s
