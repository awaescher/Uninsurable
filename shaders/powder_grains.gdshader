shader_type spatial;
render_mode cull_disabled,shadows_disabled;
instance uniform vec3 kick=vec3(0.,0.,1.);
instance uniform vec3 outflow=vec3(0.,0.,1.);
instance uniform float split=0.;
instance uniform float age=0.;
instance uniform float phase=0.;
instance uniform float strength=1.;
varying float value;
void vertex(){
    float i=float(INSTANCE_ID);
    vec3 r=fract((i+phase)*vec3(.618034,.381582,.77643));
    float phi=r.x*6.283185;
    vec3 side=vec3(cos(phi),sin(phi),0.);
    vec3 axis=normalize(side+vec3(0.,0.,.09+r.z*.53));
    if(i<14.) axis=normalize(kick+side*.37);
    else if(i<29.) axis=normalize(mix(axis,outflow+side*.23,split));
    vec3 pos=axis*(.12+r.y*.245)*(1.-exp(-age*24.));
    pos+=(vec3(0.,-3.1,0.)*mat3(MODEL_MATRIX))*age*age;
    float life=1.-smoothstep(.081,.16+.15*r.z,age);
    float size=(.0028+.009*r.z)*life*strength;
    VERTEX=pos+(VERTEX+axis*dot(axis,VERTEX)*1.47)*size;
    value=.28+.64*r.z;
}
void fragment(){
    ALBEDO=vec3(.83,.78,.69)*value;
    EMISSION=ALBEDO*.16;
    ROUGHNESS=.97;
}
