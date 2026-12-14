// Quarter-sawn oak. Sample the scalar channels separately. Coordinates in
// metres so that a narrow baluster and a long board share the same pores.
vec3 oak(sampler2D tex,vec2 p,float seed,bool end_cut,out float relief){
    vec2 uv=p+vec2(seed*1.72,seed*.417);
    vec2 grain=texture(tex,uv*vec2(.21,1.15)).rg-.5;
    float bend=grain.x*.025+.008*sin(3.1*uv.x+2.7*uv.y);
    float ring=uv.y+bend;
    if(end_cut) ring=length(uv*.74+grain*.022);
    float freq=ring*212.;
    float fade=1.-smoothstep(.75,3.8,fwidth(freq));
    float latewood=pow(.5+.5*cos(freq+grain.y*2.7),3.)*fade;
    vec2 fibre=texture(tex,vec2(uv.x*.62,ring*7.6)).rg-.5;
    float streak=texture(tex,vec2(uv.x*.177,ring*2.3)).r;
    float tone=clamp(.24+streak*.56+grain.x*.31+fibre.x*.32-.21*latewood+.15*fract(seed*7.3),.02,.99);
    relief=.017*fibre.y+.024*latewood;
    return mix(vec3(.067,.017,.007),vec3(.283,.112,.037),tone)*(end_cut?.74:1.);
}
