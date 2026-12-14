extends RefCounted
## Compact, camera-facing substitutes for Godot vertex and volume shaders.
## Never create scene nodes or draw from gameplay randomness. Use the same
## simulation clocks for regular time, slow motion and frozen photo mode.
const RecordedBatch=preload("res://src/ue_multimesh.gd")
const DUST=Color(.73,.76,.69,.36)
const RED=Color(.27,.015,.037,.47)
const WATER=Color(.64,.91,.98,.69)
const SPARK=Color(1.,.51,.16)
const SCALES=[.27,.61,1.]
var batches={}
var camera:Transform3D
var quad=QuadMesh.new()
var prism=PrismMesh.new()
var cube=BoxMesh.new()
var directions=PackedVector3Array()
var scales=PackedVector3Array()

class Group extends RecordedBatch:
	var material=StandardMaterial3D.new()
	var count=0
	var flags=16

	func place(t:Transform3D):
		if count>=instance_count: instance_count=maxi(16,instance_count*2)
		set_pose(count,t)
		count+=1

func _init():
	var random=RandomNumberGenerator.new()
	random.seed=72381
	for i in 256:
		directions.append(Vector3(random.randf()-.5,random.randf()-.5,random.randf()-.5).normalized())
		scales.append(Vector3(random.randf(),random.randf(),random.randf()))

func begin(view:Camera3D):
	if view: camera=view.global_transform
	for batch in batches.values(): batch.count=0

func group(key:String,mesh:Mesh,color:Color,glow=0.,hand=false)->Group:
	if batches.has(key): return batches[key]
	var batch=Group.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	var mat=batch.material
	mat.resource_name="dust_sprite" if mesh==quad else key
	mat.albedo_color=color
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if color.a<1.: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow>0.:
		mat.emission_enabled=true
		mat.emission=color
		mat.emission_energy_multiplier=glow
	if hand: batch.flags|=1
	batches[key]=batch
	return batch

func haze(pos:Vector3,width:float,strength:float,blood=false,height=0.,hand=false):
	if strength<.04 or width<.002: return
	var step=0 if strength<.31 else 1 if strength<.71 else 2
	var color=RED if blood else DUST
	color.a*=SCALES[step]
	var batch=group(("mist" if blood else "vent" if hand else "dust")+str(step),quad,color,.035,hand)
	var size=Vector3(width,height if height>0. else width,1.)
	batch.place(Transform3D(camera.basis.scaled_local(size),pos))

func emit(node:GeometryInstance3D,shader:String):
	var t=node.global_transform
	var p=t.origin
	var clock=node.get_instance_shader_parameter("age")
	var age=float(clock) if clock!=null else 0.
	match shader:
		"downpour","motes":
			ambient(node,shader=="downpour")
		"stage_haze":
			var color:Color=node.material_override.get_shader_parameter("tint")
			color.a=.19
			group("beam"+color.to_html(),quad,color,.92).place(t)
		"powder","silt":
			var broad=shader=="silt"
			var duration=1.86 if broad else .54
			var force=node.get_instance_shader_parameter("power" if broad else "strength")
			if not force: return
			var rush=1.-exp(-age*(7.9 if broad else 16.))
			var width=(.23+force*(1.64 if broad else .51)*rush)
			var ground=broad and node.get_instance_shader_parameter("ground")
			var drift=t.basis.z*(.5 if broad else .18)
			for i in 4:
				var pos=p+(drift+directions[i]*width*.25)*rush
				if ground: pos.y=p.y+width*.09
				haze(pos,width,.81*(1.-smoothstep(.19,duration,age)),false,width*.31 if ground else width)
		"rolling_dust":
			var span=node.get_instance_shader_parameter("bounds")
			var fade=node.get_instance_shader_parameter("fade")
			if not span or not fade: return
			for i in 19:
				var dist=(float(i)/18.-.5)*span.x
				var side=directions[i].z*span.z*.26
				var pos=t*Vector3(dist,span.y*(.24+.17*scales[i].x),side)
				haze(pos,span.z*(.38+.28*scales[i].z),fade,false,span.y*.97)
		"contact_mist":
			var progress=node.get_instance_shader_parameter("progress")
			var reach=node.get_instance_shader_parameter("reach")
			if progress==null or not reach: return
			var rush=1.-exp(-progress*6.)
			for i in 3:
				var center=t*Vector3(0.,-.13*progress*progress,reach*rush*(.08+i*.23))
				haze(center,.16+rush*.48,1.-smoothstep(.21,.98,progress),true)
		"fog":
			var hue=node.get_instance_shader_parameter("hue")
			if hue is Color or hue is Vector4:
				var color=Color(hue.x,hue.y,hue.z,hue.w) if hue is Vector4 else hue
				haze(p,t.basis.x.length(),color.a*1.6,color.g<.03)
		"vent":
			var density=node.get_instance_shader_parameter("density")
			if density: haze(p,t.basis.x.length(),density*(1.-age),false,0.,true)
		"flare":
			var pulse=node.get_instance_shader_parameter("pulse")
			if pulse:
				var size=t.basis.x.length()*(.32+.54*pulse)
				var batch=group("flare",quad,Color(1.,.59,.18,.82),9.,true)
				batch.place(Transform3D(camera.basis.scaled_local(Vector3(size,size,1.)),p))
		"wake":
			var batch=group("wake",quad,Color(.86,.95,1.,.29),.72)
			batch.place(t)
		"bath_fall":
			var batch=group("cascade",cube,Color(.39,.8,.86,.54),.24)
			for i in 10:
				var a=float(i)*.1
				var b=a+.1
				var start=t*Vector3(0.,-1.52*a*a,.77*a)
				var end=t*Vector3(0.,-1.52*b*b,.77*b)
				var dir=end-start
				var basis=Basis(t.basis.x.normalized()*(.64+.12*a),dir,t.basis.x.cross(dir).normalized()*.01)
				batch.place(Transform3D(basis,(start+end)*.5))
		"contact_drops","bath_spray","arc","grit","slivers","powder_grains":
			spray(node,shader,t,age)

