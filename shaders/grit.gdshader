shader_type spatial;
render_mode cull_disabled;

// One simple ballistic arc per instance, shared across the primary and reflected views.
instance uniform float age = 0.0;
instance uniform vec3 push = vec3(0., 1., 0.);
instance uniform float phase = 0.0;
varying float shade;

vec3 hash3(float i) {
    vec3 p = fract(vec3(i) * vec3(.1031, .11369, .13787));
    p += dot(p, p.yzx + 19.19);
    return fract((p.xxy + p.yzz) * p.zyx);
}

void vertex() {
    float index = float(INSTANCE_ID) + phase;
    vec3 h = hash3(index + 11.);
    vec3 j = hash3(index + 931.);
    float t = max(0., age - j.z * .065);
    float decay = 1. - smoothstep(.44 + j.x * .73, .63 + j.x * .73, t);
    vec3 dir = normalize(h - vec3(.502, .401, .497) + push * .34);
    vec3 travel = dir * (.14 + (1.-exp(-2.2*t)) * (1.0 + j.y*4.2));
    travel.y -= 4.93*t*t;
    float angle = 6.28*h.z + (6. + h.x*16.)*t;
    float c = cos(angle);
    float s = sin(angle);
    mat2 spin = mat2(vec2(c,s),vec2(-s,c));
    VERTEX.xz = spin*VERTEX.xz;
    VERTEX.yz = spin*VERTEX.yz;
    NORMAL.xz = spin*NORMAL.xz;
    NORMAL.yz = spin*NORMAL.yz;
    float size = (.013 + j.z * .044) * decay;
    VERTEX = VERTEX * vec3(1.,.51,1.43) * size + travel;
    shade = .24 + .68*j.z;
}

void fragment() {
    ALBEDO = vec3(.78, .77, .70) * shade;
    ROUGHNESS = .59;
}
