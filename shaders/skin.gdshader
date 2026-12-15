shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wool:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D weave:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D threads:repeat_enable,filter_linear_mipmap;
uniform sampler2D leather:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_normal:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D hide_arm:repeat_enable,filter_linear_mipmap;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform float phase;
uniform sampler2D visitor_face:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D portrait_atlas:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec3 complexion:source_color=vec3(.46,.22,.13);
// Lid closure, gaze shift, voice envelope, brow tension.
instance uniform vec4 expression=vec4(0.);
instance uniform vec3 mandible=vec3(0.);
varying vec3 local_pos;

// Portrait UV2.y encodes signed lid travel in metres, or 1 + jaw weight.
// Both rings converge over a curved insert as the eyes close.
void vertex(){
    local_pos=VERTEX;
    if (abs(UV2.x-7.5)<.51 || abs(UV2.x-13.)<.1) {
        if(UV2.y>.5){
            VERTEX.yz-=vec2(.014,.004)*expression.z*(UV2.y-1.);
        }else{
            float brow=(1.-smoothstep(.001,.013,abs(VERTEX.y-.121)))*
                    (1.-smoothstep(.005,.029,abs(abs(VERTEX.x)-.019)))*
                    smoothstep(.03,.065,VERTEX.z);
            VERTEX.y-=.0038*brow*expression.w+expression.x*UV2.y;
            VERTEX.z+=.0018*expression.x*COLOR.b;
        }
    }else{
        VERTEX+=mandible*UV2.y;
    }
}

float hash21(vec2 p){
    vec3 k=fract(p.xyx*vec3(.1031,.1030,.0973));
    k+=dot(k,k.yzx+33.33);
    return fract((k.x+k.y)*k.z);
}
float tissue(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
               mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}
