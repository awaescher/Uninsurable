shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flecks:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 dye:source_color;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 weave=vec2(local.x+local.z,local.y);
	vec3 grain=texture(flecks,weave*1.78).rgb;
	vec3 fleck=texture(flecks,weave*7.7).rgb;
	float nap=sin(weave.x*733.)*sin(weave.y*1622.);
	float fade=1.-smoothstep(.0008,.0032,length(fwidth(weave)));
	ALBEDO=dye*(.58+grain.r*.52+fleck.g*.31+fade*nap*.1);
	ROUGHNESS=.86;
	NORMAL=FRONT_FACING? NORMAL:-NORMAL;
	RIM=.13;
	RIM_TINT=.68;
}
