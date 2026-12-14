shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D aggregate:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D mineral:repeat_enable,filter_linear_mipmap;
varying vec3 at;
varying float seed;
varying float base;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	seed=fract(sin(dot(p,vec3(7.23,9.45,12.88)))*4157.317);
	VERTEX*=mix(vec3(.76,1.,1.05),vec3(1.18,.86,.92),seed);
	VERTEX+=.057*sin(vec3(43.1,53.7,67.1)*seed+VERTEX.yzx*14.);
	VERTEX.xz+=vec2(seed-.5,.5-seed)*VERTEX.y*.54;
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	base=VERTEX.y;
}
void fragment(){
	vec2 uv=(at.xz+at.y*vec2(.51,.81))*2.4;
	float coarse=texture(aggregate,uv).r;
	vec3 grain=texture(mineral,uv*2.7).rgb;
	vec3 color=mix(vec3(.19,.20,.19),vec3(.66,.65,.59),seed);
	float contact=smoothstep(-.44,.16,base);
	ALBEDO=color*clamp(.19+coarse*2.42+grain.g*.51,.32,1.66)*(.51+.49*contact);
	AO=mix(.26,.94,contact);
	ROUGHNESS=.88;
	vec3 facet=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(facet,VIEW)<0.) facet=-facet;
	NORMAL=normalize(facet+.28*(grain-.5));
	EMISSION=ALBEDO*(.051+.027*seed);
}
