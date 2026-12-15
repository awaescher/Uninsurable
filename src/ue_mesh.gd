extends RefCounted
## Static surface and material records shared by regular and instanced meshes.
## These shaders generate their shape from shader time or sample the screen.
## Their unshaded proxy geometry is not the visible effect.
const PROXIES=["arc","bath_fall","bath_sheet","bath_spray","contact_drops","contact_mist",
	"downpour","flare","fog","grit","lens","motes","powder",
	"powder_grains","probe_trace","rolling_dust","silt","slivers","stage_haze",
	"stone_haze","vent","wake"]

static func shader_name(mat:ShaderMaterial)->String:
	return mat.shader.resource_path.get_file().get_basename() if mat.shader else ""

static func omit(mat:Material)->bool:
	return mat is ShaderMaterial and shader_name(mat) in PROXIES

static func define(buf:StreamPeerBuffer,id:int,mesh:Mesh,i:int)->bool:
	if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES: return false
	var arrays=mesh.surface_get_arrays(i)
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX]==null: return false
	var n=arrays[Mesh.ARRAY_VERTEX].size()
	var indices=arrays[Mesh.ARRAY_INDEX]
	var tri=indices.size() if indices!=null else 0
	if not n or (tri if tri else n)%3: return false
	var fields=[Mesh.ARRAY_VERTEX]
	var flags=0
	for field in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR]:
		if arrays[field]==null or arrays[field].size()!=n: continue
		fields.append(field)
		match field:
			Mesh.ARRAY_NORMAL: flags|=1
			Mesh.ARRAY_TEX_UV: flags|=2
			Mesh.ARRAY_TEX_UV2: flags|=16
			Mesh.ARRAY_COLOR: flags|=4
	var bones=arrays[Mesh.ARRAY_BONES]
	var weights=arrays[Mesh.ARRAY_WEIGHTS]
	if bones!=null and weights!=null and bones.size()==4*n and weights.size()==4*n:
		flags|=8
		fields.append(Mesh.ARRAY_BONES)
		fields.append(Mesh.ARRAY_WEIGHTS)
	if tri: fields.append(Mesh.ARRAY_INDEX)
	buf.put_u8(1)
	buf.put_u32(id)
	buf.put_u32(n)
	buf.put_u32(tri)
	buf.put_u32(flags)
	for field in fields:
		buf.put_data(arrays[field].to_byte_array())
	return true

static func describe(buf:StreamPeerBuffer,mesh:Mesh,mat:Material,key:String,flags:int,node=null):
	var tint=Color.WHITE
	var roughness=.56
	var metallic=0.
	var emission=0.
	var stone_origin=Vector4.ZERO
	if mat is BaseMaterial3D:
		if key.is_empty(): key=mat.resource_name
		if mat.vertex_color_use_as_albedo and mat.metallic>.45: key="painted_metal"
		tint=mat.albedo_color
		roughness=mat.roughness
		metallic=mat.metallic
		if mat.emission_enabled:
			emission=mat.emission_energy_multiplier
			if mat.emission.get_luminance()>0.: tint=Color(mat.emission,tint.a)
		if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: flags|=2
		if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED: flags|=4
		if mat.cull_mode==BaseMaterial3D.CULL_DISABLED: flags|=8
	elif mat is ShaderMaterial:
		var shader=shader_name(mat)
		if key.is_empty(): key=shader
		if shader in ["skin","pane","rubble","bent","leaf","mirror_tiles","folio_fabric","folio_leaf","folio_reeds"]:
			flags|=8
		match shader:
			"skin":
				key="portraits" if "portrait_" in mesh.resource_path else "skin"
				tint=parameter(mat,"complexion")
			"onyx":
				tint=parameter(mat,"tint")
				roughness=mat.get_shader_parameter("polish")
				metallic=mat.get_shader_parameter("metal")
				# A promoted tile and its loose pieces retain the same texture
				# origin as the original instance, even as the bodies move.
				if node is MeshInstance3D:
					var anchor=node.get_instance_shader_parameter("stone_origin")
					if anchor is Vector4 and anchor.w>.5:
						stone_origin=anchor
						flags|=32
			"mark":
				key="red_mark" if mat.get_shader_parameter("red") else "mark"
				tint=Color("430610") if key=="red_mark" else Color("767871")
				flags|=2|8|16
			"pane","canopy":
				if shader=="canopy": key="glass"
				elif mat.get_shader_parameter("studio"): key="studio_pane"
				tint=Color(.74,.9,.95,.18)
				roughness=.08
				flags|=2|8
			"rubble":
				key="gravel"
				tint=Color("aba9a0")
				roughness=.88
			"bath_water":
				tint=Color(.07,.49,.59,.65)
				roughness=.09
				flags|=2|8
			"bent":
				tint=parameter(mat,"paint")
				var ribbed=mat.get_shader_parameter("ribbed")
				metallic=.74 if ribbed else .43
				roughness=.285 if ribbed else .43
			"folio_fabric":
				tint=parameter(mat,"dye")
			"glove","finish","rosewood":
				# Camera art has a sewn/projected UV0 and an offline visibility
				# and edge-polish bake in UV1. Never select a room texture here.
				tint=parameter(mat,"pigment")
				roughness=mat.get_shader_parameter("finish_roughness")
				if shader=="glove":
					key="tailoring" if mat.get_shader_parameter("weave") else "nappa"
				elif shader=="rosewood":
					key="oiled"
				else:
					key="enamel"
					metallic=mat.get_shader_parameter("metal")
					if mat.get_shader_parameter("chrome"):
						tint=Color("ccd2d8")
						metallic=.87
						roughness=.215
			"disco","mirror_tiles":
				key=shader
				metallic=.95
				roughness=.12
	var name_bytes=key.to_utf8_buffer()
	buf.put_u32(name_bytes.size())
	if name_bytes.size(): buf.put_data(name_bytes)
	buf.put_float(tint.r)
	buf.put_float(tint.g)
	buf.put_float(tint.b)
	buf.put_float(tint.a)
	buf.put_float(roughness)
	buf.put_float(metallic)
	buf.put_float(emission)
	buf.put_u32(flags)
	if flags&32:
		buf.put_float(stone_origin.x)
		buf.put_float(stone_origin.y)
		buf.put_float(stone_origin.z)

static func parameter(mat:ShaderMaterial,name:String)->Color:
	var value=mat.get_shader_parameter(name)
	if value is Color: return value
	if value is Vector3: return Color(value.x,value.y,value.z)
	return Color.WHITE
