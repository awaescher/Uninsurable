shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
uniform bool studio=false;
void fragment() {
	vec3 normal=FRONT_FACING ? NORMAL : -NORMAL;
	float edge=pow(1.-clamp(dot(VIEW,normal),0.,1.),3.);
	float stripe=1.-smoothstep(.012,.017,abs(abs(UV.y-.47)-.031));
	float etch=step(.51,fract(UV.x*18.))*(1.-smoothstep(.002,.006,abs(UV.y-.386)));
	vec2 border=min(UV,vec2(1.)-UV);
	float edge_strip=1.-smoothstep(.002,.004,min(border.x,border.y));
	float mark=max(max(etch,stripe),edge_strip);
	ALBEDO=mix(vec3(.085,.35,.32),vec3(.69,.86,.81),mark);
	ROUGHNESS=.071+.32*mark;
	METALLIC=.19;
	SPECULAR=.91;
	EMISSION=vec3(.022,.068,.071)*edge;
	ALPHA=.145+.53*edge+.41*mark;
	if(studio){
		float film=1.-smoothstep(.036,.04,abs(UV.y-.525));
		float fin=(1.-smoothstep(.001,.002,abs(UV.y-.578)));
		float foil=step(.32,fract((UV.x+.43*UV.y)*63.));
		mark=max(edge_strip,max(fin,film*foil*.52));
		ALBEDO=mix(vec3(.113,.24,.286),vec3(.74,.82,.83),mark);
		ALPHA=.066+.4*edge+.35*mark;
		SPECULAR=.43;
		ROUGHNESS=.068+.31*mark;
	}
	NORMAL=normal;
}
