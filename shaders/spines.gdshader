shader_type spatial;
varying flat float seed;
varying flat vec3 face;
varying vec3 loc;
float noise1(float x){return fract(sin(x*13.97)*19542.71);}
void vertex(){
	seed=dot(INSTANCE_CUSTOM.xyz,vec3(3.21,6.37,11.27))+UV2.x;
	face=NORMAL;
	float height=.83+.17*noise1(seed);
	VERTEX.y=(VERTEX.y+.5)*height-.5;
	VERTEX.z*=.89+.11*noise1(seed+57.);
	loc=VERTEX;
}
void fragment(){
	float y=UV.y;
	float f=UV.x;
	float k=noise1(seed);
	float j=noise1(seed+12.);
	float curve=.74+.25*sin(f*3.14159);
	float rim=smoothstep(.01,.08,min(f,1.-f));
	vec3 dye=mix(mix(vec3(.051,.013,.008),vec3(.17,.032,.011),k),mix(vec3(.006,.057,.044),vec3(.039,.017,.041),k),step(.51,j));
	if(j>.9) dye=vec3(.21,.125,.061);
	float band=1.-smoothstep(.006,.012,min(abs(abs(y-.51)-.376),abs(abs(y-.51)-.328)));
	float text=step(.51,noise1(floor(y*68.)+seed))*step(abs(y-.64),.122)*step(abs(f-.5),.33);
	float foil=max(band,text*.78);
	ALBEDO=mix(dye*(.65+k),vec3(.72,.422,.106),foil)*curve*(.18+.82*rim);
	ROUGHNESS=.57-foil*.32;
	METALLIC=.63*foil;
	if(abs(face.y)>.9){
		ALBEDO=mix(dye,vec3(.45,.32,.18)*(.6+k*.4),rim*step(abs(loc.z),.395));
		ROUGHNESS=.78;
		METALLIC=0.;
	}else if(abs(face.x)>.9){
		ALBEDO=dye;
		ROUGHNESS=.64;
		METALLIC=0.;
	}
}
