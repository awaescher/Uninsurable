shader_type spatial;
render_mode blend_mix,cull_front,depth_draw_never,depth_test_disabled,unshaded,shadows_disabled;
#include "res://shaders/volume_ray.gdshaderinc"
uniform sampler3D field : repeat_enable,filter_linear;
instance uniform float age=0.;
instance uniform float ground=0.;
instance uniform float seed_offset=0.;
instance uniform float power=1.;
instance uniform vec3 tint=vec3(.59,.62,.56);
instance uniform int samples=10;
instance uniform vec3 facing=vec3(0.,0.,1.);
varying vec3 size;
varying vec3 local_up;
void vertex(){
    float rush=1.-exp(-age*7.9);
    float swell=1.-exp(-age*2.7);
    float scale=.54+.48*power;
    float width=(.15+.45*rush+.53*swell+.26*age)*scale;
    size=vec3(width,width,(.26+1.29*rush+.74*swell+.37*age)*scale);
    size*=mix(vec3(1.),vec3(1.04,1.04,.23),ground);
    VERTEX=VERTEX*(size*vec3(2.,2.,1.))+vec3(0.,0.,size.z*.5-.035);
    eye=inverse(MODELVIEW_MATRIX)[3].xyz;
    outlet=VERTEX;
    local_up=vec3(0.,1.,0.)*mat3(MODEL_MATRIX);
}
void fragment(){
    vec3 ray=normalize(outlet-eye);
    vec2 limits=clip_ray(ray,vec3(-size.xy,-.035),vec3(size.xy,size.z-.035),SCREEN_UV,INV_PROJECTION_MATRIX);
    if(limits.y<=limits.x){discard;}
    float stride=(limits.y-limits.x)/float(samples);
    vec3 p=eye+ray*(limits.x+dither_ray(FRAGCOORD.xy)*stride);
    float spread=1.-exp(-age*4.4);
    vec3 advect=vec3(fract(seed_offset*.19),fract(seed_offset*.73),-.29*age-.25*spread);
    float light=0., density=0.;
    float gain=power*smoothstep(.0,.041,age)*(1.-smoothstep(.15,1.86,age));
    float phase=seed_offset*.39;
    vec2 side=vec2(cos(phase),sin(phase));
    for(int i=0;i<samples;i++){
        vec3 q=(p-local_up*(.24*age*spread*(1.-.86*ground)))/size;
        // Slim, fast jet and two slower curls on opposite sides of its base.
        float axial=q.z-.24-.24*spread;
        vec2 lateral=vec2(dot(side,q.xy),dot(vec2(-side.y,side.x),q.xy));
        float jet=length(vec3(lateral/(.15+.47*q.z+.14*spread),axial*2.07));
        float wing=length(vec3(abs(lateral.x)-.27,lateral.y*1.35+.065,q.z-.21-.08*spread))*2.12;
        vec3 uv=p*(.73-.21*spread)+advect;
        float a=textureLod(field,uv,0.).r;
        vec3 detail=uv*3.1+vec3(a*.47,-age*.12,.2*a);
        float b=textureLod(field,detail,0.).r;
        float noise=.61*a+.39*b;
        float skirting=length(vec2((length(lateral)-.40*spread)*1.56,(q.z-.19-.18*spread)*1.98));
        float shape=mix(min(jet,wing+.14),skirting,ground)+(.5-noise)*1.85;
        float mass=(1.-smoothstep(.19,1.07,shape))*(.2+.96*smoothstep(.27,.67,noise));
        float veil=(1.-smoothstep(.28,1.06,length(vec3(lateral,(q.z-.38)*1.65))));
        mass+=veil*(.082+.13*noise);
        mass*=smoothstep(-.02,.051,dot(p,facing))*smoothstep(-.02,.06,q.z)*(1.-smoothstep(.78,.97,length(q.xy)));
        float shade=clamp(.46+dot(q,local_up)*.32+(a-b)*.42+.18*noise,.16,1.06);
        float alpha=1.-exp(-mass*stride*gain*(2.62-1.93*spread+ground*1.24));
        light+=(1.-density)*alpha*shade;
        density+=(1.-density)*alpha;
        p+=ray*stride;
    }
    ALBEDO=tint*(light/max(.001,density));
    ALPHA=density;
}
