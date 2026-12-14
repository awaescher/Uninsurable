shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D pattern;
instance uniform vec4 hue:source_color=vec4(.8,.83,.76,1.);
void vertex(){
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
       vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    ALBEDO=hue.rgb;
    ALPHA=texture(pattern,UV).r*hue.a;
}
