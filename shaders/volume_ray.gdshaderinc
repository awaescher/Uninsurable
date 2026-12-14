// Both volume types use local metre coordinates, including when the lens
// crosses the boundary. Reverse-Z (Forward+) scene depth clips this interval.
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 eye;
varying vec3 outlet;
vec2 clip_ray(vec3 ray,vec3 lower,vec3 upper,vec2 screen_uv,mat4 inv_projection){
    vec3 inv=1./(ray+mix(vec3(-1.),vec3(1.),step(vec3(0.),ray))*.000001);
    vec3 bound=min((lower-eye)*inv,(upper-eye)*inv);
    float enter=max(max(bound.x,bound.y),max(bound.z,0.));
    vec4 view=inv_projection*vec4(screen_uv*2.-1.,textureLod(scene_depth,screen_uv,0.).x,1.);
    float end_at=min(length(outlet-eye),length(view.xyz)/max(.000001,view.w));
    return vec2(enter,end_at);
}
float dither_ray(vec2 pixel){
    return fract(52.982*fract(dot(pixel,vec2(.06711056,.00583715))));
}
