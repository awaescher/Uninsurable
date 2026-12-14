shader_type spatial;
render_mode cull_disabled;
uniform float time;
uniform sampler2D tissue : repeat_enable,filter_linear_mipmap;
varying float tint;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	tint=fract(sin(dot(p,vec3(3.017,6.51,3.8))+MODEL_MATRIX[0].x*4.6)*907.);
	float phase=p.x*2.7+p.z+p.y;
	float breeze=sin(time*1.89+phase+UV.y*2.4)+.44*sin(time*3.71+UV.y*4.7);
	VERTEX.y+=breeze*.022*UV.y*UV.y;
	VERTEX.z+=.017*sin(time*1.31+phase*1.3)*UV.y;
}
void fragment(){
	float u=abs(UV.x-.5)*2.;
	float v=UV.y;
	vec3 grain=texture(tissue,vec2(u*.83+v*.45+tint,v*1.2)).rgb;
	float blade=1.-smoothstep(.004,.023+.017*(1.-v),u);
	float crease=cos((v-u*.152+u*u*.051)*122.+.56*grain.g);
	float vein=pow(.5+.5*crease,13.);
	vec3 pal=mix(vec3(.63,.87,.94),vec3(1.37,1.03,.54),tint);
	vec3 c=COLOR.rgb*pal*(.54+.53*grain.r+.12*vein+.044*crease);
	c+=vec3(.094,.108,.028)*blade*(1.-.6*v);
	ALBEDO=c;
	NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)+vec3(.034*crease,.046*blade,.016*grain.r));
	ROUGHNESS=.46+.23*grain.g;
	SPECULAR=.24;
	BACKLIGHT=c*1.06;
}
