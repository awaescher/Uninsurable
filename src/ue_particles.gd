extends RefCounted
## Compact, camera-facing substitutes for Godot vertex and volume shaders.
## Never create scene nodes or draw from gameplay randomness. Use the same
## simulation clocks for regular time, slow motion and frozen photo mode.
const RecordedBatch=preload("res://src/ue_multimesh.gd")
const DUST=Color(.73,.76,.69,.36)
const RED=Color(.27,.015,.037,.47)
const WATER=Color(.64,.91,.98,.69)
const SCALES=[.27,.61,1.]
var batches={}
var camera:Transform3D
var quad=QuadMesh.new()
var prism=PrismMesh.new()
var cube=BoxMesh.new()
var directions=PackedVector3Array()
var scales=PackedVector3Array()
var spokes=PackedVector3Array()
var quality=3
var native_slivers=false
var compare_slivers=false
var sprays=StreamPeerBuffer.new()
var spray_count=0
var sent_noise=false
var check_bright:Array[Transform3D]=[]
var check_dark:Array[Transform3D]=[]
var plumes:Array[Group]=[]
const TONES=[.11,.30,.57,.91]
const DUST_COLORS=[Color(.73,.76,.69),Color(.79,.71,.62),Color(.55,.60,.69),Color(.66,.72,.76)]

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
	for i in 1024:
		directions.append(Vector3(random.randf()-.5,random.randf()-.5,random.randf()-.5).normalized())
		scales.append(Vector3(random.randf(),random.randf(),random.randf()))
		var angle=scales[i].x*TAU
		spokes.append(Vector3(cos(angle),sin(angle),0.))

func begin(view:Camera3D,theme=0,detail=3):
	sprays.clear()
	spray_count=0
	check_bright.clear()
	check_dark.clear()
	quality=clampi(detail,0,3)
	plumes.clear()
	theme=clampi(theme,0,DUST_COLORS.size()-1)
	for i in TONES.size():
		var color:Color=DUST_COLORS[theme]
		color.a=.41*TONES[i]
		plumes.append(group("silt%d_%d"%[theme,i],quad,color,.07))
	if view: camera=view.global_transform
	for batch in batches.values(): batch.count=0

func group(key:String,mesh:Mesh,color:Color,glow=0.,hand=false)->Group:
	if batches.has(key): return batches[key]
	var batch=Group.new()
	batch.dense=true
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
		"powder": contact(node,t,age)
		"silt": silt(node,t,age)
		"rolling_dust": roll(node,t,age)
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
		"wake": wake(node,t)
		"bath_fall": cascade(node,t)
		"arc","grit": shower(node,age,shader=="arc")
		"slivers": slivers(node,p,age)
		"powder_grains": grains(node,t,age)
		"contact_drops","bath_spray": spray(node,shader,t,age)
		"bath_sheet": crown(node,t,age)

# Rebuild the trail about its exact centreline for the detached camera.
# Taper away from the head with symmetric, progressively broader wisps.
func wake(node:GeometryInstance3D,t:Transform3D):
	var along=t.basis.y
	var side=along.normalized().cross((camera.origin-t.origin).normalized())
	var lateral=smoothstep(.003,.22,side.length())
	if lateral<.01: return
	var gold=node.get_instance_shader_parameter("gold")
	var hostile=node.get_instance_shader_parameter("hostile")
	var still:float=node.get_instance_shader_parameter("still")
	var phase:float=node.get_instance_shader_parameter("phase")
	var hue=Color(1.,.75,.28,.36) if gold else Color(.99,.74,.51,.28) if hostile else Color(.68,.92,.99,.28)
	var batch=group("wake"+hue.to_html(),quad,hue,.85)
	side=side.normalized()*t.basis.x.length()*lateral*(1.-still*.86)
	var normal=side.cross(along).normalized()
	for i in 5:
		var q=(i+.5)*.2
		var point=t.origin+along*(.5-q)
		var width=(.21+.53*q+.064*cos(q*33.-phase*1.6))*(1.-smoothstep(.48,1.,q))
		batch.place(Transform3D(Basis(side*width,along*.39,normal),point))

func cascade_point(t:Transform3D,x:float,u:float,time:float)->Vector3:
	var wave=sin(x*62.+time*3.+u*7.)+.39*cos(u*18.-time*21.+x*39.)
	return t*Vector3((x-.5)*(.64+.12*u)+.014*wave*u,-1.52*u*u,(.77+.023*wave)*u+.056*absf(x-.5))

