uniform sampler2D bounce_grid : filter_linear, repeat_disable;
uniform float bounce_strength=0.;
vec3 indirect(vec3 world_pos,vec3 normal){
	vec3 p=clamp((world_pos+normal*.52+vec3(9.6,1.6,19.2))/1.2-.5,vec3(0.),vec3(15.,13.,31.));
	vec2 uv=(vec2(p.x+16.*floor(p.z),p.y)+.5)/vec2(512.,14.);
	vec3 a=texture(bounce_grid,uv).rgb;
	vec3 b=texture(bounce_grid,uv+vec2(1./32.,0.)).rgb;
	return mix(a,b,fract(p.z))*bounce_strength;
}
