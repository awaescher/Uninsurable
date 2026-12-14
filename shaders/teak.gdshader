shader_type spatial;
// Boards are laid out in rest coordinates. The grain follows detached pieces.
uniform sampler2D burl : repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
instance uniform vec4 stone_origin = vec4(0.0);
uniform bool trunk=false;
uniform vec4 upper_wet[24];
uniform int wet_count=0;
varying vec3 world;
varying vec3 local;
varying vec3 norm;
varying float seed;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	seed=dot(stone_origin.w>.5 ? stone_origin.xyz : INSTANCE_CUSTOM.xyz,vec3(.31,.67,.168));
	norm=NORMAL;
}
void fragment(){
	vec2 p=abs(norm.y)>.68?local.xz:abs(norm.x)>.7?local.zy:local.xy;
	if(trunk) p=vec2(UV.x*1.69,local.y);
	float id=floor((p.y+.008)/.198);
	vec2 u=p+vec2(id*.57+seed,seed);
	float gap=abs(fract((p.y+.008)/.198)-.5);
	float warp=texture(burl,u*vec2(.73,1.3)).r-.45;
	float knots=texture(grain,u*vec2(.16,.71)).g;
	float line=texture(burl,u*vec2(.34,4.23)+vec2(0.,warp*.076)).g;
	float cut=1.-smoothstep(.479,.502,gap);
	float rib=sin(187.*p.y+line*8.+warp*11.);
	if(trunk){
		line=texture(grain,u*vec2(1.7,.28)).r;
		rib=sin(p.x*117.+1.97*warp);
		cut=.86+.14*cos(p.y*35.+2.7*warp);
	}
	float layer=trunk?.61:fract(sin(id*49.7+seed)*226.3);
	vec3 c=mix(vec3(.108,.047,.022),vec3(.34,.18,.079),layer*.56+.37*warp+line*.51);
	ALBEDO=c*.68*(.35+knots+.48*line+.09*rib)*(.36+.64*cut);
	ROUGHNESS=.35+.33*(1.-line)+.14*(1.-cut);
	float wet=0.;
	for(int j=0;j<wet_count;j++){
		vec4 spot=upper_wet[j];
		float r=length((world-spot.xyz)*vec3(1.,1.6,1.));
		wet=max(wet,1.-smoothstep(.0,max(.08,spot.w),r+.15*warp));
	}
	ALBEDO*=1.-wet*.51;
	ROUGHNESS=mix(ROUGHNESS,.115,wet);
	SPECULAR=.35+wet*.28;
	NORMAL=normalize(NORMAL+vec3(rib*.041,warp*.126,.023*line));
}