# The curtain follows the bath clock. Separate narrow strands accelerate
# towards the pool and merge into a soft spray along the waterline.
func cascade(node:GeometryInstance3D,t:Transform3D):
	var clock=node.material_override.get_shader_parameter("bath_time")
	var time=float(clock) if clock!=null else 0.
	var batch=group("cascade",cube,Color(.39,.8,.86,.39),.24)
	var foam=group("foam",cube,Color(.81,.95,.98,.69),.55)
	var mist=group("spindrift",quad,Color(.67,.94,.98,.28),.18)
	for i in 12:
		var start=cascade_point(t,.5,i/12.,time)
		var end=cascade_point(t,.5,(i+1)/12.,time)
		var dir=end-start
		var basis=Basis(t.basis.x.normalized()*(.65+.12*i/12.),dir,t.basis.x.cross(dir).normalized()*.01)
		batch.place(Transform3D(basis,(start+end)*.5))
	for i in [13,20,28,38][quality]:
		var h=scales[i]
		var q=fposmod(time*(1.14+h.z*.21)+h.y,1.)
		var p=cascade_point(t,h.x,q,time)
		var tangent=cascade_point(t,h.x,q+.02,time)-p
		streak(foam,p,tangent,.006+h.y*.012,.025+q*(.043+h.z*.17))
		if i<6:
			var size=.19+.12*sin(time*6.+i*1.75)
			var pos=cascade_point(t,(i+.5)/6.,.994,time)
			mist.place(Transform3D(camera.basis.scaled_local(Vector3(size*1.5,size*.63,1.)),pos))

# Sample the actual emitters. Roof leaks have different heights and may
# disappear or move when their supporting panels fail.
func ambient(node:MultiMeshInstance3D,rain:bool):
	var source=node.multimesh as RecordedBatch
	if not source: return
	var tick=node.material_override.get_shader_parameter("time")
	var time=float(tick) if tick!=null else .0
	var batch=group("rain",cube,Color(.54,.82,1.,.51),.64) if rain else group("motes",quad,Color(1.,.78,.41,.81),1.2)
	var stride=1 if source.instance_count<140 else [4,3,2,1][quality] if rain else [8,6,4,2][quality]
	var transform=node.global_transform
	for i in range(0,source.instance_count,stride):
		var h=scales[i&1023]
		var t=transform*source.get_pose(i)
		if rain:
			var phase=.5-fposmod(time*(1.+h.y*.53)+h.x,1.)
			t.origin+=t.basis*Vector3(phase*.036,phase,0.)
			t.basis.y*=.017
		else:
			t.origin+=Vector3(sin(time*.63+h.y*22.),sin(time*.61+h.x*21.),cos(time*.38+h.z*34.))*.39
			t.basis=camera.basis.scaled_local(Vector3(.028,.028,1.))
		batch.place(t)

# Project an oriented ellipsoid into the current camera plane. End-on views
# see the broad base. Side views keep the direction of the spreading jet.
func puff(p:Vector3,axis:Vector3,diameter:float,span:float,amount:float,twist:float):
	if amount<.024 or diameter<.006: return
	var eye=p-camera.origin
	if eye.dot(camera.basis.z)>.5*maxf(diameter,span): return
	# A particle close to the eye should drift past, never fill the frame
	# with a flat opaque polygon. World-space depth fade handles solid edges.
	var strength=amount*smoothstep(.02,.18*diameter+.036,eye.length())
	if strength<.025: return
	var projected=axis-camera.basis.z*camera.basis.z.dot(axis)
	var factor=clampf(projected.length_squared(),0.,1.)
	var length=sqrt(lerpf(diameter*diameter,span*span,factor))
	var tangent=projected.normalized() if factor>.0001 else camera.basis.y
	var side=tangent.cross(camera.basis.z)
	var step=0 if strength<.19 else 1 if strength<.46 else 2 if strength<.78 else 3
	var shade=TONES[step]
	var fade=clampf(sqrt(strength/shade),.50,1.29)
	var batch=plumes[step]
	# Rotate texture independently of the shape, with a nonuniform scale
	# applied in the projected basis. The stream retains shear for instances.
	var basis=Basis(side*diameter*fade,tangent*length*fade,camera.basis.z)
	batch.place(Transform3D(basis*Basis(Vector3.BACK,twist),p))

