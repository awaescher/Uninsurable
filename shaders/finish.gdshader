shader_type spatial;
uniform sampler2D finish_map:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D form:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D response:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear:repeat_enable,filter_linear_mipmap;
uniform vec3 pigment:source_color;
uniform float metal;
uniform bool chrome=false;
uniform float finish_roughness;
void fragment(){
    vec2 uv=UV*3.4+vec2(.5,.4);
    vec3 m=texture(response,uv).rgb;
    float grain=texture(wear,uv*vec2(2.17,9.37)).g;
    float polish=texture(finish_map,uv).r;
    float edge=UV2.y*smoothstep(.15,.83,grain);
    float cavity=1.-UV2.x;
    vec3 coat=pigment*(.72+4.9*polish+grain*.18);
    ALBEDO=mix(coat,max(coat,vec3(.34,.32,.28)),edge*.17)*(1.-.68*cavity);
    METALLIC=metal;
    SPECULAR=.43;
    ROUGHNESS=clamp(finish_roughness+.15*(m.g-.5)+(grain-.5)*.084+.17*cavity-.09*edge,.18,.63);
    NORMAL_MAP=texture(form,uv).rgb;
    NORMAL_MAP_DEPTH=chrome ? .025 : .075;
    AO=m.r*UV2.x;
    AO_LIGHT_AFFECT=.52;
    if(chrome){
        // A broad softbox keeps the silhouette legible outside SSR coverage.
        vec3 ray=reflect(-VIEW,normalize(NORMAL));
        float highlight=pow(max(0.,1.-abs(ray.y-.42)),9.)+.52*pow(max(0.,1.-abs(ray.x+.36)),16.);
        ALBEDO=vec3(.57,.61,.66)*(.68+.19*grain)*(1.-.56*cavity);
        ROUGHNESS=.164+.095*m.g+.14*cavity;
        METALLIC=.87;
        EMISSION=vec3(.72,.79,.87)*(.024+.16*highlight)*UV2.x;
    }
}
