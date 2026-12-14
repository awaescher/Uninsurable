shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
instance uniform float phase=0.;
instance uniform float still=0.;
instance uniform float gold=0.;
instance uniform float hostile=0.;
varying vec2 view_axis;
varying float lateral;

void vertex() {
    // Roll the strip around the actual line for each view, including the
    // detached camera and the floor reflection. Both endpoints stay fixed.
    vec3 along = MODELVIEW_MATRIX[1].xyz;
    vec3 to_eye = normalize(-MODELVIEW_MATRIX[3].xyz);
    vec3 side = cross(normalize(along),to_eye);
    lateral = smoothstep(.003,.22,length(side));
    side = length(side) < .00001 ? normalize(MODELVIEW_MATRIX[0].xyz) : normalize(side);
    vec3 center = MODELVIEW_MATRIX[3].xyz + along*VERTEX.y;
    VERTEX = center + side * VERTEX.x * length(MODELVIEW_MATRIX[0].xyz);
    POSITION = PROJECTION_MATRIX*vec4(VERTEX,1.);
    view_axis = vec2(side.x,-side.y);
}
void fragment() {
    vec2 side=normalize(view_axis+vec2(.00001));
    float t=UV.y;
    float x=UV.x*2.-1.;
    float wave=.5+.5*cos(t*33.-phase*1.6);
    float width=.23+.68*smoothstep(.04,.94,t);
    float r=abs(x)/width;
    float fade=smoothstep(.0,.045,t)*(1.-smoothstep(.24,1.,t));
    float envelope=fade*(1.-smoothstep(.66,1.,r));
    // Odd distortion around a fixed center. Symmetric bright ridges
    // have no lateral travel, even when the phase changes.
    float lens=sin(clamp(x/width,-1.,1.)*3.141593)*(.37+.63*wave);
    vec2 offset=side*lens*envelope*vec2(1./(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y),1.)*.0042;
    vec3 glass=texture(screen,clamp(SCREEN_UV+offset,vec2(.001),vec2(.999))).rgb;
    float core=exp(-x*x*295.)*exp(-t*2.7);
    float edge=exp(-36.*(r-.61)*(r-.61))*(.04+wave*.105);
    vec3 colour=mix(vec3(.59,.87,.89),vec3(.99,.69,.41),hostile);
    colour=mix(colour,vec3(3.2,1.5,.15),gold);
    ALBEDO=glass+colour*(core*.54+edge);
    ALPHA=clamp(envelope*(.73+.26*core),0.,1.)*(1.-still*.86)*lateral;
}
