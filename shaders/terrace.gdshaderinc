uniform int venue=0;
uniform float story_time=0.;
uniform float glints=0.;
uniform float rhythm=0.;
uniform vec4 puddles[24];
uniform vec4 rings[10];
float garden_wet(vec2 pt){
	float h=0.;
	for(int i=0;i<24;i++){
		vec4 v=puddles[i];
		if(v.w<=0.) break;
		float r=length(pt-v.xy);
		h=max(h,(1.-smoothstep(.16,v.z,r))*v.w);
	}
	return h;
}
vec2 drops(vec2 pos){
	vec2 wave=vec2(0.);
	for(int i=0;i<10;i++){
		vec4 hit=rings[i];
		float t=story_time-hit.z;
		if(hit.w<.01 || t>2.) continue;
		vec2 delta=pos-hit.xy;
		float d=length(delta);
		float phase=d-t*(1.9+.11*hit.w);
		wave+=delta/(d+.03)*sin(phase*29.)*exp(-abs(phase)*5.-t*1.9)*hit.w;
	}
	vec2 pt=pos*2.;
	vec2 key=floor(pt);
	float f=fract(story_time*1.6+fract(sin(dot(key,vec2(111.,51.)))*934.));
	vec2 local=fract(pt)-.5;
	float r=length(local);
	return wave+local*sin(59.*(r-.41*f))*exp(-22.*abs(r-.41*f))*(1.-f)*3.;
}