func contact(node:GeometryInstance3D,t:Transform3D,age:float):
	var strength=node.get_instance_shader_parameter("strength")
	if not strength or age>=.54: return
	var phase:float=node.get_instance_shader_parameter("phase")
	var split:float=node.get_instance_shader_parameter("split")
	var kick:Vector3=t.basis*node.get_instance_shader_parameter("kick")
	var flank:Vector3=t.basis*node.get_instance_shader_parameter("outflow")
	var rush=1.-exp(-age*23.)
	var center=t.origin+Vector3.UP*(age*age*.31)
	var weight=strength*(1.-smoothstep(.084,.54,age))
	var reach=.043+(.193+.041*fposmod(phase,1.))*rush
	var width=.056+.184*rush+.09*age
	puff(center+kick*reach*.52,kick,width,reach*1.35,weight,phase-age*2.7)
	if split>.05:
		puff(center+flank*reach*.70,flank,width*.8,reach*1.55,weight*split,phase+age*2.2)
	for i in 5:
		var theta=phase+float(i)*TAU*.2
		var radial=t.basis.x*cos(theta)+t.basis.y*sin(theta)
		var point=center+(radial*(.119+.053*sin(theta*2.))+.046*t.basis.z)*rush
		puff(point,radial,width*.57,width,.54*strength*(1.-smoothstep(.061,.32,age)),theta+age)

func silt(node:GeometryInstance3D,t:Transform3D,age:float):
	var power=node.get_instance_shader_parameter("power")
	if not power or age>=1.86: return
	var seed_offset:float=node.get_instance_shader_parameter("seed_offset")
	var ground=node.get_instance_shader_parameter("ground")
	var spread=1.-exp(-age*4.4)
	var rush=1.-exp(-age*7.9)
	var swell=1.-exp(-age*2.7)
	var scale=.54+.48*power
	var radius=(.15+.45*rush+.53*swell+.26*age)*scale
	var reach=(.26+1.29*rush+.74*swell+.37*age)*scale
	var gain=power*smoothstep(0.,.041,age)*(1.-smoothstep(.15,1.86,age))
	var center=t.origin+Vector3.UP*(.24*age*spread)
	var tangent=t.basis.z
	var phase=seed_offset*.39
	if ground:
		# A heavy landing casts a low, widening ring along the floor.
		for i in 9:
			var theta=phase+float(i)*TAU/9.
			var at=t.origin+Vector3(sin(theta)*.67*radius,.061*reach,cos(theta)*.67*radius)
			puff(at,Vector3.UP,radius*.92,reach*.16,gain*.48,theta-age)
		return
	var plane:Vector3=t.basis*node.get_instance_shader_parameter("facing")
	for i in 7:
		var h=scales[(int(seed_offset)+i)&1023]
		var theta=phase+i*2.4+age*(h.z-.5)
		var radial=t.basis.x*cos(theta)+t.basis.y*sin(theta)
		var axial=.16+i*.081
		var point=center+tangent*axial*reach+radial*(.16+.19*h.x)*radius
		point+=plane*maxf(.04-plane.dot(point-t.origin),0.)
		var size=radius*(.54+.34*h.y)
		puff(point,tangent,size,size*(1.17+h.z*.48),gain*(.56-.25*swell)*(.67+.53*h.z),theta)
	puff(center+tangent*reach*.31,tangent,radius*1.7,reach*.97,gain*.31,phase+age*.53)

func roll(node:GeometryInstance3D,t:Transform3D,age:float):
	var bounds=node.get_instance_shader_parameter("bounds")
	var fade=node.get_instance_shader_parameter("fade")
	if not bounds or not fade: return
	var span:float=node.get_instance_shader_parameter("span")
	var phase:float=node.get_instance_shader_parameter("phase")
	var width=.89+1.7*(1.-exp(-age*3.2))+.35*age
	var height=.62+2.67*(1.-exp(-age*1.36))+.38*age
	for i in 12:
		var h=scales[(int(phase*83)+i)&1023]
		var x=span*(float(i)/5.5-1.)
		var high=Vector3(x,height*(.29+.21*h.y),width*(h.x-.5))
		puff(t*high,Vector3.UP,width*(.72+h.z*.41),height*.96,fade*(.47+.31*h.z),x+age*.63)
		for side in [-1.,1.]:
			var p=Vector3(x,.26+.36*h.y,width*side*(.66+.24*h.z))
			puff(t*p,Vector3.UP,width*1.03,.82+.33*age,fade*(1.-smoothstep(.76,2.52,age)),x+side*age)

