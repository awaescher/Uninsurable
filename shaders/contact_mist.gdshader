shader_type spatial;
render_mode blend_mix,cull_front,depth_draw_never,depth_test_disabled,unshaded,shadows_disabled;
#include "res://shaders/volume_ray.gdshaderinc"
uniform sampler3D field:repeat_enable,filter_linear;
instance uniform float progress=0.;
instance uniform float weight=0.;
instance uniform float variation=0.;
instance uniform float reach=1.;
instance uniform int steps=8;
instance uniform vec3 up=vec3(0.,1.,0.);
varying vec3 lo;
varying vec3 hi;
varying float width;
void vertex(){
    float rush=1.-exp(-progress*9.);
    width=(.095+.194*rush+.132*progress)*(.93+.37*weight);
    lo=vec3(-width,-width,-.10-.245*rush);
    hi=vec3(width,width,reach*(.15+.85*rush));
    VERTEX=mix(lo,hi,VERTEX+.5);
    outlet=VERTEX;
    eye=inverse(MODELVIEW_MATRIX)[3].xyz;
}
void fragment(){
    vec3 ray=normalize(outlet-eye);
    vec2 ends=clip_ray(ray,lo,hi,SCREEN_UV,INV_PROJECTION_MATRIX);
    if(ends.y<=ends.x){discard;}
    float interval=(ends.y-ends.x)/float(steps);
    vec3 p=eye+ray*(ends.x+interval*dither_ray(FRAGCOORD.xy));
    float haze=0.;
    vec3 wind=vec3(variation,progress*.32,-progress*.63);
    for(int i=0;i<steps;i++){
        vec3 q=p+up*(progress*progress*.145);
        float z=q.z/(q.z<0.?-lo.z:hi.z);
        vec3 uvw=q*2.5+wind;
        float noise=textureLod(field,uvw,0.).r*.72+textureLod(field,uvw*2.7,0.).r*.28;
        float r=length(q.xy)/width;
        float lobe=length(vec2(r/(.47+.5*abs(z)),(abs(z)-.31)*1.48));
        float mist=1.-smoothstep(.20,.99,lobe+.49-noise);
        haze+=mist*max(.0,noise*2.85-.72)*interval;
        p+=ray*interval;
    }
    float alpha=1.-exp(-haze*6.4);
    ALBEDO=mix(vec3(.082,.002,.006),vec3(.032,.0004,.0015),alpha);
    ALPHA=alpha*.91*(1.-smoothstep(.125,.89,progress));
}
