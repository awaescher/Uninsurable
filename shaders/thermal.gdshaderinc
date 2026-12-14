uniform float bath_time=0.;
uniform vec4 bank_east=vec4(0.);
uniform vec4 bank_west=vec4(0.);

// Two banks of underwater lights. Each diffuser owns one term. Broken
// diffusers fade out of the same field on stone, water and submerged tiles.
uniform vec3 pier_rows[14];
// Segment from each light well to this receiver, with a soft edge and
// independent masks for the three surviving heights of every pier.
float visibility_from(vec3 pos,float x,float z){
	if(abs(pos.x)<4.12) return 1.;
	vec2 start=vec2(x,z);
	vec2 d=pos.xz-start;
	float cx=sign(pos.x)*4.8;
	float row=clamp(round((z+d.y*(cx-x)/d.x)/4.8),-3.,3.);
	vec2 radial=vec2(cx,row*4.8)-start;
	float t=clamp(dot(radial,d)/dot(d,d),0.,1.);
	float y=mix(.365,pos.y,t);
	if(y<0. || y>=4.8 || t>.995) return 1.;
	int i=int(row)+3+(cx>0.?7:0);
	float opaque=pier_rows[i][int(y/1.6)];
	return 1.-opaque*(1.-smoothstep(.535,.725,length(d*t-radial)));
}
vec2 illumination(vec3 p){
	vec4 dz=vec4(p.z)-vec4(-8.8,-2.4,2.4,8.8);
	vec4 beam=exp(-dz*dz/(5.1+max(p.y,0.)*1.27));
	vec2 banks=vec2(0.);
	for(int i=0;i<4;i++){
		if(beam[i]<.002) continue;
		float z=p.z-dz[i];
		banks+=beam[i]*vec2(bank_west[i]*visibility_from(p,-2.73,z),bank_east[i]*visibility_from(p,2.73,z));
	}
	return banks;
}
float caustic(vec2 p,float t){
	// Fold several differently travelling wave fronts, leaving narrow
	// bright ridges at their intersections. Coordinates are in metres.
	vec2 q=p*3.27;
	q+=vec2(sin(q.y*.91+t*.54)+.31*cos(q.x*1.83-t*.43),
	        sin(q.x*.74-t*.67)+.43*sin(q.y*1.57+t*.33));
	vec2 f=q+.76*vec2(cos(q.y*1.54+t*.67),sin(q.x*1.64-t*.4));
	vec3 w=sin(vec3(f.x,f.y,.73*f.x-.78*f.y)+vec3(t*.37,-t*.54,.76*t));
	float d=min(abs(w.x-w.y),min(abs(w.x-w.z),abs(w.y-w.z)));
	return .53*exp(-d*13.)+.47*exp(-d*4.8);
}
