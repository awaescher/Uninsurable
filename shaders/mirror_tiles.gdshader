shader_type spatial;
render_mode cull_disabled;
void fragment(){
	NORMAL=FRONT_FACING?NORMAL:-NORMAL;
	ALBEDO=vec3(.62,.67,.84);
	METALLIC=.95;
	ROUGHNESS=.068;
	SPECULAR=.88;
}
