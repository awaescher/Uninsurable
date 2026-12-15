extends RefCounted
const LEVEL=-.026
const COUNT=16
var shaders=[]
var surface=ShaderMaterial.new()
var spray=ShaderMaterial.new()
var sheet=ShaderMaterial.new()
var curtain=ArrayMesh.new()
var drops=MultiMesh.new()
var waves=PackedVector4Array()
var bursts=[]
var pending=[]
var bulbs={}
var counts={"entry":0,"blast":0,"debris":0,"step":0}
var clock=0.
var previous=-1.
var previous_drop=-1.
var last_step={}
var dirty=true
var previous_sound=-1.
var lamp_total=0
var sources=[]
var fall_mesh=ArrayMesh.new()
var fall_mat=ShaderMaterial.new()
var rigid_entries=0

func setup(h,reflection,finishes):
	surface.shader=preload("res://shaders/bath_water.gdshader")
	surface.set_shader_parameter("planar",reflection)
	surface.set_shader_parameter("noise_tex",preload("res://art/mineral.png"))
	h.materials.water=surface
	shaders=finishes.duplicate()
	shaders.append(surface)
	spray.shader=preload("res://shaders/bath_spray.gdshader")
	sheet.shader=preload("res://shaders/bath_sheet.gdshader")
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 96:
		for corner in [0,1,2,2,1,3]:
			var uv=Vector2((i+(corner&1))/96.,float(corner>>1))
			st.set_uv(uv)
			st.add_vertex(Vector3(uv.x,uv.y,0.))
	curtain=st.commit()
	curtain.custom_aabb=AABB(Vector3(-3,-.25,-3),Vector3(6,5,6))
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.mesh=h.cube
	drops.instance_count=288
	for i in drops.instance_count: drops.set_instance_transform(i,Transform3D.IDENTITY)
	drops.custom_aabb=AABB(Vector3(-7,-1,-7),Vector3(14,7,14))
	fall_mat.shader=preload("res://shaders/bath_fall.gdshader")
	fall_mat.set_shader_parameter("flecks",preload("res://art/mineral.png"))
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 24:
		for y in 18:
			for corner in [0,1,2,2,1,3]:
				var uv=Vector2((x+(corner&1))/24.,(y+(corner>>1))/18.)
				st.set_uv(uv)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(uv.x,-uv.y,0.))
	fall_mesh=st.commit()
	fall_mesh.custom_aabb=AABB(Vector3(-.6,-1.62,-.06),Vector3(1.2,1.72,1.))
	var area=Area3D.new()
	area.collision_layer=0
	area.collision_mask=4
	area.monitorable=false
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(6.39,.19,25.58)
	area.position.y=LEVEL-.095
	area.add_child(shape)
	for end in [-1,1]:
		var arm=CollisionShape3D.new()
		arm.shape=BoxShape3D.new()
		arm.shape.size=Vector3(15.99,.19,1.598)
		arm.position.z=7.2*end
		area.add_child(arm)
	area.body_entered.connect(on_entry)
	h.add_child(area)

func on_entry(body):
	if not body is RigidBody3D or body.linear_velocity.y>-.36: return
	var energy=clampf(sqrt(body.mass)*.19+absf(body.linear_velocity.y)*.063,.2,1.96)
	pending.append([body.position,energy])
	if body.has_meta("debris_source"): rigid_entries+=1

func connect_bulbs(h):
	for s in h.sections.values():
		if s.kind=="light" and s.cover=="lagoon":
			bulbs[s.id]=s.p
	update_lamps(h)

func update_lamps(h):
	var east=Vector4.ZERO
	var west=Vector4.ZERO
	lamp_total=0
	for id in bulbs:
		if not h.sections.has(id): continue
		var point=bulbs[id]
		var ix=(0 if absf(point.z)>5. else 1) if point.z<0. else (3 if point.z>5. else 2)
		if point.x>0.: east[ix]=h.theme_energy()
		else: west[ix]=h.theme_energy()
		lamp_total+=1
	var standing=PackedVector3Array()
	for i in 14:
		var occupancy=Vector3.ZERO
		for j in 3:
			occupancy[j]=float(h.sections.has(h.spa.piers[3*i+j]))
		standing.append(occupancy)
	var flows=Vector4.ZERO
	for i in sources.size(): flows[i]=float(h.sections.has(sources[i]))
	surface.set_shader_parameter("flows",flows)
	for m in shaders:
		m.set_shader_parameter("pier_rows",standing)
		m.set_shader_parameter("bank_east",east)
		m.set_shader_parameter("bank_west",west)
	dirty=false

