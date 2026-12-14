shader_type spatial;
render_mode blend_mix,cull_front,depth_draw_never,depth_test_disabled,unshaded,shadows_disabled,fog_disabled;
#include "res://shaders/volume_ray.gdshaderinc"

// A higher-frequency field in the same footprint as the light-scattering
// FogVolumes. One box per landing, including when several sections break.
uniform sampler3D field : repeat_enable,filter_linear;
instance uniform vec3 bounds=vec3(.001);
instance uniform float span=0.;
instance uniform float age=0.;
instance uniform float fade=0.;
instance uniform float phase=0.;
instance uniform vec3 tint=vec3(.57,.61,.53);
instance uniform int samples=20;

void vertex(){
    VERTEX*=bounds;
    VERTEX.y+=bounds.y*.5;
    outlet=VERTEX;
    eye=inverse(MODELVIEW_MATRIX)[3].xyz;
}
void fragment(){
    vec3 ray=normalize(outlet-eye);
    vec2 limits=clip_ray(ray,bounds*vec3(-.5,0.,-.5),bounds*vec3(.5,1.,.5),SCREEN_UV,INV_PROJECTION_MATRIX);
    float path=max(limits.y-limits.x,0.);
    // Use the two adjacent rays within the pixel quad to stabilize the
    // integral. Reject neighbours across an entry or exit depth edge.
    vec2 lane=mod(floor(FRAGCOORD.xy),2.);
    vec2 side=(vec2(1.)-2.*lane)*vec2(dFdxFine(FRAGCOORD.x),dFdyFine(FRAGCOORD.y));
    vec2 dx=abs(dFdxFine(limits));
    vec2 dy=abs(dFdyFine(limits));
    vec2 weight=1.-smoothstep(vec2(.012),vec2(.065),vec2(max(dx.x,dx.y),max(dy.x,dy.y)));
    float jitter=dither_ray(FRAGCOORD.xy);
    // Short, clipped rays need fewer samples. Fractional counts keep the
    // sample positions continuous when the view changes. The partial
    // interval at the back is weighted by its actual length.
    float budget=min(6.+path*1.5,float(6+samples/3));
    int steps=int(ceil(budget));
    float stride=path/budget;
    vec3 march=ray*stride;
    vec3 p=eye+ray*(limits.x+jitter*stride);
    if(path<=0. || fade<=.001) steps=0;
    float gust=1.-exp(-age*3.2);
    float billow=1.-exp(-age*1.36);
    float d=0.;
    float light=0.;
    // Edge of the expanding, low rolling front moves faster than the crown.
    float low=1.-smoothstep(.76,2.52,age);
    float width=.89+gust*1.7+.35*age;
    float height=.62+2.67*billow+.38*age;
    vec3 travel=vec3(.032*age+phase,-age*.128,phase*.63);
    for(int i=0;i<steps;i++){
        if(i+1==steps) p-=ray*(stride*jitter*(float(i)+1.-budget));
        float x=p.x-clamp(p.x,-span,span);
        float r=length(vec2(x,p.z));
        float rising=p.y/height;
        float cap=length(vec2(r/width,(rising-.36)*1.59));
        float sheet=length(vec2((r-width*.83)/(1.31+gust),(p.y-.43)/(1.+.45*gust)));
        float front=min(cap,sheet+(1.-low));
        if(front<1.38){
            vec3 q=p;
            q.z-=p.z*gust*.34;
            q.x-=x*gust*.34;
            q.y+=.078*r*r-.34*age;
            vec3 st=q*.193+travel;
            float a=textureLod(field,st,0.).r;
            vec3 fine=st*3.22+vec3(.23*a,-.051*age,.29*a);
            float b=textureLod(field,fine,0.).r;
            float c=textureLod(field,fine*2.83-vec3(0.,age*.14,0.),0.).r;
            float f=a*.48+b*.32+c*.20;
            float shape=1.-smoothstep(.55,1.04,front+(.49-f)*1.37);
            float cloud=shape*smoothstep(.432,.68,f)*fade;
            float overhead=textureLod(field,st+vec3(-.044,.086,.029),0.).r;
            float shade=clamp(.066+rising*.62+(a-overhead)*1.21+(b-c)*.46+front*.147,.062,1.25);
            float step_length=stride*min(1.,budget-float(i));
            float alpha=1.-exp(-cloud*step_length*1.56);
            light+=(1.-d)*alpha*shade;
            d+=(1.-d)*alpha;
            if(d>.985){break;}
        }
        p+=march;
    }
    // Evaluate the derivatives outside divergent control flow. Keep the
    // light premultiplied until both opacity and radiance are resolved.
    vec2 value=vec2(light,d);
    vec2 along=dFdxFine(value)*side.x;
    vec2 across=dFdyFine(value)*side.y;
    value+=(along*weight.x+across*weight.y)*.25;
    if(path<=0. || fade<=.001) discard;
    ALBEDO=tint*(value.x/max(.001,value.y));
    ALPHA=value.y;
}
