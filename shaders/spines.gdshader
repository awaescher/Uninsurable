shader_type spatial;
varying vec3 loc;
varying float seed;
float noise1(float x){return fract(sin(x*13.97)*19542.71);}
void vertex(){
	loc=VERTEX;
	seed=dot(INSTANCE_CUSTOM.xyz,vec3(3.21,6.37,11.27));
}
void fragment(){
	float y=loc.y+.5;
	float x=(loc.x+.5)*21.;
	float i=floor(x);
	float f=fract(x);
	float k=noise1(i+seed);
	float j=noise1(floor(i*.25)+seed);
	float height=.72+.27*k;
	if(y>height) discard;
	y/=height;
	float ribs=1.-smoothstep(.022,.066,abs(f-.5));
	float curve=.74+.25*sin(f*3.14159);
	float rim=smoothstep(.01,.08,min(f,1.-f));
	vec3 dye=mix(mix(vec3(.051,.013,.008),vec3(.17,.032,.011),k),mix(vec3(.006,.057,.044),vec3(.039,.017,.041),k),step(.51,j));
	if(j>.9) dye=vec3(.21,.125,.061);
	float band=1.-smoothstep(.006,.012,min(abs(abs(y-.51)-.376),abs(abs(y-.51)-.328)));
	float text=step(.51,noise1(floor(y*68.)+i))*step(abs(y-.64),.122)*step(abs(f-.5),.33);
	float foil=max(band,text*.78);
	ALBEDO=mix(dye*(.65+k),vec3(.72,.422,.106),foil)*curve*(.18+.82*rim);
	ROUGHNESS=.57-foil*.32;
	METALLIC=.63*foil;
	NORMAL=normalize(NORMAL+vec3((f-.5)*.37,.032*ribs,0.));
}
