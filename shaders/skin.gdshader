shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wool:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D weave:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D threads:repeat_enable,filter_linear_mipmap;
uniform sampler2D leather:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_normal:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_arm:repeat_enable,filter_linear_mipmap;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform sampler2D veins:repeat_enable,filter_linear_mipmap;
uniform float phase;
instance uniform float trauma=0.;
instance uniform vec4 mark0=vec4(0.);
instance uniform vec4 mark1=vec4(0.);
instance uniform vec4 mark2=vec4(0.);
float proximity(vec3 p, vec4 center){
    return distance(p,center.xyz)/max(.0001,center.w);
}
#include "res://shaders/bounce.gdshaderinc"
void fragment(){
    vec3 base=COLOR.rgb;
    float part=round(UV2.x);
    vec3 micro=texture(noise_map,UV*4.).rgb;
    vec3 m=texture(noise_map,UV*1.72+phase).rgb;
    vec3 n=vec3(.5,.5,1.);
    vec3 colour=base;
    float rough=.54;
    float metal=0.;
    if (part==1.) {
        vec2 st=UV*2.7;
        n=texture(weave,st).rgb;
        vec3 maps=texture(threads,st).rgb;
        colour*=.52+texture(wool,st).rrr*2.8;
        rough=.39+.51*maps.g;
        AO=maps.r;
        RIM=.135;
    }else if(part==2.){
        vec2 st=UV*1.14;
        vec3 maps=texture(hide_arm,st).rgb;
        n=texture(hide_normal,st).rgb;
        colour*=.34+texture(leather,st).rrr*2.56;
        rough=.14+.46*maps.g;
        AO=maps.r;
        SPECULAR=.42;
    }else if(part==3.){
        metal=.76;
        rough=.23;
    }else if(part==4.){
        vec3 vein=texture(veins,UV*1.36+phase).rgb;
        float cuts=smoothstep(.513,.67,m.r*.79+vein.r*.48+micro.g*.19);
        float varicose=smoothstep(.42,.71,vein.r+.16*micro.r);
        float wet=max(cuts,varicose);
        colour*=.16+.74*m.b+.25*micro.g;
        colour=mix(colour,vec3(.048,.004,.002)*(.24+1.37*micro.r),wet*.95);
        rough=mix(.433,.192,wet)+.1*(micro.g-.5);
        n.xy+=(micro.rg-.5)*.24+(m.rg-.5)*.14;
        RIM=.125;
    }else if(part==5.){
        EMISSION=colour*1.46;
    }else{
        colour*=.79+.41*micro.r;
        n.xy+=(micro.rg-.5)*.068;
        rough=.46+.14*(micro.g-.5);
        SPECULAR=.31;
        BACKLIGHT=base*.105;
    }
    float stain=smoothstep(.741,.9,m.b*.74+micro.r*.25+trauma*.277)*min(1.,trauma*4.);
    ALBEDO=mix(colour,vec3(.022,.0008,.0014),stain);
    if(mark0.w>0.) {
        vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        float d=min(proximity(world,mark0),min(proximity(world,mark1),proximity(world,mark2)));
        float smear=1.-smoothstep(.59,1.08,d+.59*(micro.r-.5)+.46*(m.r-.5));
        vec3 red=mix(vec3(.028,.0004,.001),vec3(.086,.002,.007),smoothstep(.06,.68,d));
        ALBEDO=mix(colour,red*(.69+.67*micro.g),smear);
        stain=smear;
    }
    ROUGHNESS=mix(rough,.36,stain);
    METALLIC=metal;
    NORMAL_MAP=n;
    NORMAL_MAP_DEPTH=part==1.? .45 : .75;
    if(bounce_strength>0.){
        vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        vec3 wn_gi=mat3(INV_VIEW_MATRIX)*NORMAL;
        EMISSION+=indirect(wp,wn_gi)*ALBEDO*(1.-METALLIC*.6);
    }
}
