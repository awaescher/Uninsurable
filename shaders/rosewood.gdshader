shader_type spatial;
uniform sampler2D flecks:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 pigment:source_color;
uniform float finish_roughness;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
    vec2 p=local.xy-vec2(.03,-.009);
    float ring=length(p*vec2(.72,1.))+.004*sin(19.*local.z);
    vec2 uv=vec2(ring*9.,local.z*.82);
    float curl=texture(flecks,uv).r;
    float fiber=texture(flecks,uv*vec2(4.,1.4)+curl*.046).g;
    float wave=.5+.5*sin(ring*1650.+curl*13.);
    float hue=clamp(.17+fiber*.55+wave*.19+curl*.24,0.,1.);
    ALBEDO=pigment*(.4+1.23*hue)*(.4+.6*UV2.x);
    AO=UV2.x;
    SPECULAR=.43;
    ROUGHNESS=finish_roughness+.17*(fiber-.5);
}
