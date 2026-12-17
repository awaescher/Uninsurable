extends Node3D
var game
# Material, landing behaviour and batch stay fixed for a chip's whole flight.
# A slot count for each material replaces a full census before every draw.
class FlightBatch:
	var mesh:MultiMesh
	var pending:=0
	var drawn:=0

class Flake:
	var point:Vector3
	var velocity:Vector3
	var spin:Basis
	var extent:Vector3
	var ttl:float
	var speed:float
	var resting:=false
	var key:String
	var rock:bool
	var retained:bool
	var kind:int
	var batch:FlightBatch

var flights:Dictionary[String,FlightBatch]={}
var fragment_material:=PhysicsMaterial.new()
var flakes:Array[Flake]=[]
var flake_step=0.
var deposits=preload("res://src/deposits.gd").new()
var pens=[]
var smoke=[]
var marks=[]
var contacts=preload("res://src/contact.gd").new()
var bodies:Array[RigidBody3D]=[]
var beams=[]
var flash=[]
var materials={}
var shard_batches={}
var fracture=preload("res://src/fracture.gd").new()
var showers=[]
var arcs=[]
var arc_mesh=MultiMesh.new()
var dust_mesh=MultiMesh.new()
var cutting=preload("res://src/panel_cut.gd").new()
var fragments:Array[RigidBody3D]=[]
var trim_draw=preload("res://src/trim_draw.gd").new()
var shard_draw=preload("res://src/shard_draw.gd").new()
var panel_breaks=0
var split_count=0
var gravel=RandomNumberGenerator.new()
var spalls=0
const RUBBLE=preload("res://src/rubble_body.gd")
const PANEL=preload("res://src/panel_body.gd")
const FALL=preload("res://src/fall_mix.gd")
const SMALL_EXTENT=.4
const SMALL_LIMIT=1024
const LIMITED_SMALL_LIMIT=128
# Insertion order spans both structural rubble and loose shards.
var small_debris:Dictionary[RigidBody3D,float]={}
var next_cleanup=0.
var chip_mesh
var chip_source:Array
var quad=QuadMesh.new()
var clock=0.
const LIMIT=425

const SPARK_COUNTS=[400,512,640,752]

func spark_quality(level):
	arc_mesh.visible_instance_count=SPARK_COUNTS[level]

func setup(owner_game):
	game=owner_game
	fragment_material.friction=.74
	fragment_material.bounce=.14
	add_child(deposits)
	var points=PackedVector3Array([Vector3(-.52,-.51,-.47),Vector3(-.46,-.34,.49),Vector3(.51,-.5,.4),Vector3(.23,-.5,-.49),Vector3(-.37,.48,-.4),Vector3(-.4,.36,.25),Vector3(.48,.12,.43),Vector3(.31,.44,-.11)])
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in [0,1,2,2,3,0,4,7,6,6,5,4,1,5,6,1,6,2,0,4,5,0,5,1,3,7,4,3,4,0,2,6,7,2,7,3]:
		st.add_vertex(points[i])
	st.generate_normals()
	chip_source=st.commit_to_arrays()
	chip_mesh=ArrayMesh.new()
	chip_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,chip_source)
	add_child(powder)
	powder.setup(game,chip_mesh)
	dust_mesh.transform_format=MultiMesh.TRANSFORM_3D
	dust_mesh.mesh=chip_mesh
	dust_mesh.instance_count=310
	for i in dust_mesh.instance_count: dust_mesh.set_instance_transform(i,Transform3D.IDENTITY)
	dust_mesh.custom_aabb=AABB(Vector3(-6,-16,-6),Vector3(12,23,12))
	arc_mesh.transform_format=MultiMesh.TRANSFORM_3D
	arc_mesh.mesh=chip_mesh
	arc_mesh.instance_count=SPARK_COUNTS[-1]
	for i in arc_mesh.instance_count: arc_mesh.set_instance_transform(i,Transform3D.IDENTITY)
	spark_quality(game.quality)
	arc_mesh.custom_aabb=AABB(Vector3(-5,-10,-5),Vector3(10,15,10))
	materials.arc=ShaderMaterial.new()
	materials.arc.shader=preload("res://shaders/arc.gdshader")
	materials.grit=ShaderMaterial.new()
	materials.grit.shader=preload("res://shaders/grit.gdshader")
	for key in ["pale","dark","spark","red","gold","ice","trace","enemy"]:
		var m=StandardMaterial3D.new()
		m.albedo_color=Color({"pale":"bcb9a5","dark":"354842","spark":"ffbd74","red":"30040b","ice":"bdede4","gold":"dda34f","trace":"ffdc93","enemy":"ffbc76"}[key])
		m.metallic=.63 if key=="gold" else .13
		m.roughness=.29 if key=="gold" else .61 if key=="red" else .72
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key in ["spark","trace","enemy"]:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=6.4
		materials[key]=m
		var node=MultiMeshInstance3D.new()
		node.multimesh=MultiMesh.new()
		node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		node.multimesh.mesh=chip_mesh
		node.multimesh.instance_count=LIMIT
		node.multimesh.visible_instance_count=0
		node.material_override=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		shard_batches[key]=node.multimesh
		var flight:=FlightBatch.new()
		flight.mesh=node.multimesh
		flights[key]=flight
	var rubble=ShaderMaterial.new()
	rubble.shader=preload("res://shaders/rubble.gdshader")
	rubble.set_shader_parameter("aggregate",preload("res://art/pbr/concrete_wall_006_Diffuse.jpg"))
	rubble.set_shader_parameter("mineral",preload("res://art/mineral.png"))
	materials.pale=rubble
	for key in ["dust","crater","blood"]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://shaders/fog.gdshader") if key=="dust" else preload("res://shaders/mark.gdshader")
		mat.set_shader_parameter("pattern",preload("res://art/fallout.png"))
		if key=="blood": mat.set_shader_parameter("red",true)
		materials[key]=mat

func mark(parent,pos,n,sz,blood=false):
	var decal=MeshInstance3D.new()
	decal.mesh=quad
	decal.material_override=materials.blood if blood else materials.crater
	decal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(decal)
	var facing=Basis.looking_at(-n,Vector3.RIGHT if abs(n.y)>.96 else Vector3.UP)
	decal.global_transform=Transform3D(facing.rotated(n,randf()*TAU).scaled_local(Vector3(sz,sz,sz)),pos+n*randf_range(.002,.005))
	keep_mark(decal)

func keep_mark(decal):
	marks.append(decal)
	if not game.keep_traces and marks.size()>220:
		var old=marks.pop_front()
		if is_instance_valid(old): old.queue_free()

func puff(p,vel,sz,col,life):
	var cloud=MeshInstance3D.new()
	cloud.mesh=quad
	cloud.material_override=materials.dust
	cloud.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.position=p
	cloud.scale=Vector3.ONE*sz*.25
	cloud.set_instance_shader_parameter("hue",col)
	add_child(cloud)
	smoke.append([cloud,vel,sz,col,life,life])
	if smoke.size()>60: smoke.pop_front()[0].queue_free()

func add_flake(p:Vector3,vel:Vector3,spin:Basis,extent:Vector3,key:String,ttl:float,speed:float):
	var a:=Flake.new()
	a.point=p
	a.velocity=vel
	a.spin=spin
	a.extent=extent
	a.key=key
	a.ttl=ttl
	a.speed=speed
	a.rock=key=="pale" or key=="dark"
	a.retained=key=="gold" or key=="ice" or key=="red"
	a.kind=FALL.GLASS if key=="ice" else FALL.METAL if key=="gold" else FALL.STONE
	a.batch=flights[key]
	a.batch.pending+=1
	flakes.append(a)

