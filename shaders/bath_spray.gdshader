shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled,depth_draw_never;
instance uniform float age=0.;
instance uniform float amplitude=1.;
instance uniform float salt=0.;
varying float fade;
varying float gloss;

void vertex(){
	float id=float(INSTANCE_ID)+salt;
	vec3 h=fract(sin((id+1.)*vec3(3.133,12.19,7.81))*vec3(1742.6,2614.4,1296.7));
	float t=age-h.y*h.y*.097;
	float a=h.x*6.2831853;
	float force=sqrt(amplitude);
	vec2 side=vec2(cos(a),sin(a));
	float distance_out=(.4+h.y*2.36)*force;
	float speed=(1.34+3.9*h.z*h.z)*force;
	float y=t*(speed-6.57*t);
	vec3 center=vec3(side.x*(t+.02)*distance_out,y,side.y*(t+.02)*distance_out);
	vec3 vel=vec3(side.x*distance_out,speed-13.14*t,side.y*distance_out);
	float radius=(.006+.021*h.y*h.z)*force;
	vec3 u=normalize(cross(vel,vec3(.12,.9,.42)));
	vec3 v=cross(u,normalize(vel));
	VERTEX=center+(u*VERTEX.x+v*VERTEX.y)*radius+vel*VERTEX.z*.012*min(force,1.32);
	fade=step(.0,t)*smoothstep(0.,.061,y)*(1.-smoothstep(.55,1.42,t));
	gloss=.45+.98*h.y;
}
void fragment(){
	ALBEDO=vec3(.47,.86,.98)*gloss;
	ALPHA=.79*fade;
}
