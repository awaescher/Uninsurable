shader_type spatial;
render_mode unshaded;
varying float variant;
varying vec2 face;
void vertex(){face=VERTEX.xy*vec2(1.,-1.)+.5; variant=fract(INSTANCE_CUSTOM.x*.617+INSTANCE_CUSTOM.z*.327);}
void fragment(){
	vec2 p=face;
	vec3 ink=vec3(.019,.032,.047);
	vec3 cream=vec3(.92,.83,.66);
	vec3 accent=mix(vec3(.045,.59,.56),vec3(1.,.235,.06),step(.51,variant));
	vec3 col=ink;
	if(p.y<.064||p.y>.95){col+=.036;}
	if(p.x<.067 || p.x>.796) {
		col+=.025;
		if(fract(p.y*18.)<.31&&p.x>.814&&p.x<.83+.126*fract(floor(p.y*18.)*.412)) col+=.28;
		if(p.y>.71 && p.y<.9 && p.x>.82 && p.x<.97) col=mix(cream,accent,p.x*5.-3.9)*.74;
	}
	if(p.x>.186&&p.x<.677&&p.y>.133&&p.y<.861){
		vec2 q=(p-vec2(.43,.5))*vec2(1.74,1.);
		col=cream;
		if(length(q)<.301) col=accent;
		if(length(q+vec2(.068,.022))<.208) col=ink;
		if(q.y>.08+q.x*.65) col=mix(ink,accent,step(.6,fract(q.x*57.)));
		if(q.y<-.265&&q.x<-.09) col=ink;
	}
	ALBEDO=col*1.32;
}