func chunk(p,vel,extent,key,ttl=13.):
	add_flake(p,vel,Basis.from_euler(Vector3(randf(),randf(),randf())*6.),extent,key,ttl,randf_range(-11,11))
	if not game.keep_traces and flakes.size()>1260:
		var old:Flake=flakes.pop_front()
		old.batch.pending-=1

func burst(p,n,blood=false):
	for i in 12:
		var dir=Vector3(randf()-.5,randf()-.5,randf()-.5)+n*.56
		chunk(p,dir*randf_range(1.,5.),Vector3(.025,.013,.046)*randf_range(.35,1.35),"red" if blood else "spark",.42)
	puff(p,n*.6,.89,Color(.088,.003,.006,.59) if blood else Color(1.,.51,.22,.46),.56)

# A fleck of the surface, with a much smaller volume and shorter lifetime
# than the plume from a detached panel or a structural failure.
func spall(p,n,load_factor,scatter,source_dir,chip):
	if chip in powder.METALS:
		metal_contact(p,n)
		return
	powder.impact(p,n,source_dir,(.56 if scatter else 1.)*sqrt(load_factor))
	chips(p,n,load_factor,scatter,source_dir)

func chips(p,n,load_factor,scatter,source=Vector3.ZERO):
	var strength=(.63 if scatter else 1.)*sqrt(load_factor)
	var toward=source.normalized() if source.dot(n)>0. else n
	var reflected=(-toward).bounce(n)
	for i in (4 if scatter else 14):
		var axis=toward if i%3==0 else reflected if i%3==1 else n
		var dir=(axis+n*.31+Vector3(randf()-.5,randf()-.5,randf()-.5)*1.08).normalized()
		if dir.dot(n)<0.: dir=dir.bounce(n)
		var r=randf_range(.007,.062)*strength
		chunk(p+n*.018,dir*randf_range(.8,3.8),Vector3(r,r*.43,r*1.36),"pale" if randf()<.64 else "dark",randf_range(3.,7.))

# Fine stone rolling to rest, spatially concentrated around the damaged face.
func concrete_fall(p,n,wear):
	var amount=clampi(int(wear*77.),16,96) if game.keep_traces else 21
	var tangent=Vector3.UP.cross(n).normalized()
	var y=sqrt(maxf(.04,p.y)*.17)
	for i in amount:
		var breadth=gravel.randf()
		var r=gravel.randf_range(.014,.092)*(.63+.43*wear)
		if i<3: r*=1.66
		if i%9==0: r*=.58
		var side=gravel.randfn(0.,.22+.44*breadth)
		var scatter=n*(.12+1.25*breadth*breadth+(.75*gravel.randf_range(0.,2.8) if i%9==0 else .0))+tangent*side
		var start=p+n*.095+tangent*gravel.randf_range(-.21,.21)
		var key="pale" if gravel.randf()<.87 else "dark"
		var size=Vector3(r,r*gravel.randf_range(.31,.77),r*gravel.randf_range(.76,1.63))
		if i<13 or not game.keep_traces:
			chunk(start,scatter/maxf(y,.23)+Vector3.UP*gravel.randf_range(.11,1.56),size,key)
		else:
			var spin=Basis.from_euler(Vector3(gravel.randfn(0.,.18),gravel.randf()*TAU,gravel.randfn(0.,.24)))
			# Use the same ballistic integrator for the flight, then instance in batches.
			add_flake(start,scatter/maxf(y,.23),spin,size,key,8.,gravel.randf_range(-6.,6.))

func trim():
	deposits.clear_floor()
	while marks.size()>220:
		var node=marks.pop_front()
		if is_instance_valid(node): node.queue_free()

func track_debris(rb:RigidBody3D):
	if small_piece(rb):
		small_debris[rb]=clock
	elif rb is RUBBLE:
		rb.collision_layer|=RUBBLE.SHOT_LAYER

func small_piece(rb:RigidBody3D)->bool:
	# Leave whole panels, compound fixtures and unknown shapes interactive.
	# A thin plank can be very light and still span a doorway.
	if rb is PANEL or rb.has_meta("shaft"): return false
	var owners=rb.get_shape_owners()
	if owners.size()!=1 or rb.shape_owner_get_shape_count(owners[0])!=1: return false
	var shape=rb.shape_owner_get_shape(owners[0],0)
	var size:Vector3
	if shape is BoxShape3D:
		size=shape.size
	elif shape is ConvexPolygonShape3D:
		var points=shape.points
		if points.is_empty(): return false
		var bounds=AABB(points[0],Vector3.ZERO)
		for p in points: bounds=bounds.expand(p)
		size=bounds.size
	else: return false
	size*=rb.shape_owner_get_transform(owners[0]).basis.get_scale().abs()
	# Fracture hulls are slightly inset from the visible surface.
	for child in rb.get_children():
		if child is MeshInstance3D and child.mesh:
			size=size.max(child.mesh.get_aabb().size*child.scale.abs())
	size*=rb.scale.abs()
	return size[size.max_axis_index()]<=SMALL_EXTENT

func retire_debris():
	var limit=SMALL_LIMIT if game.keep_traces else LIMITED_SMALL_LIMIT
	var count=mini(48,small_debris.size()-limit)
	if count<=0: return
	var batch:Array[RigidBody3D]=[]
	for rb in small_debris:
		if clock-small_debris[rb]<3.: break
		if not (rb.freeze or rb.sleeping): continue
		batch.append(rb)
		if batch.size()>=count: break
	for rb in batch:
		small_debris.erase(rb)
		fragments.erase(rb)
		bodies.erase(rb)
		rb.queue_free()

func listen(rb):
	var kind=FALL.STONE
	if rb.has_meta("glass"): kind=FALL.GLASS
	elif rb.has_meta("metal_part") or rb.get_meta("debris_source","")=="lift": kind=FALL.METAL
	elif rb.mass>.68 or rb.has_meta("loose_stone"): kind=FALL.WEIGHT
	rb.loose=true
	rb.material_kind=kind
	rb.max_contacts_reported=3
	rb.landed.connect(fall_contact)

var settle_energy=.0
var settle_at=Vector3.ZERO
var last_settle=-1.

func tile_touch(point,speed,mass_hit):
	fall_contact(point,FALL.WEIGHT,speed,mass_hit)

func fall_contact(point,kind,speed,mass_hit):
	game.sound.falls.body_contact(point,kind,speed,mass_hit)
	if game.hall.venue and point.y<.24 and speed>1.3: game.hall.venue.ripple(game.hall,point,speed*sqrt(mass_hit),"debris")
	if kind!=FALL.WEIGHT or point.y>.64 or speed<2.1 or clock-last_settle<.14: return
	var energy=speed*sqrt(mass_hit)
	if energy>settle_energy:
		settle_energy=energy
		settle_at=point

func keep_body(rb):
	listen(rb)
	rb.collision_layer|=64
	add_child(rb)
	bodies.append(rb)
	track_debris(rb)

func anchor(p): return Vector4(p.x,p.y,p.z,1.)

func keep_fragment(rb):
	if rb is RUBBLE: listen(rb)
	add_child(rb)
	fragments.append(rb)
	track_debris(rb)

