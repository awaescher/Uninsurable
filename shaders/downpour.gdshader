shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float time;
uniform float storm;
varying float alpha;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float phase=fract(time*(1.+d.g*.53)+d.r);
	VERTEX.y+=.5-phase;
	VERTEX.x+=(.5-phase)*.036;
	alpha=(.12+d.b*.4+storm*.5)*smoothstep(.0,.063,phase);
}
void fragment(){
	ALBEDO=vec3(.41,.78,1.);
	ALPHA=alpha;
}
