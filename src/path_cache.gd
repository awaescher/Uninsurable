extends RefCounted
## Optional Vulkan path. This cache estimates diffuse irradiance at fixed
## world-space probes. Direct lighting and camera visibility remain rasterized.
## Only plain snapshots cross to the render thread. No scene access there.
const WIDTH=512
const HEIGHT=14
const LIMIT=16384
const COMPUTE="""#version 460
#extension GL_EXT_ray_query : require
layout(local_size_x=8,local_size_y=2) in;
layout(set=0,binding=0) uniform accelerationStructureEXT room;
layout(set=0,binding=1,rgba16f) uniform writeonly image2D probes;
layout(set=0,binding=2,std430) readonly buffer Finishes { vec4 paint[]; };

float random01(inout uint x) {
    x=x*1664525u+1013904223u;
    uint y=(x^(x>>16u))*2246822519u;
    return float(y^(y>>13u))*2.3283064365386963e-10;
}
vec3 sphere(float z,float angle) {
    return vec3(vec2(cos(angle),sin(angle))*sqrt(max(0.,1.-z*z)),z);
}
void main() {
    ivec2 px=ivec2(gl_GlobalInvocationID.xy);
    vec3 center=vec3(px.x%16,px.y,px.x/16)*1.2+vec3(-9.,-1.,-18.6);
    vec3 light=vec3(0.);
    uint seed=uint(px.x+512*px.y+1)*1597334677u;
    float phase=random01(seed)*6.2831853;
    for(int s=0;s<192;++s) {
        vec3 pos=center;
        vec3 dir=sphere(1.-(float(s)+.5)/96.,float(s)*2.39996323+phase);
        vec3 weight=vec3(1.);
        for(int bounce=0;bounce<5;++bounce) {
            rayQueryEXT query;
            rayQueryInitializeEXT(query,room,gl_RayFlagsOpaqueEXT,255u,pos,.004,dir,52.);
            while(rayQueryProceedEXT(query)) {}
            if(rayQueryGetIntersectionTypeEXT(query,true)==gl_RayQueryCommittedIntersectionNoneEXT) break;
            uint id=rayQueryGetIntersectionInstanceCustomIndexEXT(query,true);
            vec4 value=paint[id];
            if(value.w>.5) {light+=weight*value.rgb; break;}
            weight*=value.rgb;
            float t=rayQueryGetIntersectionTEXT(query,true);
            vec3 local=rayQueryGetIntersectionObjectRayOriginEXT(query,true)+t*rayQueryGetIntersectionObjectRayDirectionEXT(query,true);
            vec3 a=abs(local);
            vec3 axis=a.x>a.y && a.x>a.z ? vec3(1,0,0) : a.y>a.z ? vec3(0,1,0) : vec3(0,0,1);
            vec3 normal=normalize(axis*mat3(rayQueryGetIntersectionWorldToObjectEXT(query,true)));
            if(dot(dir,normal)>0.) normal=-normal;
            pos+=dir*t+normal*.006;
            float z=random01(seed)*2.-1.;
            dir=normalize(normal+sphere(z,random01(seed)*6.2831853));
        }
    }
    imageStore(probes,px,vec4(light*(5./192.),1.));
}
"""

var shader:RID
var pipeline:RID
var bottom:RID
var top:RID
var finish:RID
var output:RID
var uniforms:RID
var owned:Array[RID]=[]
var texture:Texture2DRD
var failed=false
var pending=false
var closed=false
var ready_callback:Callable
var signature=-1

static func compile(rd):
	var src=RDShaderSource.new()
	src.source_compute=COMPUTE
	return rd.shader_compile_spirv_from_source(src,false)

func keep(r:RID)->RID:
	if r.is_valid(): owned.push_front(r)
	return r