func peel(t,n,panel,face):
	var tile=PANEL.new()
	tile.plate=panel
	tile.origin=panel.get("origin",t.origin)
	tile.face=face
	tile.collision_layer=4|64
	tile.collision_mask=1|4|2
	tile.mass=12.
	var dim=panel.size
	tile.transform=Transform3D(t.basis.orthonormalized(),t.origin+n*.078)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=dim*.985
	shape.shape.margin=.002
	tile.add_child(shape)
	var visual=MeshInstance3D.new()
	visual.mesh=panel.node.mesh
	visual.set_instance_shader_parameter("stone_origin",anchor(tile.origin))
	visual.material_override=game.hall.materials[panel.finish]
	visual.scale=dim
	tile.add_child(visual)
	tile.linear_velocity=.24*n+Vector3.DOWN*.17
	tile.angular_velocity=Vector3.UP.cross(n)*randf_range(.66,1.05)
	if panel.finish=="soffit":
		tile.linear_velocity=Vector3.DOWN*2.15+n*.15
		tile.mass=24.
		ceiling_rain(t.origin,1.)
		tile.angular_velocity=Vector3(randf_range(-.5,.5),.09,randf_range(-.48,.48))
		tile.set_meta("ceiling",true)
	tile.struck.connect(struck_by_panel)
	tile.touched.connect(tile_touch)
	tile.continuous_cd=true
	tile.max_contacts_reported=6
	# Direct state contacts drive panel impacts. No overlap signals are consumed.
	tile.fractured.connect(shatter)
	keep_fragment(tile)
	game.sound.at("release",t.origin,-1.,.96)
	puff(t.origin+n*.09,n*.32+Vector3.UP*.15,.83,Color(.66,.65,.59,.56),.63)

var crushed_actors=0
func struck_by_panel(other):
	if not is_instance_valid(other) or other.inactive() or not game.simulating(): return
	crushed_actors+=1
	other.die(Vector3.DOWN,false)
	game.sound.at("crash",other.position,-2.)
	game.award(200,"STYLE_SLAB")

func piece_body(part,t,size,material,origin,thickness):
	var rb=RUBBLE.new()
	rb.mass=maxf(.08,part.area*thickness*155.)
	rb.collision_layer=4|64 if part.area>.036 else 4
	rb.collision_mask=1|4
	rb.continuous_cd=true
	rb.transform=t.translated_local(part.mid)
	rb.physics_material_override=fragment_material
	var shape=CollisionShape3D.new()
	shape.shape=part.shape
	rb.add_child(shape)
	var mesh=MeshInstance3D.new()
	mesh.mesh=part.mesh
	mesh.scale=size
	mesh.position=-part.mid
	mesh.material_override=material
	mesh.layers=2 if material==game.hall.materials.black else 1
	if material is ShaderMaterial: mesh.set_instance_shader_parameter("stone_origin",anchor(origin))
	rb.add_child(mesh)
	if DisplayServer.get_name()!="headless": shard_draw.track(mesh,origin,part.surface)
	return rb

func paving_finish():
	if not materials.has("loose_marble"):
		var loose=game.hall.materials.black.duplicate()
		loose.set_shader_parameter("mirror",false)
		loose.set_shader_parameter("reflection",null)
		materials.loose_marble=loose
	return materials.loose_marble

func lift_paving(t,panel,uv):
	var size=panel.size
	var dim=Vector2(size.z,size.x)
	var frame=Transform3D(t.basis.orthonormalized(),t.origin+Vector3.UP*.099)
	var mat=paving_finish()
	var polys=cutting.partition(dim,uv*dim,false)
	for part in cutting.pieces(polys,size,3,size.y,panel.sides[3],false):
		if part.is_empty(): continue
		var rb=piece_body(part,frame,size,mat,t.origin,size.y)
		rb.linear_velocity=part.mid*1.41+Vector3.UP*randf_range(.73,2.4)
		rb.angular_velocity=Vector3(randf()-.5,randf()-.5,randf()-.5)*6.1
		rb.set_meta("paving",true)
		keep_fragment(rb)
	game.sound.at("crash",t.origin,-2.)

func shear(t,n,patch,face,thickness,key,origin,surface={}):
	var size=t.basis.get_scale().abs()
	var part=cutting.piece(patch,size,face,thickness,surface)
	if part.is_empty(): return
	var frame=Transform3D(t.basis.orthonormalized(),t.origin+n*maxf(.026,thickness+.009))
	var material=game.hall.materials[key]
	# The mirror term belongs only to the floor plane.
	if key=="black": material=paving_finish()
	var rb=piece_body(part,frame,size,material,origin,thickness)
	rb.linear_velocity=n*randf_range(.87,1.83)+Vector3.UP*.47
	rb.angular_velocity=Vector3(randf()-.5,randf()-.5,randf()-.5)*8.
	rb.set_meta("flake",true)
	keep_fragment(rb)
	spalls+=1
	game.sound.at("snap",rb.position,-3.4)
	for i in 12:
		var size_chip=randf_range(.014,.089)
		var vel=n*.63+Vector3(randf()-.5,randf()-.3,randf()-.5)*1.99
		chunk(rb.position+n*.04,vel,Vector3(size_chip,size_chip*.57,size_chip*1.35),"pale")

func shatter(tile,contact,speed):
	if not is_instance_valid(tile) or tile.is_queued_for_deletion() or is_queued_for_deletion(): return
	var t=tile.transform
	var size=tile.plate.size
	var center=tile.to_local(contact)
	var site=Vector2(center.x,center.y)+Vector2(size.x,size.y)*.5
	var split=speed<3.35
	var pieces=cutting.partition(Vector2(size.x,size.y),site,split)
	tile.collision_layer=0
	tile.collision_mask=0
	tile.visible=false
	fragments.erase(tile)
	tile.queue_free()
	panel_breaks+=1
	if split: split_count+=1
	var skin=tile.plate.sides.get(tile.face,{})
	for part in cutting.pieces(pieces,size,tile.face,size.z,skin,true):
		if part.is_empty(): continue
		var rb=piece_body(part,t,size,game.hall.materials[tile.plate.finish],tile.origin,size.z)
		var lever=t.basis*part.mid
		var carry=tile.linear_velocity+tile.angular_velocity.cross(lever)
		rb.linear_velocity=carry.limit_length(2.6)*.62+lever.normalized()*randf_range(.41,1.04)
		rb.linear_velocity.y=clampf(rb.linear_velocity.y,-1.7,.76)+randf_range(.11,.49)
		rb.angular_velocity=tile.angular_velocity*.44+Vector3(randf()-.5,randf()-.5,randf()-.5)*3.
		rb.set_meta("plate_shard",true)
		keep_fragment(rb)
	tile_touch(contact,speed,tile.mass)
	game.sound.at("bisect" if split else "crash",contact,-2.)
	if tile.has_meta("ceiling"):
		if game.hall.fitout and speed>2.65:
			game.hall.fitout.crush(game.hall,contact)
		powder.plaster(contact,1.)
		shower(contact,Vector3.UP,false)
		game.sound.at("impact_low",contact,-3.,.78,true)
		var pulse=.36*clampf(1.-game.camera.position.distance_to(contact)/11.,.0,1.)
		game.thump(pulse,pulse*.68,.18)
		game.player.impulse.x+=.035*game.shake*pulse
	else: puff(contact+Vector3.UP*.08,Vector3.UP*.29,.94,Color(.69,.7,.64,.53),.72)
	for i in 16:
		var r=randf_range(.016,.054)
		chunk(contact+Vector3.UP*.034,Vector3(randf()-.5,randf()*.51,randf()-.5)*3.1,Vector3(r,r*.43,r*1.13),"pale",8.)
	if game.tester: print("panel impact ",snappedf(speed,.01)," pieces ",pieces.size()," location ",contact)

