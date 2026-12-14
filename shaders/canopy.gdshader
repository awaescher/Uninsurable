shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float time;
uniform float storm;
uniform float day=1.;
uniform sampler2D oxide : repeat_enable,filter_linear_mipmap;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 v){return fract(sin(dot(v,vec2(41.7,73.2)))*3123.4);}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec2 p=vec2(world.z+world.x,world.y+world.x*.64);
	vec2 r=p*vec2(14.,2.7);
	float col=hash(vec2(floor(r.x),.3));
	r.y+=time*(.54+col*.57)+col*8.;
	float d=length((fract(r)-.5)*vec2(3.9,.87));
	float drop=(1.-smoothstep(.026,.096,d));
	float run=(1.-smoothstep(.013,.032,abs(fract(r.x)-.5)))*smoothstep(.1,.79,col);
	float v=run*.35+drop;
	vec2 edge=min(UV,1.-UV);
	float mist=.37*texture(oxide,p*.28).g+.33*texture(oxide,p*vec2(.57,.082)).r;
	float dust=(1.-smoothstep(.01,.17,min(edge.x,edge.y)))*mist;
	ALBEDO=mix(vec3(.039,.145,.16),vec3(.27,.34,.29),day)+v*.42+dust*.42;
	ALPHA=.14+mist*.36+.19*pow(1.-clamp(dot(n,VIEW),0.,1.),3.)+.31*v+.46*dust;
	ROUGHNESS=.13+.12*v+dust;
	NORMAL=normalize(n+vec3(v*.19,.043*run,0.));
	EMISSION=vec3(.114,.27,.39)*(.13+.81*v+storm*2.7);
}
