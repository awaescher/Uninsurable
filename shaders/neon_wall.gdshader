shader_type spatial;
uniform float time;
uniform float beat;
varying vec3 world;
varying vec3 loc;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	loc=VERTEX;
}
void fragment(){
	vec2 p=world.xy-vec2(0.,5.46);
	vec2 pixel=p*38.;
	vec2 st=(floor(pixel)+.5)/38.;
	float grains=length(fract(pixel)-.5);
	float circle=1.-smoothstep(.26,.5,grains);
	float led=mix(circle,.67,smoothstep(.33,1.8,fwidth(pixel.x)));
	float rad=length(st);
	float a=atan(st.y,st.x+.0001);
	float wobble=.097*sin(7.*a-time*4.+rad*6.)+.04*cos(a*13.+time*4.);
	float l=fract(rad*1.87-time*.5+.54*wobble);
	float wheel=(1.-smoothstep(.04,.156,abs(l-.5)))*smoothstep(.59,.85,rad);
	float teeth=step(.51,cos(34.*a+sin(time)*6.))*step(.79,rad)*step(rad,1.28+beat*.38);
	float crest=1.-smoothstep(.027,.059,abs(rad-.712-.043*beat));
	float crossbar=1.-smoothstep(.014,.04,abs(st.x-.48*st.y));
	float logo=max(crest,crossbar*(1.-smoothstep(.84,1.,abs(st.y))));
	vec3 c=mix(vec3(.036,.16,1.),vec3(.99,.004,.191),.5+.5*sin(p.x*1.23-time*1.57));
	float vignette=1.-smoothstep(2.4,6.12,rad);
	vec3 rgb=c*(.061+wheel*.98+teeth*.31)*vignette+vec3(.94,.77,.94)*logo;
	ALBEDO=vec3(.024,.012,.031);
	if(abs(loc.z)>.494) EMISSION=rgb*led*(1.71+beat*2.7);
	ROUGHNESS=.21;
}