var shafts=[]
var wrecks=[]
var powder=preload("res://src/powder.gd").new()
var slams=0
var aftermath=0.

func drop_shaft(stack,bias,settle_first=false):
	var shaft=preload("res://src/shaft.gd").new()
	shaft.prepare(self,stack,bias,settle_first)
	shafts.append(shaft)

func distance_to_fall(p,a,b):
	var flat=p*Vector3(1,0,1)
	return flat.distance_to(Geometry3D.get_closest_point_to_segment(flat,a,b))

func slam(a,b,r):
	slams+=1
	if game.hall.spa:
		for i in 5: game.hall.spa.water.impact(game.hall,a.lerp(b,i*.25),1.8,"debris")
	var center=(a+b)*.5
	var d=distance_to_fall(game.camera.position,a,b)
	if game.tester: print("SLAM from ",a," to ",b," player ",game.player.position," distance ",d," radius ",r)
	var felt=clampf(1.-d/21.,.12,1.)
	game.sound.slam(-5.+5.*felt,.94)
	game.sound.at("collapse",center,1.,.61,true)
	game.sound.voices.pressure(game,center,center,true)
	game.thump(felt,.73*felt,.58)
	game.player.impulse+=Vector3(-.082,.031,.088)*felt*game.shake
	powder.collapse(a,b,r)
	floor_wave(a,b,r)
	aftermath=.87
	for actor in game.enemies:
		var pos=actor.rig.dynamics.Chest[0].position if actor.ground.active else actor.position
		if pos.y>2.*r+.6 or distance_to_fall(pos,a,b)>r+.24: continue
		if actor.ground.active:
			actor.ground.stop(actor)
			actor.dead=true
			actor.incapacitated=false
		else: actor.die(Vector3.DOWN,false)
	if d<r+.25 and game.player.position.y<r*2.+.3: game.player.injure(100.)
	var h=game.hall
	for s in h.sections.values():
		if s.p.y>2.*r+.38 or s.kind not in ["glass","frame","trim","desk","fitout","seat","light","wall","bay","pillar","lift"]: continue
		if s.kind=="fitout" and s.parts.is_empty(): continue
		if distance_to_fall(s.p,a,b)>r+minf(1.,s.size.length()*.47): continue
		if s.kind in ["glass","frame","trim","desk","fitout","seat","light"]:
			h.remove_section(s.id,s.p,Vector3.UP,true)
		else:
			var n=(center-s.p)*Vector3(1.,0.,1.)
			n=Vector3.RIGHT*signf(n.x) if absf(n.x)>absf(n.z) else Vector3.BACK*signf(n.z)
			var impact=s.p+n*s.size*.5
			aftershocks.append([s.id,impact,n])
			# Twenty times the structural wear of a single secondary Nova contact.
			if s.kind in ["bay","wall"] and h.structure_model.erode(s,impact,1.52,19):
				h.remove_section(s.id,impact,n,true)

var floor_crushes=0
var rim_breaks=0
func floor_wave(a,b,r):
	# One event per tile, ordered from the footprint outwards. Keep the
	# supporting slab intact unless the shaft's actual load defeats it.
	var h=game.hall
	var contacts=[]
	var edge=[]
	for id in h.floor_ids.values():
		var tile=h.sections[id]
		var c=tile.p*Vector3(1.,0.,1.)
		var foot=Geometry3D.get_closest_point_to_segment(c,a,b)
		var dist=c.distance_to(foot)
		if dist>r+1.23: continue
		var p=c+c.direction_to(foot)*minf(.56,dist*.62)
		if dist<=r+.16: contacts.append([id,p,Vector3.UP,"crush"])
		else: edge.append([id,p,Vector3.UP,"rim"])
	aftershocks.append_array(contacts)
	aftershocks.append_array(edge)
	game.sound.at("bisect",a.lerp(b,.68),-.4,.66,true)
	game.sound.at("impact_low",a.lerp(b,.37),.0,.62,true)

func fall_step(dt):
	powder.tick(dt)
	if aftermath>0.:
		aftermath-=dt
		game.player.impulse+=Vector3(sin(clock*61.),0.,sin(clock*37.))*.107*aftermath*game.shake*dt
	for i in range(shafts.size()-1,-1,-1):
		if shafts[i].tick(self,dt): shafts.remove_at(i)

func splinter(p,n,count,glassy,dust=true):
	if dust: puff(p+n*.09,n*.62+Vector3.UP*.51,.75+count*.049,Color(.78,.765,.71,.67),randf_range(.7,1.6))
	for i in count:
		var dir=(n*1.1+Vector3(randf()-.5,randf()-.4,randf()-.5)*1.9).normalized()
		var r=randf_range(.023,.107)
		var key=("ice" if glassy else ("pale" if randf()<.58 else "dark"))
		chunk(p+n*.06,dir*randf_range(1.,7.),Vector3(r,r*.36,r*1.48),key)
	for i in 4:
		chunk(p,(Vector3(randf()-.5,randf()-.4,randf()-.5)+n*.54)*9.,Vector3(.015,.017,.089),"spark",randf_range(.085,.29))

func metal_contact(p,n,burst_count=0):
	for i in (randi_range(5,9) if burst_count==0 else burst_count):
		var dir=(n+Vector3(randf()-.5,randf()-.45,randf()-.5)*1.76).normalized()
		chunk(p+n*.02,dir*randf_range(1.7,6.8),Vector3(.013,.012,.056),"spark",randf_range(.13,.41))
	for i in 5:
		chunk(p+n*.02,n*1.1+Vector3(randf()-.5,randf()-.5,randf()-.5)*3.,Vector3(.019,.011,.061),"dark")
		flakes[-1].kind=FALL.METAL

func drop_part(s,a,n):
	var frame=a[2]
	var size=frame.basis.get_scale().abs()
	var rb=RUBBLE.new()
	rb.collision_layer=4
	rb.collision_mask=1|4
	rb.continuous_cd=true
	rb.mass=clampf(size.x*size.y*size.z*79.,.14,9.)
	if rb.mass>.45: rb.collision_layer|=64
	rb.transform=Transform3D(frame.basis.orthonormalized(),frame.origin+s.body.position-s.p+n*.055)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=(size*.972).max(Vector3.ONE*.019)
	shape.shape.margin=.001
	rb.add_child(shape)
	var model=MeshInstance3D.new()
	model.mesh=game.hall.batches[a[0]].mesh
	model.scale=size
	model.material_override=game.hall.materials[a[0]]
	if model.material_override is ShaderMaterial: model.set_instance_shader_parameter("stone_origin",anchor(frame.origin))
	if s.has("metal"):
		model.mesh=s.metal.node.mesh
		model.material_override=null
		model.scale=s.metal.node.scale
	rb.add_child(model)
	rb.linear_velocity=n*randf_range(.78,1.56)+Vector3.DOWN*.17
	rb.angular_velocity=Vector3(randf()-.5,randf()-.5,randf()-.5)*3.2
	rb.set_meta("trim",true)
	if a[0] in powder.METALS or a[0] in ["pewter","steel","lacquer"] or s.has("metal"): rb.set_meta("metal_part",true)
	if a[0] in ["pane","glass","crystal","frost","opal"]: rb.set_meta("glass",true)
	keep_fragment(rb)
	if DisplayServer.get_name()!="headless": trim_draw.track(self,model,frame.origin)