# Sample the actual emitters. Roof leaks have different heights and may
# disappear or move when their supporting panels fail.
func ambient(node:MultiMeshInstance3D,rain:bool):
	var source=node.multimesh as RecordedBatch
	if not source: return
	var tick=node.material_override.get_shader_parameter("time")
	var time=float(tick) if tick!=null else .0
	var batch=group("rain",cube,Color(.54,.82,1.,.51),.64) if rain else group("motes",quad,Color(1.,.78,.41,.81),1.2)
	var stride=1 if source.instance_count<140 else 3 if rain else 7
	var transform=node.global_transform
	for i in range(0,source.instance_count,stride):
		var h=scales[i&255]
		var t=transform*source.get_pose(i)
		if rain:
			var phase=.5-fposmod(time*(1.+h.y*.53)+h.x,1.)
			t.origin+=t.basis*Vector3(phase*.036,phase,0.)
			t.basis.y*=.017
		else:
			t.origin+=Vector3(sin(time*.63+h.y*22.),sin(time*.61+h.x*21.),cos(time*.38+h.z*34.))*.39
			t.basis=camera.basis.scaled_local(Vector3(.028,.028,1.))
		batch.place(t)

func spray(node:GeometryInstance3D,shader:String,t:Transform3D,age:float):
	var water=shader=="bath_spray"
	var spark=shader=="arc"
	var red=shader=="contact_drops"
	var grit=shader=="grit"
	var small=shader=="powder_grains"
	var power=1.
	var axis=t.basis.z
	var key="phase"
	var count=16 if small else 52
	var batch:Group
	if water:
		power=sqrt(node.get_instance_shader_parameter("amplitude"))
		key="salt"
		batch=group("spray",prism,WATER,.21)
	elif red:
		age=node.get_instance_shader_parameter("progress")
		power=node.get_instance_shader_parameter("reach")
		key="variation"
		batch=group("contact",prism,Color("45040f"))
	elif spark or grit:
		axis=node.get_instance_shader_parameter("push")
		count=88 if spark else 42
		batch=group("spark",cube,SPARK,8.) if spark else group("mineral",prism,Color("c9c6ba"))
	else:
		if not small:
			key="seed_offset"
			axis=node.get_instance_shader_parameter("rebound")
			power=node.get_instance_shader_parameter("power")
		batch=group("mineral",prism,Color("c9c6ba"))
	var seed_value=node.get_instance_shader_parameter(key)
	if seed_value==null: return
	var start=int(absf(seed_value)*8.57)
	for i in count:
		var index=(start+i)&255
		var h=scales[index]
		var dir=directions[index]
		var pos=t.origin
		var velocity:Vector3
		var width:float
		var length:float
		var time=age-.04*h.z
		if time<=0.: continue
		if water:
			velocity=Vector3(dir.x*2.7,1.34+3.9*h.z*h.z,dir.z*2.7)*power
			pos+=velocity*time+Vector3.DOWN*6.57*time*time
			if pos.y<t.origin.y: continue
			velocity.y-=13.14*time
			width=(.009+.021*h.y*h.z)*power
			length=.012*velocity.length()
		elif red:
			var span=t.basis*Vector3(dir.x*.47,dir.y*.47,power*h.z if h.y>.33 else -.26)
			var rush=1.-exp(-time*6.)
			pos+=span*rush+Vector3.DOWN*.47*time*time
			velocity=span*(1.-rush)+Vector3.DOWN*time*.21
			width=(.006+.012*h.x)*(1.-smoothstep(.54,1.,age))
			length=width+.041*velocity.length()
		else:
			if spark: time-=.29 if h.z>.84 else .118 if h.z>.62 else 0.
			var life=(.21+.84*h.z)*(.39 if small else 1.)
			if time<=0. or time>=life: continue
			var drag=exp(-2.2*time)
			velocity=(axis+dir*1.24+Vector3.UP*.28).normalized()*(1.6+h.x*7.7)*power*(.35 if small else 1.)
			pos+=velocity*(1.-drag)/2.2+Vector3.DOWN*5.6*time*time
			if pos.y<-.05: continue
			velocity=velocity*drag+Vector3.DOWN*11.2*time
			width=(.008 if spark else .012+.059*pow(h.y,5.))*(1.-smoothstep(life*.65,life,time))
			length=velocity.length()*.011 if spark else 1.71*width
		if width<.001 or length<.001 or velocity.is_zero_approx(): continue
		var up=Vector3.RIGHT if absf(velocity.normalized().y)>.94 else Vector3.UP
		var basis=Basis.looking_at(velocity,up).scaled_local(Vector3(width,width,length))
		batch.place(Transform3D(basis,pos))
