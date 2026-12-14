shader_type spatial;
uniform sampler2D leather:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_normal:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_arm:repeat_enable,filter_linear_mipmap;
uniform bool weave=false;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
    vec2 st=vec2(local.x+.35*local.z,local.y+.23*local.z)*1.45+vec2(.51,.68);
    vec3 maps=texture(hide_arm,st).rgb;
    ALBEDO=vec3(.008,.009,.011)*(.4+texture(leather,st).rrr*2.5);
    NORMAL_MAP=texture(hide_normal,st).rgb;
    NORMAL_MAP_DEPTH=.95;
    float flake=texture(hide_arm,st*3.).g;
    ROUGHNESS=.29+.35*maps.g+.13*flake;
    if(weave){
        ALBEDO=vec3(.008,.0095,.013)*(.44+.51*flake);
        ROUGHNESS=.58+.22*flake;
        NORMAL_MAP_DEPTH=.52;
    }
    SPECULAR=weave ? .18 : .28;
    AO=maps.r;
}
