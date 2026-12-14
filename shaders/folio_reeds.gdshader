shader_type spatial;
render_mode cull_disabled;
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.57;
	BACKLIGHT=ALBEDO*.7;
	NORMAL=FRONT_FACING? NORMAL:-NORMAL;
}
