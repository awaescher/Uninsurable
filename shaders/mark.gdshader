shader_type spatial;
render_mode cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D pattern;
uniform bool red=false;
void fragment(){
    vec3 s=texture(pattern,UV).rgb;
    ALBEDO = red ? vec3(.016,.0006,.001)*(.42+s.r) : mix(vec3(.31,.32,.28)*(.3+s.r),vec3(.003,.004,.004),s.b);
    ROUGHNESS=red?.28:.91;
    ALPHA=red?smoothstep(.18,.75,s.g)*.93:s.g;
}
