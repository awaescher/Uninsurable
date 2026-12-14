shader_type spatial;
// Integrate from box entry to the nearer of its back face and opaque geometry.
// Front culling still draws the correct exit when the eye enters the volume.
render_mode blend_mix,cull_front,depth_draw_never,depth_test_disabled,unshaded,shadows_disabled;
#include "res://shaders/chalk_noise.gdshaderinc"
#include "res://shaders/volume_ray.gdshaderinc"
instance uniform vec3 kick=vec3(0.,0.,1.);
instance uniform vec3 outflow=vec3(0.,0.,1.);
instance uniform float split=0.;
instance uniform float age=0.;
instance uniform float phase=0.;
instance uniform float strength=1.;
instance uniform vec3 light_tint=vec3(.59,.60,.55);
varying vec3 up;

void vertex(){
    VERTEX.z+=.20;
    outlet=VERTEX;
    eye=inverse(MODELVIEW_MATRIX)[3].xyz;
    up=vec3(0.,1.,0.)*mat3(MODEL_MATRIX);
}
void fragment(){
    vec3 ray=normalize(outlet-eye);
    vec2 limits=clip_ray(ray,vec3(-.41,-.41,-.02),vec3(.41,.41,.42),SCREEN_UV,INV_PROJECTION_MATRIX);
    if(limits.y<=limits.x){discard;}
    float step_len=(limits.y-limits.x)/14.;
    vec3 p=eye+ray*(limits.x+step_len*dither_ray(FRAGCOORD.xy));
    float rush=1.-exp(-age*23.);
    float jet_len=.043+(.193+.041*fract(phase))*rush;
    float disc=.038+.21*(1.-exp(-age*20.));
    float linger=1.-smoothstep(.084,.54,age);
    float sheet=1.-smoothstep(.061,.32,age);
    float depth=0.;
    float brightness=0.;
    for(int i=0;i<14;i++){
        vec3 v=p-up*(age*age*.31);
        float along=dot(v,kick);
        float radial=length(v-kick*along);
        float flank=dot(v,outflow);
        vec3 drift=mix(kick,outflow,split*smoothstep(-.02,.04,flank-along));
        vec3 flow=v-drift*(.13*rush+age*.092);
        vec3 tex=flow*17.+vec3(phase,.37*phase,-age*1.7);
        float grain=chalk(tex)*.52+chalk(tex*2.47+vec3(0.,age*3.1,phase))*.32+chalk(tex*5.31)*.16;
        float scatter=(grain-.5);
        // A rolling head on a narrow stem, plus a shallow, expanding
        // torus in the contact plane, torn up by asymmetric pockets.
        float head=along/jet_len;
        float width=.022+.045*rush+.045*clamp(head,0.,1.)+.043*age;
        float core=length(vec2(radial/width,(head-.54)*1.85))-scatter*1.04;
        float jet=1.-smoothstep(.22,1.05,core);
        float reflected=flank/(jet_len*1.26);
        float spread=.013+.032*rush+.049*clamp(reflected,0.,1.)+.031*age;
        float trail=length(vec2(length(v-outflow*flank)/spread,(reflected-.54)*1.84));
        float plume=(1.-smoothstep(.14,1.09,trail-scatter*1.18))*split;
        vec2 spoke=v.xy/max(.042,length(v.xy));
        float wisp=chalk(vec3(spoke*5.9,phase+age*1.14));
        vec2 ring=vec2(length(v.xy)-disc*(.37+.53*wisp+.53*scatter),v.z-.024-.035*rush*wisp);
        float rim=length(ring/vec2(.042+.087*rush,.034+.032*rush))-scatter*.84;
        float fan=(1.-smoothstep(.13,1.1,rim))*sheet*(.34+1.14*wisp);
        float mass=(max(jet*1.47,plume*1.8)*linger+fan*.91)*smoothstep(.15,.77,grain);
        mass*=smoothstep(-.014,.016,p.z)*(1.-smoothstep(.36,.405,length(p)));
        depth+=mass;
        brightness+=mass*(.34+grain*.75+dot(p,up)*1.54+.34*p.z);
        p+=ray*step_len;
    }
    ALBEDO=light_tint*(brightness/max(.001,depth));
    ALPHA=1.-exp(-22.*depth*step_len*strength);
}
