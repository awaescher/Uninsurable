extends RefCounted
## The two suspended rings share a pivot but have different damping.
## The pendulum is integrated on the physics clock, including slow motion.
var pivot=Vector3(0.,7.86,0.)
var rings=[[],[]]
var theta=[Vector2.ZERO,Vector2.ZERO]
var speed=[Vector2.ZERO,Vector2.ZERO]
var active=false
var last_chime=-2.
var reversals=0

func register(s,ring,index):
	var inverse=s.body.transform.affine_inverse()
	var local=[]
	for a in s.parts: local.append(inverse*a[2])
	rings[ring].append([s.id,s.body.transform,local,index])
	s.ring=ring

func disturb(h,s,p,n):
	var impulse=Vector2(-n.z,n.x)
	if impulse.length_squared()<.038: impulse=Vector2(p.z,-p.x).normalized()
	if impulse.length_squared()<.01: impulse=Vector2(.37,.84)
	for k in 2:
		var gain=.36 if s.ring==k else .11
		speed[k]=(speed[k]+impulse.normalized()*gain).limit_length(.69)
	h.game.sound.at("steel2",p,-2.,.61)
	active=true

func integrate(h,dt):
	if detached:
		if is_instance_valid(falling):
			if landing!=null: shatter(h)
			elif falling.position.y< -8.: falling.queue_free()
		return
	if not active: return
	var moving=false
	for k in 2:
		var old=speed[k]
		speed[k]+=(-theta[k]*(3.71+k*.74)-speed[k]*(.52+k*.18))*dt
		theta[k]+=speed[k]*dt
		if old.dot(speed[k])<=0. and theta[k].length()>.044 and h.clock-last_chime>.46:
			last_chime=h.clock
			reversals+=1
			h.game.sound.at("clatter",Vector3(0,5.,0),-7.,.63)
		if theta[k].length()>.00048 or speed[k].length()>.001: moving=true
		var b=Basis(Vector3.RIGHT,theta[k].x)*Basis(Vector3.BACK,theta[k].y)
		var offset=Transform3D(b,pivot-b*pivot)
		for entry in rings[k]:
			if not h.sections.has(entry[0]): continue
			var piece=h.sections[entry[0]]
			piece.body.transform=offset*entry[1]
			piece.p=piece.body.position
			for i in piece.parts.size():
				var a=piece.parts[i]
				a[2]=piece.body.transform*entry[2][i]
				h.batches[a[0]].set_instance_transform(a[1],a[2])
	active=moving

# Both rings hang from the same ceiling shoe. Its four corners bear on
# separate soffit tiles. The metal post and its stays are also hit surfaces.
var hanger=-1
var detached=false
var falling
var landing=null
var groups={}
var remnants=[]

func mount(h):
	var s=h.section("hanger",Vector3(0,7.65,0),Vector3(.51,.43,.51),1.)
	hanger=s.id
	h.part(s,Vector3(0,.176,0),Vector3(.62,.084,.62),"bronze")
	h.part(s,Vector3(0,.104,0),Vector3(.46,.078,.46),"iron")
	h.part(s,Vector3(0,-.045,0),Vector3(.195,.29,.195),"bronze")
	h.part(s,Vector3(0,-.178,0),Vector3(.35,.082,.35),"alloy")
	for i in [-1,1]:
		for j in [-1,1]:
			h.part(s,Vector3(.239*i,.12,.239*j),Vector3(.051,.051,.051),"alloy")

func suspend(h,tip):
	var s=h.sections[hanger]
	var pin=pivot-Vector3.UP*.41
	var delta=tip.p-pin
	var angle=Basis.looking_at(delta,Vector3.RIGHT).get_euler()
	var center=pin+delta*.5-s.p
	var dim=Vector3(.056,.056,delta.length())
	h.part(s,center,dim,"bronze",angle)
	var stay=CollisionShape3D.new()
	stay.shape=BoxShape3D.new()
	stay.shape.size=dim
	stay.rotation=angle
	stay.position=center
	s.body.add_child(stay)

func detach(h,pos):
	if detached: return
	detached=true
	active=false
	var fx=h.game.effects
	fx.outage(pos,Vector3.DOWN,true)
	h.game.sound.at("steel2",pos,-1.,.58)
	var center=Vector3(0.,5.22,0.)
	var intact=[]
	for ring in 2:
		for entry in rings[ring]:
			var s=h.sections.get(entry[0])
			if s==null: continue
			# Group surviving segments by their original angle, with a seam
			# at each intentional gap. Retain the current swinging pose.
			var key=ring*4+floori(posmod(entry[3]-6,36)/9.)
			if not groups.has(key): groups[key]=[]
			var frame=Transform3D(s.body.basis,s.body.position-center)
			var item=[frame,s.size]
			intact.append(item)
			groups[key].append(item)
			h.release_section(s,true,true)
	if intact.is_empty(): return
	falling=assembly(h,intact,Transform3D(Basis.IDENTITY,center))
	falling.angular_velocity=Vector3(.26+speed[0].x,.15,-.34+speed[1].y)
	falling.linear_velocity=Vector3(.11,-.51,-.14)
	falling.landed.connect(on_contact)
	h.add_child(falling)

# The detached light uses one compound rigid body. Only a hard contact
# separates the curved pieces. No per-segment explosions or score events.
func assembly(h,segments,frame):
	var rb=preload("res://src/rubble_body.gd").new()
	rb.set_meta("metal_part",true)
	rb.transform=frame
	rb.mass=segments.size()*.81
	rb.collision_layer=4|64
	rb.collision_mask=1|4
	rb.max_contacts_reported=6
	rb.continuous_cd=true
	var metal=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=h.rounded
	batch.instance_count=segments.size()
	for i in segments.size():
		var tr=segments[i][0]
		var dim=segments[i][1]
		var shape=CollisionShape3D.new()
		shape.shape=h.unit_shapes[dim]
		shape.transform=tr
		rb.add_child(shape)
		batch.set_instance_transform(i,Transform3D(tr.basis.scaled_local(dim),tr.origin))
	metal.multimesh=batch
	metal.material_override=h.materials.bronze
	rb.add_child(metal)
	return rb

func on_contact(p,_material,strength,_mass):
	# Loose ceiling panels can catch up from above during the fall.
	if landing==null and p.y<falling.position.y and strength>1.3: landing=p

func shatter(h):
	var frame=falling.transform
	falling.collision_layer=0
	falling.collision_mask=0
	falling.queue_free()
	falling=null
	var fx=h.game.effects
	for group in groups.values():
		var center=Vector3.ZERO
		for entry in group: center+=entry[0].origin
		center/=group.size()
		for entry in group: entry[0].origin-=center
		var piece=assembly(h,group,frame.translated_local(center))
		piece.linear_velocity=(frame.basis*center)*.54+Vector3.DOWN*1.6
		piece.angular_velocity=Vector3(center.z,.39,-center.x)*1.13
		fx.keep_fragment(piece)
		remnants.append(piece)
	groups.clear()
	h.game.sound.at("steel1",landing,0.,.67)
	h.game.sound.at("shatter",landing,-1.,.81)
	fx.splinter(landing,Vector3.UP,46,true)
	fx.metal_contact(landing,Vector3.UP,24)
	fx.powder.ejecta.landing(landing,1.05,h.game.theme,h.game.quality)
