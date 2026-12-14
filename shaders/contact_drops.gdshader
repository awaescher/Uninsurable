shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,unshaded,shadows_disabled;
instance uniform float progress=0.;
instance uniform float variation=0.;
instance uniform float weight=0.;
instance uniform float reach=1.;
instance uniform vec3 up=vec3(0.,1.,0.);
varying float opacity;
float hash(float n){return fract(sin(n*37.713+variation)*4628.4);}
void vertex(){
    float id=float(INSTANCE_ID)+1.;
    float angle=hash(id)*6.283185;
    float t=max(progress-hash(id+330.)*.073,0.);
    float rush=1.-exp(-t*(4.+hash(id+210.)*5.));
    float flight=hash(id+120.)>.33? reach:-.43;
    vec3 span=vec3(vec2(cos(angle),sin(angle))*(.11+.49*hash(id+5.)),flight*(.32+.67*hash(id+17.)));
    span.xy*=.78+.29*weight;
    float gravity=t*t*.47;
    vec3 at=span*rush-up*gravity;
    vec3 vel=span*(1.-rush)-up*t*.21;
    vec2 tangent=normalize((MODELVIEW_MATRIX*vec4(vel,0.)).xy+vec2(.0001));
    float radius=(.0028+.009*pow(hash(id+114.),3.))*(.87+.34*weight);
    vec2 offset=vec2(-tangent.y,tangent.x)*VERTEX.x*radius+tangent*VERTEX.y*(radius+.041*length(vel));
    POSITION=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(at,1.)+vec4(offset,0.,0.));
    opacity=step(.0001,t)*(1.-smoothstep(.48,1.,progress));
}
void fragment(){
    ALBEDO=vec3(.065,.001,.004);
    ALPHA=opacity*(1.-smoothstep(.21,.5,length(UV-.5)));
}
