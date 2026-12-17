extends Node3D
## One expanding front per release. The world may still be in slow motion.
const RADIUS=10.
const LIFE=.54
var age=0.
var bands=[]
var wake
var streaks
var glow

func material(tint,energy):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.emission_enabled=true
	mat.emission=tint
	mat.emission_energy_multiplier=energy
	mat.roughness=.54
	return mat

func burst(g):
	global_position=g.player.position+Vector3.UP*.94
	var return_fire=true
	for actor in g.enemies:
		if not is_instance_valid(actor) or actor.inactive(): continue
		var point=actor.position+Vector3.UP*.94
		var delta=point-global_position
		if delta.length_squared()>RADIUS*RADIUS or not g.ray(global_position,point,1).is_empty(): continue
		delta.y=0.
		if delta.is_zero_approx(): delta=Basis(Vector3.UP,g.player.yaw)*Vector3.FORWARD
		var eligible=not actor.monster and not actor.rig.heavy
		actor.repel(delta.normalized(),eligible and return_fire)
		if eligible: return_fire=not return_fire
	var white=material(Color("d4ffff"),4.2)
	var cyan=material(Color("30e4ff"),2.4)
	var blue=material(Color("267ddd"),1.8)
	for i in 5:
		var ring=MeshInstance3D.new()
		var shape=TorusMesh.new()
		shape.inner_radius=.99
		shape.outer_radius=1.
		shape.rings=96
		shape.ring_segments=6
		shape.material=[white,cyan,blue,cyan,white][i]
		ring.mesh=shape
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		bands.append(ring)
	# A translucent, fluted skirt trails the bright crest. One mesh for
	# the entire circumference, with opacity fading into the wake.
	var skin=SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 144:
		for k in [0,2,1,1,2,3]:
			var a=TAU*(i+k%2)/144.
			var edge=float(k>>1)
			var r=lerpf(.77+.06*sin(a*19.)+.043*cos(a*31.),1.,edge)
			var y=lerpf(.19*sin(a*27.)+.55+.13*cos(a*9.),-.06,edge)
			skin.set_color(Color(1.,1.,1.,edge))
			skin.add_vertex(Vector3(sin(a)*r,y,cos(a)*r))
	skin.generate_normals()
	wake=MeshInstance3D.new()
	wake.mesh=skin.commit()
	var haze=material(Color("46e3ff"),1.7)
	haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.albedo_color.a=.24
	haze.vertex_color_use_as_albedo=true
	haze.cull_mode=BaseMaterial3D.CULL_DISABLED
	wake.material_override=haze
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wake)
	var ray=BoxMesh.new()
	ray.material=cyan
	streaks=MultiMesh.new()
	streaks.transform_format=MultiMesh.TRANSFORM_3D
	streaks.mesh=ray
	streaks.instance_count=128
	var spray=MultiMeshInstance3D.new()
	spray.multimesh=streaks
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	glow=OmniLight3D.new()
	glow.light_color=Color("76eaff")
	glow.omni_range=10.
	glow.light_volumetric_fog_energy=.12
	add_child(glow)
	animate(0.)

func _physics_process(dt):
	if not get_parent().g.simulating(): return
	age+=maxf(dt,dt/maxf(Engine.time_scale,.01)*.48)
	if age>=LIFE:
		queue_free()
		return
	animate(age/LIFE)

func animate(t):
	var front=1.-pow(1.-t,1.8)
	var fade=1.-smoothstep(.59,1.,t)
	glow.light_energy=9.*pow(1.-t,4.)
	var radius=maxf(.02,front*RADIUS)
	wake.scale=Vector3(radius,maxf(.001,fade),radius)
	wake.position.y=-.36
	wake.rotation.y=t*.27
	for i in bands.size():
		var r=maxf(.02,RADIUS*front*(1.-i*.049))
		var ring=bands[i]
		ring.position.y=[-.33,-.77,-.13,-.54,-.84][i]+sin(t*PI)*.07
		ring.rotation.z=[.015,0.,-.043,.039,0.][i]
		ring.scale=Vector3(r,maxf(.01,[5.,12.,2.,4.,3.][i]*fade),r)
		ring.visible=t<1.-.046*i
	for i in streaks.instance_count:
		var theta=i*2.39996323+t*.12
		var orient=Basis(Vector3.UP,theta)*Basis(Vector3.RIGHT,sin(i*1.83)*.17)
		var d=RADIUS*front*(.76+.24*sin(i*7.31))
		var size=Vector3(.014,.019,maxf(.001,(.28+.93*absf(sin(i*.37)))*fade))
		streaks.set_instance_transform(i,Transform3D((orient*Basis(Vector3.RIGHT,sin(i*.72)*.44)).scaled_local(size),orient.z*d-Vector3.UP*.37))