func fog_volume(node:FogVolume):
	if not node.is_visible_in_tree() or node.is_queued_for_deletion(): return
	var mat=node.material as ShaderMaterial
	if not mat: return
	var strength=mat.get_shader_parameter("amount")
	if not strength or strength<.008: return
	var phase:float=mat.get_shader_parameter("variation")
	var age:float=mat.get_shader_parameter("age")
	for i in 3:
		var h=directions[(int(phase*31.)+i)&1023]
		var p=node.global_position+node.size*h*.21
		puff(p,Vector3.UP,node.size.x*.76,node.size.y*.91,strength*.76,phase+i*2.3+age*h.x)


# All trajectories use the shader's own simulation age. Animation is
# independent of render frame rate and never advances during a photo.
func slivers(node:MultiMeshInstance3D,origin:Vector3,age:float):
	var seed_value=node.get_instance_shader_parameter("seed_offset")
	if seed_value==null: return
	var n:Vector3=node.get_instance_shader_parameter("surface")
	var incoming:Vector3=node.get_instance_shader_parameter("incoming")
	var rebound:Vector3=node.get_instance_shader_parameter("rebound")
	var power:float=node.get_instance_shader_parameter("power")
	var shutter:float=node.get_instance_shader_parameter("shutter")
	var bright=group("flake",node.multimesh.mesh,Color("d6d3c7"),.14)
	var dark=group("shale",node.multimesh.mesh,Color("636965"),.08)
	var side=n.cross(Vector3.RIGHT if absf(n.y)>.95 else Vector3.UP).normalized()
	var along=n.cross(side)
	var start=int(seed_value*8.57)
	# Scale the short-lived layer by the emitter's authored particle budget.
	# Persistent scene fragments have a separate, unmodified stream.
	var count=mini(node.multimesh.instance_count,[68,124,224,360][quality])
	if native_slivers:
		# The two normal placement records carry the authored mesh and materials.
		# Unreal owns the live slots. No per-particle transforms cross the link.
		if not spray_count:
			var hidden=Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO)
			bright.place(hidden)
			dark.place(hidden)
		spray_count+=1
		sprays.put_u32(start&1023)
		sprays.put_u32(count)
		sprays.put_float(age)
		sprays.put_float(power)
		sprays.put_float(shutter)
		for v in [origin,n,incoming,rebound]:
			sprays.put_float(v.x)
			sprays.put_float(v.y)
			sprays.put_float(v.z)
		if not compare_slivers: return
	for i in count:
		var j=(start+i)&1023
		var h=scales[j]
		var b=scales[(j+193)&1023]
		var c=scales[(j+509)&1023]
		var time=age-.018*b.y-(.133*b.y*b.y if c.x>.77 else 0.)
		var life=.36+.61*c.y
		if time<=0. or time>=life: continue
		var radial=side*spokes[j].x+along*spokes[j].y
		var shaft=incoming if c.x<.34 else rebound
		var fan=n*(.09+.59*b.x)+radial if c.x>.64 else shaft+radial*(.1+1.28*b.x)
		var dir=(fan+n*maxf(0.,.06-n.dot(fan))).normalized()
		var flake=pow(h.y,6.)
		var drag=3.18-1.99*flake
		var v=dir*(4.1+12.7*h.z)*(1.-.39*flake)*(.66+.39*power)
		v.y+=.36+1.62*b.z
		var ease=exp(-time*drag)
		var g=5.1+5.*flake
		var pos=origin+v*((1.-ease)/drag)+Vector3.DOWN*(.5*g*time*time)
		if pos.y<-.025: continue
		var fade=smoothstep(0.,.009,time)*(1.-smoothstep(life*.66,life,time))*smoothstep(-.025,.046,pos.y)
		var width=(.005+.012*b.z+.065*flake*flake)*(.5+.47*power)*fade
		if width<.001: continue
		var basis=Basis(Vector3.RIGHT,b.x*TAU-time*(5.+13.*b.y))*Basis(Vector3.BACK,c.z*TAU+time*(8.+23.*c.y))
		var motion=v*ease+Vector3.DOWN*(g*time)
		var axis=motion.normalized()
		var stretch=axis*minf(1.26,.105*motion.length())*(1.-flake)*shutter
		basis.x+=stretch*axis.dot(basis.x)
		basis.y+=stretch*axis.dot(basis.y)
		basis.z+=stretch*axis.dot(basis.z)
		var scale=Vector3(.84+.71*b.x,.72+.33*b.x,.93+.35*b.x)*width
		var batch=dark if c.z<.34 else bright
		var pose=Transform3D(basis.scaled_local(scale),pos)
		if native_slivers:
			if batch==dark: check_dark.append(pose)
			else: check_bright.append(pose)
		else: batch.place(pose)

