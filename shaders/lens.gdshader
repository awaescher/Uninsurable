shader_type canvas_item;
render_mode unshaded;
uniform float timewarp=0.;
uniform float damage=0.;
uniform float overlay=0.;
uniform float blackout=0.;
void fragment(){
    vec2 p=UV-.5;
    float r=dot(p,p);
    float v=smoothstep(.02,.58,r);
    vec3 tint=mix(vec3(.006,.014,.017),vec3(.039,.25,.24),timewarp);
    tint=mix(tint,vec3(.42,.008,.003),damage);
    float a=v*(.54+.12*timewarp+.65*damage);
    a+=timewarp*.07+damage*.063;
    float wash=(1.-smoothstep(.17,.61,UV.x))*.899+.06;
    float opacity=clamp(max(a,overlay*wash)+blackout,0.,.985);
    COLOR=vec4(tint,opacity);
}