# When a whole module fails, release only the skins still on it. Geometry
# stays in each panel's original chart, even on a previously toppled shaft.
func release_facing(s,a,crushed=false):
	if a.size()>3 and a[3].loose: return
	var t=a[2]
	var origin=game.hall.part_origin(s,a)
	var size=t.basis.get_scale().abs()
	var floor_panel=a[0]=="black"
	var face=3 if floor_panel else 5
	var thickness=size[face>>1]
	var dim=Vector2(size.z,size.x) if floor_panel else Vector2(size.x,size.y)
	var finish=paving_finish() if floor_panel else game.hall.materials[a[0]]
	var skin=a[3].sides.get(face,{}) if a.size()>3 else {}
	var normal=t.basis[face>>1].normalized()
	var frame=t.orthonormalized()
	if not floor_panel: frame.origin+=normal*.034
	# A failing floor must drop with its backing. A pair of wide halves
	# kicked up over the intact rim would bridge the hole.
	var split=not floor_panel and dim.x<1.5
	var polys=cutting.partition(dim,dim*.5,split)
	for part in cutting.pieces(polys,size,face,thickness,skin,true):
		if part.is_empty(): continue
		var rb=piece_body(part,frame,size,finish,origin,thickness)
		if crushed:
			var drift=frame.basis*part.mid
			rb.linear_velocity=drift*2.+Vector3.UP*gravel.randf_range(.66,2.52)
			rb.set_meta("paving",true)
		elif floor_panel:
			rb.linear_velocity=Vector3.DOWN*1.71-frame.basis*part.mid*.18
		else:
			rb.position.y=maxf(.046,rb.position.y)
			rb.linear_velocity=normal*.83+frame.basis*part.mid*.77+Vector3.UP*.13
		rb.angular_velocity=Vector3(gravel.randfn(),gravel.randfn(),gravel.randfn())*(3.25 if crushed else .45 if floor_panel else 1.6)
		rb.set_meta("cladding",a[0])
		keep_fragment(rb)

func break_apart(s,p,n,chain):
	if s.kind in ["trim","seat","frame","desk"]:
		if not chain or s.kind!="trim":
			metal_contact(p,n)
			game.sound.at("steel1",p,-2.,.84)
		for a in s.parts: drop_part(s,a,n)
		return
	var glass=s.kind=="glass"
	p=p if not chain else s.p
	splinter(p,n,18 if not chain else 9,glass,s.kind not in ["pillar","wreck","lift","glass","halo"])
	if s.kind=="halo":
		outage(p,n,true)
		game.sound.at("plink",p,-3.)
		return
	if glass:
		game.sound.at("shatter",p,0.)
		return
	var big=s.kind in ["roof","pillar","wreck","bay","wall","lift","floor"]
	if big:
		shower(p,n,chain)
		game.sound.at("collapse",p,-8. if chain else -3.)
		for i in (0 if s.kind in ["pillar","wreck","lift"] else 3):
			puff(s.p+Vector3(randf()-.5,randf()-.5,randf()-.5),Vector3(randf()-.5,.36,randf()-.5),randf_range(1.54,3.8),Color(.52,.67,.59,.67) if game.theme==0 else Color(.66,.65,.59,.56),randf_range(1.3,3.))
	else: game.sound.at("shard",p,-3.)
	var dim=s.size
	var center=s.body.position
	var rest_center=s.get("rest_center",s.p)
	var b=s.body.basis.orthonormalized()
	var metal=s.kind=="lift"
	var masonry=game.hall.structure_model.faces.masonry
	var core={}
	for a in s.parts:
		if a[0] in ["concrete_side","concrete"]:
			if a.size()>3: core=a[3]
			dim=a[2].basis.get_scale().abs()
			b=a[2].basis.orthonormalized()
			center=a[2].origin
			rest_center=game.hall.part_origin(s,a)
		elif masonry.slab(a) or (s.kind=="floor" and a[0]=="black"):
			release_facing(s,a)
	if core.get("loose",false): return
	var original_center=rest_center
	# Don't reconstitute an intact support under the tipping shaft.
	var crushed=s.kind=="pillar"
	if crushed:
		center-=b.y*dim.y*.23
		rest_center.y-=dim.y*.23
		dim.y*=.46
	if s.kind=="roof": ceiling_rain(s.p,1.32)
	for cell in fracture.get_pieces(dim):
		var origin=rest_center+cell[0]
		if core.has("voids"):
			# Do not create a new block centred inside a previously excavated cell.
			var uvw=(origin-original_center)/core.size+Vector3.ONE*.5
			if core.voids.has(Vector3i((uvw*Vector3(core.grid)).floor())): continue
		var pos=center+b*cell[0]
		var radial=(pos-center).normalized()
		var vel=radial*randf_range(.13,.41)+Vector3.DOWN*.24
		if crushed: vel=Vector3(radial.x,-.4,radial.z)*randf_range(.43,1.08)
		if s.kind=="roof":
			vel=radial*.39+Vector3.DOWN*1.77
		if s.kind=="floor": vel=Vector3.DOWN*2.35-radial*.17
		var rb=RUBBLE.new()
		rb.collision_layer=4
		rb.collision_mask=1|4
		rb.mass=max(1.,cell[1].get_aabb().get_volume()*39.)
		rb.position=pos
		rb.basis=b
		rb.linear_velocity=vel
		rb.angular_velocity=Vector3(randf()-.5,randf()-.5,randf()-.5)*1.12
		var shape=CollisionShape3D.new()
		shape.shape=cell[2]
		rb.add_child(shape)
		var mesh=MeshInstance3D.new()
		mesh.mesh=cell[1]
		if metal:
			mesh.material_override=game.hall.materials.slate if game.layout==0 else game.hall.materials.bronze
		else: mesh.material_override=game.hall.materials.concrete
		mesh.set_instance_shader_parameter("stone_origin",anchor(origin))
		mesh.set_instance_shader_parameter("fragment_piece",true)
		rb.set_meta("debris_source",s.kind)
		rb.add_child(mesh)
		if DisplayServer.get_name()!="headless": shard_draw.track(mesh,origin,cell[3],true)
		keep_body(rb)
	for i in (15 if not chain else 6):
		var off=Vector3(randf()-.5,randf()-.5,randf()-.5)*dim
		var sz=randf_range(.036,.16)
		chunk(s.p+b*off,(off.normalized()+n*.12)*randf_range(.26,1.67),Vector3(sz,sz*.25,sz*1.35),"dark" if i%3 else "pale")

func trace(a,b,hostile=false):
	var mi=MeshInstance3D.new()
	mi.mesh=game.hall.cube
	mi.material_override=materials.enemy if hostile else materials.trace
	add_child(mi)
	mi.position=(a+b)*.5
	if a.distance_to(b)>.001: mi.look_at(b,Vector3.RIGHT if abs(a.direction_to(b).y)>.97 else Vector3.UP)
	mi.scale=Vector3(.0057,.0057,max(.01,a.distance_to(b)))
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.append([mi,.067 if hostile else .045])

# Only bridge a short gap to a known conductor. The light dies with the
# normal beam timer, on the same clock as the sparks and photo mode.
func bridge(start,end):
	var delta=end-start
	if delta.length_squared()<.0064 or delta.length_squared()>.64 or minf(start.y,end.y)<.2: return
	var side=delta.cross(Vector3.UP if absf(delta.normalized().y)<.92 else Vector3.RIGHT).normalized()
	var a=start
	for i in range(1,6):
		var b=start.lerp(end,i*.2)
		if i<5: b+=side*delta.length()*randf_range(.035,.11)*(-1 if i%2 else 1)
		var bit=MeshInstance3D.new()
		bit.mesh=game.hall.cube
		bit.material_override=materials.spark
		bit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.transform=Transform3D(Basis.looking_at(b-a,side).scaled_local(Vector3(.007,.007,a.distance_to(b))),(a+b)*.5)
		add_child(bit)
		beams.append([bit,.056])
		a=b

