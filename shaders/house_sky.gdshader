shader_type sky;
uniform float storm=0.;
uniform float day=1.;
uniform sampler2D clouds : repeat_enable;
void sky(){
	vec3 v=EYEDIR;
	vec2 u=v.xz/max(.13,v.y+.26);
	float f=texture(clouds,.21*u).r;
	float fog=texture(clouds,.067*u).g;
	float bolt=abs(v.x+.21+.045*sin(v.y*28.)+.017*sin(v.y*79.)+.007*cos(v.y*245.));
	float line=(1.-smoothstep(.0,.009,bolt))*step(.0,v.z);
	vec3 blue=vec3(.032,.114,.219)*(.37+f*.79+fog*.47);
	vec3 white=mix(vec3(1.95,1.98,1.81),vec3(1.01,1.54,1.73),smoothstep(.0,.66,v.y))*(.36+1.12*f+.83*fog);
	float sun=pow(max(0.,dot(v,normalize(vec3(.66,1.,-.39)))),18.);
	white+=vec3(5.3,4.11,2.25)*sun;
	float foliage=texture(clouds,v.xz*1.51+vec2(.21,v.y)).r;
	float treetop=smoothstep(.04,.31,v.y+.24*(foliage-.51));
	white=mix(vec3(.12,.19,.127)*(.22+foliage*1.47),white*.56,treetop);
	COLOR=mix(blue,white,day)+vec3(.34,.55,.91)*storm*(f+line*6.);
}
