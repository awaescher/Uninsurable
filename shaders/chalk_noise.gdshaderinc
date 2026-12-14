// Trilinear value noise in local metres. The eight values share four hashes.
float chalk(vec3 x) {
    vec3 i=floor(x);
    vec3 f=fract(x);
    f=f*f*(3.-2.*f);
    vec4 ix=i.x+vec4(0.,1.,0.,1.)+vec4(i.y,i.y,i.y+1.,i.y+1.)*47.+i.z*113.;
    vec4 a=fract(ix*.1031), b=fract((ix+113.)*.1031);
    a*=a+33.33;
    b*=b+33.33;
    vec4 v=mix(fract(a*(a+a)),fract(b*(b+b)),f.z);
    vec2 l=mix(v.xz,v.yw,f.x);
    return mix(l.x,l.y,f.y);
}