func outage(p,n,powered):
	game.sound.at("shatter",p,-2.,1.16)
	splinter(p,n,32,true)
	if not powered: return
	var shower_node=MultiMeshInstance3D.new()
	shower_node.multimesh=arc_mesh
	shower_node.material_override=materials.arc
	shower_node.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	shower_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower_node.position=p+n*.085
	shower_node.set_instance_shader_parameter("push",n)
	shower_node.set_instance_shader_parameter("phase",float(randi_range(0,3200)))
	add_child(shower_node)
	var flare=OmniLight3D.new()
	flare.position=n*.24
	flare.light_color=Color("ffbf70")
	flare.light_energy=9.6
	flare.omni_range=4.2
	flare.light_volumetric_fog_energy=.65
	shower_node.add_child(flare)
	arcs.append([shower_node,clock,flare])
	game.sound.at("short",p,-1.3,1.,true)
	game.sound.at("sizzle",p,-1.,1.,true)
	puff(p+n*.06,n*.41+Vector3.UP*.48,1.08,Color(.71,.81,.82,.39),1.52)
	for i in 28:
		var velocity=Vector3(randf()-.5,randf()-.63,randf()-.5)*4.5+n
		chunk(p+n*.06,velocity,Vector3(.012,.006,.097)*randf_range(.31,1.37),"ice")

func tick(dt):
	contacts.response.tick(dt)
	if settle_energy>0.:
		if game.hall.floor_below(settle_at)>=0:
			powder.ejecta.landing(settle_at,clampf(settle_energy*.071,.41,1.24),game.theme,game.quality)
			last_settle=clock
		settle_energy=.0
	fall_step(dt)
	fallout_step()
	tick_nova()
	for i in range(arcs.size()-1,-1,-1):
		var arc=arcs[i]
		var time=clock-arc[1]
		if time>1.84:
			arc[0].queue_free()
			arcs.remove_at(i)
		else:
			arc[0].set_instance_shader_parameter("age",time)
			var pulse=exp(-time*23.)+.63*exp(-absf(time-.118)*47.)+.34*exp(-absf(time-.29)*40.)
			arc[2].light_energy=14.2*pulse
			arc[2].visible=time<.5
			if arc.size()==3 and time>.28+sqrt(maxf(.01,arc[0].position.y)*.17):
				arc.append(true)
				var landing=arc[0].position
				landing.y=.08
				if game.hall.floor_below(landing)>=0: game.sound.at("chinks",landing,-3.1,1.,true)
	clock+=dt
	if clock>=next_cleanup:
		next_cleanup=clock+.2
		retire_debris()
	for i in range(fragments.size()-1,-1,-1):
		if fragments[i].position.y< -8.:
			small_debris.erase(fragments[i])
			fragments[i].queue_free()
			fragments.remove_at(i)
	for i in range(showers.size()-1,-1,-1):
		var spray=showers[i]
		var age=clock-spray[1]
		if age>1.44:
			spray[0].queue_free()
			showers.remove_at(i)
		else:
			spray[0].set_instance_shader_parameter("age",age)
	for i in range(beams.size()-1,-1,-1):
		var a=beams[i]
		a[1]-=dt
		a[0].scale.x*=.8
		a[0].scale.y*=.8
		if a[1]<0:
			a[0].queue_free()
			beams.remove_at(i)
	for i in range(smoke.size()-1,-1,-1):
		var a=smoke[i]
		a[4]-=dt
		if a[4]<=0:
			a[0].queue_free()
			smoke.remove_at(i)
			continue
		var f=a[4]/a[5]
		a[0].position+=a[1]*dt
		a[0].scale=Vector3.ONE*a[2]*(1.31-f)
		var color=a[3]
		color.a*=f*f
		a[0].set_instance_shader_parameter("hue",color)
	flake_step+=dt
	for i in range(bodies.size()-1,-1,-1):
		if bodies[i].position.y< -8.:
			small_debris.erase(bodies[i])
			bodies[i].queue_free()
			bodies.remove_at(i)

# Only the flight of small visual chips runs on the render cadence. Keep
# time from physics, including slow motion. Large bodies stay on Jolt.
func render_flakes():
	trim_draw.sync()
	shard_draw.sync(self)
	var dt:float=flake_step
	if dt<=0.: return
	flake_step=0.
	if flakes.is_empty():
		# The final nonempty pass already hid every batch. Keep processing
		# pending pile collision and detail work after the last chip lands.
		deposits.update_surfaces(game.hall,dt)
		return
	for batch:FlightBatch in flights.values():
		if batch.pending>batch.mesh.instance_count:
			batch.mesh.instance_count=nearest_po2(batch.pending)
		batch.drawn=0
	var shrink=false
	var spin_axis:=Vector3(1,.4,.7).normalized()
	var gravity:=dt*6.35
	var hall=game.hall
	var spa=hall.spa
	var keep:bool=game.keep_traces
	for i in range(flakes.size()-1,-1,-1):
		var a:=flakes[i]
		var point:=a.point
		var velocity:=a.velocity
		var extent:=a.extent
		var solid:=a.rock or (keep and a.retained)
		var batch:=a.batch
		a.ttl-=dt
		if point.y< -3. or (not solid and (a.ttl<=0. or batch.drawn>=LIMIT)):
			batch.pending-=1
			flakes[i]=null
			shrink=true
			continue
		var spin:=a.spin
		if not a.resting or hall.floor_below(point)<0:
			velocity.y-=gravity
			point+=velocity*dt
			velocity.y-=gravity
			spin=spin.rotated(spin_axis,dt*a.speed)
			var top:=extent.y*.45
			if spa and spa.water.wet(hall,point):
				if a.rock and point.y<=-.026 and point.y-velocity.y*dt>-.026:
					spa.water.impact(hall,point,clampf(extent.length()*2.9,.2,.79),"debris")
				top-=spa.BASIN
			if solid and point.y<1.6 and velocity.y<0.: top+=deposits.level(point)
			if point.y<top and velocity.y<0. and hall.floor_below(point)>=0:
				point.y=top
				if a.rock or a.key=="ice" or a.key=="gold":
					game.sound.falls.record(point,a.kind,-velocity.y,clampf(extent.x*10.,.08,1.24))
				if a.key=="red":
					velocity=Vector3.ZERO
					extent*=Vector3(1.46,.12,1.59)
				else:
					velocity*=Vector3(.21,-.19,.21) if a.rock else Vector3(.58,-.34,.58)
				if absf(velocity.y)<.65:
					a.resting=true
					spin=Basis(Vector3.UP,a.speed)
		if solid and a.resting:
			deposits.deposit(self,point,spin,extent,a.key)
			batch.pending-=1
			flakes[i]=null
			shrink=true
			continue
		a.point=point
		a.velocity=velocity
		a.spin=spin
		batch.mesh.set_instance_transform(batch.drawn,Transform3D(spin.scaled_local(extent),point))
		batch.drawn+=1
	# Compact in order once instead of shifting the whole array for every
	# settled stone. Reverse processing keeps the established deposit order.
	if shrink:
		var out=0
		for i in flakes.size():
			if flakes[i]==null: continue
			if out!=i: flakes[out]=flakes[i]
			out+=1
		flakes.resize(out)
	deposits.update_surfaces(game.hall,dt)
	for batch:FlightBatch in flights.values(): batch.mesh.visible_instance_count=batch.drawn