func wet(h,p):
	return h.spa.basin_at(p) and h.floor_below(p)>=0

func cross_surface(h,a,b,force):
	if a.y<=LEVEL or b.y>LEVEL: return
	var p=a.lerp(b,(a.y-LEVEL)/(a.y-b.y))
	impact(h,p,clampf(sqrt(force)*.53,.39,1.18),"entry")

func blast(h,p):
	var q=p.clamp(Vector3(-3.12,LEVEL,-12.7),Vector3(3.12,LEVEL,12.7))
	for end in [-1,1]:
		var point=Vector3(clampf(p.x,-7.98,7.98),LEVEL,clampf(absf(p.z),6.42,7.98)*end)
		if point.distance_squared_to(p)<q.distance_squared_to(p): q=point
	var d=q.distance_to(p)
	if d>=3.65: return
	var power=3.35*(1.-d/4.)
	impact(h,q,power,"blast")
	for i in 6:
		var phi=i*TAU/6.+.47
		var r=.42+fmod(i*.32,.65)
		impact(h,q+Vector3(sin(phi),0,cos(phi))*r,power*(.3+.06*(i%3)),"blast")

func foot(h,actor):
	var p=actor.position
	if p.y>.035 or p.y< -h.spa.BASIN-.1 or not wet(h,p): return false
	var id=actor.get_instance_id()
	if clock-last_step.get(id,-1.)>.25:
		last_step[id]=clock
		impact(h,p,.21,"step")
	return true

func impact(h,point,strength,kind):
	if not wet(h,point): return
	if kind=="debris":
		if clock-previous_drop<.036 and strength<1.1: return
		previous_drop=clock
	if kind=="entry" and clock-previous<.014: return
	if kind=="entry": previous=clock
	counts[kind]+=1
	var p=Vector3(point.x,LEVEL+.018,point.z)
	if waves.size()>=COUNT:
		var weakest=0
		for i in range(1,COUNT):
			if waves[i].w*exp((waves[i].z-clock)*1.75)<waves[weakest].w*exp((waves[weakest].z-clock)*1.75): weakest=i
		waves.remove_at(weakest)
	waves.append(Vector4(p.x,p.z,clock,strength))
	if clock-previous_sound>.069 or strength>2.:
		h.game.sound.at("surge" if strength>1.55 else ("wade" if strength<.34 else "splash"),p,clampf(-11.+strength*4.,-13.,.5),1.08-.07*strength,true)
		previous_sound=clock
	if bursts.size()>=20:
		var old=bursts.pop_front()
		old[0].queue_free()
	var node=MultiMeshInstance3D.new()
	node.multimesh=drops
	node.material_override=spray
	node.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	node.position=p
	var crown=MeshInstance3D.new()
	crown.mesh=curtain
	crown.material_override=sheet
	crown.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	node.add_child(crown)
	for m in [node,crown]:
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_instance_shader_parameter("amplitude",strength)
		m.set_instance_shader_parameter("salt",clock*7.1+p.z*11.)
	h.add_child(node)
	bursts.append([node,crown,clock])

func tick(h,dt):
	clock+=dt
	fall_mat.set_shader_parameter("bath_time",clock)
	if dirty: update_lamps(h)
	if not pending.is_empty():
		pending.sort_custom(func(a,b):return a[1]>b[1])
		for i in mini(4,pending.size()):
			var p=pending[i][0]
			impact(h,p,pending[i][1],"debris")
		pending.clear()
	for i in range(bursts.size()-1,-1,-1):
		var b=bursts[i]
		var t=clock-b[2]
		if t>1.48:
			b[0].queue_free()
			bursts.remove_at(i)
		else:
			b[0].set_instance_shader_parameter("age",t)
			b[1].set_instance_shader_parameter("age",t)
	while waves.size()>0 and clock-waves[0].z>2.45: waves.remove_at(0)
	surface.set_shader_parameter("wave_count",waves.size())
	if waves.size()>0:
		var buffer=waves.duplicate()
		buffer.resize(COUNT)
		surface.set_shader_parameter("waves",buffer)
	for m in shaders: m.set_shader_parameter("bath_time",clock)
