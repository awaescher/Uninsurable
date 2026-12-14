shader_type spatial;
uniform float time;
uniform float power=1.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec3 p=normalize(local);
	float phi=atan(p.x,p.z+.00001)+time*.65;
	float lat=asin(clamp(p.y,-1.,1.));
	vec2 tiles=vec2(phi,lat)*6.3662;
	vec2 d=fract(tiles)-.5;
	vec2 cell=floor(tiles);
	float edge=smoothstep(.435,.49,max(abs(d.x),abs(d.y)));
	float k=fract(sin(dot(cell,vec2(23.1,42.6)))*914.9);
	vec3 tint=mix(vec3(.037,.41,.89),vec3(.98,.04,.32),step(.51,k));
	float light=pow(max(0.,cos(time*2.7+cell.x*.52+cell.y*.78+k*11.)),15.);
	ALBEDO=mix(vec3(.68,.75,.93),vec3(.035),edge);
	METALLIC=.95;
	ROUGHNESS=.124;
	EMISSION=power*(1.-edge)*(.025+light*4.25)*tint;
	NORMAL=normalize(NORMAL+vec3(d*.18,0.));
}
