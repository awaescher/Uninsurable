shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float time;
varying float value;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	vec3 p=MODEL_MATRIX[3].xyz;
	p+=vec3(sin(time*.63+d.g*22.),sin(time*.61+d.r*21.),cos(time*.38+d.b*34.))*.39;
	value=(.23+.72*d.b)*(.68+.32*sin(time*2.9+d.g*212.));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*.021,0.),vec4(INV_VIEW_MATRIX[1].xyz*.021,0.),INV_VIEW_MATRIX[2],vec4(p,1.));
}
void fragment(){
	ALBEDO=vec3(1.,.72,.35);
	ALPHA=value*(1.-smoothstep(.05,.5,length(UV-.5)));
}
