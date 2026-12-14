shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,shadows_disabled;
uniform float bath_time=0.;
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
varying float shimmer;
void vertex(){
    float u=UV.y;
    float t=bath_time;
    float edge=abs(UV.x-.5)*2.;
    float wave=sin(UV.x*62.+t*3.+u*7.)+.39*cos(u*18.-t*21.+UV.x*39.);
    VERTEX.x=(UV.x-.5)*(.64+.12*u)+.014*wave*u;
    VERTEX.y=-1.52*u*u;
    VERTEX.z=(.77+.023*wave)*u+.028*edge;
    shimmer=wave;
}
void fragment(){
    vec2 p=vec2(UV.x,UV.y-bath_time*1.14);
    float strand=texture(flecks,p*vec2(4.2,.62)).r;
    float crest=smoothstep(.796,1.,UV.y);
    float cloud=texture(flecks,p*vec2(1.7,5.1)).g;
    float lace=smoothstep(.61,.74,strand+.27*shimmer+.2*cloud);
    ALBEDO=mix(vec3(.035,.22,.21),vec3(.69,.94,.96),.55*lace+.38*crest);
    EMISSION=vec3(.12,.49,.59)*(.23+.41*lace+.31*crest);
    ROUGHNESS=.23;
    ALPHA=clamp(.24+.27*lace+crest*cloud*.74+.09*shimmer,.03,.87);
}
