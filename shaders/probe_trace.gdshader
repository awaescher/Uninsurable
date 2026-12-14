shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform int samples=48;
uniform int segments=2;
const vec3 LIMIT=vec3(48.,42.,96.);

// A DDA in cell space. RGB is diffuse reflectance or emitter radiance.
// Return a face normal and precise hit point so secondary rays start in air.
vec4 walk(vec3 origin,vec3 direction,out vec3 normal,out vec3 hit){
	vec3 cell=floor(origin);
	vec3 stepdir=sign(direction);
	vec3 delta=1./max(abs(direction),vec3(.00001));
	vec3 edge=(.5+stepdir*(cell+.5-origin))*delta;
	normal=vec3(0.);
	hit=origin;
	for(int i=0;i<70;i++){
		vec3 axis=vec3(0.);
		if(edge.x<edge.y && edge.x<edge.z) axis.x=1.;
		else if(edge.y<edge.z) axis.y=1.;
		else axis.z=1.;
		float t=dot(axis,edge);
		cell+=axis*stepdir;
		if(any(lessThan(cell,vec3(0.))) || any(greaterThanEqual(cell,LIMIT))) break;
		edge+=axis*delta;
		vec4 value=texelFetch(field,ivec2(int(cell.x+cell.y*48.),int(cell.z)),0);
		if(value.a>.03){
			normal=-axis*stepdir;
			hit=origin+direction*t+normal*.013;
			return value;
		}
	}
	return vec4(0.);
}
vec3 fibonacci(float i,float count){
	float z=1.-(2.*i+1.)/count;
	float a=i*2.39996323;
	return vec3(cos(a)*sqrt(1.-z*z),z,sin(a)*sqrt(1.-z*z));
}
void fragment(){
	vec2 index=floor(UV*vec2(512.,14.));
	vec3 cell=vec3(mod(index.x,16.)*3.+1.5,index.y*3.+1.5,floor(index.x/16.)*3.+1.5);
	vec3 energy=vec3(0.);
	for(int i=0;i<144;i++){
		if(i>=samples) break;
		vec3 dir=fibonacci(float(i),float(samples));
		vec3 origin=cell;
		vec3 weight=vec3(1.);
		for(int j=0;j<5;j++){
			if(j>=segments) break;
			vec3 normal,hit;
			vec4 a=walk(origin,dir,normal,hit);
			if(a.a<.03) break;
			if(a.a>.45){
				energy+=weight*a.rgb;
				break;
			}
			weight*=a.rgb;
			origin=hit;
			int k=(i*(37+6*j)+13+23*j)%samples;
			dir=normalize(normal+fibonacci(float(k),float(samples)));
		}
	}
	COLOR=vec4(energy*(5.0/float(samples)),1.);
}