func write_sprays(buf:StreamPeerBuffer,instances:Dictionary,reset:bool):
	if reset: sent_noise=false
	if not spray_count: return
	buf.put_u8(24)
	buf.put_u32(instances[batches.flake.get_instance_id()][0].id)
	buf.put_u32(instances[batches.shale.get_instance_id()][0].id)
	buf.put_u8(int(not sent_noise))
	if not sent_noise:
		# Send the same random table once per room, independent of CPU RNGs.
		for table in [scales,spokes]:
			for v in table:
				buf.put_float(v.x)
				buf.put_float(v.y)
				buf.put_float(v.z)
		sent_noise=true
	buf.put_u32(spray_count)
	buf.put_data(sprays.data_array)
	buf.put_u8(int(compare_slivers))

func grains(node:GeometryInstance3D,t:Transform3D,age:float):
	var phase=node.get_instance_shader_parameter("phase")
	if phase==null or age>.31: return
	var kick:Vector3=node.get_instance_shader_parameter("kick")
	var outflow:Vector3=node.get_instance_shader_parameter("outflow")
	var split:float=node.get_instance_shader_parameter("split")
	var strength:float=node.get_instance_shader_parameter("strength")
	var batch=group("mineral",prism,Color("c9c6ba"),.13)
	var rush=1.-exp(-age*24.)
	for i in 43:
		var j=(int(phase*8.57)+i)&1023
		var h=scales[j]
		var side=spokes[j]
		var axis=side+Vector3.BACK*(.09+.53*h.z)
		if i<14: axis=kick+side*.37
		elif i<29: axis=axis.lerp(outflow+side*.23,split)
		axis=(t.basis*axis).normalized()
		var width=(.0028+.009*h.z)*(1.-smoothstep(.081,.16+.15*h.z,age))*strength
		if width<.001: continue
		var pos=t.origin+axis*(.12+h.y*.245)*rush+Vector3.DOWN*(3.1*age*age)
		streak(batch,pos,axis,width,width*2.47)

func streak(batch:Group,pos:Vector3,velocity:Vector3,width:float,length:float):
	if width<.001 or length<.001 or velocity.is_zero_approx(): return
	var up=Vector3.RIGHT if absf(velocity.normalized().y)>.94 else Vector3.UP
	var basis=Basis.looking_at(velocity,up).scaled_local(Vector3(width,width,length))
	batch.place(Transform3D(basis,pos))

func shower(node:MultiMeshInstance3D,age:float,spark:bool):
	var phase=node.get_instance_shader_parameter("phase")
	if phase==null: return
	var origin=node.global_position
	var push:Vector3=node.get_instance_shader_parameter("push")
	var batch=group("spark",cube,Color("ffb64b"),8.) if spark else group("mineral",prism,Color("c9c6ba"),.13)
	var hot=group("whitehot",cube,Color("fff1ba"),16.)
	var cold=group("embers",cube,Color("ff5316"),3.)
	var start=int(phase*8.57)
	var count=node.multimesh.visible_instance_count
	if count<0: count=node.multimesh.instance_count
	count=mini(count,[80,132,200,304][quality] if spark else [40,65,84,108][quality])
	for i in count:
		var j=(start+i)&1023
		var h=scales[j]
		var r=scales[(j+189)&1023]
		if spark:
			var time=age-r.y*.023-(.29 if h.z>.84 else .118 if h.z>.62 else 0.)
			var f=time/(.18+.86*r.z)
			if f<0. or f>=1.: continue
			var initial=(push*.48+h-Vector3(.5,.31,.5)).normalized()*(1.6+r.x*7.7)
			var drag=exp(-2.2*time)
			var pos=origin+initial*((1.-drag)/2.2)+Vector3.DOWN*5.6*time*time
			if pos.y<.012: continue
			var tangent=initial*drag+Vector3.DOWN*11.2*time
			var length=clampf(tangent.length()*(.004+r.z*.009),.012,.087)
			var width=(.005+.008*h.y)*(1.-f*.75)
			streak(hot if f<.17 else cold if f>.59 else batch,pos,tangent,width,length)
		else:
			var time=age-r.z*.065
			if time<0.: continue
			var w=(.013+r.z*.044)*(1.-smoothstep(.44+r.x*.73,.63+r.x*.73,time))
			if w<.001: continue
			var dir=(h-Vector3(.502,.401,.497)+push*.34).normalized()
			var pos=origin+dir*(.14+(1.-exp(-2.2*time))*(1.+r.y*4.2))+Vector3.DOWN*4.93*time*time
			if pos.y<-.03: continue
			var spin=Basis(directions[j],TAU*h.z+(6.+h.x*16.)*time)
			batch.place(Transform3D(spin.scaled_local(Vector3(w,w*.51,w*1.43)),pos))

