shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D cloud : repeat_enable,filter_linear;
instance uniform float age=0.;
instance uniform float seed_value=0.;
instance uniform float density=0.;
void vertex(){
    vec3 hub=MODELVIEW_MATRIX[3].xyz;
    POSITION=PROJECTION_MATRIX*vec4(hub+VERTEX*length(MODELVIEW_MATRIX[0].xyz),1.);
}
void fragment(){
    vec2 p=UV*2.-1.;
    vec3 sample_at=vec3(p*.49+vec2(seed_value,age*.4),seed_value+age*.53);
    float v=texture(cloud,sample_at).r*.69+texture(cloud,sample_at*2.7).r*.31;
    float rim=1.-smoothstep(.19,.89,length(p)+.46-v);
    ALBEDO=mix(vec3(1.7,.74,.24),vec3(.56,.6,.62),smoothstep(.0,.25,age));
    ALPHA=rim*smoothstep(.19,.78,v)*density*(1.-smoothstep(.05,1.,age));
}
