shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_pbr : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_pbr : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_pbr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fissures : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://shaders/thermal.gdshaderinc"
uniform int baths=0;
uniform bool nero=false;
uniform bool foyer=false;
uniform bool folio=false;
#include "res://shaders/library_oak.gdshaderinc"
#include "res://shaders/terrace.gdshaderinc"
uniform float span;
uniform float strength;
uniform float detail;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D verde : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D reflection : source_color, repeat_disable, filter_linear;
uniform vec3 tint : source_color = vec3(1.);
uniform float polish = 0.25;
uniform float metal = 0.16;
uniform float vein = 1.;
uniform bool mirror = false;
uniform float light_gain = 1.;
// A detached panel and each of its fragments keep the same rest-space
// coordinates. Batched geometry carries its anchor in the instance buffer.
instance uniform vec4 stone_origin=vec4(0.);
instance uniform bool fragment_piece=false;
instance uniform bool grouped=false;
uniform sampler2D shard_poses:filter_nearest,repeat_disable;
uniform bool granite=false;
uniform vec2 ripple=vec2(0.);
float rune_hash(vec2 p){return fract(sin(dot(p,vec2(13.13,71.9)))*2952.27);}
varying vec3 rest;
varying vec3 wn;
varying vec3 loc;
varying vec2 panel_uv;
varying vec3 uv_right;
varying vec3 uv_up;

