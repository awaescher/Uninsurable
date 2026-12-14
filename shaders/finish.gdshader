shader_type spatial;
uniform sampler2D finish_map:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D form:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D response:repeat_enable,filter_linear_mipmap;
uniform sampler2D wear:repeat_enable,filter_linear_mipmap;
uniform vec3 pigment:source_color;
uniform float metal;
uniform bool chrome=false;
varying vec3 local;
varying vec3 axis;
void vertex(){local=VERTEX;axis=NORMAL;}
void fragment(){
    vec3 n=abs(axis);
    vec2 p=n.x>.6 ? local.yz : n.y>.6 ? local.xz : local.xy;
    vec2 uv=p*3.4+vec2(.5,.4);
    vec3 m=texture(response,uv).rgb;
    float grain=texture(wear,uv*vec2(4.,20.)).g;
    float polish=texture(finish_map,uv).r;
    float aged=smoothstep(.72,.93,grain*.54+texture(wear,uv*3.).r*.52);
    ALBEDO=pigment*(.45+5.4*polish+grain*.39)+aged*.036;
    METALLIC=metal;
    SPECULAR=.41;
    ROUGHNESS=clamp(.19+.26*m.g+(grain-.5)*.11+.12*aged,.18,.55);
    NORMAL_MAP=texture(form,uv).rgb;
    NORMAL_MAP_DEPTH=.43;
    AO=m.r;
    if(chrome){
        vec3 ray=reflect(-VIEW,normalize(NORMAL));
        float highlight=pow(max(0.,1.-abs(ray.y-.42)),9.)+.52*pow(max(0.,1.-abs(ray.x+.36)),16.);
        ALBEDO=vec3(.57,.61,.66)*(.68+.19*grain);
        ROUGHNESS=.218+.095*m.g;
        METALLIC=.87;
        EMISSION=vec3(.72,.79,.87)*(.045+.35*highlight);
        NORMAL_MAP_DEPTH=.086;
    }
}