# Sub-centimetre glints ride above the finite pool of colliding fragments.
func shower(p,n,chain):
	var spray=MultiMeshInstance3D.new()
	spray.multimesh=dust_mesh
	spray.material_override=materials.grit
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position=p
	spray.set_instance_shader_parameter("push",n)
	spray.set_instance_shader_parameter("phase",float((showers.size()+1)*373)+(31. if chain else 0.))
	if showers.size()>=16: showers.pop_front()[0].queue_free()
	add_child(spray)
	showers.append([spray,clock])

# Submit tiny samples to the actual scene pipeline before the first hit.
# Held behind the title transition. No gameplay, score or sound callbacks.
# A slow first frame must never leave shader samples on the player camera.
# Render once into a separate world, including the shard instances. All
# samples belong to the same subtree, even if the round ends during setup.
func prepare_pipeline(temporary=false):
	if DisplayServer.get_name()=="headless":
		if temporary: queue_free()
		return
	var stage=SubViewport.new()
	stage.name="StartupPreload"
	stage.size=Vector2i(128,96)
	stage.world_3d=World3D.new()
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	stage.gui_disable_input=true
	add_child(stage)
	var cleanup=self if temporary else stage
	RenderingServer.frame_post_draw.connect(cleanup.queue_free,CONNECT_ONE_SHOT)
	var view=Camera3D.new()
	view.near=.023
	stage.add_child(view)
	view.current=true
	var tray=Node3D.new()
	view.add_child(tray)
	tray.position=Vector3(.0,-.045,-.12)
	var preview=[[chip_mesh,game.hall.materials.marble],[game.hall.rounded,game.hall.materials.marble],[quad,materials.dust],[quad,materials.blood],[quad,materials.crater],
		[game.hall.cube,materials.trace],[game.hall.cube,materials.enemy],
		[fracture.get_pieces(Vector3(1.716,1.591,1.716))[0][1],game.hall.materials.concrete]]
	var mats=game.hall.materials
	# Include the vertex layouts used by the first real collision, not just
	# a box with the same material. A cut face also carries vertex colours.
	var slab=Vector3(1.,1.,.06)
	var sample=cutting.piece(cutting.perimeter(Vector2.ONE),slab,5,.06)
	var finish=mats.granite if game.layout==0 else mats.onyx
	preview.append_array([[sample.mesh,finish],[sample.mesh,mats.crystal],[sample.mesh,mats.get("soffit",mats.pane)],
		[sample.mesh,paving_finish()],[sample.mesh,game.hall.materials.slate],
		[game.hall.cube,mats.iron],[game.hall.rebar.mesh,game.hall.rebar.finish],
		[fracture.get_pieces(Vector3(1.599,.239,1.599))[0][1],mats.slate]])
	for i in preview.size():
		var mesh=MeshInstance3D.new()
		mesh.mesh=preview[i][0]
		mesh.material_override=preview[i][1]
		mesh.position.x=(i-3)*.00044
		mesh.scale=Vector3.ONE*.00026
		tray.add_child(mesh)
	var chip=MultiMesh.new()
	chip.transform_format=MultiMesh.TRANSFORM_3D
	chip.mesh=chip_mesh
	chip.instance_count=1
	chip.set_instance_transform(0,Transform3D.IDENTITY)
	for source in get_children():
		if source is MultiMeshInstance3D and source.multimesh in shard_batches.values():
			var fragment=MultiMeshInstance3D.new()
			fragment.multimesh=chip
			fragment.material_override=source.material_override
			fragment.scale=Vector3.ONE*.00015
			tray.add_child(fragment)
	var pulse=MultiMeshInstance3D.new()
	pulse.multimesh=dust_mesh
	pulse.material_override=materials.grit
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.scale=Vector3.ONE*.00015
	tray.add_child(pulse)
	var glow=MultiMeshInstance3D.new()
	glow.multimesh=arc_mesh
	glow.material_override=materials.arc
	glow.layers=preload("res://src/render_layers.gd").REFLECTED_FX
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.scale=Vector3.ONE*.00015
	tray.add_child(glow)
	powder.make_jet(tray).box.scale=Vector3.ONE*.00026
	powder.make_roll(tray)
	powder.ejecta.preview(tray)
	for node in contacts.response.pair(tray).nodes:
		node.scale=Vector3.ONE*.0001
		node.set_instance_shader_parameter("progress",.5)

# Nova is a stylized area effect. A single event can knock one complete
# column out of play. Other pillars retain their own damage grids.
var novas=[]
var aftershocks=[]
var last_aftershock_frame=-1
var blast_count=0

func launch_nova(view,quick,fuse):
	var ball=RigidBody3D.new()
	ball.collision_layer=4
	ball.collision_mask=1|4
	ball.mass=.6
	ball.continuous_cd=true
	ball.physics_material_override=PhysicsMaterial.new()
	ball.physics_material_override.bounce=.24
	var shape=CollisionShape3D.new()
	shape.shape=SphereShape3D.new()
	shape.shape.radius=.097
	ball.add_child(shape)
	var model=preload("res://art/arc8.glb").instantiate()
	model.find_child("Gauntlet",true,false).visible=false
	for piece in model.find_children("*","MeshInstance3D",true,false):
		if piece.visible: preload("res://src/view_materials.gd").dress(piece)
	model.position=Vector3(0,-.021,-.052)
	ball.add_child(model)
	ball.position=view*Vector3(-.118 if quick else .142,-.12,-.31)
	ball.linear_velocity=-view.basis.z*19.5+Vector3.UP*3.1
	ball.angular_velocity=Vector3(6.,3.,1.)
	ball.contact_monitor=true
	ball.max_contacts_reported=3
	add_child(ball)
	novas.append([ball,clock+fuse,false])

func tick_nova(render_frame=Engine.get_process_frames()):
	for i in range(novas.size()-1,-1,-1):
		var pending=novas[i]
		var ball=pending[0]
		if not pending[2] and ball.get_contact_count()>0:
			pending[2]=true
			game.sound.at("clatter",ball.position,-3.,1.16,true)
			pending[1]=minf(pending[1],clock+.22)
			game.sound.voices.shout_near(game,ball.position)
		if clock<pending[1]: continue
		var point=ball.position
		ball.collision_layer=0
		ball.queue_free()
		novas.remove_at(i)
		if point.y>=(-1.42 if game.hall.spa else -.2): detonate(point)
	# Several physics steps can share a rendered frame. Never rebuild a
	# whole wave of floor tiles in one frame when the renderer falls behind.
	if aftershocks.is_empty() or last_aftershock_frame==render_frame: return
	last_aftershock_frame=render_frame
	for j in 2:
		if aftershocks.is_empty(): break
		var e=aftershocks.pop_front()
		if e.size()>3:
			if not game.hall.sections.has(e[0]): continue
			var s=game.hall.sections[e[0]]
			if s.has("paving") and s.paving.loose: continue
			game.hall.hit(e[0],e[1],e[2],4.,false,e[3])
			if e[3]=="crush":
				floor_crushes+=1
				game.sound.at("crash",e[1],-3.,.78,true)
				splinter(e[1],Vector3.UP,24,false,false)
			else:
				rim_breaks+=1
				if rim_breaks%3==1: game.sound.at("snap",e[1],-3.5,.9,true)
			break
		game.hall.hit(e[0],e[1],e[2],4.,false,"nova")