func initialize(rd):
	var spv=compile(rd)
	if spv==null or not spv.compile_error_compute.is_empty():
		if spv: print("Ray query compiler ",spv.compile_error_compute)
		return false
	shader=keep(rd.shader_create_from_spirv(spv))
	if not shader.is_valid(): return false
	pipeline=keep(rd.compute_pipeline_create(shader))
	if not pipeline.is_valid(): return false
	var verts=PackedVector3Array()
	for i in 8:
		verts.append(Vector3(i&1,(i>>1)&1,(i>>2)&1)-Vector3.ONE*.5)
	var indices=PackedInt32Array([0,2,1,2,3,1,4,5,6,6,5,7,0,4,2,2,4,6,1,3,5,5,3,7,0,1,4,1,5,4,2,6,3,3,6,7])
	var input=RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT
	var geo=RDAccelerationStructureGeometry.new()
	geo.flags=RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
	geo.vertex_stride=12
	geo.vertex_count=8
	geo.vertex_format=RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
	geo.vertex_buffer=keep(rd.vertex_buffer_create(96,verts.to_byte_array(),input))
	geo.index_buffer=keep(rd.index_buffer_create(indices.size(),RenderingDevice.INDEX_BUFFER_FORMAT_UINT32,indices.to_byte_array(),false,input))
	geo.index_count=indices.size()
	if not geo.vertex_buffer.is_valid() or not geo.index_buffer.is_valid(): return false
	bottom=keep(rd.blas_create([geo],0))
	if not bottom.is_valid() or rd.blas_build(bottom)!=OK: return false
	top=keep(rd.tlas_create(LIMIT,RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_BUILD_BIT))
	finish=keep(rd.storage_buffer_create(LIMIT*16))
	var format=RDTextureFormat.new()
	format.width=WIDTH
	format.height=HEIGHT
	format.format=RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.usage_bits=RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	output=keep(rd.texture_create(format,RDTextureView.new()))
	if not top.is_valid() or not finish.is_valid() or not output.is_valid(): return false
	var bindings:Array[RDUniform]=[]
	for kind in [RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE,RenderingDevice.UNIFORM_TYPE_IMAGE,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER]:
		var binding=RDUniform.new()
		binding.uniform_type=kind
		binding.binding=bindings.size()
		binding.add_id([top,output,finish][binding.binding])
		bindings.append(binding)
	uniforms=keep(rd.uniform_set_create(bindings,shader,0))
	return uniforms.is_valid()

func queue(poses:Array[Transform3D],colors:PackedColorArray,stamp:int):
	if pending or failed or closed: return
	if poses.is_empty() or poses.size()>LIMIT:
		pending=true
		complete.call_deferred(false,stamp)
		return
	pending=true
	RenderingServer.call_on_render_thread(dispatch.bind(poses,colors.to_byte_array(),stamp))

func dispatch(poses,data,stamp):
	var rd=RenderingServer.get_rendering_device()
	if not rd or (not uniforms.is_valid() and not initialize(rd)):
		complete.call_deferred(false,stamp)
		return
	var instances:Array[RDAccelerationStructureInstance]=[]
	for pose in poses:
		var inst=RDAccelerationStructureInstance.new()
		inst.transform=pose
		inst.id=instances.size()
		inst.blas=bottom
		instances.append(inst)
	if rd.tlas_build(top,instances)!=OK or rd.buffer_update(finish,0,data.size(),data)!=OK:
		complete.call_deferred(false,stamp)
		return
	var list=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list,pipeline)
	rd.compute_list_bind_uniform_set(list,uniforms,0)
	rd.compute_list_dispatch(list,WIDTH/8,HEIGHT/2,1)
	rd.compute_list_end()
	complete.call_deferred(true,stamp)

func complete(success,stamp):
	if closed: return
	pending=false
	failed=not success
	signature=stamp
	if success and not texture:
		texture=Texture2DRD.new()
		texture.texture_rd_rid=output
	if ready_callback.is_valid(): ready_callback.call()

func close():
	closed=true
	if texture: texture.texture_rd_rid=RID()
	RenderingServer.call_on_render_thread(release)

func release():
	var rd=RenderingServer.get_rendering_device()
	for rid in owned: rd.free_rid(rid)
	owned.clear()
