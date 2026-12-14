shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float age = 0.;
instance uniform vec3 push = vec3(0.,-1.,0.);
instance uniform float phase = 0.;
varying vec3 glow;
vec3 hash(float i){
	vec3 p=fract(vec3(i)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.xxy+p.yzz)*p.zyx);
}
void vertex(){
	float index=float(INSTANCE_ID)+phase;
	vec3 h=hash(index+11.);
	vec3 r=hash(index+347.);
	// A bright initial shower followed by two short showers from the same point.
	float t=age-r.y*.023-(h.z>.84 ? .29 : h.z>.62 ? .118 : 0.);
	float life=.18+.86*r.z;
	float f=clamp(t/life,0.,1.);
	vec3 initial=normalize(push*.48+h-vec3(.5,.31,.5))*(1.6+r.x*7.7);
	float drag=exp(-2.2*t);
	vec3 offset=initial*(1.-drag)/2.2-vec3(0.,5.6*t*t,0.);
	vec3 tangent=initial*drag-vec3(0.,11.2*t,0.);
	vec3 dir=normalize(tangent);
	vec3 u=normalize(cross(dir,vec3(.64,.27,.68)));
	vec3 v=cross(u,dir);
	float width=(.006+.012*h.y)*(1.-f*.75);
	float length_hint=clamp(length(tangent)*(.004+r.z*.009),.012,.087);
	vec3 point=offset+width*(u*VERTEX.x+v*VERTEX.y)+dir*VERTEX.z*length_hint;
	// Use the same lifetime and floor test for the entire chip. Returning
	// just one corner to the emitter stretches the triangle across the room.
	float height=MODEL_MATRIX[3].y+offset.y;
	VERTEX=t<0. || f>=1. || height<.012 ? offset : point;
	glow=mix(vec3(1.,.79,.41),vec3(1.,.136,.008),sqrt(f))*mix(17.,.4,f);
}
void fragment(){
	ALBEDO=glow;
}
