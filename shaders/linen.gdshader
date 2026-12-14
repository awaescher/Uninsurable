shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fibres: repeat_enable,filter_linear_mipmap;
void fragment(){
	vec2 t=min(UV,vec2(1.)-UV);
	float hem=min(t.x,t.y);
	float stripe=1.-smoothstep(.002,.0035,abs(hem-.016));
	float grain=texture(fibres,UV*vec2(4.,2.)).r;
	vec3 dye=mix(vec3(.39,.305,.186),vec3(.132,.093,.044),stripe);
	ALBEDO=dye*(.48+.92*grain)*(.65+.35*smoothstep(.0,.09,hem));
	ROUGHNESS=.85;
	BACKLIGHT=ALBEDO*.84;
	NORMAL=FRONT_FACING?NORMAL:-NORMAL;
}
