shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// A short luminous core anchored to the model. Project its local forward
// axis into the current view, even when the player leans or switches hands.
instance uniform float pulse = 0.0;
instance uniform float seed_angle = 0.0;
varying vec2 plane;
varying float profile;

void vertex() {
    vec3 hub = MODELVIEW_MATRIX[3].xyz;
    vec3 forward = normalize(MODELVIEW_MATRIX[2].xyz);
    vec2 axis = forward.xy - hub.xy * forward.z / min(hub.z, -0.001);
    profile = smoothstep(0.0, 0.44, length(axis));
    vec2 along = length(axis) < 0.0001 ? vec2(1.0, 0.0) : normalize(axis);
    vec2 side = vec2(-along.y, along.x);
    vec2 xy = VERTEX.xy;
    plane = xy * 2.0;
    // Foreshorten towards the sight and keep the luminous tail ahead of the tip.
    float length_scale = mix(.38, 1.06, profile);
    vec2 offset = (along * xy.x * length_scale + side * xy.y * .38) * length(MODELVIEW_MATRIX[0].xyz);
    POSITION = PROJECTION_MATRIX * vec4(hub + vec3(offset, 0.0), 1.0);
}

void fragment() {
    vec2 q = plane / (0.72 + 0.28 * pulse);
    float r = length(q);
    float a = atan(q.y, q.x + 0.00001) + seed_angle;
    float teeth = pow(max(0.0, cos(5.0*a + sin(a*3.0))), 5.0);
    float scallop = 1.0 + 0.19*sin(11.0*a + 12.0*r) + 0.08*cos(23.0*a);
    float d = r * scallop / (1.0 + teeth*1.52);
    float flame = exp(-48.0*d*d);
    float front = exp(-9.0*pow(abs(q.x - 0.36), 2.0) - 42.0*q.y*q.y*scallop);
    float core = max(flame, front * profile);
    float halo = exp(-8.1*r*r);
    ALBEDO = vec3(3.2, 1.08, 0.19)*core + vec3(2.8, 2.4, 1.3)*core*core
           + vec3(0.72, 0.23, 0.045)*halo;
    ALPHA = pulse * smoothstep(-.42,-.07,q.x) * (1.0 - smoothstep(0.77, 1.0, r));
}