func spray(node:GeometryInstance3D,shader:String,t:Transform3D,age:float):
	var water=shader=="bath_spray"
	var power=sqrt(node.get_instance_shader_parameter("amplitude")) if water else node.get_instance_shader_parameter("reach")
	if not water: age=node.get_instance_shader_parameter("progress")
	var seed_value=node.get_instance_shader_parameter("salt" if water else "variation")
	if seed_value==null: return
	var batch=group("spray",prism,WATER,.21) if water else group("contact",prism,Color("45040f"))
	var start=int(absf(seed_value)*8.57)
	for i in ([52,88,128,196][quality] if water else 52):
		var index=(start+i)&1023
		var h=scales[index]
		if water:
			var time=age-h.y*h.y*.097
			var y=time*((1.34+3.9*h.z*h.z)*power-6.57*time)
			if time<=0. or y<=0.: continue
			var side=Vector3(spokes[index].x,0.,spokes[index].y)*(.4+h.y*2.36)*power
			var pos=t.origin+side*(time+.02)+Vector3.UP*y
			var vel=side+Vector3.UP*((1.34+3.9*h.z*h.z)*power-13.14*time)
			var width=(.006+.021*h.y*h.z)*power*smoothstep(0.,.061,y)*(1.-smoothstep(.55,1.42,time))
			streak(batch,pos,vel,width,.012*vel.length()*minf(power,1.32))
		else:
			var time=age-.04*h.z
			if time<=0.: continue
			var dir=directions[index]
			var span=t.basis*Vector3(dir.x*.47,dir.y*.47,power*h.z if h.y>.33 else -.26)
			var rush=1.-exp(-time*6.)
			var pos=t.origin+span*rush+Vector3.DOWN*.47*time*time
			var velocity=span*(1.-rush)+Vector3.DOWN*time*.21
			var width=(.006+.012*h.x)*(1.-smoothstep(.54,1.,age))
			streak(batch,pos,velocity,width,width+.041*velocity.length())


# The sheet expands from the same clock, salt and amplitude as the droplets.
# Use narrow, outward-leaning ribbons with a broken rim of aerated foam.
func crown(node:GeometryInstance3D,t:Transform3D,age:float):
	var amplitude=node.get_instance_shader_parameter("amplitude")
	if not amplitude: return
	var q=age/(.22+amplitude*.16)
	if q<=0. or q>=1.: return
	var salt:float=node.get_instance_shader_parameter("salt")
	var radius=(.12+.6*q)*sqrt(amplitude)
	var peak=amplitude*sin(q*PI)*.57
	var fade=1.-smoothstep(.26,1.,q)
	var batch=group("crown",cube,Color(.42,.82,.91,.46),.26)
	var foam=group("foam",cube,Color(.81,.95,.98,.69),.55)
	var count=[24,32,48,64][quality]
	var chord=TAU*radius/count
	for i in count:
		var a=TAU*i/count
		var radial=Vector3(cos(a),0.,sin(a))
		var side=Vector3(-sin(a),0.,cos(a))
		var filament=sin(9.*a+salt)*.22+cos(17.*a+salt*3.)*.19+sin(25.*a-q)*.15
		var base=t.origin+radial*radius
		var jet=radial*radius*(.21+filament*.33)+Vector3.UP*peak*(1.+filament)
		var basis=Basis(side*chord*1.25*fade,jet,side.cross(jet).normalized()*.006)
		if fade>.036: batch.place(Transform3D(basis,base+jet*.5))
		streak(foam,base+jet,side,.024*fade,chord*(.95+filament)*fade)
