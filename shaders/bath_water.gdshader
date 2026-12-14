shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/thermal.gdshaderinc"
uniform sampler2D planar:filter_linear,repeat_disable;
uniform sampler2D behind:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D noise_tex:filter_linear_mipmap,repeat_enable;
uniform vec4 waves[16];
uniform int wave_count=0;
uniform vec4 flows=vec4(0.);
varying vec3 world;
varying vec2 rip;
varying float foam;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=world.xz;
	float t=bath_time;
	float rise=.009*sin(dot(p,vec2(2.4,3.8))+t*1.44)+.005*cos(dot(p,vec2(5.1,-3.3))+t*1.94);
	vec2 slope=vec2(0.);
	float froth=0.;
	for(int i=0;i<wave_count;i++){
		vec2 delta=p-waves[i].xy;
		float r=length(delta);
		float age=t-waves[i].z;
		float amp=waves[i].w;
		float front=age*(2.5+.55*amp)-r;
		float env=amp*exp(-abs(front-.13)*2.65-age*1.36)/(1.+r*.32);
		float phase=front*15.3;
		rise+=env*.109*sin(phase);
		slope+=env*delta/max(.08,r)*cos(phase)*.31;
		froth+=env*.84+amp*.63*exp(-age*3.6-r*1.85);
	}
	vec2 origin=sign(p)*vec2(6.92,7.2);
	vec2 d=p-origin;
	float r=length(d);
	float spring=flows[(p.x>0.?2:0)+(p.y>0.?1:0)]*exp(-r*1.93);
	rise+=.039*spring*sin(r*22.-t*9.);
	slope+=.16*spring*cos(r*22.-t*9.)*d/max(.01,r);
	froth+=spring*(.68+.19*sin(33.*r-t*5.));
	float edge=clamp(max(min(3.2-abs(p.x),12.8-abs(p.y)),min(8.-abs(p.x),.8-abs(abs(p.y)-7.2)))*5.,0.,1.);
	VERTEX.y+=rise*edge;
	world.y+=rise*edge;
	rip=slope;
	foam=froth;
}
void fragment(){
	float t=bath_time;
	vec2 p=world.xz;
	vec2 a=texture(noise_tex,p*vec2(.31,.44)+vec2(.027,-.03)*t).rg;
	vec2 b=texture(noise_tex,p.yx*vec2(.57,.4)+vec2(-.03,.026)*t).gr;
	vec2 drift=(a+b-vec2(1.))*.044+vec2(sin(p.y*8.+t*.73),cos(p.x*3.-p.y*6.+t*1.14))*.016+rip;
	drift+=.029*vec2(sin(p.x*3.7+p.y*5.2+t+sin(p.y*6.-t)),cos(p.y*3.7+sin(p.x*4.+t)+t*.89));
	vec3 normal=normalize(vec3(drift.x,1.,drift.y));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec2 warp=(mat3(VIEW_MATRIX)*vec3(drift.x,0.,drift.y)).xy;
	warp.y+=drift.y*.73;
	float fresnel=.073+.72*pow(1.-clamp(dot(eye,normal),0.,1.),3.75);
	vec2 uv=SCREEN_UV;
	vec3 reflection=texture(planar,clamp(vec2(uv.x,1.-uv.y)+warp*vec2(.116,.26),.003,.997)).rgb;
	vec3 bottom=texture(behind,clamp(uv+warp*.072,.002,.998)).rgb;
	vec2 bank=illumination(world);
	vec2 beam=bank*exp(-abs(vec2(p.x+2.7,p.x-2.7))*.73);
	float light=beam.x+beam.y;
	float ca=caustic(p+drift*.72,t);
	vec3 water=bottom*vec3(.37,.73,.81)+vec3(.001,.093,.132)*(.43+dot(bank,vec2(.44)));
	water+=vec3(.012,.69,.79)*light*(.49+.53*ca);
	vec3 col=mix(water,reflection*1.12,fresnel);
	float fringe=1.-smoothstep(.0,.069,max(min(3.2-abs(p.x),12.8-abs(p.y)),min(8.-abs(p.x),.8-abs(abs(p.y)-7.2))));
	float bubble=smoothstep(.22,.96,foam*(.5+a.r+b.g)+fringe*.45*a.g);
	col+=vec3(.44,.8,.86)*bubble;
	ALBEDO=col;
	ALPHA=.985;
}