instance uniform float trauma=0.;
instance uniform vec4 mark0=vec4(0.);
instance uniform vec4 mark1=vec4(0.);
instance uniform vec4 mark2=vec4(0.);
float proximity(vec3 p, vec4 center){
    return distance(p,center.xyz)/max(.0001,center.w);
}
#include "res://shaders/bounce.gdshaderinc"
void fragment(){
    vec3 base=COLOR.rgb;
    float part=round(UV2.x);
    vec3 micro=texture(noise_map,UV*4.).rgb;
    vec3 m=texture(noise_map,UV*1.72+phase).rgb;
    vec3 n=vec3(.5,.5,1.);
    vec3 colour=base;
    float rough=.54;
    float metal=0.;
    if (part==1.) {
        vec2 st=UV*2.7;
        n=texture(weave,st).rgb;
        vec3 maps=texture(threads,st).rgb;
        colour*=.48+texture(wool,st).rrr*2.71;
        rough=.39+.51*maps.g;
        AO=maps.r;
        RIM=.135;
    }else if(part==2.){
        vec2 st=UV*1.14;
        vec3 maps=texture(hide_arm,st).rgb;
        n=texture(hide_normal,st).rgb;
        colour*=.34+texture(leather,st).rrr*2.56;
        rough=.23+.43*maps.g;
        AO=maps.r;
        SPECULAR=.42;
    }else if(part==3.){
        metal=.76;
        rough=.23;
    }else if(part==4. || part==11.){
        // Rest-space mottling follows the pose. Use warped ridges at three
        // scales, preserving the discoloration sculpted around the sockets.
        vec2 p=UV*vec2(37.,31.)+phase*13.;
        vec2 warp=vec2(tissue(p*1.6),tissue(p*1.71+3.1));
        vec2 q=p+warp*.74+.12*micro.rg;
        float blot=tissue(q*1.76);
        float fine=tissue(q*8.);
        float veins_mask=abs(tissue(q*.92)-.47);
        float antialias=min(.38,length(fwidth(q))*.26);
        float thread=(1.-smoothstep(.006,.026+antialias,veins_mask))*
            smoothstep(.34,.71,blot)*(.029/(.029+antialias));
        float patch=smoothstep(.55,.89,blot*.78+fine*.22);
        float crust=tissue(q*17.+warp*2.);
        float texture_lod=1.-smoothstep(.055,.27,antialias);
        float fissure=(1.-smoothstep(.012,.053,abs(fine-.51)))*texture_lod;
        colour*=.50+.32*blot+.31*fine+texture_lod*(crust-.5)*.51;
        colour*=1.-fissure*.46*blot;
        colour=mix(colour,colour*vec3(.54,.18,.21),.73*patch+.94*thread);
        colour=mix(colour,colour*vec3(.71,.95,.97),smoothstep(.51,.91,warp.y)*.67);
        rough=.48+.22*fine-.22*patch;
        SPECULAR=.29;
        n.xy+=vec2(crust-.5,fine-.5)*.25*texture_lod;
        n.xy+=(micro.rg-.5)*.11+vec2(fine-.51,blot-.5)*.135;
        RIM=.044;
    }else if(part==5.){
        EMISSION=colour*.32;
        rough=.23;
        SPECULAR=.54;
    }else if(part==6.){
        rough=.23+.16*micro.g;
        SPECULAR=.34;
        colour*=.78+.38*micro.g;
    }else if(part==7. || part==8.){
        bool eye=part==8.;
        vec2 st=UV;
        if(eye) st.x+=expression.y;
        // The visitor has the upper-right atlas cell to himself.
        bool visitor=UV.x>2./3. && UV.y<.5;
        vec3 sample_skin=visitor ? texture(visitor_face,st*vec2(3.,2.)-vec2(2.,0.)).rgb : texture(portrait_atlas,st).rgb;
        if(eye){
            colour=sample_skin*COLOR.r;
            rough=.36;
            SPECULAR=.22;
        }else{
            float pore=tissue(st*vec2(1150.,770.))-.5;
            float visible=1.-smoothstep(.3,1.5,length(fwidth(st))*300.);
            vec2 dermis=vec2(atan(local_pos.x,local_pos.z+.017)*.076,local_pos.y);
            float speck=tissue(dermis*640.);
            float mottling=tissue(dermis*162.);
            if(visitor){
                speck=mix(.5,speck,.29);
                mottling=mix(.5,mottling,.36);
                pore*=.4;
            }
            vec3 side=complexion*(.82+.17*speck+.14*mottling);
            colour=mix(side,sample_skin,COLOR.r)*COLOR.g;
            n.xy+=vec2(speck-.5,mottling-.5)*(1.-COLOR.r)*.081;
            colour*=.89+.14*visible*pore;
            n.xy+=vec2(pore,speck-.5)*visible*.092;
            rough=.54+.085*pore-.12*COLOR.b;
            if(visitor){
                rough+=.055;
                colour=mix(colour,vec3(dot(colour,vec3(.30,.59,.11))),.09);
            }
            SPECULAR=visitor ? .22 : .275;
            BACKLIGHT=colour*vec3(.18,.086,.06);
        }
    }else if(part==15.){
        // Convex smoke lenses. The coating darkens at the brow.
        colour=mix(vec3(.016,.022,.026),vec3(.002,.003,.004),COLOR.r);
        metal=.24;
        rough=.125;
        SPECULAR=.43;
        // A soft reflection for interiors with little probe coverage. Anchor
        // it in the room so the light rolls across the glass in photo mode.
        vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
        float sky=smoothstep(-.16,.5,ray.y);
        float band=1.-smoothstep(.033,.077,abs(ray.y-.36));
        vec2 lateral=ray.xz*inversesqrt(max(.0001,dot(ray.xz,ray.xz)));
        float diagonal=lateral.x*lateral.y;
        float window=pow(max(0.,1.-8.*diagonal*diagonal),4.);
        colour+=vec3(.07,.091,.103)*(sky+band*(.26+window*1.35));
    }else if(part==14.){
        vec3 strand=texture(visitor_face,UV*vec2(3.,2.)-vec2(2.,0.)).rgb;
        strand=strand/(1.+strand*3.);
        colour=mix(strand*(.18+COLOR.r*.48)+vec3(.003,.002,.0017),complexion*.39,COLOR.g);
        rough=.64;
        SPECULAR=.135;
    }else if(part==9.){
        float streak=tissue(vec2(UV.x*1170.,UV.y*45.));
        colour=mix(colour,vec3(dot(colour,vec3(.31,.59,.10))),.56)*(.5+.79*streak);
        rough=.47+.23*streak;
        SPECULAR=.165;
    }else if(part==12.){
        float jaw_shadow=.79-.28*smoothstep(1.528,1.57,UV.y)+.22*smoothstep(.03,.092,abs(UV.x));
        vec2 neck=vec2(sin(UV.x/.054)*.067,UV.y+.05*cos(UV.x/.054));
        colour=complexion*base*jaw_shadow*(.85+.17*tissue(neck*123.)+.16*tissue(neck*440.));
        n.xy+=.048*vec2(tissue(neck*407.)-.5,tissue(neck*223.)-.5);
        rough=.59;
        SPECULAR=.21;
    }else if(part==13.){
        float edge=1.-smoothstep(.4,.96,abs(UV.x));
        float crown=abs(fract(UV.x*3.35)-.5);
        float enamel=(1.-smoothstep(.30,.43,UV.y+.21*crown*crown))*smoothstep(.01,.08,UV.y);
        enamel*=smoothstep(.015,.083,crown)*edge*smoothstep(.12,.46,expression.z);
        colour=mix(vec3(.019,.003,.004),vec3(.225,.179,.139),enamel);
        rough=.49;
        SPECULAR=.075;
    }else{
        colour*=.79+.41*micro.r;
        n.xy+=(micro.rg-.5)*.068;
        rough=.46+.14*(micro.g-.5);
        SPECULAR=.31;
        BACKLIGHT=base*.105;
    }
    float stain=smoothstep(.741,.9,m.b*.74+micro.r*.25+trauma*.277)*min(1.,trauma*4.);
    ALBEDO=mix(colour,vec3(.022,.0008,.0014),stain);
    if(mark0.w>0.) {
        vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        float d=min(proximity(world,mark0),min(proximity(world,mark1),proximity(world,mark2)));
        float smear=1.-smoothstep(.59,1.08,d+.59*(micro.r-.5)+.46*(m.r-.5));
        vec3 red=mix(vec3(.028,.0004,.001),vec3(.086,.002,.007),smoothstep(.06,.68,d));
        ALBEDO=mix(colour,red*(.69+.67*micro.g),smear);
        stain=smear;
    }
    ROUGHNESS=mix(rough,.36,stain);
    METALLIC=metal;
    NORMAL_MAP=n;
    NORMAL_MAP_DEPTH=part==1.? .45 : .75;
    if(bounce_strength>0.){
        vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        vec3 wn_gi=mat3(INV_VIEW_MATRIX)*NORMAL;
        EMISSION+=indirect(wp,wn_gi)*ALBEDO*(1.-METALLIC*.6);
    }
}
