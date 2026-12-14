shader_type spatial;
varying vec3 local;
varying float seed;
float random_value(vec2 q){
	return fract(sin(dot(q,vec2(23.62,17.1)))*4378.23);
}
void vertex(){
	local=VERTEX;
	seed=mod(float(INSTANCE_ID),127.);
}
void fragment(){
	vec2 page=local.xz+.5;
	vec2 box=abs(local.xz);
	float k=random_value(vec2(seed,.37));
	vec3 paper=mix(vec3(.64,.5,.31),vec3(.99,.88,.69),k);
	vec2 text=vec2(page.x*33.,page.y*24.);
	float line=1.-smoothstep(.21,.39,abs(fract(text.y)-.5));
	float ink=step(.16,random_value(floor(text)+seed))*line;
	ink*=step(box.x,.38)*step(box.y,.36)*step(.15,fract(page.y*4.));
	float cap=step(abs(page.y-.873),.018)*step(box.x,.23);
	ink=max(ink,cap)*.64;
	float fade=1.-smoothstep(.15,1.52,fwidth(text.x));
	float fold=abs(2.*local.x);
	ALBEDO=paper*(.89+.11*smoothstep(.0,.14,fold))*(1.-ink*fade);
	ROUGHNESS=.75;
	BACKLIGHT=ALBEDO*.21;
}
