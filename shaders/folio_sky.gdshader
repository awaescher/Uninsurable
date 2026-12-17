shader_type sky;
uniform float daylight=1.;
float rnd(vec2 p){return fract(sin(dot(p,vec2(13.13,71.9)))*2952.27);}
void sky(){
	vec3 ray=EYEDIR;
	float az=atan(ray.x,ray.z)*.15915494;
	float y=ray.y/max(.05,length(ray.xz));
	float haze=clamp(1.-y*1.65,0.,1.);
	vec3 bg=mix(vec3(.29,.6,1.02),vec3(2.4,1.94,1.52),haze);
	bg*=.12+daylight;
	// Distant districts fade into the street haze below the roof line.
	vec3 ground=vec3(.26,.32,.38)*(.18+daylight);
	bg=mix(ground,bg,smoothstep(-.46,.0,y));
	for (int i=0;i<3;i++){
		float layer=float(i);
		float u=az*(97.-24.*layer)+layer*3.2;
		float id=floor(u);
		float height=rnd(vec2(id,layer))*.32-.11-.048*layer;
		float w=fract(u);
		float base=-.27-.057*layer;
		if(y>base && y<height && w<.89){
			vec2 windows=vec2(w*9.,(height-y)*75.);
			float sun=step(.73,w)*.55;
			float line=step(.22,fract(windows.x))*step(.34,fract(windows.y));
			vec3 facade=vec3(.29,.345,.39)+sun*vec3(1.,.73,.46);
			facade*=.6+.7*rnd(vec2(id,layer+.13));
			facade*=1.-line*.52;
			facade*=.04+daylight;
			facade+=vec3(.78,.49,.19)*step(.89,rnd(floor(windows)+id))*line;
			vec3 block=mix(facade,vec3(1.33,1.2,1.1)*(.06+daylight),.62-layer*.231);
			bg=mix(bg,block,smoothstep(base,base+.14,y));
		}
	}
	COLOR=bg;
}