void vertex(){
    loc=VERTEX;
    wn=NORMAL;
    vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    vec3 origin=stone_origin.w>.5 ? stone_origin.xyz : INSTANCE_CUSTOM.xyz;
    mat3 pose=mat3(MODELVIEW_MATRIX);
    if(grouped){
        int i=int(UV.x+.5);
        vec4 a=texelFetch(shard_poses,ivec2(0,i),0);
        vec4 b=texelFetch(shard_poses,ivec2(1,i),0);
        vec4 c=texelFetch(shard_poses,ivec2(2,i),0);
        vec4 dims=texelFetch(shard_poses,ivec2(3,i),0);
        size=max(dims.xyz,vec3(.00001));
        origin=texelFetch(shard_poses,ivec2(4,i),0).xyz;
        mat3 rot=mat3(a.xyz,b.xyz,c.xyz);
        pose*=mat3(a.xyz*size.x,b.xyz*size.y,c.xyz*size.z);
        VERTEX=rot*(VERTEX*dims.xyz)+vec3(a.w,b.w,c.w);
        NORMAL=normalize(rot*(wn/size));
    }
    rest=origin+loc*size;
    vec3 nn=abs(wn);
    bool top=nn.y>.68;
    bool side=!top && nn.x>nn.z;
    vec3 u=side ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
    vec3 v=top ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
    uv_right=normalize(pose*u);
    uv_up=normalize(pose*v);
    vec2 ext=vec2(dot(size,u),dot(size,v));
    vec2 tile=vec2(dot(loc,u),-dot(loc,v));
    // The scan is a 3 by 2 sheet. Stay inside one sample including mip gutters.
    vec2 cell=vec2(mod(floor(dot(origin,vec3(3.,7.,2.))),3.),mod(floor(dot(origin,vec3(8.,3.,5.))),2.));
    vec2 fit=ext*min(.301/max(ext.x,.001),.465/max(ext.y,.001));
    panel_uv=(cell+.5)/vec2(3.,2.)+tile*fit*.63;
}
#include "res://shaders/bounce.gdshaderinc"
void fragment(){
    vec3 n=abs(wn);
    vec2 p=n.y>.68 ? rest.xz : (n.x>n.z ? rest.zy : rest.xy);
    vec3 dirt=texture(mineral,p*.282).rgb;
    vec3 grain=texture(mineral,p*.97).rgb;
    vec3 rock=texture(verde,p*.157).rgb;
    vec2 st=granite ? panel_uv : p/span;
    float glint=0.;
    if(ripple.x>.001){
        // Rest coordinates lock the rain to a few individual panels.
        vec2 plane=n.y>.68 ? vec2(p.x,p.y) : vec2(p.x,-p.y);
        vec2 grid=plane*vec2(12.,8.);
        float col=floor(grid.x);
        float rate=rune_hash(vec2(col,33.));
        float drop=fract(grid.y*.049-ripple.y*(.38+.25*rate)+rate*19.);
        float rain=(1.-smoothstep(.0,.38,drop))*smoothstep(.54,.89,rate);
        vec2 cell=floor(fract(grid)*vec2(6.,9.));
        float ink=step(.49,rune_hash(cell+floor(grid)*2.+floor(ripple.y*7.)));
        ink*=step(cell.x,3.5)*step(cell.y,6.5);
        float gate=step(.91,rune_hash(vec2(floor(plane.y*12.),floor(ripple.y*5.))));
        st.x+=ripple.x*(gate*.014+rain*.005);
        glint=ripple.x*rain*ink;
    }
    float height=1.;
    if(nero){
        height=texture(fissures,st).r;
        vec2 shift=vec2(dot(VIEW,uv_right),dot(VIEW,uv_up));
        st+=(height-.88)*.0025*shift;
    }
    vec3 surface=texture(albedo_pbr,st).rgb;
    vec3 channels=texture(arm_pbr,st).rgb;
    vec2 emboss=texture(normal_pbr,st).rg*2.-1.;
    vec3 relief=(uv_right*emboss.x+uv_up*emboss.y*(granite?-1.:1.))*detail;
    float luminance=dot(surface,vec3(.27,.64,.09));
    if(nero)channels=vec3(.48+.52*height,channels.r,0.);
    vec3 a=tint*mix(vec3(1.),rock,vein);
    float wear=clamp(.24*(dirt.b-.5)+.07*(grain.g-.5),-.14,.22);
    ALBEDO=a*(.77+.22*grain.r+.06*dirt.g)*(.34+luminance*strength);
    if(nero){
        vec3 jade=mix(vec3(.39,.75,.49),vec3(.92,1.15,.84),clamp(rock.g*3.1,0.,1.));
        if(span>6.) jade=foyer? vec3(.415,.705,.542):vec3(.32,.44,.385);
        ALBEDO=surface*jade*(span>6.?1.32:2.86)*(.89+.39*grain.g);
    }
    if(foyer && !nero && metal<.1) {
        float foot=smoothstep(.04,1.42,rest.y);
        ALBEDO*=(.33+grain.g*1.14)*(.53+.47*foot);
        ALBEDO*=mix(vec3(.78,.93,.91),vec3(1.),dirt.b);
    }
    if(foyer && nero && span>6.){
        ALBEDO+=rock*vec3(.070,.112,.085);
        float runner=1.-smoothstep(.765,.78,abs(abs(rest.x)-2.4));
        ALBEDO*=mix(vec3(.94,1.02,1.14),vec3(.22,.26,.34),runner);
    }
    if(baths>0){
        vec3 base=baths==3 ? vec3(.45,.385,.295) : tint;
        ALBEDO=base*(.53+1.66*luminance)*(.58+.92*dirt.b);
        vec2 block=p*vec2(1.62,3.8);
        if(baths==4) block=p*vec2(2.42,5.9);
        block.x+=.5*mod(floor(block.y),2.);
        vec2 bond=abs(fract(block)-.5);
        float grout=smoothstep(.454,.493,max(bond.y,bond.x));
        if(baths==4) {
            ALBEDO*=.76+.41*rune_hash(floor(block));
            ALBEDO*=1.-grout*.57;
            relief+=.24*grout*(sign(fract(block.x)-.5)*uv_right+sign(fract(block.y)-.5)*uv_up);
        }
    }
    float textile=0.;
    if(folio){
        // The same rest-space chart is used on the damaged and detached floor.
        vec2 boards_uv=rest.xz;
        vec2 board=boards_uv/vec2(.2,2.4);
        board.y+=rune_hash(vec2(floor(board.x),.54));
        float shade=rune_hash(floor(board));
        vec2 detail_uv=vec2(boards_uv.x*1.6+shade,boards_uv.y*.115+shade);
        float knot=texture(mineral,detail_uv).r;
        detail_uv.x+=.016*knot+.009*sin(boards_uv.y*2.+7.*shade);
        float thread=texture(mineral,detail_uv*vec2(4.7,1.3)).g;
        vec2 gap=min(fract(board),1.-fract(board))*vec2(.2,2.4);
        float aa=max(.0006,length(fwidth(boards_uv))*.32);
        float seam=1.-smoothstep(.0,.0013+aa,min(gap.x,gap.y));
        vec3 timber=mix(vec3(.168,.063,.029),vec3(.39,.187,.095),.28+.5*shade);
        ALBEDO=timber*(.5+.43*knot+.59*thread)*(1.-seam*.62*min(1.,.003/aa));
        vec2 mat=vec2(abs(boards_uv.x),abs(mod(boards_uv.y+3.2,6.4)-3.2));
        float hem=min(2.42-mat.x,1.97-mat.y);
        textile=step(.0,hem)*step(abs(boards_uv.y),14.9);
        vec3 wool=mix(vec3(.029,.039,.043),vec3(.092,.102,.107),smoothstep(.03,.065,hem));
        ALBEDO=mix(ALBEDO,wool*(.42+.81*texture(mineral,boards_uv*3.).r+.31*grain.r),textile);
        relief=uv_right*(thread-.5)*.045+uv_up*(grain.r-.5)*.025;
        channels=vec3(.99,.31+.19*thread,.0);
    }
    float wet=0.;
    vec2 waves=vec2(0.);
    if(venue==4){
        wet=garden_wet(rest.xz);
        waves=drops(rest.xz)*(.025+wet);
        vec2 seams=abs(fract(rest.xz/.8)-.5);
        float seam=smoothstep(.486,.50,max(seams.x,seams.y));
        ALBEDO=mix(vec3(.044,.089,.084),vec3(.14,.211,.17),grain.g)*(.71+dirt.r*.54)*(1.-seam*.57)*(1.-wet*.42);
        // Brass line, inset lozenges and a compass rose under the truss.
        float border=abs(abs(rest.x)-1.63);
        vec2 leaf=vec2(border,abs(fract(rest.z/.4)-.5)*.4);
        float lozenge=leaf.x+.54*leaf.y;
        vec3 brass=vec3(.43,.279,.108)*(.57+.6*grain.g);
        if(border<.176) ALBEDO*=.39;
        if(abs(border-.155)<.011 || abs(border-.127)<.005 || abs(lozenge-.096)<.009 || lozenge<.03) ALBEDO=brass;
        vec2 rosette=vec2(rest.x,mod(rest.z+6.4,12.8)-6.4);
        float rr=length(rosette);
        if(rr<1.38){
            float petals=cos(8.*atan(rosette.y,rosette.x));
            float arc=abs(rr-.692-.462*petals);
            ALBEDO*=.56;
            if(arc<.022 || abs(rr-1.312)<.034 || abs(rr-1.203)<.009 || abs(rr-.193)<.022)
                ALBEDO=brass;
        }
        relief*=.34;
        relief+=uv_right*waves.x*.11+uv_up*waves.y*.11;
    }
    if(venue==5){
        vec2 plank=rest.zx/vec2(2.56,.184);
        plank.x+=.372*floor(plank.y);
        vec2 edge_dist=min(fract(plank),1.-fract(plank))*vec2(2.56,.184);
        vec2 aa=max(fwidth(rest.zx),vec2(.0002));
        vec2 join=(1.-smoothstep(vec2(.0),.0017+aa,edge_dist))*min(vec2(1.),.0024/aa);
        float relief_oak;
        ALBEDO=oak(mineral,rest.zx,rune_hash(floor(plank)),false,relief_oak)*1.24*(1.-.58*max(join.x,join.y));
        relief=uv_right*(relief_oak+.021*join.y);
        float runner=1.-smoothstep(1.381,1.396,abs(rest.x));
        float lace=abs(abs(rest.x)-1.226);
        ALBEDO=mix(ALBEDO,vec3(.234,.021,.015)*(.56+grain.r),runner);
        if(lace<.016 || abs(lace-.086)<.012 || (lace<.075 && cos(rest.y*8.+rest.z*27.)+.9*sin(lace*80.)>.91)) ALBEDO=vec3(.48,.239,.045);
        textile=runner;
    }
    if(venue==6){
        vec2 pane=abs(fract(rest.xz/.8)-.5);
        float line=smoothstep(.483,.497,max(pane.x,pane.y));
        float mask=step(abs(rest.x),4.)*step(abs(rest.z),12.8);
        ALBEDO=vec3(.029,.02,.052)*(.55+grain.g*.7);
        wet=line*mask*(.3+rhythm*.8)*(.38+.28*cos(length(floor(rest.xz/.8)+.5)-story_time*4.));
        relief*=.15;
    }
    AO=channels.r;
    AO_LIGHT_AFFECT=.52;
    ROUGHNESS=clamp(polish+wear*.56+(channels.g-.5)*.24,.08,.99);
    if(nero) ROUGHNESS=clamp(.085+.71*channels.g+.037*(grain.g-.5),.084,.61);
    METALLIC=metal;
    SPECULAR=.52;
    // Bevel a narrow highlight along the slab perimeter without extra geometry.
    vec3 edge=smoothstep(vec3(.481),vec3(.50),abs(loc))*(1.-abs(normalize(cross(dFdx(loc),dFdy(loc)))));
    if(fragment_piece || grouped) edge=vec3(0.);
    vec3 bump=((grain.g-.5)*uv_right+(grain.r-.5)*uv_up)*.015+relief;
    NORMAL=normalize(NORMAL+bump+(VIEW_MATRIX*MODEL_MATRIX*vec4(sign(loc)*edge*.042,0.)).xyz);
    if(mirror && wn.y>.9){
        float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
        vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
        float micro=.00045+.0028*max(0.,dirt.r-.34);
        uv+=((grain.rg-.5)*.43+vec2(dirt.r-.5,dirt.b-.5)+emboss*1.35)*micro;
        vec2 d=vec2(.00067,.00145)*(.55+channels.g*1.38+wear*2.);
        vec3 refl=texture(reflection,uv).rgb*.4;
        refl+=.15*(texture(reflection,uv+d).rgb+texture(reflection,uv-d).rgb+
                   texture(reflection,uv+d*vec2(-1,1)).rgb+texture(reflection,uv+d*vec2(1,-1)).rgb);
        // Soften the reflection on worn stone. Preserve bright silhouettes
        // at grazing angles while keeping the marble visible at our feet.
        float f=(.081+.68*pow(grazing,3.27))*light_gain;
        f*=clamp(1.13-dirt.r*.16-wear*.53-channels.g*.81,.38,1.);
        EMISSION=refl*f*vec3(.87,.98,.955);
        ROUGHNESS=.22+.47*channels.g+wear*.64;
        SPECULAR=.21;
        if(venue==4){
            EMISSION+=texture(reflection,uv+waves*.013).rgb*(.044+.2*wet);
            ROUGHNESS=.39-.267*wet;
        }
        if(venue==6){
            EMISSION+=vec3(.064,.236,.74)*wet;
            vec2 v=rest.xz-vec2(0.,2.52);
            float a=story_time*.52;
            vec2 field=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*v;
            float spot=1.-smoothstep(.0,.097,length(fract(field*1.16)-.5));
            float k=rune_hash(floor(field*1.16));
            EMISSION+=glints*spot*max(0.,1.-length(v)*.114)*step(.46,k)*mix(vec3(.13,.4,.9),vec3(.95,.12,.43),k);
            ROUGHNESS=.164;
        }
        if(folio){
            EMISSION*=.48*(1.-textile);
            ROUGHNESS=mix(.31+.14*grain.r,.92,textile);
            METALLIC=.015;
        }
    }

    // White vertices are intact. Exposed facets scatter light and lose the polish.
    float chip=1.-COLOR.a;
    if(fragment_piece && metal>.1) chip=0.;
    vec3 cut_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    if(chip>.002){
        float rim=smoothstep(.002,.15,chip);
        vec3 stone=texture(aggregate,p*1.95).rgb;
        vec3 grit=texture(mineral,p*4.1).rgb;
        float grains=grit.b;
        vec3 raw=mix(vec3(.38,.37,.33),vec3(.112,.107,.094),smoothstep(.20,.80,chip));
        if(fragment_piece){
            // Oblique cuts sample the bulk material in the original course.
            vec3 w=n*n;
            w*=w;
            w/=max(dot(w,vec3(1.)),.0001);
            vec3 q=rest*1.95;
            stone=texture(aggregate,q.zy).rgb*w.x+texture(aggregate,q.xz).rgb*w.y+texture(aggregate,q.xy).rgb*w.z;
            raw=mix(raw,ALBEDO,.47);
        }
        raw*=clamp(.17+stone.r*3.1+grains*.45,.37,1.74);
        float lip=1.-smoothstep(.12,.34,COLOR.r);
        raw+=lip*vec3(.108,.105,.094);
        ALBEDO=mix(ALBEDO,raw*(.42+.86*grain.r),rim);
        if(dot(cut_normal,NORMAL)<0.) cut_normal=-cut_normal;
        vec3 grit_bump=uv_right*(grit.g-.5)+uv_up*(grit.r-.5);
        NORMAL=normalize(mix(NORMAL,cut_normal,rim*(fragment_piece ? .64 : 1.))+grit_bump*rim*.31);
        EMISSION*=1.-rim;
        SPECULAR=mix(SPECULAR,.24,rim);
        METALLIC*=1.-rim;
        ROUGHNESS=mix(ROUGHNESS,.93,rim);
        AO*=1.-.54*chip;
    }
    if(baths>0){
        vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        vec2 beam=illumination(pos);
        float balance=smoothstep(-4.,4.,pos.x);
        float glow=dot(beam,vec2(.82-.54*balance,.28+.54*balance));
        vec2 uv=vec2(pos.x+.77*pos.y,pos.z+.51*pos.y);
        uv+=.16*vec2(sin(pos.z*5.+pos.y*3.4+bath_time*.8),cos(pos.x*3.4-pos.y*2.7-bath_time*.57));
        float pattern=caustic(uv/(1.+max(0.,pos.y)*.035),bath_time);
        float sheen=caustic(uv.yx*1.12,-bath_time*.85);
        glow*=1.-.55*smoothstep(3.2,8.9,abs(pos.x));
        float hot=pattern*(.3+.6*sheen)+.17*sheen;
        EMISSION+=vec3(.03,.46,.58)*glow*(.104+hot*hot*.93+hot*.33)*(.16+ALBEDO);
    }
    EMISSION+=vec3(.012,.47,.205)*glint;
    if(bounce_strength>0.){
        vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        vec3 wn_gi=mat3(INV_VIEW_MATRIX)*NORMAL;
        EMISSION+=indirect(wp,wn_gi)*ALBEDO*(1.-METALLIC*.6);
    }
}
