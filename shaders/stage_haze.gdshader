shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
uniform vec3 tint:source_color;
uniform float pulse;
void fragment(){
	float d=abs(UV.x-.5)*2.;
	float hot=1.-smoothstep(.0,.61,d);
	float falloff=pow(max(0.,1.-UV.y),1.46);
	ALBEDO=tint;
	ALPHA=(.026+hot*.13)*(.69+pulse*.78)*falloff;
}
