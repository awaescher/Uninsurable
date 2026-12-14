shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/library_oak.gdshaderinc"
instance uniform vec4 stone_origin = vec4(0.0);
uniform sampler2D fibres: repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 position;
varying vec3 face;
varying flat vec3 extent;
varying flat float phase;
void vertex(){
    extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    position=VERTEX*extent;
    face=NORMAL;
    phase=fract(dot(stone_origin.w>.5 ? stone_origin.xyz : INSTANCE_CUSTOM.xyz,vec3(.362,.861,.214)));
}
void fragment(){
    vec3 n=abs(face);
    bool top=n.y>.65;
    bool front=!top && n.z>n.x;
    vec2 p=top?position.xz:(front?position.xy:position.zy);
    vec2 dim=top?extent.xz:(front?extent.xy:extent.zy);
    float hidden=top?extent.y:(front?extent.z:extent.x);
    if(dim.y>dim.x) {p=p.yx;dim=dim.yx;}
    float relief;
    float seam=0.;
    float section=phase;
    if(dim.y>.58 && hidden<.35){
        float plank=p.y/.184;
        float aa=max(.002,fwidth(plank));
        seam=smoothstep(.486-aa*.5,.491+aa*.5,abs(fract(plank)-.5))*min(1.,.026/aa);
        section+=floor(plank)*.312;
    }
    ALBEDO=oak(fibres,p,section,hidden>dim.x,relief)*(1.-.6*seam);
    ROUGHNESS=clamp(.395+relief*3.1+.23*seam,.32,.82);
    SPECULAR=.43;
    NORMAL=normalize(NORMAL+vec3(relief,-relief,.0));
}