func detonate(point):
	if game.hall.venue: game.hall.venue.blast(game.hall,point)
	if game.hall.spa: game.hall.spa.water.blast(game.hall,point)
	blast_count+=1
	game.sound.voices.pressure(game,point,point,true)
	var h=game.hall
	var energy=clampf(1.-game.camera.position.distance_to(point)/26.,.18,1.)
	game.sound.foreground_sound("nova",-4.+energy*5.,.97 if not game.player.slow else .71)
	game.sound.at("impact_low",point,.5,.75,true)
	game.player.impulse+=Vector3(.065,.017,-.052)*energy*game.shake
	game.thump(energy,.89*energy,.33)
	var light=OmniLight3D.new()
	add_child(light)
	light.position=point+Vector3.UP*.43
	light.light_color=Color("ffb55e")
	light.light_energy=56.
	light.light_volumetric_fog_energy=.54
	light.omni_range=12.
	var glow=light.create_tween()
	glow.tween_property(light,"light_energy",.0,.57).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	glow.tween_callback(light.queue_free)
	puff(point,Vector3.UP*1.76,6.1,Color(4.,2.,.38,.96),.31)
	for i in 12:
		var angle=i*TAU/12.
		var dir=Vector3(cos(angle),.19,sin(angle))
		puff(point+dir*.22,dir*2.7,2.51,Color(.72,.67,.59,.78),1.6)
		puff(point+Vector3.UP*.2,dir*4.2+Vector3.UP*2.7,2.8,Color(2.6,.68,.13,.93),randf_range(.27,.44))
		metal_contact(point,dir,12)
		if i%3==0: shower(point,dir,false)
	for i in 4:
		puff(point+Vector3.UP*i*.27,Vector3(randf()-.5,1.14,randf()-.5),4.6,Color(.23,.21,.18,.79),2.1)
	var floor_point=point*Vector3(1.,0.,1.)
	if point.y<2.1:
		for i in 7:
			var p=floor_point if i==0 else floor_point+Vector3(sin(i*TAU/6.),0.,cos(i*TAU/6.))*.61
			var key=h.floor_below(p)
			if key<0: continue
			if h.spa: p.y=h.paving_height(p,key)
			if i==0: h.hit(key,p,Vector3.UP,4.,false,"nova")
			else: aftershocks.append([key,p,Vector3.UP])
	var closest=null
	var nearest=INF
	var posts=[]
	for id in h.encounters.posts:
		if not h.sections.has(id): continue
		var base=h.sections[id]
		var d=base.p.distance_to(point)
		if d<nearest: closest=base; nearest=d
		if d<7.1: posts.append(base)
	if nearest<2.24:
		var away=(closest.p-point)*Vector3(1.,0.,1.)
		closest.bias=-away.normalized()*.41
		h.remove_section(closest.id,closest.p,-away.normalized() if away.length_squared()>.001 else Vector3.BACK,false)
	for s in posts:
		if not h.sections.has(s.id) or (nearest>=2.24 and point.distance_to(s.p)>3.35): continue
		var diff=point-s.p
		var n=Vector3.RIGHT*signf(diff.x) if absf(diff.x)>absf(diff.z) else Vector3.BACK*signf(diff.z)
		var side=Vector3.UP.cross(n)
		var center=s.p+n*s.size.x*.5
		if nearest<2.24 and h.structure_model.shock(s):
			h.remove_section(s.id,center,n,false)
			continue
		for i in (4 if nearest<2.24 else 1):
			var off=side*(.29 if i%2==0 else -.28)+Vector3.UP*(.16+.19*sin(i*2.9))
			aftershocks.append([s.id,center+off,n])
	for s in h.sections.values():
		if s.p.distance_squared_to(point)>19.36: continue
		# An assembly reacting in venue.blast owns the motion of its parts.
		if s.get("blast_protected",false) or (h.venue and h.venue.protect_blast(s)): continue
		if s.kind in ["light","fitout"] or s.has("pane"):
			h.remove_section(s.id,s.p,s.p.direction_to(point),false)
		elif s.kind in ["bay","wall","lift"]:
			var result=game.ray(point,s.p,1)
			if not result.is_empty() and result.collider==s.body: aftershocks.append([s.id,result.position,result.normal])
	for rb in fragments+bodies:
		if not is_instance_valid(rb) or rb.is_queued_for_deletion(): continue
		var d=rb.position-point
		if d.length()<5.8:
			if rb is RUBBLE: rb.wake()
			rb.apply_central_impulse((d.normalized()+Vector3.UP*.56)*minf(rb.mass,6.)*4.)
	for group in [game.enemies,game.fallen]:
		for a in group:
			if not is_instance_valid(a) or a.is_queued_for_deletion(): continue
			var at=a.rig.dynamics.Chest[0].global_position if a.inactive() else a.position+Vector3.UP*.94
			var d=at.distance_to(point)
			if d>6.35 or (a.inactive() and not a.ground.active and d>3.1): continue
			var dir=(point.direction_to(at)+Vector3.UP*.33).normalized()
			if a.inactive():
				a.ground.stop(a)
				a.dead=true
				a.incapacitated=false
				a.rig.push(at,dir,27.)
				a.feedback(at,dir,5.,"Chest","nova" if d<3.1 else "direct")
			else:
				a.impact(at,dir,5.,"body","Chest","nova" if d<3.1 else "direct")

# A physical clast for each large release. Fine grit still uses deposits.
var core_hull
func core_piece(site,n,cell,origin):
	var rb=RUBBLE.new()
	rb.mass=3.8
	rb.set_meta("loose_stone",true)
	rb.position=site
	rb.collision_layer=4|64
	rb.collision_mask=1|4
	var mesh=MeshInstance3D.new()
	mesh.mesh=chip_mesh
	mesh.scale=cell*Vector3(.79,.87,.82)
	mesh.material_override=game.hall.materials.concrete
	mesh.set_instance_shader_parameter("stone_origin",anchor(origin))
	mesh.set_instance_shader_parameter("fragment_piece",true)
	rb.add_child(mesh)
	if DisplayServer.get_name()!="headless": shard_draw.track(mesh,origin,chip_source,true)
	var shape=CollisionShape3D.new()
	if core_hull==null: core_hull=chip_mesh.create_convex_shape()
	shape.shape=core_hull.duplicate()
	var points=shape.shape.points
	for i in points.size(): points[i]*=mesh.scale*.94
	shape.shape.points=points
	shape.shape.margin=.003
	rb.add_child(shape)
	rb.linear_velocity=n*1.6+Vector3.UP*.13
	rb.angular_velocity=Vector3(1.5,-1.,3.1)
	keep_fragment(rb)

var fallout=[]
func ceiling_rain(p,amount):
	for wait in [.0,.13,.36,.64]:
		if fallout.size()<32: fallout.append([clock+wait,p,amount*(1.-wait*.78)])

func fallout_step():
	for i in range(fallout.size()-1,-1,-1):
		var cue=fallout[i]
		if clock<cue[0]: continue
		fallout.remove_at(i)
		var p=cue[1]+Vector3(gravel.randfn(0.,.24),-.11,gravel.randfn(0.,.24))
		for j in ceili(28.*cue[2]):
			var size=gravel.randf_range(.017,.109)
			var v=Vector3(gravel.randfn(0.,.79),gravel.randf_range(-3.1,-.77),gravel.randfn(0.,.79))
			chunk(p,v,Vector3(size,size*.46,size*1.3),"pale")
		powder.impact(p,Vector3.DOWN,Vector3.DOWN,.97)
		game.sound.at("shard",p,-6.,gravel.randf_range(.72,1.08))
