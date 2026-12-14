shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
instance uniform float age=0.;
instance uniform float amplitude=1.;
instance uniform float salt=0.;
varying float froth;
void vertex(){
	float a=UV.x*6.2831853;
	float high=UV.y;
	float t=age/(.22+amplitude*.16);
	float filaments=sin(9.*a+salt)*.22+cos(17.*a+salt*3.)*.19+sin(25.*a-t)*.15;
	float rad=(.12+.6*t)*sqrt(amplitude)*(1.+high*(.21+filaments*.33));
	float y=high*(1.+filaments)*amplitude*max(0.,sin(min(1.,t)*3.14159))*.57;
	VERTEX=vec3(cos(a)*rad,y,sin(a)*rad);
	froth=(1.-smoothstep(.26,1.,t))*(.53+.47*high)*(.86+filaments*.57);
}
void fragment(){
	ALBEDO=mix(vec3(.03,.31,.38),vec3(.71,.95,1.),pow(UV.y,3.));
	ALPHA=froth*.89;
}
