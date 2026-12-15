shader_type spatial;
uniform sampler2D diffuse:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D form:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D response:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 pigment:source_color;
uniform float finish_roughness;
uniform bool weave;

void fragment(){
    // Stay on the plain side of the leather scan. The sewn welts and
    // saddle stitches are part of the actual pattern, not a repeating print.
    vec2 st = UV * (weave ? 3.65 : 1.64) + vec2(.61,.27);
    vec3 surface = texture(response,st).rgb;
    float grain = texture(diffuse,st).r;
    float visibility = UV2.x;
    vec3 micro = texture(form,st).xyz;
    float pores = texture(response,st*vec2(.93,3.8)).g;
    float crease = 1.-visibility;
    ALBEDO = pigment * (.51+grain*(weave ? 3.3 : 2.45)+.15*pores) * (1.-.64*crease);
    ROUGHNESS = clamp(finish_roughness+(surface.g-.51)*.25+.14*(pores-.5)+crease*.15,.27,.87);
    SPECULAR = weave ? .21 : mix(.19,.34,surface.r*visibility);
    NORMAL_MAP = micro;
    NORMAL_MAP_DEPTH = weave ? .49 : .83;
    AO = surface.r*visibility;
    AO_LIGHT_AFFECT = .48;
}
