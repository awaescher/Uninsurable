shader_type spatial;
render_mode cull_disabled,shadows_disabled;
instance uniform vec3 surface=vec3(0.,0.,1.);
instance uniform vec3 incoming=vec3(0.,0.,1.);
instance uniform vec3 rebound=vec3(0.,0.,1.);
instance uniform float age=0.;
instance uniform float shutter=1.;
instance uniform float seed_offset=0.;
instance uniform float power=1.;
varying vec3 mineral;

vec3 random3(float k) {
    vec3 v=fract(k*vec3(.1031,.11369,.13787));
    v+=dot(v,v.zxy+31.71);
    return fract((v.xxy+v.yzz)*v.zyx);
}
mat2 turn(float a) {return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
    float key=float(INSTANCE_ID)+seed_offset;
    vec3 a=random3(key+1.6), b=random3(key+413.3), c=random3(key+71.2);
    // Fine, fast grains, flat flakes, then a few heavy chips. The last
    // wave starts late as the edges crumble behind the initial jet.
    float delay=.018*b.y+.133*b.y*b.y*step(.77,c.x);
    float t=max(0.,age-delay);
    vec3 side=normalize(cross(surface,abs(surface.y)>.95 ? vec3(1.,0.,0.) : vec3(0.,1.,0.)));
    float phi=a.x*6.283185;
    vec3 radial=cos(phi)*side+sin(phi)*cross(surface,side);
    vec3 shaft=c.x<.34 ? incoming : rebound;
    vec3 fan=c.x>.64 ? (surface*(.09+.59*b.x)+radial) : (shaft+radial*(.1+1.28*b.x));
    vec3 v=normalize(fan+surface*max(.0,.06-dot(surface,fan)));
    float flake=pow(a.y,6.);
    float drag=3.18-1.99*flake;
    float speed=(4.1+12.7*a.z)*(1.-.39*flake)*(.66+.39*power);
    vec3 start=v*speed;
    start.y+=.36+1.62*b.z;
    float ease=exp(-t*drag);
    vec3 center=start*(1.-ease)/drag;
    float g=5.1+5.*flake;
    center.y-=g*.5*t*t;
    vec3 motion=start*ease-vec3(0.,g*t,0.);
    float life=.36+.61*c.y;
    float fade=smoothstep(.0,.009,t)*(1.-smoothstep(life*.66,life,t));
    fade*=smoothstep(-.025,.046,MODEL_MATRIX[3].y+center.y);
    float w=(.005+.012*b.z+.065*flake*flake)*(.5+.47*power)*fade;
    mat2 x=turn(6.28*c.z+t*(8.+23.*c.y));
    mat2 y=turn(6.28*b.x-t*(5.+13.*b.y));
    vec3 profile=mix(vec3(.84,.72,.93),vec3(1.55,1.05,1.28),b.x);
    VERTEX.x+=VERTEX.y*(c.z-.5)*.49;
    VERTEX.y+=VERTEX.z*(c.x-.5)*.81;
    VERTEX*=profile;
    VERTEX.xy=x*VERTEX.xy;
    VERTEX.yz=y*VERTEX.yz;
    NORMAL.xy=x*NORMAL.xy;
    NORMAL.yz=y*NORMAL.yz;
    vec3 along=motion/max(.01,length(motion));
    VERTEX=center+w*(VERTEX+along*dot(VERTEX,along)*min(1.26,.105*length(motion))*(1.-flake)*shutter);
    mineral=mix(vec3(.033,.048,.042),vec3(.88,.85,.77),smoothstep(.09,.74,c.z))*(.53+.66*b.x);
}
void fragment(){
    ALBEDO=mineral;
    ROUGHNESS=.72;
    EMISSION=mineral*.14;
}
