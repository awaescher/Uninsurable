extends RefCounted
## The open, paired, moving and reflected poses use one material palette.
## Import assigns suffixes to repeated names. Cache by appearance as well.
static var palette={}

static func dress(mesh:MeshInstance3D):
	for i in mesh.mesh.get_surface_count():
		var base=mesh.mesh.surface_get_material(i)
		if not base is StandardMaterial3D or base.emission_enabled: continue
		var key=base.resource_name.to_lower()
		var leather=key.begins_with("leather")
		var weave=key.begins_with("gabardine")
		var wood=key.begins_with("rosewood") or key.begins_with("walnut")
		var metal=base.metallic>.39
		if not (leather or weave or wood or metal): continue
		var id=[key,base.albedo_color,base.roughness,base.metallic]
		if not palette.has(id):
			var mat=ShaderMaterial.new()
			if leather or weave:
				mat.shader=preload("res://shaders/glove.gdshader")
				mat.set_shader_parameter("weave",weave)
				if weave:
					mat.set_shader_parameter("diffuse",preload("res://art/pbr/poly_wool_herringbone_Diffuse.jpg"))
					mat.set_shader_parameter("form",preload("res://art/pbr/poly_wool_herringbone_nor_gl.jpg"))
					mat.set_shader_parameter("response",preload("res://art/pbr/poly_wool_herringbone_arm.jpg"))
				else:
					mat.set_shader_parameter("diffuse",preload("res://art/pbr/fabric_leather_01_Diffuse.jpg"))
					mat.set_shader_parameter("form",preload("res://art/pbr/fabric_leather_01_nor_gl.jpg"))
					mat.set_shader_parameter("response",preload("res://art/pbr/fabric_leather_01_arm.jpg"))
			elif wood:
				mat.shader=preload("res://shaders/rosewood.gdshader")
				mat.set_shader_parameter("flecks",preload("res://art/mineral.png"))
			else:
				mat.shader=preload("res://shaders/finish.gdshader")
				mat.set_shader_parameter("finish_map",preload("res://art/pbr/metal_plate_03_Diffuse.jpg"))
				mat.set_shader_parameter("form",preload("res://art/pbr/metal_plate_03_nor_gl.jpg"))
				mat.set_shader_parameter("response",preload("res://art/pbr/metal_plate_03_arm.jpg"))
				mat.set_shader_parameter("wear",preload("res://art/mineral.png"))
				mat.set_shader_parameter("metal",base.metallic)
				mat.set_shader_parameter("chrome",key.begins_with("icechrome"))
			mat.set_shader_parameter("pigment",base.albedo_color)
			mat.set_shader_parameter("finish_roughness",base.roughness)
			palette[id]=mat
		mesh.set_surface_override_material(i,palette[id])
