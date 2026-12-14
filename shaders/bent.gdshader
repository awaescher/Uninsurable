shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D finish : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color;
uniform bool ribbed=false;
uniform sampler2D emboss : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 across;
varying vec3 up;
void vertex(){
	across=normalize(MODELVIEW_MATRIX[0].xyz);
	up=normalize(MODELVIEW_MATRIX[1].xyz);
}
void fragment() {
	vec3 base=texture(finish,UV).rgb;
	vec3 channels=texture(arm,UV).rgb;
	float worn=smoothstep(.03,.91,COLOR.r);
	vec3 colour=paint*(.34+dot(base,vec3(2.916,6.912,.972)));
	ALBEDO=mix(colour,vec3(.39,.396,.351),worn)*(1.-.72*COLOR.g);
	AO=channels.r*(1.-.58*COLOR.g);
	METALLIC=mix(.43,.7,worn);
	ROUGHNESS=mix(.43+(channels.g-.5)*.24,.32,worn);
	vec2 pattern=texture(emboss,UV).rg*2.-1.;
	NORMAL=normalize(NORMAL+.26*(across*pattern.x+up*pattern.y));
	if(ribbed){
		float x=(COLOR.b-.5)*1.6;
		float stripe=abs(fract(x/.157)-.5);
		float aa=clamp(fwidth(x)*3.2,.005,.053);
		float rib=(1.-smoothstep(.054-aa,.054+aa,stripe))*(1.-smoothstep(.74,.76,abs(x)));
		ALBEDO=mix(ALBEDO,vec3(.008,.015,.015),rib);
		METALLIC=.74;
		ROUGHNESS=mix(.285,.36,rib)+(channels.g-.5)*.24;
	}
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
