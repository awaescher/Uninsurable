extends RefCounted

var leader
var reference
var original
var offset
var phase_start
var fails=0
var active_checks=0
var peak=0.
var stride=0.
var landed=false
var initial_pelvis
var lift
var running
var flags={}

func check(ok,title):
	if not ok:
		fails+=1
		push_error("FAIL "+title)
	else: print("OK  "+title)
	active_checks+=1

func press_test_key(code,held):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=held
	Input.parse_input_event(e)

func step(g,n):
	match n:
		1:
			check(g.enemies.all(func(a):return absf(a.position.z)>9. and absf(a.position.x)>3.),"all arrivals confined to edge banks")
			check(g.enemies.any(func(a):return a.behaviour.role==2),"roaming role in first group")
			check(g.sound.voices.heard.get("command",0)==1,"arrival call")
			leader=g.enemies[0]
			# Isolate skeleton and ragdoll tests from the arrival paths.
			leader.position=Vector3(-2.4,.08,6.8)
			reference=leader.rig.skeleton.get_bone_global_pose(leader.rig.id.FootR).origin
			original=leader.position
			leader.cooldown=.54
			verify_silhouette(leader)
			verify_ceiling(g)
			if g.layout==1:
				var entry=g.hall.pendant.rings[0][0]
				var segment=g.hall.sections[entry[0]]
				g.hall.hit(segment.id,segment.p,Vector3.LEFT,1.54)
				check(not g.hall.sections.has(segment.id),"ring breaks locally")
			downed_actor=g.spawn(1,Vector3(2.4,.03,-5.35))
			downed_actor.ground.rng.seed=1234
			downed_actor.impact(downed_actor.position+Vector3.UP*.55,Vector3.FORWARD,1.48)
			downed_actor.ground.stop(downed_actor)
			check(downed_actor.incapacitated and downed_actor.last_zone=="legs" and downed_actor.rig.dynamics.size()==17,"nonfatal ragdoll")
			check(leader.zone(leader.to_global(Vector3(0,1.64,.15)))=="head" and leader.zone(leader.to_global(Vector3(.29,1.14,.11)))=="arms","head and arm zones")
			check(g.hall.sections.size()>750,"structural pieces")
			check(leader.rig.skeleton.get_bone_count()==21,"full skeleton")
		41:
			if g.layout==1:
				var entry=g.hall.pendant.rings[0][1]
				var adjacent=g.hall.sections[entry[0]]
				check(adjacent.body.position.distance_to(entry[1].origin)>.056,"lamp physically swings from pivot")
			check(original.distance_to(leader.position)>.35,"agent crossed floor")
			press_test_key(KEY_CTRL,true)
		47:
			var click=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			Input.parse_input_event(click)
		55:
			check(g.player.slow and Engine.time_scale<.3,"bullet time")
			check(g.player.shots>0 and g.player.aim==0. and g.camera.fov>=70.,"slow motion plus left click fires without zoom")
			var up=InputEventMouseButton.new()
			up.button_index=MOUSE_BUTTON_LEFT
			Input.parse_input_event(up)
			g.player.key(KEY_SPACE)
		63:
			press_test_key(KEY_CTRL,false)
			check(g.player.dash>0. and g.player.position.y>.015 and g.player.velocity.y>0.,"dive")
			g.player.queued_fire=true
		69:
			check(g.player.shots>0 and g.player.recoil_angle.length()>.003,"view kick")
		112:
			check(stride>.12,"animated foot travel %.2f m"%stride)
			check(peak>.15,"agent arm recoil %.3f"%peak)
			leader.impact(leader.position+Vector3(.1,1.1,.18),Vector3.FORWARD,1.0)
			check(leader.stagger>0. and leader.recoil_velocity.length()>0.,"directional stumble")
		127:
			g.spawn(1,Vector3(.88,.07,3.8)).cooldown=.48
			leader.impact(leader.position+Vector3(.18,1.3,.14),Vector3.FORWARD,6.)
			check(leader.dead and leader.rig.dynamics.size()==17,"17 rigid bodies")
			initial_pelvis=leader.rig.dynamics.Pelvis[0].position
			verify_surface(g)
			# Leave the fall corridor clear for the independent lift test.
			g.player.position=Vector3(.34,.04,3.54)
			g.player.velocity=Vector3.ZERO
			g.demo_break()
		202:
			check(contact_actor.dead and g.effects.crushed_actors>0 and not bystander.dead and g.effects.slams==0,"falling slab contact only affects actor underneath")
		211:
			var shaft=g.effects.shafts.any(func(b):return b.angle>.1 and b.angle<1.1) and g.effects.slams==0
			check(shaft,"upper column falls under gravity")
		242:

			var body=leader.rig.dynamics.Pelvis[0]
			check(body.global_position.y<.59 and body.global_position.y>-.6 and body.global_position.distance_to(initial_pelvis)>.74,"ragdoll landed "+str(body.global_position))
			var span=leader.rig.dynamics.Head[0].global_position.distance_to(body.global_position)
			check(span>.31 and span<1.38,"joint integrity %.2f m"%span)
			g.player.position=Vector3(0,.1,-16.5)
			g.player.velocity=Vector3.ZERO
			g.player.key(KEY_F)
		245:
			check(g.called,"call lift")
			g.lift_time=.055
		324:
			var fx=g.effects
			check(fx.slams>=1 and not fx.powder.clouds.is_empty() and fx.wrecks.size()>0,"landing leaves dust and recoverable sections")
			check(g.env.volumetric_fog_enabled and not fx.powder.rolls.is_empty() and fx.powder.clouds.size()>=3 and fx.powder.clouds.all(func(c):return c.node is FogVolume and c.node.material is ShaderMaterial),"local volumetric dust along impact line")
			var wreck=g.hall.sections[fx.wrecks[0]]
			var hp=wreck.hp
			var normal=wreck.body.basis.z
			var q=wreck.p+normal*wreck.size.z*.5+wreck.body.basis.x*.27
			g.hall.hit(wreck.id,q,normal,1.54,false,"cleave")
			check(wreck.hp<hp and wreck.parts.any(func(a):return a.size()>3),"new damage on fallen cladding")
		349:
			check(downed_actor.incapacitated and downed_actor.rig.dynamics.size()==17 and downed_actor.collision_layer==0,"no return to combat")
			check(downed_actor in g.fallen and downed_actor not in g.enemies and downed_actor.flashes==0,"downed characters stop acting and leave wave")
			var score=g.score
			var body=downed_actor.rig.dynamics.Chest[0]
			downed_actor.impact(body.position,Vector3.FORWARD,1.4)
			check(downed_actor.dead and body==downed_actor.rig.dynamics.Chest[0] and g.score==score,"follow-up keeps ragdoll without duplicate score")
			check(g.hall.pillar_count>=5 and g.keep_traces and g.effects.bodies.size()>64,"full retention beyond original body limit")
			check(g.effects.deposits.count>250,"debris cached on surviving floor plates")
			check(g.effects.bodies.any(func(b):return (b.collision_layer & g.player.collision_mask & 64)!=0),"heavy pieces block player")
			verify_debris(g)
			check(g.effects.floor_crushes>=2 and g.effects.rim_breaks>=2,"shaft breaks paving under impact and on the rim")
			check(g.enemies.any(func(a): return a.flashes>=3),"enemy animation bursts")
			leader.rig.rag_time=12.1
			check(not leader.rig.simulate(.01,true),"fallen character remains beyond 12 seconds")
			if g.layout==0:
				for rb in g.effects.fragments:
					if rb.has_method("_integrate_forces") and rb.get_script()!=null: print("resting panel at ",rb.position," contact ",rb.get_contact_count()," axis ",rb.basis.z)
				check(g.effects.panel_breaks>0,"tile shatters on actual collision")
				check(g.effects.fragments.any(func(f):return f.has_meta("plate_shard") and f.position.y<.35),"tile fragments settle on floor")
			check(g.hall.roof_loss>=1 and g.hall.roof_loss<=4,"only local roof loss: %s"%g.hall.roof_loss)
			check(g.opened and g.hall.open_amount>.8,"doors opened")
			g.player.position=Vector3(.1,.06,-18.54)
		353:
			check(not g.won and g.lift_action()=="","threshold is not the exit")
			g.player.position=Vector3(0,.04,-20.56)
			g.player.key(KEY_F)
		385:
			check(not g.won and g.closing and g.hall.open_amount>0. and g.hall.open_amount<.85,"inside F slides the doors shut")
		465:
			check(g.won and g.state=="over","mission success")
			g.start()
		467:
			verify_access(g)
			verify_view_models(g)
		471:
			g.hall.remove_section(g.hall.doors[0],Vector3(0,1.2,-19.),Vector3.BACK,false)
			var door_bits=g.effects.bodies.filter(func(b):return b.get_meta("debris_source","")=="lift")
			var finish=g.hall.materials.slate if g.layout==0 else g.hall.materials.bronze
			check(not door_bits.is_empty() and door_bits.all(func(b):return b.get_child(1).material_override==finish),"destroyed lift keeps a metal finish")
			check(not g.won and g.state=="over" and not g.hall.lift_ok,"loss by lift collapse")
			g.go_menu()
		475:
			g.overlay.command("mode1")
			g.overlay.command("theme+")
			g.overlay.command("start")
		480:
			check(g.state=="live" and g.mode==1 and g.enemies.is_empty(),"sandbox reset")
			check(g.effects.fragments.is_empty() and g.effects.deposits.count==0 and g.fallen.is_empty(),"run reset clears all remains")
			check(g.effects.powder.jets.is_empty() and g.effects.powder.clouds.is_empty() and g.effects.powder.rolls.is_empty(),"restart clears suspended dust")
			verify_lighting(g)
			verify_wall(g)
			verify_glass(g)
			verify_metal(g)
			verify_paving(g)
			verify_slots(g)
			verify_contact(g)
			g.overlay.command("retention-")
			check(not g.keep_traces,"limited setting")
			g.overlay.command("retention-")
			check(g.keep_traces,"full setting")
			g.overlay.command("retention-")
			g.next_wave()
			verify_heap(g)
			g.pause_game()
			check(g.state=="pause","pause")
		483:
			g.pause_game()
			var fx=g.effects
			var high=g.ray(flags.pile+Vector3.UP*.94,flags.pile,64)
			check(not high.is_empty() and high.position.y>.1,"a built-up pile collides with actors")
			var key=g.hall.floor_below(flags.pile)
			g.hall.remove_section(key,flags.pile,Vector3.UP,false)
			check(fx.deposits.level(flags.pile)==0. and not fx.deposits.surfaces.has(key),"floor loss also removes mound and contact surface")
			g.go_menu()
			g.overlay.command("mode2")
			g.overlay.command("start")
		493:
			check(g.sound.voices.heard.get("monster_hunt",0)>0,"horde arrival voices")
			check(g.enemies.size()==6 and g.enemies[1].monster and g.theme==2,"horde start")
			var p=g.player
			p.position=Vector3(.8,.03,16.8)
			p.velocity=Vector3.ZERO
			var key=g.hall.floor_below(p.position)
			g.hall.remove_section(key,p.position,Vector3.UP,false)
		577:
			check(g.state=="over" and g.reason=="END_ABYSS","floor loss")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()
	if n<112 and leader:
		peak=max(peak,leader.rig.kick)
		stride=max(stride,reference.distance_to(leader.rig.skeleton.get_bone_global_pose(leader.rig.id.FootR).origin))

func scars(g,peel):
	var h=g.hall
	if g.layout!=0: return
	g.player.position=Vector3(4.79,.01,9.82)
	g.player.yaw=-.33
	g.player.pitch=-.21
	for s in h.sections.values():
		if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2))<.2:
			for i in (15 if peel else 10):
				var p=s.p+Vector3(-.38+.129*cos(i*2.7),.34+.084*sin(i*1.35),.915)
				h.hit(s.id,p,Vector3.BACK,1.54)
			print("Dent study ",h.structure_model.faces.dents," marks, ",h.structure_model.faces.detached," loose, ",h.destroyed," structural failures")
			break

func verify_surface(g):
	var h=g.hall
	var post
	var slab
	var wall
	for s in h.sections.values():
		if s.kind=="pillar" and s.p.x<0 and s.p.y<1.6 and s.p.z>2. and s.p.z<10.: post=s
		if s.kind=="roof" and s.p.x<0 and s.p.z<0: slab=s
		if s.kind=="wall" and s.p.x<0 and s.p.y<1.6: wall=s
	var base=h.destroyed-h.fittings.dark
	var pos=post.p+Vector3(.32,.08,post.size.z*.5)
	var surface=h.structure_model.faces
	for i in 5:
		h.hit(post.id,pos,Vector3.BACK,5.25)
		h.hit(wall.id,wall.p+Vector3.BACK*wall.size.z*.5,Vector3.BACK,2.1)
		h.hit(slab.id,slab.p+Vector3.DOWN*slab.size.y*.5,Vector3.DOWN,2.1)
		for j in 10: h.hit(post.id,pos,Vector3.BACK,1.55,true)
	check(base==h.destroyed-h.fittings.dark and h.pending.is_empty() and h.sections.has(post.id) and h.sections.has(wall.id) and h.sections.has(slab.id),"isolated and grouped impacts leave structure intact")
	if g.layout==1:
		check(post.fittings.all(func(id):return not h.sections.has(id)),"detached skirting takes its light band with it")
	check(surface.dents>=10,"localized stone damage")
	if g.layout in [0,1]:
		check(surface.detached==1,"one facing tile can detach independently")
		check(surface.open_cells>=1,"facade is open through front and rear")
		var cut=preload("res://src/panel_cut.gd").new()
		var dim=Vector2(.894,1.59)
		for split in [true,false]:
			var parts=cut.partition(dim,Vector2(.31,.1),split)
			var area=0.
			for poly in parts:
				var shard=cut.piece(poly,Vector3(dim.x,dim.y,.058),5,.058)
				if not shard.is_empty(): area+=shard.area
			check(parts.size()==(2 if split else 8) and is_equal_approx(area,dim.x*dim.y),"full panel partition, %d hulls"%parts.size())
	surface.flush()
	var dented=false
	for a in post.parts:
		if a.size()==4 and a[3].node.mesh!=null:
			var vertices=a[3].node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				if point.abs()[point.abs().max_axis_index()]<.4999:
					dented=true
					break
	check(dented,"actual surface vertices displaced inward")
	var original=post.integrity
	for i in 8: h.hit(post.id,pos+Vector3.DOWN*.56,Vector3.BACK,1.54)
	check(is_equal_approx(original,post.integrity),"different heights do not pool pillar damage")
	# Repeated chips must not migrate across the course after the local
	# patch is empty. Then cut a full row leaving one connected strut.
	for i in 48: h.hit(post.id,pos,Vector3.BACK,1.54)
	check(h.sections.has(post.id) and not post.get("severed",false),"fixed surface contact does not erode distant material")
	var core=post.parts[0]
	var panel=core[3]
	var row=2
	var last=Vector3i(0,row,0)
	for x in panel.grid.x:
		for z in panel.grid.z:
			var cell=Vector3i(x,row,z)
			if cell!=last: surface.masonry.release_cell(h,post,panel,core[2],cell,Vector3.BACK)
	surface.masonry.finish_cut(h,post,panel,core[2],Vector3.BACK)
	check(post.section_loss>.88 and not post.get("severed",false),"a single connected strip still carries the upper courses")
	var final_point=core[2]*((Vector3(last)+Vector3.ONE*.5)/Vector3(panel.grid)-Vector3.ONE*.5)
	h.hit(post.id,final_point,Vector3.BACK,1.54,false,"",Vector3.BACK,0)
	check(post.get("severed",false) and not h.sections.has(post.id) and h.roof_loss==0,"only a broken load path releases the shaft before the roof")
	check(g.effects.shafts.any(func(shaft):return shaft.settle_first and shaft.angle==0.),"severed shaft starts upright")
	var feet=0
	var safe=true
	for k in h.structure_model.rests:
		if h.sections.has(k) and h.sections[k].kind=="pillar" and h.structure_model.rests[k].size()>1:
			feet+=1
			var weights=h.structure_model.rests[k].values()
			var sum=weights.reduce(func(a,b): return a+b,0.)
			if sum-weights.max()<h.structure_model.threshold[k]: safe=false
	check(feet>=6,"pillar footprint spans multiple tiles")
	check(safe,"loss of one floor plate leaves every other column supported")

func stress(g,n):
	g.player.hp=100.
	if n==15:
		g.next_wave()
		g.next_wave()
	if n in [140,169,193,235]:
		for i in 3:
			if g.enemies.size()>i:
				var a=g.enemies[i]
				a.impact(a.position+Vector3(.1,1.3,.04),Vector3.FORWARD,7.)
	if n==210: g.next_wave()
	if n==283:print("stress live=",g.enemies.size()," ragdolls=",g.fallen.size()," debris=",g.effects.bodies.size())

func reel(g,n):
	var p=g.player
	if n==1:
		leader=g.enemies[0]
		p.position=Vector3(-.72,.02,16.12)
		p.switch_to(0)
		leader.position=Vector3(-.29,.04,4.1)
		leader.cooldown=1.91
	if n<110:
		p.position.z-=.052
		p.yaw=lerp_angle(p.yaw,-.052,.08)
		p.pitch=lerpf(p.pitch,-.061,.12)
	if n>108 and n<225 and is_instance_valid(leader):
		var v=(leader.position+Vector3.UP*1.22-g.camera.position).normalized()
		p.yaw=lerp_angle(p.yaw,atan2(-v.x,-v.z),.246)
		p.pitch=lerpf(p.pitch,asin(v.y),.16)
	if n in [150,178,205]: p.queued_fire=true
	if n==153:p.always_on=true
	if n==225:p.always_on=false
	if n==247:p.switch_to(5)
	if n>236:
		var v=(Vector3(5.52,.83,7.24)-g.camera.position).normalized()
		p.yaw=lerp_angle(p.yaw,atan2(-v.x,-v.z),.077)
		p.pitch=lerpf(p.pitch,asin(v.y),.072)
	if n in [300,353]: p.queued_fire=true
	if n==297:p.always_on=true
	if n==356:p.always_on=false
	if n in [50,94,126,150,155,187,209,246,308,372,422]:
		print("frame ",n," damage ",g.hall.destroyed," fallen ",g.fallen.size()," active ",g.enemies.size())
		await RenderingServer.frame_post_draw
		g.save_frame("reel_%03d.png"%n)

# Material study. Only surface hits, with a free fall and an unscripted collision.
var sample
var downed_actor
var contact_actor
var bystander
var caption=""
var details=""
func lab(g,n):
	g.player.visible=false
	var h=g.hall
	if n==1:
		for s in h.sections.values():
			if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2))<.2:
				sample=s
				break
		caption="01   /   "+tr("DEMO_SURFACE")
		details=tr("DEMO_STONE")
	var t=smoothstep(77.,154.,float(n))
	g.camera.position=Vector3(4.48+.38*n/168.,1.43,9.34).lerp(Vector3(4.1,1.21,10.94),t)
	g.camera.fov=52.
	g.camera.look_at(Vector3(5.13,1.14-.43*t,8.115+.42*t))
	if n>=88:
		caption="02   /   "+tr("DEMO_CLAD")
		details=tr("DEMO_CORE")
	if n>=149:
		caption="03   /   "+tr("DEMO_IMPACT")
		details=tr("DEMO_DEBRIS")
		var move=smoothstep(149.,211.,float(n))
		g.camera.position=Vector3(4.1,1.21,10.94).lerp(Vector3(5.86,1.73,10.68),move)
		g.camera.look_at(Vector3(5.13,.71,8.535).lerp(Vector3(5.24,.19,8.95),move))
	if n in [12,26,38,51,60,72,97,102,108,115,121,128]:
		var delta=Vector3(-.36+.107*cos(n*2.7),.28+.068*sin(n*1.35),.915)
		h.hit(sample.id,sample.p+delta,Vector3.BACK,1.54)
	g.reflect()
	if n in [18,76,121,151,184,213,238]:
		print("study ",n," openings ",h.structure_model.faces.open_cells," chips ",g.effects.spalls," settled ",g.effects.deposits.count," broken ",g.effects.panel_breaks," roof ",h.roof_loss)
		for rb in g.effects.bodies:
			if rb.has_meta("shaft"): print("shaft y ",rb.position.y," upright ",rb.basis.y.y)
		await RenderingServer.frame_post_draw
		g.save_frame("study_%03d.png"%n)

func verify_lighting(g):
	var h=g.hall
	print("layout ",g.layout," modules ",h.sections.size()," independent lights ",h.fittings.total)
	check(h.fittings.total>100,"individual emitter surfaces")
	for kind in ["roof","bay"]:
		var found=false
		for f in h.fixtures:
			var light=f[0]
			if not is_instance_valid(light): continue
			var key=light.get_parent().get_meta("section")
			if not h.sections.has(key): continue
			var item=h.sections[key]
			if item.kind!="light" or h.sections[item.mount].kind!=kind: continue
			var dir=Vector3.DOWN if kind=="roof" else -Vector3.RIGHT*signf(item.p.x)
			var ray
			for dx in [0.,.034,-.034,.09,.21,-.26,.33]:
				var aim=item.p+item.body.basis*(Vector3(dx,.08,.19) * item.size)
				ray=g.ray(aim+dir*1.6,aim-dir*.14,1|32)
				if not ray.is_empty() and ray.collider==item.body: break
			if ray.is_empty() or ray.collider!=item.body: continue
			var flashes=g.effects.arcs.size()
			var old=g.hall.structure_model.faces.breakouts
			h.hit(key,ray.position,ray.normal,.6)
			check(not h.sections.has(key) and h.sections.has(item.mount),"light breaks independently of "+kind)
			check(light.light_energy==0. and not light.visible and g.effects.arcs.size()>flashes,"extinction and sparks on "+kind)
			check(g.hall.structure_model.faces.breakouts>old,"light knocks a hole out of "+kind)
			found=true
			break
		check(found,"actual collision with "+kind+" light")

func strike_light(g,target):
	var nearest=null
	var distance=INF
	for f in g.hall.sections.values():
		if f.kind!="light": continue
		var d=f.p.distance_squared_to(target)
		if d<distance:
			distance=d
			nearest=f
	if nearest!=null and distance<1.6:
		var n=Vector3.DOWN if nearest.p.y>7. else Vector3.LEFT*signf(nearest.p.x)
		g.hall.hit(nearest.id,nearest.p,n,1.)
		print("outage ",nearest.p)

func verify_wall(g):
	var h=g.hall
	var wall
	for s in h.sections.values():
		if s.kind=="bay" and s.p.distance_to(Vector3(9.57,.8,1.6))<.2: wall=s
	var f=h.structure_model.faces
	var before=f.breakouts
	var initial_hits=f.cladding_hits
	var source=Vector3(-.58,.22,.78).normalized()
	var powder=g.effects.powder
	for i in 6:
		h.hit(wall.id,wall.p+Vector3(-.21,.17,.6+i*.008),Vector3.LEFT,.6,false,"",source)
		if i==0:
			check(not powder.jets.is_empty() and powder.jets.back().axis.dot(source)>.99,"stone plume returns toward oblique source")
			check(not powder.jets.is_empty() and powder.jets.back().box.basis.z.dot(Vector3.LEFT)>.99,"powder sheet follows surface plane")
			check(powder.jets.back().split>.8 and powder.jets.back().outflow.z<-.6,"oblique second plume crosses the return spray")
			var chips=g.effects.flakes.size()
			powder.tick(.55)
			check(powder.jets.is_empty() and g.effects.flakes.size()==chips and chips>=14,"dust fades independently of the original chips")
		if i==2 or i==5:
			check(f.last_share>=.1 and f.last_share<=.2,"large footprint %.1f%%"%(100.*f.last_share))
	f.flush()
	check(f.breakouts-before==2 and f.cladding_hits-initial_hits==6,"two large releases in six facing hits")
	check(f.open_cells>0 and f.core_hits>=2 and wall.has("cage"),"opening with deformable reinforced backing")
	check(h.sections.has(wall.id) and not h.pending.has(wall.id),"facing is independent of wall strength")
	var inner=wall.parts.filter(func(a):return a[0]=="concrete_side")[0][3]
	var depth=0.
	for value in inner.sides[5].cuts.values():
		for v in value: depth=maxf(depth,v)
	check(depth>.1,"substantial concrete displacement %.3f m"%depth)

func verify_glass(g):
	var h=g.hall
	var pane
	for s in h.sections.values():
		if s.has("pane") and s.size.x>.97 and s.size.y>1.3 and abs(s.p.x)>2.:
			pane=s
			break
	var n=pane.body.basis.z
	var center=pane.p
	var a=center+n*.19
	var b=center-n*.19
	var before=g.ray(a,b,1)
	check(not before.is_empty() and before.collider==pane.body,"glass starts solid")
	h.hit(pane.id,center,n,1.)
	check(h.sections.has(pane.id) and pane.glazing.lost>0.,"first contact pierces a local group of cells")
	check(g.ray(a,b,1).is_empty() and g.ray(b,a,1).is_empty(),"open from both sides of hole")
	var side=Vector3.UP*.43
	check(not g.ray(a+side,b+side,1).is_empty(),"pane next to the hole remains solid")
	for i in 4: h.hit(pane.id,center+Vector3.UP*(.27+i*.1),n,1.)
	check(not h.sections.has(pane.id) and h.glazing.released>6,"pane collapses into free glass shards")

func verify_metal(g):
	var h=g.hall
	var item=h.sections[h.doors[0]]
	var dir=item.body.basis.z
	var before=g.effects.powder.sequence
	var a=item.p+dir*.6
	var b=item.p-dir*.6
	h.hit(item.id,item.p,dir,1.)
	check(g.effects.powder.sequence==before,"no stone powder on lift metal")
	var panel=item.metal
	var first_depth=panel.face-(panel.node.transform*panel.node.mesh.get_aabb()).position.z
	check(panel.last_radius>.12 and panel.last_radius<.18 and first_depth>.044,"wide concave door panel, depth %.3f"%first_depth)
	check(not g.ray(a,b,1).is_empty(),"dent still solid")
	h.hit(item.id,item.p,dir,1.)
	check(panel.face-(panel.node.transform*panel.node.mesh.get_aabb()).position.z>first_depth+.02,"repeated contact deepens dish")
	for i in 5: h.hit(item.id,item.p,dir,1.)
	check(not g.ray(a,b,1).is_empty() and not g.ray(b,a,1).is_empty() and (panel.node.transform*panel.node.mesh.get_aabb()).position.z>.08,"deep dent stays closed on both sides")
	check(h.lift_ok and h.sections.has(item.id),"dent does not destroy entire lift")

# Only active in --reel --action. Time-coded impacts exercise the same surfaces
# and physics as gameplay without changing the level or its strength values.
var scenery=[]
var sidewall
var glass
func action_reel(g,n):
	var p=g.player
	var h=g.hall
	p.hp=100.
	if n==1:
		p.switch_to(4)
		g.spawn(1,Vector3(-3.45,.05,1.3))
		g.spawn(1,Vector3(3.43,.05,-2.57),3)
		for s in h.sections.values():
			if s.kind=="pillar" and absf(s.p.z)<10. and s.p.y<2.6: scenery.append(s)
			if s.kind=="bay" and s.p.distance_to(Vector3(9.57,2.4,4.8))<.2: sidewall=s
			if s.has("pane") and s.p.distance_to(Vector3(2.43,1.017,15.503))<.13: glass=s
	if n<=68:
		p.visible=false
		g.overlay.visible=false
		var amount=smoothstep(1.,68.,float(n))
		g.camera.position=Vector3(1.02,1.52,18.42).lerp(Vector3(2.45,1.33,16.98),amount)
		g.camera.fov=57.
		g.camera.look_at(Vector3(.19,1.33,14.6).lerp(Vector3(2.43,1.24,15.50),smoothstep(3.,34.,float(n))))
		if n in [26,35,46,49,53]:
			h.hit(glass.id,glass.p+Vector3(.204*sin(n),.29+.17*cos(n*2.),0),Vector3.BACK,1.)
		if n==41: strike_light(g,Vector3(1.84,2.035,15.625))
		if n==68:
			p.position=Vector3(.73,.014,10.06)
			p.pitch=-.082
			p.yaw=.21
	if n>=69 and n<210:
		p.visible=true
		g.overlay.visible=true
		var move=smoothstep(80.,160.,float(n))
		p.position=Vector3(.73,.014,10.06).lerp(Vector3(4.46,.014,9.43),move)
		p.yaw=lerp_angle(p.yaw,lerpf(.18,-.426,smoothstep(107.,159.,float(n))),.153)
		p.pitch=lerpf(p.pitch,-.096-.18*move,.13)
		if n in [85,86,87,88,89,90,91,92,93,94,95,96,98,100] or (n>150 and n<184): p.queued_fire=true
		if n==119: p.always_on=true
		if n==178: p.always_on=false
	if n>64 and n<317:
		var j=n-65
		var index=(int(j/7)*5)%scenery.size()
		var s=scenery[index]
		if h.sections.has(s.id):
			var side=signf(s.p.x)
			var face=Vector3.BACK if j<112 or j>=224 else Vector3.LEFT*side
			var across=Vector3.RIGHT if face==Vector3.BACK else Vector3.BACK
			var offset=(-.41*side if j<224 else .47*side)+sin(j*3.13+j*.11)*.19
			var vertical=(.26 if s.p.y<1.6 else -.32)+.212*sin(index*3.94)+cos(.45*index+1.93*j)*.201
			h.hit(s.id,s.p+face*.915+across*offset+Vector3.UP*vertical,face,.63)
	if n>=210 and n<275:
		p.visible=false
		g.overlay.visible=false
		var u=smoothstep(210.,275.,float(n))
		g.camera.position=Vector3(6.88,1.98,7.53).lerp(Vector3(7.23,1.33,6.39),u)
		g.camera.fov=61.
		g.camera.look_at(Vector3(9.1,3.35,4.8).lerp(Vector3(9.31,1.89,5.51),u))
		if n==218: strike_light(g,Vector3(9.1,3.21,4.8))
		if n>221 and n<253 and n%2==0:
			h.hit(sidewall.id,sidewall.p+Vector3(-.21,-.19+.23*sin(n),.69+.22*cos(n*2.7)),Vector3.LEFT,.87)
		if n==262: strike_light(g,Vector3(9.11,5.81,4.8))
		if n==274:
			p.position=Vector3(-1.75,.014,8.7)
			p.yaw=-.48 if g.layout==0 else -.54
			p.pitch=-.06
	if n>=275 and n<377:
		p.visible=true
		g.overlay.visible=true
		p.position.x=lerpf(-1.75,.69,smoothstep(275.,377.,float(n)))
		if n==279: strike_light(g,Vector3(.816,7.81,4.8))
		if n==287: p.always_on=true
		if n==331: p.always_on=false
		if n>280 and n<366:
			p.queued_fire=true
			if not g.enemies.is_empty():
				var focus=g.enemies[0].position+Vector3.UP*1.16
				var v=g.camera.position.direction_to(focus)
				p.yaw=lerp_angle(p.yaw,atan2(-v.x,-v.z),.162)
				p.pitch=lerpf(p.pitch,asin(v.y),.143)
		if n>=300 and n%11==0 and not g.enemies.is_empty():
			var a=g.enemies[0]
			a.impact(a.position+Vector3.UP*1.17,Vector3.FORWARD,7.)
	if n==372:
		g.mode=1
		for a in g.enemies: a.impact(a.position+Vector3.UP*1.2,Vector3.FORWARD,7.)
	if n>=377 and n<452:
		p.visible=false
		g.overlay.visible=false
		var amount=smoothstep(377.,452.,float(n))
		g.camera.position=Vector3(3.41,1.08,11.46).lerp(Vector3(2.51,1.61,10.97),amount)
		g.camera.fov=56.
		g.camera.look_at(Vector3(3.74,.06,8.94))
		if n==391: g.effects.detonate(Vector3(4.44,.23,7.36))
	if n>=452:
		p.visible=false
		g.overlay.visible=false
		var t=smoothstep(452.,562.,float(n))
		g.camera.fov=54.
		g.camera.position=Vector3(.06,.68,10.79).lerp(Vector3(-.17,.83,7.11),t)
		g.camera.look_at(Vector3(0,1.57,-13.7))
	g.reflect()
	if n in [5,39,57,104,155,178,225,249,317,356,381,398,436,467,516,560]:
		print("action ",n," openings ",h.structure_model.faces.open_cells," loose ",h.structure_model.faces.detached," settled ",g.effects.deposits.count," outages ",h.fittings.dark," fallen ",g.fallen.size()," left ",g.enemies.size()," roof ",h.roof_loss)
		await RenderingServer.frame_post_draw
		g.save_frame("action_%03d.png"%n)

func verify_paving(g):
	var h=g.hall
	var p=Vector3(2.4,0.,8.8)
	var id=h.floor_below(p)
	var f=h.structure_model.faces
	for i in 3: h.hit(id,p,Vector3.UP,1.54)
	f.flush()
	var tile=h.sections[id].parts[0][3]
	check(tile.get("pierced",false) and tile.loss>.045,"opening in marble reveals base")
	for i in 5: h.hit(id,p,Vector3.UP,1.54)
	check(f.floor_loose>0 and g.effects.fragments.any(func(a):return a.has_meta("paving")),"floor topping comes up in fragments")
	check(h.floor_below(p)==id,"small crater leaves underlying floor")
	var ground=g.ray(p+Vector3.UP*.38,p-Vector3.UP*.27,1)
	check(not ground.is_empty() and ground.position.y<-.073 and ground.position.y>-.11,"collision surface lowered below broken marble")
	if g.layout in [0,1]:
		for s in h.sections.values():
			if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2) if g.layout==0 else Vector3(4.8,.8,3.2))<.2:
				h.hit(s.id,s.p+Vector3(-.37,.11,s.size.z*.5),Vector3.BACK,5.25,false,"cleave")
				check(f.last_share>.45 and f.last_share<.52 and h.sections.has(s.id),"heavy arcade plate cut %.1f%%"%(100.*f.last_share))
				var spalls=g.effects.spalls
				h.hit(s.id,s.p+Vector3(.34,.24,s.size.z*.5),Vector3.BACK,g.player.POWER[10],true,"burst")
				check(f.last_share>.37 and f.last_share<.47 and g.effects.spalls>=spalls+2,"two-piece fan cut %.1f%%"%(100.*f.last_share))
				break
	var edge=Vector3(-2.4,0.,8.8)
	var key=h.floor_below(edge)
	h.hit(key,edge,Vector3.UP,4.,false,"rim")
	f.flush()
	var rim=h.sections[key].paving
	var grid=rim.sides[3].dims
	var hole=h.paving_height(edge,key)
	check(rim.get("pierced",false) and not rim.loose and hole<-.055,"impact rim exposes backing while retaining the rest of the tile")
	h.hit(key,edge+Vector3(.51,0.,.54),Vector3.UP,1.54,false,"fine")
	f.flush()
	check(rim.sides[3].dims==grid and not rim.loose and is_equal_approx(h.paving_height(edge,key),hole),"follow-up floor contact preserves the first cut and grid")

func verify_slots(g):
	var p=g.player
	var working=true
	var elite=g.spawn(1,Vector3(-3.52,.07,-8.6),3)
	check(elite.rig.heavy and elite.rig.rotor!=null,"heavy adversary has distinct equipment")
	elite.impact(elite.position+Vector3.UP*1.07,Vector3.FORWARD,.84,"body")
	check(elite.inactive() and elite.rig.dynamics.size()==17,"single contact stops heavy adversary")
	for i in 4:
		var actor=g.spawn(i,Vector3(1.+i*.93,.04,-6.8))
		actor.impact(actor.position+Vector3.UP*1.13,Vector3.FORWARD,.84,["arms","body","head","legs"][i])
		check(actor.inactive() and actor.rig.dynamics.size()==17,"first contact retires type "+str(i))
	for i in 10:
		var key=KEY_1+i if i<9 else KEY_0
		var desired=p.SLOTS[i]
		var first=p.equip
		p.key(key)
		if first==desired and p.PAIRS.has(desired): p.key(key)
		if p.equip!=desired or p.hands.size()!=1 or p.hands[0].part==null: working=false
		if p.PAIRS.has(desired):
			p.key(key)
			if p.hands.size()!=2 or p.equip!=p.PAIRS[desired] or p.hands[1].part==null: working=false
			p.key(key)
			if p.hands.size()!=1 or p.equip!=desired: working=false
	check(working,"ten digit slots")
	check(p.equip==p.ZYKLON and p.hands[0].rotor!=null and p.CAP[p.TITAN]==200 and p.CAP[p.KURIER]==5,"rotor, heavy and classic presets")
	p.key(KEY_3)
	p.key(KEY_3)
	check(p.equip==8 and p.hands.size()==2 and p.MODEL[8]==5,"Aureus pair on three")
	p.key(KEY_G)
	check(p.cooking and p.quick and p.ammo[p.NOVA]==2,"Nova shortcut")
	p.key(KEY_H)
	check(p.NAMES.size()==16 and g.bindings.action(KEY_MINUS)==KEY_MINUS and g.bindings.action(KEY_B)==KEY_NONE,"16 loadouts including DORN")
	var v=g.sound.voices
	check(v.clips.size()==63 and not v.clips.keys().any(func(k):return k.begins_with("f_")) and v.clips.values().all(func(clip):return clip!=null and clip.get_length()>.2),"complete spatial voice library")
	check(v.heard.get("hurt",0)>=3 and v.heard.get("monster_hurt",0)==2,"human and creature reactions")
	g.effects.detonate(Vector3(0.,.29,.0))
	check(g.hall.pillar_count==0 and g.effects.shafts.is_empty(),"central Nova leaves all columns fixed")
	var posts=g.hall.encounters.posts.map(func(id):return g.hall.sections[id])
	var initial=posts[1]
	var near=posts[2]
	var far=posts.back()
	var base=initial.p+Vector3(1.05,-.56,.19)
	var dummy=g.spawn(1,base+Vector3(1.,0.,.5))
	var old=g.hall.structure_model.faces.floor_hits
	g.effects.detonate(base)
	check(g.hall.pillar_count==5 and not g.hall.sections.has(initial.id),"one complete shaft lost")
	check(near.get("shaken",false) and near.integrity<.45 and g.hall.sections.has(near.id),"adjacent pillar damaged but standing")
	check(not far.has("shaken") and g.hall.sections.has(far.id),"distant pillar unscathed")
	check(dummy.inactive() and dummy.rig.dynamics.size()==17,"blast reaction")
	var frame=Engine.get_process_frames()
	g.effects.tick_nova(frame)
	var pending=g.effects.aftershocks.size()
	g.effects.tick_nova(frame)
	check(pending>0 and pending==g.effects.aftershocks.size(),"multiple physics steps share one fracture budget per rendered frame")
	for i in 32: g.effects.tick_nova(frame+i+1)
	check(g.hall.structure_model.faces.floor_hits>=old+4 and g.effects.aftershocks.is_empty(),"crater and delayed damage processed")
	check(g.bindings.assign(KEY_CTRL,KEY_G) and g.bindings.action(KEY_G)==KEY_CTRL and g.bindings.action(KEY_CTRL)==KEY_G,"swap already assigned keys")
	g.save_options()
	g.bindings.reset()
	g.bindings.restore(g.records.settings.keys)
	check(g.bindings.action(KEY_G)==KEY_CTRL and not g.bindings.assign(KEY_CTRL,KEY_ESCAPE),"restore saved control and reject reserved key")
	g.bindings.reset()

func verify_silhouette(actor):
	var shell=actor.silhouette
	shell.sample(actor.rig)
	var head=shell.transforms.Head
	var center=head*Vector3(0,.122,.009)
	var hit={"distance":1.1,"collider":null,"zone":""}
	shell.cast(actor,center+head.basis.z*.48,-head.basis.z,hit)
	check(hit.collider==actor and hit.zone=="head","on-axis animated head")
	for side in [-1,1]:
		var miss={"distance":1.1,"collider":null,"zone":""}
		shell.cast(actor,center+head.basis.z*.48+head.basis.x*.158*side,-head.basis.z,miss)
		check(miss.collider==null,"no phantom hit above shoulder "+str(side))

func encounter(g,n):
	g.player.hp=100.
	var e=g.hall.encounters
	if n in [2,180,360,600,900,1200]:
		print("movement ",n," shelter ",e.visits," reveal ",e.peeks," hide ",e.retreats," change ",e.changes)
		for a in g.enemies:
			print("entry ",a.behaviour.role," ",a.position.snapped(Vector3.ONE*.1)," ",a.behaviour.state," post ",a.behaviour.post," acts ",a.flashes)
	if n==600:
		for a in g.enemies:
			if a.behaviour.post>0 and g.hall.sections.has(a.behaviour.post):
				flags.removed=a.behaviour.post
				g.hall.remove_section(flags.removed,a.position,Vector3.LEFT,false)
				break
	if n==645 and flags.has("removed"):
		check(g.enemies.all(func(a):return a.behaviour.post!=flags.removed),"lost cover released")
	if n==1200:
		check(e.visits>=2 and e.peeks>0 and e.retreats>0,"cover movement cycle")
		check(g.enemies.all(func(a):return a.speed<=2.97),"slower human locomotion")
		check(g.enemies.any(func(a):return a.behaviour.turns>=3 and a.behaviour.pauses>0 and a.behaviour.resumed>0),"advance chooses waypoints, pauses and resumes")
		check(e.changes>0,"new anchor chosen")
		check(g.enemies.any(func(a):return a.behaviour.role==0 and a.flashes>0),"advance active")
		check(g.enemies.any(func(a):return a.behaviour.role in [1,2] and a.flashes>0),"side actors active")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()

func verify_ceiling(g):
	var h=g.hall
	var where=Vector3(2.358,0.,5.558)
	var section
	for s in h.sections.values():
		if s.kind=="ceiling" and (s.p*Vector3(1.,0.,1.)).distance_to(where)<.05: section=s
	var point=section.p-Vector3.UP*.023+Vector3.RIGHT*.565
	var mount=h.supports[section.id][0]
	var result=g.ray(point-Vector3.UP*.8,point+Vector3.UP*.07,1|32)
	check(not result.is_empty() and result.collider==section.body,"visible ceiling panel has a dedicated collision surface")
	contact_actor=g.spawn(0,where+Vector3.UP*.025)
	bystander=g.spawn(0,where+Vector3.UP*.025-Vector3.RIGHT*2.7)
	for a in [contact_actor,bystander]:
		a.speed=0.
		a.cooldown=10.
	for i in 3: h.hit(section.id,point,Vector3.DOWN,1.54)
	check(g.effects.fallout.size()>=4,"falling ceiling releases delayed grit")
	check(h.dropped_panels==1 and h.sections.has(mount) and not h.sections.has(section.id),"ceiling facing detaches without structural roof loss")

# Shared 30 Hz cue sheet for a real throw, spatial voice mix, door and horde.
# During --smoke this is stepped once per three physics frames.
func chaos(g,n):
	var p=g.player
	if n>281 and n<=397:
		p.pitch=lerpf(p.pitch,-.39,.085)
		p.yaw=lerp_angle(p.yaw,.018,.063)
		if n in [361,370,381,394]: p.queued_fire=true
		return
	if n>397: n-=116
	p.hp=100.
	if n==1:
		p.position=Vector3(.58,.04,8.52)
		p.switch_to(3)
		flags.cast=g.spawn(1,Vector3(1.37,.07,-.82))
		g.spawn(0,Vector3(-2.51,.07,-1.7))
		flags.cast.cooldown=.27
		p.yaw=-.1
		p.pitch=-.065
	if n in [54,68,85] and not flags.cast.inactive():
		var a=flags.cast
		a.impact(a.position+Vector3.UP*.56,Vector3.FORWARD,1.1,"legs")
	if n>64 and n<150:
		p.yaw=lerp_angle(p.yaw,.34*sin(.076*(n-59)),.24)
		if n%32<11: p.queued_fire=true
	if n==86: p.always_on=true
	if n==123: p.always_on=false
	if n==157:
		print("Human mix ",g.sound.voices.heard)
		check(g.sound.voices.heard.get("command",0)>=2 and g.sound.voices.heard.get("hurt",0)>0,"command exchange and human reaction")
		g.mode=1
		g.selection=g.PLAYER.NOVA if g.layout==0 else 0
		g.start()
		p=g.player
		p.position=Vector3(3.91,.013,10.36) if g.layout==0 else Vector3(3.03,.013,7.36)
		p.yaw=-.48 if g.layout==0 else -.54 if g.layout==0 else -.41
		p.pitch=-.18
	if n==171:
		var close=g.spawn(1,Vector3(.34,.09,7.44))
		close.speed=0.
		close.cooldown=8.
	if n==186: p.key(KEY_G)
	if n==189: check(p.windup>0. and p.throwing_hand.visible==(g.layout==1),"visible quick throw or held model")
	if n==195:
		check(g.effects.novas.size()==1 and p.ammo[p.NOVA]==2,"throw model leaves hand")
		p.switch_to(0)
	if n>195 and n<=281:
		p.pitch=lerpf(p.pitch,.34 if n<249 else .0,.046)
		p.position.z+=.028
		p.yaw=lerp_angle(p.yaw,-.37,.065)
	if n==282:
		print("Nova ",g.effects.blast_count," segments ",g.hall.pillar_count," roof ",g.hall.roof_loss)
		check(g.effects.blast_count==1 and g.effects.novas.is_empty(),"throw completes one explosion")
		check(g.hall.pillar_count==5 and g.hall.pending.size()<10,"throw breaks only nearest post")
		check(g.effects.aftershocks.is_empty() and g.hall.structure_model.faces.core_hits>0,"aftershocks finish and expose concrete")
		check(g.sound.voices.heard.get("warning",0)>0 and g.sound.voices.heard.get("panic",0)==0,"urgent spoken warning instead of pain on shock")
		check(g.sound.clips.has("shaft") and g.sound.clips.shaft.get_length()>2.,"extended collapse sound")
		p.position=Vector3(-1.32,.014,-17.8)
		p.yaw=-.41
		p.pitch=-.34
		p.velocity=Vector3.ZERO
	if n>=295 and n<359:
		var t=smoothstep(294.,347.,float(n))
		p.yaw=-.19-.41*t
		p.pitch=-.477+.26*t+.075*sin(t*TAU)
		if n in [296,307,323,344]: p.queued_fire=true
	if n==361:
		check(g.effects.slams==1 and g.effects.wrecks.size()>=2 and g.effects.powder.clouds.is_empty() and g.effects.powder.rolls.is_empty(),"fallen shaft stays destructible when dust clears")
		var dents=0
		for id in g.hall.doors:
			if g.hall.sections[id].has("metal"): dents+=1
		check(dents>0 and g.hall.lift_ok,"door remains usable with visible dents")
		g.mode=2
		g.theme=2
		g.selection=6
		g.start()
		p=g.player
		p.position=Vector3(.23,.05,7.78)
		p.pitch=-.082
		flags.horde=[g.spawn(3,Vector3(-.72,.05,-2.16)),g.spawn(2,Vector3(1.6,.05,-3.84)),g.spawn(2,Vector3(-1.97,.05,-5.7))]
	if n>=411 and n<533:
		var slot=mini(2,int((n-411)/38))
		var a=flags.horde[slot]
		if not a.inactive():
			var v=g.camera.position.direction_to(a.position+Vector3.UP*(.83 if a.kind==3 else 1.21))
			p.yaw=lerp_angle(p.yaw,atan2(-v.x,-v.z),.39)
			p.pitch=lerpf(p.pitch,asin(v.y),.46)
			if n%38<9: p.queued_fire=true
		if n in [431,469,507] and not a.inactive(): a.impact(a.position+Vector3.UP*.94,Vector3.FORWARD,1.34)
	if n==543:
		print("Horde mix ",g.sound.voices.heard)
		check(g.sound.voices.heard.get("monster_hunt",0)>0 and g.sound.voices.heard.get("monster_hurt",0)>0 and not g.sound.voices.heard.has("command"),"horde voices independent of human dialogue")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()

func ground_test(g,n):
	if n==1:
		g.mode=1
		g.start()
		g.player.position=Vector3(0,.01,8.)
		leader=g.spawn(0,Vector3(.32,.08,4.2))
		var eligible=0
		leader.last_zone="legs"
		leader.ground.rng.seed=672
		for i in 200:
			leader.ground.active=false
			leader.ground.begin(leader,1.3)
			if leader.ground.active: eligible+=1
		check(eligible>120 and eligible<190,"most light leg reactions can resume on ground: %d/200"%eligible)
		leader.ground.active=false
		leader.impact(leader.position+Vector3.UP*.43,Vector3.FORWARD,1.,"legs")
		leader.ground.active=true
		leader.ground.delay=2.52
		leader.ground.remaining=3
		var b=g.spawn(1,Vector3(-1.6,.04,4.2))
		b.impact(b.position+Vector3.UP*1.14,Vector3.FORWARD,1.,"body")
		check(not b.ground.active and not leader.ground.eligible(b,1.),"torso stays down")
		check(not leader.ground.eligible(leader,5.),"strong impact stays down")
	if n==196:
		check(leader.ground.active and leader.ground.flashes==0 and leader in g.enemies,"ground delay holds wave")
		check(leader.rig.dynamics.Pelvis[0].position.y<.56 and not leader.rig.prop.visible,"ragdoll settled before reaction")
	if n==389:
		print("ground flashes ",leader.ground.flashes," chest ",leader.rig.dynamics.Chest[0].position)
		check(leader.ground.flashes>0 and leader.rig.prop.visible and leader.rig.dynamics.Chest[0].position.y<.76,"visible ground return without rising")
		var pos=leader.rig.dynamics.Chest[0].position
		leader.impact(pos,Vector3.FORWARD,1.3)
		check(leader.dead and not leader.ground.active and not leader.rig.prop.visible,"interrupt ground reaction")
		flags.count=leader.ground.flashes
		flags.score=g.score
	if n==480:
		check(leader in g.fallen and leader.ground.flashes==flags.count and g.score==flags.score and g.records.stats.kill==2,"no duplicate reward and no further action")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()

# Reference framing for a debris comparison. No pre-placed damage in normal play.
func aftermath_frame(g,n):
	g.overlay.visible=false
	g.player.visible=false
	g.camera.position=Vector3(.1,.82,10.44)
	g.camera.look_at(Vector3(0,1.44,-19.))
	g.camera.fov=53.
	if n==1:
		for s in g.hall.sections.values():
			if s.kind=="pillar" and s.p.y<2.6 and absf(s.p.x)>4.: scenery.append(s)
	if n<=84:
		for j in 5:
			var idx=(n*5+j)%scenery.size()
			var s=scenery[idx]
			var dir=Vector3.LEFT*signf(s.p.x) if ((n+j+int(n/7))%4)<2 else Vector3.BACK
			var across=Vector3.UP.cross(dir)
			var q=s.p+dir*(s.size.x*.5)+across*(.49*sin(n*.13+j+idx))+Vector3.UP*(.38*sin(n*.49+j*2.)+.297*signf(1.6-s.p.y))
			g.hall.hit(s.id,q,dir,1.69)
	g.reflect()

# Fixed viewpoints for inspecting the integration of the dust against a real
# section, including the depth discontinuity at its near edge.
func dust_view(g,n,front):
	g.player.visible=false
	g.overlay.visible=false
	var target=Vector3(5.17,1.18,8.115)
	g.camera.position=target+(Vector3(.09,.04,.94) if front else Vector3(-.84,.12,.48))
	g.camera.look_at(target+Vector3(.0,.0,.08))
	g.camera.fov=52.
	if n==30:
		var ray=g.ray(target+Vector3.BACK*.3,target+Vector3.FORWARD*.3,1)
		g.hall.hit(ray.collider.get_meta("section"),ray.position,ray.normal,1.54,false,"",Vector3(.32,.08,.94))
		print("Stone study ",ray.position," jets ",g.effects.powder.jets.size())

func lift_view(g,n):
	g.player.visible=false
	g.overlay.visible=false
	g.camera.position=Vector3(.32,1.52,-14.88)
	g.camera.look_at(Vector3(2.12,1.02,-18.54))
	g.camera.fov=52.
	if n==2:
		g.player.position=Vector3(.21,.03,-13.6)
		for s in g.hall.sections.values():
			if s.kind=="wall" and s.p.distance_to(Vector3(2.4,.8,-19.17))<.2:
				g.hall.remove_section(s.id,s.p,Vector3.BACK,false)
				break
	g.reflect()

func collapse_view(g,n):
	g.player.visible=false
	g.overlay.visible=false
	g.camera.position=Vector3(-.84,1.74,11.41)
	g.camera.look_at(Vector3(2.31,1.51,7.2))
	g.camera.fov=61.
	if n==2:
		g.player.position=Vector3(-.2,.03,3.8)
		for s in g.hall.sections.values():
			if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2))<.2:
				g.hall.remove_section(s.id,s.p,Vector3.LEFT,false)
				break

# 30 fps inspection track. First two stone contacts in slow motion,
# then a normal-speed group, a metal control and a single structural failure.
func dust_reel(g,n):
	g.player.visible=false
	g.overlay.visible=false
	g.player.always_on=n<=109
	if n<=151:
		var target=Vector3(5.17,1.18,8.115)
		var orbit=smoothstep(5.,114.,float(n))
		var slide=smoothstep(100.,150.,float(n))
		g.camera.position=target+Vector3(-.87+.96*orbit,.08+.08*orbit,.48+.41*orbit+.67*slide)
		g.camera.look_at(target+Vector3(.32*slide,0.,.08))
		g.camera.fov=52.
		if n in [12,65,115,123,128,134,138]:
			var p=target
			if n==65: p+=Vector3(.19,-.19,0.)
			if n>=115: p+=Vector3(.61+.09*cos(n),-.1+.16*sin(n),0.)
			var hit=g.ray(p+Vector3.BACK*.3,p+Vector3.FORWARD*.3,1)
			if not hit.is_empty():
				var source=Vector3(.32,.08,.94) if n==12 else hit.position.direction_to(g.camera.position)
				g.hall.hit(hit.collider.get_meta("section"),hit.position,hit.normal,1.54,false,"",source)
	elif n<=195:
		var door=g.hall.sections[g.hall.doors[0]]
		var center=door.p+Vector3(.0,.22,.22)
		g.camera.position=center+Vector3(-.67+(n-152)*.012,.12,1.29)
		g.camera.look_at(center)
		g.camera.fov=51.
		if n in [158,169,180]:
			var offset=Vector3(.22*cos(n),.17*sin(n),0.)
			g.hall.hit(door.id,center+offset,Vector3.BACK,1.)
	else:
		collapse_view(g,n-207)
		var swing=smoothstep(196.,329.,float(n))
		var retreat=smoothstep(263.,376.,float(n))
		g.camera.position=Vector3(-.44-1.42*swing,1.38+.53*swing,11.31-1.53*swing+1.32*retreat)
		g.camera.look_at(Vector3(2.84,3.08-1.94*smoothstep(210.,245.,float(n)),7.2))
		if n in [264,298,381]: print("Dust ",n," active ",g.effects.powder.rolls.size()," wrecks ",g.effects.wrecks.size()," chips ",g.effects.deposits.count)
	g.reflect()

func views(g,n):
	var id=int((n-1)/5.)
	var slots=[0,1,2,3,4,5,6,7,8,9,10,12,13,14,10,13,14,7,6]
	if id>=slots.size(): return
	var p=g.player
	if n%5==1: p.switch_to(slots[id])
	p.position=Vector3(.1,.04,8.1)
	p.aim=1. if id<14 else 0.
	p.swap=0.
	p.camera_step(.011)
	if n%5==0:
		var hand=p.hands[0]
		print("Slot ",slots[id]," center=",g.camera.to_local(hand.guide.global_position)," tip=",g.camera.to_local(hand.tip.global_position))
		await RenderingServer.frame_post_draw
		g.save_frame("aim%02d.png"%id)
		if id==slots.size()-1: g.shutdown()

func verify_view_models(g):
	var p=g.player
	var center=true
	var arms=true
	for i in p.NAMES.size():
		if i==p.NOVA: continue
		p.switch_to(i)
		p.swap=0.
		p.aim=1.
		p.camera_step(.011)
		var hand=p.hands[0]
		for guide in [hand.guide,hand.tip]:
			if guide==null: center=false
			else:
				var pos=g.camera.to_local(guide.global_position)
				center=center and pos.z<-.06 and Vector2(pos.x,pos.y).length()<.00002
		if i in [3,5,6,10,12,13,14,15]: arms=arms and is_instance_valid(hand.support) and hand.support.visible
		if i==10:
			p.pump_time=.285
			p.camera_step(.011)
			check(hand.slider.position.z<-.075 and is_equal_approx(hand.slider.position.z,hand.support.position.z),"support hand follows moving grip")
	check(center and arms,"fifteen centered camera views and eight two-hand poses")
	p.switch_to(7)
	p.aim=1.
	p.swap=0.
	p.hands[0].kick=.7
	p.recoil_rate=Vector3(1.,.04,.02)
	for i in 80: p.camera_step(.011)
	var q=g.camera.to_local(p.hands[0].tip.global_position)
	check(Vector2(q.x,q.y).length()<.00005 and p.recoil_angle.length()<.0001,"returns to center after camera kick")

func verify_debris(g):
	var fx=g.effects
	var h=g.hall
	var chunks=fx.bodies.filter(func(b):return b.get_meta("debris_source","") in ["pillar","wreck","bay","wall","floor","roof"])
	check(chunks.any(func(b):return b.get_meta("debris_source")=="wreck") and chunks.all(func(b):return b.get_child(1).material_override==h.materials.concrete),"broken cores and fallen capital use the hall concrete")
	check(chunks.all(func(b):return b.get_child(1).get_instance_shader_parameter("fragment_piece")==true and b.get_child(1).get_instance_shader_parameter("stone_origin").w==1.),"core fragments carry a rest anchor without slab bevels")
	var key="granite" if g.layout==0 else "onyx"
	var tiles=fx.fragments.filter(func(b):return b.get_meta("cladding","")==key)
	check(not tiles.is_empty() and tiles.all(func(b):return b.get_child(1).material_override==h.materials[key]),"surviving facing uses the original material")
	check(tiles.any(func(b):return b.get_child(1).get_instance_shader_parameter("stone_origin").y>6.4 and b.position.y<3.),"top cladding keeps its original chart after landing")

func verify_access(g):
	var h=g.hall
	var post
	var lift_wall
	var counts={}
	var faces=h.structure_model.faces
	for s in h.sections.values():
		if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2) if g.layout==0 else Vector3(4.8,.8,3.2))<.2: post=s
		if s.kind=="wall" and s.p.distance_to(Vector3(2.4,.8,-19.17))<.2: lift_wall=s
		if s.kind in ["bay","wall"]:
			if not s.parts.any(func(a):return faces.masonry.slab(a)) or not s.parts.any(func(a):return a[0]=="concrete_side"):
				counts[s.id]=s.p
	check(counts.is_empty(),"every solid wall and bay has a separate facing and backing (%d missing)"%counts.size())
	var to_remove=[]
	var side
	for a in post.parts:
		if not faces.masonry.slab(a): continue
		var b=a[2].basis.z.normalized()
		if b.z>.98: to_remove.append(a)
		if b.x>.98 and a[2].origin.z>=post.p.z-.001: side=a
	for a in to_remove:
		for i in 4:
			if a.size()>3 and a[3].loose: break
			h.hit(post.id,a[2].origin+Vector3.RIGHT*(.18 if i%2 else -.18),Vector3.BACK,5.25,false,"cleave")
	faces.flush()
	check(to_remove.all(func(a):return a.size()>3 and a[3].loose),"front panels removed independently")
	var radius=.857 if g.layout==0 else .627
	var start=post.p+Vector3(radius-.09,.15,.827 if g.layout==0 else .598)
	var end=post.p+Vector3(radius+.066,.15,.222)
	var hit=g.ray(start,end,1)
	var hit_back=false
	if not hit.is_empty():
		hit_back=hit.collider==post.body and hit.normal.x<-.92
		h.surface_hit(hit,5.25,false,"cleave",hit.position.direction_to(start))
	faces.flush()
	check(hit_back and side.size()>3 and side[3].get("loss",0.)>.25,"oblique ray carves rear of exposed side cladding")
	var core=post.parts.filter(func(a):return a[0]=="concrete_side")[0]
	var before=faces.masonry.released
	var base=post.p+Vector3(radius*.52,.31,0.)
	for i in 8:
		var r=g.ray(base+Vector3.BACK*1.17,base+Vector3.FORWARD*.65,1)
		if r.is_empty() or r.collider!=post.body: break
		h.surface_hit(r,2.1,false,"",Vector3.BACK)
		faces.flush()
	var beyond=g.ray(base+Vector3.BACK*1.17,base+Vector3.FORWARD*1.14,1)
	check(faces.masonry.released>=before+4 and core.size()>3 and core[3].has("voids"),"actual concrete cells leave post")
	check(beyond.is_empty() or beyond.position.z<post.p.z+.13,"new ray reaches deep into exposed core")
	check(h.rebar.bends>0,"local deformation of exposed reinforcement")
	var spot=lift_wall.p+Vector3(.38,.08,0.)
	for i in 12:
		var r=g.ray(spot+Vector3.BACK*1.18,spot-Vector3.BACK*.3,1)
		if r.is_empty(): break
		if r.collider!=lift_wall.body: break
		h.surface_hit(r,5.25,false,"cleave",Vector3.BACK)
		faces.flush()
	var open=g.ray(spot+Vector3.BACK*1.12,spot-Vector3.BACK*.3,1)
	check(open.is_empty() and h.lift_ok,"real opening in the wall beside the lift")
	if h.sections.has(lift_wall.id): h.remove_section(lift_wall.id,spot,Vector3.BACK,false)
	var pieces=g.effects.bodies.filter(func(b):return b.get_meta("debris_source","")=="wall")
	check(not pieces.is_empty() and pieces.all(func(b):return b.get_child(1).material_override==h.materials.concrete),"lift surround breaks into unpolished concrete")
	# A pass-through opening beside the lift need not dislodge the entire
	# slab. Use the post whose front panels were actually detached above.
	h.remove_section(post.id,post.p,Vector3.LEFT,false)
	var detached=to_remove.map(func(a):return g.effects.anchor(a[2].origin))
	var released=g.effects.fragments.filter(func(b):return b.has_meta("cladding"))
	check(not detached.is_empty() and released.all(func(b):return b.get_child(1).get_instance_shader_parameter("stone_origin") not in detached),"collapse does not restore loose facing")

# A fixed camera walk for reviewing the same contact code used by both sides.
func review(g,n):
	var p=g.player
	var h=g.hall
	if n<=179:
		if n==1:
			p.position=Vector3(3.63,.02,11.02)
			p.yaw=-.48 if g.layout==0 else -.54
			p.pitch=-.085
			p.switch_to(10)
		if n==63: p.switch_to(7)
		if n==124: p.switch_to(p.TITAN)
		if n in [12,40,89,113] or (n>139 and n<170): p.queued_fire=true
		var cycle=n if n<63 else n-63 if n<124 else n-124
		p.aim=smoothstep(18.,24.,float(cycle))*(1.-smoothstep(50.,56.,float(cycle)))
		p.camera_step(.001)
		if n==178:
			g.start()
		return
	g.overlay.visible=false
	p.visible=false
	if n==180:
		p.position=Vector3(-.2,.03,3.8)
		for s in h.sections.values():
			if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2))<.2: sample=s
	if n<316:
		var t=smoothstep(179.,290.,float(n))
		g.camera.position=Vector3(5.02,1.22,10.36).lerp(Vector3(5.87,1.24,9.12),t)
		g.camera.look_at(Vector3(5.47+.61*t,1.06,7.82))
		g.camera.fov=52.
		if n in [189,193,198,202,206,210,214,218]:
			var sign_x=-1. if n<=202 else 1.
			var focus=sample.p+Vector3(.44*sign_x,.1+.17*sin(n),.915)
			h.hit(sample.id,focus,Vector3.BACK,5.25,false,"cleave",focus.direction_to(g.camera.position))
		if n in [228,235,242,249]:
			var origin=sample.p+Vector3(.645,.05,.996)
			var target=sample.p+Vector3(.966,.21+.17*cos(n),.169)
			var ray=g.ray(origin,target,1)
			if not ray.is_empty(): h.surface_hit(ray,5.25,false,"cleave",ray.position.direction_to(origin))
		if n>254 and n<300 and n%2==0:
			var start=sample.p+Vector3(.41+.17*cos(n*.88),.22+.1*sin(n),1.2)
			var hit=g.ray(start,start+Vector3.FORWARD*2.35,1)
			if not hit.is_empty(): h.surface_hit(hit,2.1,false,"",Vector3.BACK)
		if n==313: print("Core study ",h.structure_model.faces.masonry.released," bent ",h.rebar.bends)
	elif n<406:
		var spot=Vector3(2.358,7.917,5.558)
		var drop=smoothstep(343.,391.,float(n))
		g.camera.position=Vector3(.3,2.12,8.65)
		g.camera.look_at(spot.lerp(Vector3(2.35,.2,5.56),drop))
		g.camera.fov=68.
		if n==322:
			var best=INF
			var light
			for s in h.sections.values():
				if s.kind!="light" or s.p.y<7.2 or s.cover=="window": continue
				if s.p.distance_squared_to(spot)<best:
					best=s.p.distance_squared_to(spot)
					light=s
			if light: h.hit(light.id,light.p,Vector3.DOWN,1.4)
		if n in [335,340,344]:
			var ray=g.ray(spot+Vector3(.46,-.82,0.),spot+Vector3(.46,.13,0.),32)
			if not ray.is_empty(): h.surface_hit(ray,1.54,false,"",Vector3.DOWN)
	else:
		if n==410 and h.sections.has(sample.id): h.remove_section(sample.id,sample.p,Vector3.LEFT,false)
		var t=smoothstep(405.,552.,float(n))
		g.camera.position=Vector3(-.51-1.11*t,1.44+.51*t,11.36-.98*t)
		g.camera.look_at(Vector3(2.97,3.14-2.23*smoothstep(421.,478.,float(n)),7.2))
		g.camera.fov=64.
		if n==638: print("After impact ",g.effects.slams," slams, ",g.effects.wrecks.size()," wrecks, ",g.effects.deposits.count," settled chips")
	g.reflect()

func verify_heap(g):
	var fx=g.effects
	var pile=fx.deposits
	flags.pile=Vector3(-.8,0.,4.)
	var pos=flags.pile
	var box=Vector3(.082,.043,.09)
	for i in 28: pile.deposit(fx,pos,Basis.IDENTITY,box,"pale")
	var small=pile.level(pos)
	for i in 560: pile.deposit(fx,pos,Basis.IDENTITY,box,"pale")
	check(small>.03 and pile.level(pos)>small+.17 and pile.level(pos+Vector3.RIGHT*.24)>.09,"stone spreads and rises with repeated deposits")
	var top=pile.level(pos)
	for i in 38: pile.deposit(fx,pos,Basis.IDENTITY,box,"red")
	check(is_equal_approx(pile.level(pos),top) and top>pile.level(pos+Vector3.RIGHT*.57),"only rock increases the height of the sloped heap")
	pile.update_surfaces(g.hall,1.)
	check(pile.surfaces.has(g.hall.floor_below(pos)),"one shared contact shape over the pile")

func verify_contact(g):
	var fx=g.effects
	var pos=Vector3(8.6,1.08,1.71)
	var walls=fx.contacts.walls
	var floors=fx.contacts.floors
	fx.contacts.apply(fx,pos,Vector3.RIGHT,5.25,true)
	check(fx.contacts.walls>walls and fx.contacts.floors>floors,"nearby wall and floor receive projected marks")
	walls=fx.contacts.walls
	fx.contacts.apply(fx,Vector3(0,.14,1.1),Vector3.FORWARD,5.25,true)
	var large=fx.contacts.last_size
	fx.contacts.apply(fx,Vector3(0,1.52,1.1),Vector3.FORWARD,1.,true)
	check(fx.contacts.walls==walls and large>fx.contacts.last_size*2.,"distance and intensity scale contact marks")
	var keys=["ElbowL","ElbowR","KneeL","KneeR"]
	for model in 2:
		for i in keys.size():
			var actor=g.spawn(model,Vector3(i*1.6-2.4,.02,-2.+model*1.6))
			var rig=actor.rig
			var key=keys[i]
			var pick=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id[key])
			var before=rig.skin.mesh
			actor.impact(pick.origin,Vector3.FORWARD,5.25,"arms" if i<2 else "legs",key)
			check(rig.skin.mesh!=before and rig.detached.has(key) and rig.joints.size()==15 and not rig.joints.has(key) and not actor.ground.active,"released segment %s model %s"%[key,model])
			check(rig.skin.skin.get_bind_count()==21 and not rig.release_segment(key,Vector3.FORWARD),"same skeleton, no duplicate release")
	g.overlay.command("feedback-")
	var mild=g.spawn(0,Vector3(0,0,-5.))
	mild.impact(mild.position+Vector3.UP*.5,Vector3.FORWARD,5.25,"legs","KneeL")
	check(not g.full_feedback and mild.rig.detached.is_empty() and mild.rig.joints.size()==16,"reduced feedback keeps all joints")
	g.overlay.command("feedback+")

# Fixed 30 fps review, using the same materials, piles and physics as live play.
func feedback_view(g,n):
	var h=g.hall
	var p=g.player
	g.overlay.visible=false
	p.visible=false
	if n==1:
		p.position=Vector3(-.2,.03,3.8)
		for s in h.sections.values():
			if s.kind=="pillar" and s.p.distance_to(Vector3(5.52,.8,7.2))<.2: sample=s
	if n<84:
		var focus=Vector3(5.16,1.08,8.115)
		g.camera.position=focus+Vector3(-.75,.08,.51)
		g.camera.look_at(focus+Vector3(.0,.0,.108))
		g.camera.fov=47.
		p.always_on=n<68
		if n in [12,47]:
			h.hit(sample.id,focus+Vector3(.09 if n==47 else -.03,.0,0.),Vector3.BACK,1.54,false,"",Vector3(-.89,.16,.44).normalized())
	elif n<305:
		var t=smoothstep(83.,278.,float(n))
		g.camera.position=Vector3(3.47,1.56,11.44).lerp(Vector3(3.88,.46,10.48),t)
		g.camera.look_at(Vector3(5.41,.84-.36*t,8.31))
		g.camera.fov=52.
		if n<226 and n%3==0:
			var spot=sample.p+Vector3(.51*sin(n*.21),.34*sin(n*.67),.915)
			h.hit(sample.id,spot,Vector3.BACK,3.8,false,"cleave",spot.direction_to(g.camera.position))
		if n==300:
			print("Heap peak ",g.effects.deposits.heights.values().max()," count ",g.effects.deposits.count," supported surfaces ",g.effects.deposits.surfaces.size())
	elif n<432:
		if n==305:
			leader=g.spawn(1,Vector3(-5.4,.02,8.67))
			leader.cooldown=10.
			leader.speed=0.
			p.position=Vector3(-5.42,.03,12.2)
		g.camera.position=Vector3(-4.2,1.19,11.47)
		g.camera.look_at(Vector3(-5.41,.88,8.52))
		g.camera.fov=54.
		if n==331:
			var sk=leader.rig.skeleton
			var contact=sk.global_transform*sk.get_bone_global_pose(leader.rig.id.ElbowR)
			leader.impact(contact.origin,Vector3.FORWARD,5.25,"arms","ElbowR")
		if n==417: print("Feedback ",leader.rig.detached.keys()," contact ",g.effects.contacts.walls," / ",g.effects.contacts.floors)
	else:
		if n==432: p.position=Vector3(-.2,.03,3.8)
		if n==454 and h.sections.has(sample.id): h.remove_section(sample.id,sample.p,Vector3.LEFT,false)
		var t=smoothstep(458.,534.,float(n))
		var low=smoothstep(647.,719.,float(n))
		g.camera.position=Vector3(-.64,1.76+1.23*t,10.94).lerp(Vector3(.92,.73,10.32),low)
		g.camera.look_at(Vector3(2.84,3.13-2.67*t,7.34+.3*low))
		g.camera.fov=62.
		if n==717: print("Slam plates under / near ",g.effects.floor_crushes," / ",g.effects.rim_breaks)
	g.reflect()
	if n==730: g.shutdown()

func obstacle(g,pos,height):
	var block=StaticBody3D.new()
	block.collision_layer=64
	block.collision_mask=0
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.75,height,1.14)
	block.add_child(shape)
	block.position=pos+Vector3.UP*height*.5
	g.effects.add_child(block)
	return block

func ability(g,n):
	var p=g.player
	var field=g.field
	match n:
		1:
			p.position=Vector3(0.,.04,7.44)
			g.spawn(0,Vector3(1.36,.05,2.)).speed=0.
			g.enemies[0].cooldown=40.
			check(g.bindings.keys.has(KEY_F) and g.bindings.keys.size()==19 and g.bindings.keys.has(KEY_P),"field can be remapped")
			check(["suspend","catch","repulse","adler0","ring_out","storm0"].all(func(k):return g.sound.clips.has(k) and g.sound.clips[k].get_length()>.3),"six new sound cues")
		9:
			g.sound.voices.pressure(g,Vector3(.92,1.3,2.42),Vector3(.92,1.3,1.38))
			check(g.enemies[0].duck>0. and g.sound.voices.heard.get("panic",0)==0 and g.sound.voices.heard.get("hurt",0)==0,"a miss triggers motion without a pain clip")
			for frag in field.REQUIRED: field.add_frag()
			press_test_key(KEY_F,true)
		14:
			flags.incoming=[]
			for i in 12:
				var pos=Vector3(-1.+i*.12,1.42,1.4)
				var target=g.camera.position+Vector3((i%4-1.5)*.37,(i/4-1)*.21,0.)
				field.launch(pos,pos.direction_to(target),1.,true,9.)
				flags.incoming.append(field.shots.back())
			var post=Vector3(5.52,1.25,7.2) if g.layout==0 else Vector3(4.8,1.25,3.2)
			var behind=post+g.camera.position.direction_to(post)*2.4
			field.launch(behind,behind.direction_to(post),1.,true,9.)
		20:
			check(field.held.is_empty() and flags.incoming.all(func(s):return s.p.distance_to(s.start)>.2 and s.body and s.body.visible),"actual travel before reaching field")
			flags.meshes=flags.incoming.map(func(s):return s.body)
		53:
			check(field.held.all(func(s):return s.body in flags.meshes and (s.p-s.start).cross(s.v).length()<.001 and s.p.distance_to(g.camera.position)<1.55),"same bodies stop along incoming lines")
			check(field.caught==12 and field.held.size()==12 and field.palm.visible and Engine.time_scale<.07,"catch volley but exclude hidden round")
			flags.caught=field.held.duplicate()
			if field.held.size()>0: flags.fixed=field.held[0].p
			var prev=p.yaw
			p.look(Vector2(-212.,6.))
			check(absf(p.yaw-prev)>.38,"unscaled mouse during hold")
		63:
			check(flags.has("fixed") and not field.held.is_empty() and flags.fixed.distance_to(field.held[0].p)<.021,"free look leaves the suspended volley in world space")
			press_test_key(KEY_F,false)
		66:
			check(field.held.is_empty() and field.returned==12 and not field.active,"release clears the field")
			var outbound=flags.caught.filter(func(s):return s.sent)
			check(outbound.size()==12 and outbound.all(func(s):return not s.hostile and s.v.dot(-g.camera.global_basis.z)>.94),"released volley follows new view with limited spread")
			var dirs=outbound.map(func(s):return g.camera.global_basis.x.dot(s.v))
			check(dirs.size()==12 and dirs.max()-dirs.min()>.15 and field.shots.is_empty() and outbound.all(func(s):return s.body==null and s.trail==null and s.distance>0.),"wide return resolves with no trail at normal speed")
		141:
			check(field.contacts>=13,"swept collisions on returned paths and behind cover")
			check(g.sound.voices.heard.get("hurt",0)==0,"empty lane stays free of human pain cues")
			p.yaw=0.
			p.pitch=0.
			p.switch_to(10)
		175:
			press_test_key(KEY_CTRL,true)
		180:
			flags.slow_start=p.position
			flags.time=p.body_time
			flags.shots=field.fired
			press_test_key(KEY_W,true)
			p.queued_jump=true
			p.queued_fire=true
		215:
			check(is_equal_approx(Engine.time_scale,.19/3.) and p.body_time-flags.time<.027,"one third of previous slow rate")
			check(p.dash>0. and p.position.y>flags.slow_start.y+.1 and p.position.y<flags.slow_start.y+.25 and absf(p.dive_age-(p.body_time-flags.time))<.002,"dive follows the room clock")
			check(field.fired==flags.shots+10 and field.shots.size()>=5 and field.shots.any(func(s):return s.trail and s.trail.visible and s.distance>.45 and s.distance<2.),"visible flight before contact")
			press_test_key(KEY_W,false)
			press_test_key(KEY_CTRL,false)
		267:
			g.start()
			p=g.player
			p.position=Vector3(0.,.03,7.)
			flags.low=obstacle(g,Vector3(0.,0.,5.46),.32)
			flags.high=obstacle(g,Vector3(0.,0.,2.88),.72)
			flags.top=0.
		279: press_test_key(KEY_W,true)
		352:
			press_test_key(KEY_W,false)
			print("Stair test ",flags.top," end ",p.position)
			check(flags.top>.295 and p.position.z<4.64,"walk over a 32 cm slab without jumping")
			check(p.position.z>3.64 and p.position.y<.15,"72 cm fragment still blocks movement")
			g.start()
		357:
			for k in 4:
				for key in ["UpperArmL","ThighR","ElbowR","KneeL","Spine"]:
					var a=g.spawn(k,Vector3(-3.+k*1.65,.05,-2.+.91*["UpperArmL","ThighR","ElbowR","KneeL","Spine"].find(key)))
					var at=a.rig.skeleton.global_transform*a.rig.skeleton.get_bone_global_pose(a.rig.id[key])
					a.impact(at.origin,Vector3.FORWARD,5.25,"body" if key=="Spine" else "arms",key,"close")
					check(a.rig.detached.has(key) and a.rig.joints.size()==15 and not a.rig.joints.has(key) and not a.ground.active,"rig %d releases %s"%[k,key])
				var multi=g.enemies[k*5+2]
				for key in ["Head","ThighL","Spine"]:
					multi.feedback(multi.rig.dynamics[key][0].global_position,Vector3.FORWARD,5.25,key,"close")
				check(multi.rig.joints.size()==12 and multi.rig.cuts.has("Head") and multi.rig.cuts.has("ElbowR") and multi.rig.cuts.has("ThighL") and multi.rig.cuts.has("Spine") and multi.rig.skin.skin.get_bind_count()==21,"four independent releases share one skin, rig %d"%k)
			g.full_feedback=false
			var mild=g.spawn(2,Vector3(.1,.04,5.))
			mild.impact(mild.position+Vector3.UP,Vector3.FORWARD,5.25,"body","Spine")
			mild.last_feedback=-1.
			mild.feedback(mild.position+Vector3.UP*1.6,Vector3.FORWARD,5.25,"Head")
			check(mild.rig.joints.size()==16,"reduced feedback also applies to the horde")
			g.full_feedback=true
		375:
			check(g.fallen.size()==21 and g.fallen.all(func(a):return a.rig.dynamics.Chest[0].position.is_finite()),"released bodies continue under Jolt")
			g.start()
			# Enter the open aisle before summoning a free-play wave.
			g.player.position=Vector3(0.,.04,8.5)
			flags.when=0
		381: g.next_wave()
		1700:
			check(false,"timed out waiting for a wave")
	if n>375:
		if flags.when==0 and field.fired>=3:
			flags.when=n
			for frag in field.REQUIRED: field.add_frag()
			press_test_key(KEY_F,true)
		if flags.when>0 and n-flags.when==74:
			flags.count=field.caught
			flags.fire=field.fired
		if flags.when>0 and n-flags.when==366:
			check(field.fired>flags.fire and field.caught>flags.count,"enemies continue sending real rounds during hold")
			print("Unscripted wave at ",flags.when," caught ",field.caught," launched ",field.fired)
			check(field.active and field.held.size()>0 and field.held.all(func(s):return s.hostile),"live encounter feeds the field without fixture shots")
			press_test_key(KEY_F,false)
		if (flags.when>0 and n-flags.when==374) or n==1700:
			check(field.returned>0 and field.returned==field.caught and field.held.is_empty(),"live wave returns captured rounds exactly once")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()
	if n>=280 and n<352:
		flags.top=maxf(flags.top,p.position.y)

# Capture the real scene tree with a frozen actor and an unmodified wave.
var photo_tick=0
func studio(g,n):
	if n==1:
		g.player.position=Vector3(0.,.04,7.8)
		g.player.switch_to(10)
		g.player.pitch=-.04
		g.player.yaw=.0
		leader=g.spawn(1,Vector3(-1.16,.04,-4.),0)
		leader.cooldown=.79
		g.spawn(0,Vector3(1.67,.04,-5.),0).cooldown=.74
		g.spawn(1,Vector3(-2.41,.04,-6.),0).cooldown=.99
		g.spawn(1,Vector3(2.42,.04,-7.2),0).cooldown=1.28
	if n==19:
		g.player.force_field=true
	if n==118:
		flags.eye=g.camera.global_transform
		flags.mask=g.camera.cull_mask
		flags.clock=g.elapsed
		flags.speed=Engine.time_scale
		flags.enemy=leader.position
		flags.fired=g.field.fired
		var rock=RigidBody3D.new()
		g.add_child(rock)
		rock.position=Vector3(-3.,4.,5.)
		flags.rock=rock
		if g.test_type=="reel":
			await RenderingServer.frame_post_draw
			g.save_frame("Hand059.png")
			g.photo.begin()
		else: press_test_key(KEY_P,true)
	if n==119:
		if g.test_type=="test": press_test_key(KEY_P,false)
		check(g.camera.global_transform.origin.distance_to(flags.eye.origin)<.08 and g.camera.cull_mask==flags.mask and is_equal_approx(Engine.time_scale,flags.speed),"exit restores eye, layers and rate")
	if n==129:
		check(g.elapsed>flags.clock and flags.rock.position.y<3.99995,"simulation resumes")
		g.player.always_on=true
		g.player.force_field=false
	if n==146 and g.test_type=="reel":
		await RenderingServer.frame_post_draw
		g.save_frame("Spread059.png")
	if n==172: g.player.always_on=false
	if n==207:
		check(g.field.returned>0 and g.field.held.is_empty(),"return survives a photo pause")
		check(g.field.shots.all(func(s):return not s.body or not s.body.visible),"no visible rounds on resume in real time")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()

func photo_frame(g):
	photo_tick+=1
	var n=photo_tick
	var p=g.photo
	var film=g.test_type=="reel"
	if n==2:
		check(g.get_tree().paused and g.state=="photo" and g.camera.cull_mask & 4 and not (g.camera.cull_mask & 8),"photomode isolates visitor and freezes tree")
		check(g.field.world_glove.visible and g.field.held.size()>0 and g.player.rig.skin.visible,"full avatar visible with real captured rounds")
		flags.orbit=g.camera.position
		flags.fixed=g.field.held[0].p if g.field.held.size() else Vector3.ZERO
		flags.stone=flags.rock.position
		flags.clock=g.elapsed
		flags.enemy=leader.position
		if not film:
			press_test_key(KEY_P,false)
			press_test_key(KEY_W,true)
	if n==13 and not film: press_test_key(KEY_W,false)
	if n==18:
		if film:
			await RenderingServer.frame_post_draw
			g.save_frame("PhotoMode059.png")
			p.hints=false
		else:
			check(flags.orbit.distance_to(g.camera.position)>.35,"fly forward with WASD while physics sleeps")
			var look=InputEventMouseMotion.new()
			look.screen_relative=Vector2(170.,-84.)
			Input.parse_input_event(look)
			flags.prev=g.camera.rotation
	if film and n>20:
		var t=smoothstep(.0,1.,float(n-20)/138.)
		var phi=.38+3.12*t
		g.camera.global_position=Vector3(2.42*sin(phi),1.85-.73*t,7.3+2.42*cos(phi))
		g.camera.look_at(Vector3(0.,1.12,7.39))
		g.camera.fov=lerpf(50.,49.,t)
		g.reflect()
		if n in [92,157]:
			await RenderingServer.frame_post_draw
			g.save_frame("Visitor059-%d.png"%n)
		if n==159:
			p.hints=true
			p.capture()
		if n==162:
			check(p.last_file!="" and FileAccess.file_exists(p.last_file),"HUD-free PNG exported during pause")
	if n==30:
		if not film: check(g.camera.rotation.distance_to(flags.prev)>.19,"mouse controls free view")
		check(flags.clock==g.elapsed and flags.enemy==leader.position and flags.fired==g.field.fired and flags.stone==flags.rock.position and not g.field.held.is_empty() and flags.fixed==g.field.held[0].p,"full freeze including physics and incoming paths")
		if not film: press_test_key(KEY_P,true)
	if film and n==179: p.finish()

func field_view(g,n):
	var p=g.player
	g.overlay.visible=false
	if n==1:
		p.position=Vector3(.21,.02,8.5)
		p.switch_to(7)
		p.yaw=.0
		p.pitch=-.027
		for i in 3:
			var a=g.spawn(1 if i!=1 else 0,Vector3(-2.87+i*2.87,.01,-2.16+1.7*sin(float(i))),2 if i==0 else 0)
			a.cooldown=.96+i*.07
			a.speed=1.38+i*.39
	if n==18: p.always_on=true
	if n>=23 and n<65 and n%2==1:
		var a=g.enemies[(n/2)%3]
		var point=a.props_glow.global_position
		var dest=g.camera.position+Vector3(.56*sin(n*6.2),.28*cos(n*.7),0.)
		g.field.launch(point,point.direction_to(dest),1.,true,6.)
		if n%8==1: a.rig.recoil()
		g.sound.at("report2",point,-9.,.73)
	if n==61: p.force_field=true
	if n>79 and n<208:
		var cycle=smoothstep(79.,118.,float(n))-2.*smoothstep(118.,171.,float(n))+smoothstep(171.,206.,float(n))
		p.yaw=.54*cycle
		p.pitch=-.04+.154*cycle
	if n==205:
		p.pitch=-.051
	if n==212:
		print("Field caught ",g.field.caught)
		p.force_field=false
	if n==245: p.always_on=false
	if n==293:
		print("Release ",g.field.returned," contacts ",g.field.contacts)
		g.start()
		p=g.player
		p.position=Vector3(1.8,.01,10.6)
		p.yaw=-.79
		p.pitch=-.095
		p.switch_to(10)
	if n in [322,346,373]: p.queued_fire=true
	if n==392: p.switch_to(7)
	if n==419: p.queued_fire=true
	if n==443: p.switch_to(p.KURIER)
	if n==465: p.ammo[p.KURIER]=1
	if n==469: p.queued_fire=true
	if n==512:
		g.start()
		p=g.player
		p.position=Vector3(-.2,.04,5.)
		p.yaw=.02
		p.pitch=-.072
		p.switch_to(10)
		leader=g.spawn(2,Vector3(-.27,.05,-.8))
		leader.speed=1.6
	if n==560: p.queued_fire=true
	if n==614:
		g.start()
		g.player.position=Vector3(-.35,.04,4.24)
		g.player.yaw=.51
		g.player.pitch=-.047
		for i in 3: g.spawn(1,Vector3(-6.98+1.84*i,.02,-4.76-i*2.35),[1,2,0][i])
	if n==810: g.shutdown()

func contact_test(g,n):
	var f=g.field
	var h=g.hall
	var c=g.effects.contacts
	match n:
		2:
			# One unobstructed line across the aisle, then a real post.
			var base=Vector3(.34,.03,4.35)
			check(g.sound.surface_below(g,base)=="tile","polished floor footstep")
			g.effects.deposits.deposit(g.effects,base,Basis.IDENTITY,Vector3(.092,.055,.092),"pale")
			check(g.sound.surface_below(g,base)=="grit","loose grit changes footwear sound")
			flags.slab=obstacle(g,Vector3(1.,0.,5.),.27)
			check(g.sound.TAKES.keys().all(func(k):
				for index in g.sound.TAKES[k]:
					if not g.sound.clips.has(k+str(index)) or g.sound.clips[k+str(index)].get_length()<.25: return false
				return true),"all CC0 sound variations available")
			for key in ["adler","storm","donner"]:
				var first=g.sound.next_take(key)
				check(g.sound.next_take(key)!=first,"no identical consecutive "+key+" sound")
			var z=7.2 if g.layout==0 else 3.2
			for i in 3:
				g.spawn(i%2,Vector3(-1.5+1.6*i,.01,z))
			var origin=Vector3(-3.2,1.116,z)
			var before=h.structure_model.faces.dents
			f.launch(origin,Vector3.RIGHT,5.25,false,0.,false,"cleave")
			check(f.shots.is_empty() and f.contacts==4 and g.enemies.all(func(a):return a.inactive()),"instant three actors and scenery in the launch tick")
			check(h.structure_model.faces.dents>before,"backing surface physically damaged")
			check(g.enemies.all(func(a):return a.rig.cuts.is_empty()),"Adler cannot split human torso")
			check(c.clouds==3 and c.walls>0,"directional mist per body and nearby wall marks")
			for i in 3: g.spawn(i%2,Vector3(-1.5+1.6*i,.01,-z))
			origin.z=-z
			f.launch(origin,Vector3.RIGHT,1.54)
			var line=g.enemies.slice(3,6)
			check(line.all(func(a):return a.inactive()) and line[2].rig.trauma<line[0].rig.trauma,"rear characters also react to Argos, with reduced impulse")
			var look=Vector3(-.2,.3,1.).normalized()
			var away=g.camera.position-look*2.
			f.launch(away,look,.8,true,2.)
			check(f.shots.is_empty(),"ordinary enemy paths also complete immediately")
		4:
			check(g.sound.surface_below(g,Vector3(1.,.28,5.))=="slab","raised slab footstep")
			var actor=g.spawn(0,Vector3(.0,.02,.0))
			var shell=actor.silhouette
			shell.sample(actor.rig)
			for key in ["KneeL","KneeR","FootR","ThighR"]:
				var center=shell.transforms[key].origin
				var side=signf(center.x-actor.position.x)
				var h0={"collider":null,"distance":2.}
				shell.cast(actor,center+Vector3(side*.06,0.,1.),Vector3.FORWARD,h0)
				check(h0.collider==actor and h0.zone=="legs","clothing edge registers "+key)
			var p=shell.transforms.KneeL.origin
			var from=p+Vector3.BACK*2.
			f.launch(from,Vector3.FORWARD,5.25,false,0.,false,"cleave")
			check(actor.last_zone=="legs" and actor.rig.cuts.size()==1 and not actor.rig.cuts.has("Spine"),"Adler leg contact stays local")
			for sign_x in [-1,1]:
				var a=g.spawn(0,Vector3(2.*sign_x,.01,1.4))
				var chest=a.rig.skeleton.global_transform*a.rig.skeleton.get_bone_global_pose(a.rig.id.Chest)
				a.impact(chest.origin+Vector3(.22*sign_x,.1,0.),Vector3.FORWARD,1.34,"arms","UpperArmR")
				check(a.rig.dynamics.Pelvis[0].linear_velocity.x*sign_x>.44 and a.rig.dynamics.Pelvis[0].linear_velocity.z<0.,"reaction follows screen side "+str(sign_x))
		6:
			var pane=h.sections.values().filter(func(s):return s.has("pane"))[0]
			var normal=pane.body.basis.z
			var spot=g.ray(pane.p+normal*.095,pane.p-normal*.1,1)
			check(not spot.is_empty() and spot.collider==pane.body,"glass contact fixture")
			if not spot.is_empty() and spot.collider==pane.body:
				c.imprint(g.effects,spot,.74)
				var layer=pane.stains[0][0]
				var original_mesh=layer.mesh
				h.hit(pane.id,pane.p,normal,1.)
				check(c.glass_marks>0 and layer.mesh!=original_mesh and layer.get_parent()==pane.body,"glass stains follow surviving triangles")
				h.remove_section(pane.id,pane.p,normal,false)
				flags.glass_layer=layer
		8:
			check(flags.has("glass_layer") and not is_instance_valid(flags.glass_layer),"broken pane removes the print")
			var pillar=h.sections.values().filter(func(s):return s.kind=="pillar" and s.p.y<1.6 and s.p.x>3. and absf(s.p.z+(7.2 if g.layout==0 else 3.2))<.2)[0]
			flags.post=pillar
			var target=pillar.p+Vector3(-pillar.size.x*.5+.14,.29,pillar.size.z*.5)
			var dir=Vector3(-1.,0.,-1.).normalized()
			var at=target-dir*.31
			var plan=h.corners.plan(h,pillar,target,Vector3.BACK,dir)
			check(not plan.is_empty() and plan.go,"14 cm outer edge in local frame")
			check(h.corners.plan(h,pillar,target+Vector3.RIGHT*.073,Vector3.BACK,dir).is_empty(),"21 cm and interior joints remain solid")
			if plan.is_empty(): return
			var hits=f.contacts
			f.launch(at,dir,2.1)
			check(h.corners.breaks==1 and h.corners.passages==1 and f.contacts>=hits+2,"shallow crossing continues on original line")
			check(pillar.parts[plan.entry].size()>3 and pillar.parts[plan.exit].size()>3 and pillar.parts[plan.exit][3].loss>.01,"cladding on both sides loses triangles")
			check(pillar.get("section_loss",0.)>0. and pillar.integrity>.85,"corner removes local core cells and retains support")
			flags.edge_at=at
			flags.edge_dir=dir
		11:
			if flags.has("edge_at"):
				var hit=g.ray(flags.edge_at,flags.edge_at+flags.edge_dir*.78,1)
				if not hit.is_empty(): print("edge obstacle ",hit.position," ",hit.normal," ",hit.shape)
				check(hit.is_empty(),"the geometric opening persists after collider rebuild")
		213:
			check(c.pools>0,"resting ragdolls leave growing pools")
			g.start()
		218:
			leader=g.spawn(0,Vector3(0.,.01,.0))
			leader.speed=0.
			leader.cooldown=20.
			g.player.always_on=true
		224:
			var from=Vector3(.0,1.14,3.8)
			f.launch(from,Vector3.FORWARD,1.54)
			check(not leader.inactive() and f.shots.size()==1,"slow shot starts in flight")
		278:
			check(not leader.inactive() and leader.duck==0. and leader.startle_cd==0. and f.shots.size()==1,"no pre-emptive dodge during approach")
		340:
			check(leader.inactive() and f.contacts==1,"one contact across many slow motion ticks")
			g.player.always_on=false
		346:
			check(f.shots.is_empty(),"no residual travel when slow motion ends")
			g.start()
		351:
			for i in 2:
				var pos=Vector3(2.*i-1.,.04,0.)
				var a=g.spawn(i+1,pos)
				var origin=pos+Vector3(0,1.12,2.+i*4.)
				f.launch(origin,Vector3.FORWARD,4.94,false,0.,true,"burst")
				check(a.inactive() and a.rig.cuts.has("Spine")==bool(i==0),"Kobalt torso separation limited by proximity "+str(i))
			var a=g.spawn(0,Vector3(.0,.02,-6.))
			g.effects.detonate(Vector3(0.,.27,-5.))
			check(a.inactive() and a.rig.cuts.has("Spine") and a.rig.cuts.size()>=3,"Nova releases several chains at once")
		384:
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

# A 30 fps sequence for the release notes. The walk, trigger, time switch
# and contact audio all use the same path as an ordinary free-play round.
func contact_reel(g,n):
	var p=g.player
	if n==1:
		p.position=Vector3(-3.35,.02,10.26)
		p.switch_to(7)
		p.pitch=-.085
		g.overlay.visible=false
		press_test_key(KEY_W,true)
		for j in 3:
			var a=g.spawn(j%2,Vector3(-.2+j*1.52,.025,7.36))
			a.speed=0.
			a.cooldown=20.
			a.spotted=true
	if n==19: press_test_key(KEY_W,false)
	if n<=49:
		var s=smoothstep(14.,47.,float(n))
		p.yaw=lerp_angle(.0,-PI*.5,s)
		p.pitch=lerpf(-.15,-.098,s)
		if n>=36: p.position.z=7.36
	if n==54: p.queued_fire=true
	if n==58: print("Adler: ",g.field.contacts," contacts, ",g.fallen.size()," down, ",g.field.shots.size()," in flight")
	if n>=76 and n<150:
		p.visible=false
		var t=smoothstep(76.,153.,float(n))
		g.camera.position=Vector3(-1.73,2.1,10.48).lerp(Vector3(2.15,1.31,10.74),t)
		g.camera.look_at(Vector3(2.03+.93*t,.68,7.36))
		g.camera.fov=52.
	if n==150:
		p.visible=true
		p.position=Vector3(6.377,.02,9.74)
		p.yaw=PI*.25
		p.pitch=-.243
	if n==174: p.queued_fire=true
	if n>=184 and n<244:
		if n==184: print("Crossed ",g.hall.corners.passages," corners, settled ",g.effects.contacts.pools)
		p.visible=false
		var t=smoothstep(183.,247.,float(n))
		g.camera.position=Vector3(4.675,1.19,9.525).lerp(Vector3(3.21,1.37,8.35),t)
		g.camera.look_at(Vector3(4.71,1.08,8.025))
		g.camera.fov=54.
	if n==244:
		p.visible=true
		p.switch_to(10)
		p.position=Vector3(5.18,.03,10.48)
		p.yaw=-.103
		p.pitch=-.232
	if n in [263,289]:
		p.queued_fire=true
		if n==289: p.yaw=-.25
	if n==309:
		p.pitch=-.58
		p.yaw=.0
		press_test_key(KEY_W,true)
	if n==316: press_test_key(KEY_W,false)
	if n>=317 and n<345:
		p.pitch=lerpf(-.58,-.37,smoothstep(317.,344.,float(n)))
		p.yaw=lerpf(.0,.79,smoothstep(317.,344.,float(n)))
	if n==345:
		p.position=Vector3(-2.01,.04,8.54)
		p.switch_to(7)
		p.pitch=-.055
		p.yaw=.418
	if n==363: p.always_on=true
	if n==371: p.queued_fire=true
	if n>=375 and n<406:
		p.visible=false
		var t=smoothstep(375.,405.,float(n))
		g.camera.position=Vector3(-1.35,1.74,8.52).lerp(Vector3(-2.11,1.43,6.53),t)
		g.camera.look_at(Vector3(-3.3-.91*t,1.41,5.91-1.96*t))
		g.camera.fov=49.
	if n==406:
		p.visible=true
		print("Slow: ",g.field.shots.size()," visible flight")
		p.always_on=false
	if "--echo" in OS.get_cmdline_user_args():
		if n>=441: echo_reel(g,n-440)
	elif n==441: g.shutdown()
	g.reflect()

func echo_reel(g,n):
	if n==1:
		g.start()
		g.player.position=Vector3(0.,.03,8.5)
		g.player.switch_to(7)
		g.player.always_on=true
		for i in 3:
			var a=g.spawn(i%2,Vector3((i-1)*1.79,.02,-3.96),i)
			a.speed=0.
			a.cooldown=25.
			a.spotted=true
	var p=g.player
	if n>=8 and n<48 and n%2==0:
		var a=g.enemies[int(n/2)%3]
		var at=a.props_glow.global_position
		var point=g.camera.position+Vector3(.68*sin(n*1.52),.41*cos(n*2.39),0.)
		g.field.launch(at,at.direction_to(point),.82,true,4.)
		if n%8==0:
			a.rig.recoil()
			g.sound.at("report2",at,-6.,.84)
	if n==40: p.force_field=true
	if n>=58 and n<118:
		var t=smoothstep(.0,1.,float(n-58)/60.)
		p.yaw=.38*sin(t*TAU)
		p.pitch=-.022+.112*sin(t*TAU)
	if n==122:
		print("Held: ",g.field.caught)
		p.force_field=false
	if n==139: print("Sent: ",g.field.returned," visible ",g.field.shots.size())
	if n in [146,158,170]:
		p.pitch=-.037
		p.yaw=.145 if n==146 else -.146 if n==158 else 0.
		p.queued_fire=true
	if n==177: p.refill()
	if n==205:
		print("Chain: ",p.shots," reload ",p.reload_time," stock ",p.ammo[7])
		p.always_on=false
	if n==232: g.shutdown()

func echo_test(g,n):
	var p=g.player
	var f=g.field
	var pile=g.effects.deposits
	match n:
		1:
			p.position=Vector3(0.,.04,7.44)
			p.switch_to(7)
			p.always_on=true
			check(g.sound.foreground.size()==12 and g.sound.foreground[0] not in g.sound.pool,"foreground has independent channels")
			check(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter,"short peak limiter installed")
			check(g.sound.clips.adler0.get_length()>1.55 and g.sound.clips.storm2.get_length()>1.8,"new room tails imported")
		6:
			var view=g.camera
			var eye=view.global_position
			var look=-view.global_basis.z
			var point=f.view_point(view)
			check(f.fan_point(view,0,1,point,.3)==point,"single return uses exact cursor point")
			f.switch(true)
			for i in 100:
				var pos=eye+look*4.+Vector3(.51*sin(i*.3),.25*cos(i*.53),0.)
				f.launch(pos,pos.direction_to(eye+Vector3(.48*cos(i),.43*sin(i),0.)),.7+.3*(i%3),true,1.)
			f.update(.01,.32)
			check(f.held.size()==100 and f.shots.is_empty(),"collect 100 incoming paths")
			var originals=f.held.duplicate()
			f.switch(false)
			var exact=0
			var close=0
			var broad=0
			var forward=true
			for s in f.shots:
				var z=look.dot(s.v)
				forward=forward and z>.94
				var crossing=s.p+s.v*((f.LOBBY_LENGTH-look.dot(s.p-eye))/z)
				var radius=crossing.distance_to(eye+look*f.LOBBY_LENGTH)
				if Geometry3D.get_closest_point_to_segment(point,s.p,s.p+s.v*f.RANGE).distance_to(point)<.0001: exact+=1
				elif radius<=2.: close+=1
				elif radius<=10.35: broad+=1
			print("Spread ",exact," / ",close," / ",broad)
			check(exact==1 and close==20 and broad==79 and forward,"1 exact, 20 near and 79 outer at lobby length")
			check(f.shots.size()==100 and originals.all(func(s):return s.sent and s.power==p.POWER[p.ADLER] and s.style=="cleave" and not s.hostile),"all original paths use the single Adler value")
			f.update(.01,.01)
			check(f.shots.all(func(s):return s.body.position.distance_to(s.p)<.0001 and (s.trail.transform*Vector3(0.,.5,0.)).distance_to(s.p)<.0001 and s.v.dot(s.trail.basis.y.normalized())>.99999),"trail endpoints and axes equal actual positions and directions")
			g.start()
			g.player.switch_to(7)
			g.player.always_on=true
			g.player.position=Vector3(0.,.02,6.43)
		38,70,102: p.queued_fire=true
		105:
			check(p.shots==3 and f.shots.size()==3 and p.body_time<.11,"three actions in slow motion with world still slowed")
			check(f.shots.all(func(s):return s.p.distance_to(s.body.position)<.0001 and (s.p-s.start).cross(s.v).length()<.0001),"first person flight agrees with collision path")
			p.refill()
		162: check(p.reload_time>.12 and p.ammo[p.equip]==3,"reload is animated, not instant")
		182:
			check(p.ammo[p.equip]==p.CAP[p.equip] and p.reload_time<=0. and p.body_time<.17,"slow motion reload in under .86 real seconds")
			p.switch_to(10)
		207: p.queued_fire=true
		253:
			check(p.shots==4 and p.pump_time==0. and p.cooldown<=.001,"Kobalt cycling and next action recover within half a second")
			g.start()
		258:
			var c=g.effects.contacts
			check(c.SPRAY_LAYERS*c.DROPS==576 and c.spray[0].get_width()==512 and c.prints[0].get_width()==256,"six spray layers per strong directional imprint")
			var center=Vector3(.8,.02,4.)
			for i in 1400:
				pile.deposit(g.effects,center,Basis.IDENTITY,Vector3(.084,.049,.097),"dark" if i%7==0 else "pale")
			pile.update_lod(100000)
			print("Ledger ",pile.count," / low ",pile.coarse_count)
			check(pile.count==1400 and pile.coarse_count>280 and pile.coarse_count<1300,"buried rock moves to lightweight geometry")
			var intact=true
			var total=0
			for page in pile.pages.values():
				total+=page[0].visible_instance_count
				for rec in page[1]:
					if rec.low and rec.lift>pile.heights[rec.cell]-.08: intact=false
					if page[1][rec.slot]!=rec: intact=false
			check(intact and total==pile.count,"surface stays detailed, every transform has exactly one slot")
			var at=Vector3(-2.4,.02,1.1)
			pile.deposit(g.effects,at,Basis.IDENTITY,Vector3(.08,.06,.12),"pale")
			var stone=pile.by_cell[pile.bucket(at)].front()
			var pose=stone.pose
			var h=pile.level(at)
			var wreck=g.hall.section("wreck",at+Vector3.UP*.71,Vector3(1.42,1.6,1.42),10.,Vector3(0.,0.,PI*.5))
			pile.cover(wreck,true)
			pile.update_lod(100000)
			check(stone.low and pose==stone.pose and h==pile.level(at),"fallen cover keeps original position and height")
			g.hall.release_section(wreck,false)
			pile.update_lod(100000)
			check(not stone.low and stone.pose==pose and pile.count==1401,"uncover restores full geometry without losing any grains")
			pile.lose_tile(g.hall.floor_below(center))
			var slots=0
			for page in pile.pages.values(): slots+=page[0].visible_instance_count
			check(slots==pile.count and pile.count>0 and pile.count<1401,"lost support compacts both meshes without stale draws")
			pile.clear_floor()
			check(pile.count==0 and pile.coarse_count==0 and pile.by_cell.is_empty() and pile.jobs.is_empty(),"reset also clears LOD records")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

# Static paired benchmark: identical camera, transforms and height maps.
# Allow 40 frames to settle after each switch. Does not include setup cost.
func pile_bench(g,n):
	var pile=g.effects.deposits
	var step=(n-1)%140
	if n==1:
		g.set_physics_process(false)
		g.overlay.visible=false
		g.player.position=Vector3(.1,.04,8.)
		g.player.pitch=-.305
		g.player.camera_step(.011)
		g.reflect()
		for i in 12:
			var point=Vector3(-2.1+(i%4)*1.4,.03,4.6-float(int(i/4))*1.56)
			for j in 2000:
				pile.deposit(g.effects,point,Basis(Vector3.UP,j*1.72),Vector3(.081,.038,.09),"pale" if j%5 else "dark")
	if step==0:
		pile.use_lod=int((n-1)/140)%2==1
		for k in pile.by_cell: pile.schedule(k)
		pile.update_lod(1000000)
		g.bench.clear()
	if step<40: g.last_usec=Time.get_ticks_usec()
	else:
		var now=Time.get_ticks_usec()
		g.bench.append((now-g.last_usec)*.001)
		g.last_usec=now
	if step==139:
		var times=g.bench
		times.sort()
		print("Piles %d, low %d, peak %.2f m, %d triangles, %.2f FPS, p50 %.2f ms p95 %.2f ms"%[pile.rock_count,pile.coarse_count,pile.heights.values().max(),pile.rock_count*36-pile.coarse_count*32,100000./times.reduce(func(sum,v):return sum+v,0.),times[50],times[95]])
	if n in [140,280,420,560] and "--pile-frames" in OS.get_cmdline_user_args():
		g.save_frame("Rubble-%d.png"%n)
	if n==840: g.shutdown()

# Both maps, real sections and contacts. Camera and incoming events are
# staged so that the powder and the sound tails can be judged separately.
func pillar_mark(g,center,normal,lateral,height,energy,style=""):
	var q=center+normal*1.38+normal.cross(Vector3.UP)*lateral+Vector3.UP*height
	var h=g.ray(q,q-normal*1.6,1)
	if h.is_empty() or not h.collider.has_meta("section"): return
	var source=(normal+normal.cross(Vector3.UP)*.84+Vector3.UP*.08).normalized()
	g.hall.surface_hit(h,energy,false,style,source)

func fragment_window(g):
	for s in g.hall.sections.values():
		if s.has("pane") and (g.layout==1 or (s.p.x>3.1 and s.p.z>15.)): return s

func debris_reel(g,n):
	# The player still animates its own camera on every physics step.
	# Keep the listener with the film camera between rendered frames.
	if n==1:
		flags.listener=AudioListener3D.new()
		g.add_child(flags.listener)
		flags.listener.make_current()
	# Optional dry stem for checking quiet landings under the complete mix.
	# In the normal game no recording bus or stream exists.
	if n==1 and OS.has_feature("editor") and "--fall-stem" in OS.get_cmdline_user_args():
		var bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"Landings")
		AudioServer.set_bus_send(bus,"Atrium")
		flags.stem=AudioEffectRecord.new()
		AudioServer.add_bus_effect(bus,flags.stem)
		for snd in g.sound.falls.players: snd.bus="Landings"
		flags.stem.set_recording_active(true)
	var p=g.player
	var eye=g.camera
	var x=5.52 if g.layout==0 else 4.8
	var z=2.4 if g.layout==0 else 3.2
	var r=.91 if g.layout==0 else .69
	var center=Vector3(x,0.,z)
	g.overlay.hide()
	eye.cull_mask=(eye.cull_mask & ~8) | 4
	eye.fov=52.
	if n<99:
		var t=smoothstep(12.,89.,n)
		eye.position=center+Vector3(-2.87-.73*t,1.31-.89*t,1.54)
		eye.look_at(center+Vector3(-r,1.28-.99*t,.36))
		if n in [15,30,34,37]:
			pillar_mark(g,center,Vector3.LEFT,-.32+.15*sin(n*3.1),1.31+.14*cos(n),2.85,"cleave" if n>15 else "")
	elif n<297:
		if n==99:
			p.position=Vector3(x+1.79,.04,z+2.18)
			p.yaw=0.
			press_test_key(KEY_W,true)
			press_test_key(KEY_SHIFT,true)
		p.always_on=n>=106 and n<248
		if n==263:
			press_test_key(KEY_W,false)
			press_test_key(KEY_SHIFT,false)
		var slide=clampf((n-99.)/181.,0.,1.)
		var runner=p.position.z
		eye.position=Vector3(x-5.06,.98+.4*slide,runner-1.42+slide*2.35)
		eye.look_at(Vector3(x,1.13,runner-.24))
		eye.fov=40.
		if n>=104 and n<=245 and n%8==1:
			var ahead=n>151 and n%16==1
			var face=Vector3.LEFT if n%24!=1 else (Vector3.BACK if ahead else Vector3.FORWARD)
			var edge=center-Vector3.BACK*(2.*z if ahead else 0.)
			var sign_side=1. if (face==Vector3.LEFT)!=ahead else -1.
			pillar_mark(g,edge,face,r*.78*sign_side+.097*sin(n*2.),1.64+.81*sin(n*.38),2.17)
			g.sound.at("report",edge+Vector3(-4.,1.4,2.),-7.,.83)
		if n>247 and n<271 and n%3==0:
			pillar_mark(g,center-Vector3.BACK*2.*z,Vector3.LEFT,.53*sin(n),1.64+.77*sin(n*.61),2.4)
		if n%32==0: print("Spray ",n," runner ",runner," active ",g.effects.powder.ejecta.active.size()," releases ",g.effects.powder.ejecta.count)
	elif n<382:
		if n==297: flags.window=fragment_window(g)
		var glass=flags.window
		var point=glass.p
		var normal=glass.body.basis.z if is_instance_valid(glass.body) else flags.normal
		if n==297:
			if point.x>1. and g.layout==1: normal=-normal
			flags.normal=normal
		normal=flags.normal
		var slide=smoothstep(315.,381.,n)
		eye.position=point+normal*2.47+Vector3.UP*(.16-slide*1.01)+normal.cross(Vector3.UP)*.39
		eye.look_at(point+Vector3.DOWN*slide*.93)
		if n in [307,321,323,325,327]:
			g.hall.hit(glass.id,point+normal.cross(Vector3.UP)*sin(n)*.21+Vector3.UP*cos(n)*.18,normal,1.6)
	else:
		var t=smoothstep(382.,477.,n)
		eye.position=center+Vector3(-3.92,.74-.45*t,2.77-.94*t)
		eye.look_at(center+Vector3(-1.06,1.04-.74*t,0.))
		if n>=389 and n<417 and n%2==1:
			pillar_mark(g,center,Vector3.LEFT,sin(n*1.58)*.45,1.5+.69*sin(n*.4),3.29,"burst")
			if n%4==1: g.sound.foreground_sound("report",-3.,.94)
		if n==480:
			if flags.has("stem"):
				flags.stem.set_recording_active(false)
				var wave=flags.stem.get_recording()
				if wave: print("Stem ",wave.get_length()," status ",wave.save_to_wav("res://captures/Landings.wav"))
			print("Ground wakes ",g.effects.powder.ejecta.wake_count)
			print("Mix ",g.sound.falls.contacts," / ",g.sound.falls.mixed," cues ",g.sound.falls.plays," rigid ",g.sound.falls.rigid_contacts)
			print("Debris ",g.effects.deposits.count," settled, ",g.effects.panel_breaks," panels, ",g.effects.powder.ejecta.count," releases")
			g.shutdown()
	flags.listener.global_transform=eye.global_transform
	g.reflect()

func debris_test(g,n):
	var fx=g.effects
	var spray=fx.powder.ejecta
	var mix=g.sound.falls
	var point=Vector3(.34,.21,4.35)
	match n:
		1:
			var ready=true
			for family in mix.NAMES+["scree","strike"]:
				for i in 4:
					var key=family+str(i)
					if not g.sound.clips.has(key) or g.sound.clips[key].get_length()<.31: ready=false
				var first=mix.take(family)
				if mix.take(family)==first: ready=false
			check(ready,"24 different fall and strike clips decoded with take rotation")
			check(mix.players.size()==16 and mix.players.all(func(v):return v.bus=="Atrium" and v not in g.sound.spatial),"dedicated room emitters")
			fx.chunk(point,Vector3.DOWN,Vector3(.04,.02,.04),"pale")
			check(mix.contacts[0]==0,"no premature sound at release")
		22:
			check(mix.contacts[0]==1 and mix.plays[0]==1 and mix.mixed[0]==1,"one tiny stone landing has its own sound")
			check(fx.deposits.rock_count==1,"sounding stone retained in pile")
			fx.chunk(point,Vector3.DOWN,Vector3(.04,.02,.04),"ice")
			fx.chunk(point,Vector3.DOWN,Vector3(.02,.015,.04),"gold")
			fx.core_piece(point+Vector3(.6,1.3,0.),Vector3.LEFT,Vector3(.28,.28,.31),point)
			var window=fragment_window(g)
			check(window!=null,"glass test target")
			for i in 5: g.hall.hit(window.id,window.p,window.body.basis.z,1.54)
		145:
			print("Mix ",mix.contacts," plays ",mix.plays," rigid ",mix.rigid_contacts)
			check(mix.rigid_contacts>0 and mix.contacts[mix.WEIGHT]>0,"physical concrete reports weighted contact")
			check(spray.wake_count>=1,"heavy clast raises a secondary ground wake")
			check(mix.contacts[mix.GLASS]>15 and mix.contacts[mix.METAL]>0,"glass and small metal parts in separate mixes")
			check(mix.plays[mix.GLASS]*3<mix.contacts[mix.GLASS],"shattered glass lands as clusters")
			g.start()
		151:
			check(mix.contacts==[0,0,0,0] and mix.groups.all(func(b):return b.is_empty()),"restart clears queued landings")
			for i in 1000:
				mix.record(point+Vector3.LEFT*(2. if i%2 else -2.),mix.STONE,3.,.46)
			g.sound.quiet=false
			mix.advance(g.sound,.02,false)
			g.sound.quiet=true
			check(mix.plays[0]==2 and mix.mixed[0]==1000 and mix.peak_level<=-13.,"1000 simultaneous grains in two capped spatial cues")
			check(mix.players[0].stream!=null and mix.players[1].stream!=null and mix.players[0].position.distance_to(mix.players[1].position)>3.92,"emitters carry samples at distinct impact positions")
			mix.record(point,mix.STONE,1.4,.15)
			check(mix.groups[0].size()==1,"soft follow-up queued during cooldown")
			var c=Vector3(5.52,0.,2.4) if g.layout==0 else Vector3(4.8,0.,3.2)
			pillar_mark(g,c,Vector3.LEFT,.31,1.17,1.54)
			check(spray.active.size()==1 and spray.active[0].spray.multimesh.instance_count==spray.COUNTS[g.quality],"pillar hit makes full airborne fan")
			var puff=spray.active[0]
			check(puff.cloud.layers==preload("res://src/render_layers.gd").MIST and puff.spray.visible and puff.normal.dot(Vector3.LEFT)>.99,"volume and fragments aligned to hit")
			flags.dust=puff
			var mist=puff.cloud.layers
			var mask=preload("res://src/render_layers.gd").SURFACES
			var puff_layers=fx.powder.jets.back().box.layers
			check((mist&mask)==0 and (puff_layers&mask)==0 and (mist&g.camera.cull_mask)!=0 and (mist&g.mirror_cam.cull_mask)==0,"both stone clouds visible without picking up surface marks")
			fx.puff(point,Vector3.ZERO,1.,Color.WHITE,.2)
			var smoke=fx.smoke.back()[0].layers
			check((smoke&mask)==0 and (smoke&g.camera.cull_mask)!=0 and (smoke&g.mirror_cam.cull_mask)!=0,"billboard smoke visible in both views without surface marks")
			g.player.always_on=true
		182:
			check(mix.mixed[0]>=1001,"cooldown keeps the final tap")
			check(flags.dust.age<.06 and flags.dust.age>.01,"slow motion governs flight and wake")
			g.player.always_on=false
		245:
			check(fx.powder.jets.is_empty() and not spray.active.is_empty(),"haze outlasts the short contact puff")
		309:
			check(spray.active.size()==1 and not flags.dust.spray.visible and flags.dust.cloud.visible,"dust drifts after the last flake")
		366:
			check(spray.active.is_empty() and not flags.dust.cloud.visible and fx.deposits.rock_count>=14,"dust fully clears, rubble stays")
			check(mix.mixed==mix.contacts,"all settled contacts incorporated")
			var seq=spray.count
			fx.spall(point,Vector3.UP,1.,false,Vector3.UP,"iron")
			check(spray.count==seq,"no outer mineral wake on metal")
			for i in 45: fx.powder.impact(point+Vector3.RIGHT*i,Vector3.UP,Vector3.UP,1.)
			check(spray.active.size()==spray.LIMITS[g.quality] and spray.get_child_count()==2*spray.LIMITS[g.quality]+spray.wakes.size()+spray.resting.size(),"bounded and reused GPU pairs")
			var last=spray.active.back()
			fx.powder.impact(point+Vector3.RIGHT*44.,Vector3.UP,Vector3.UP,.57)
			check(last.strength>1. and last==spray.active.back(),"coincident strikes feed the same plume")
			g.start()
		371:
			check(spray.active.is_empty() and spray.idle.is_empty(),"restart removes every live and pooled cloud")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

# Same three 100-frame windows as the collapse benchmark, but a fixed close
# camera, a sequence of twenty surface events, then a settling interval.
func spray_bench(g,n):
	var center=Vector3(5.52,0.,2.4) if g.layout==0 else Vector3(4.8,0.,3.2)
	g.player.hide()
	g.overlay.hide()
	g.camera.position=center+Vector3(-3.87,1.31,1.54)
	g.camera.look_at(center+Vector3(-.84,1.23,.36))
	g.camera.fov=52.
	if n>=146 and n<246 and (n-146)%5==0:
		pillar_mark(g,center,Vector3.LEFT,.49*sin(n*.81),1.57+.83*cos(n*.43),2.85)
	var spray=g.effects.powder.ejecta
	peak=maxf(peak,spray.active.size())
	if n==346: print("Spray benchmark, releases ",spray.count," peak ",peak," wakes ",spray.wake_count)
	g.reflect()

# Fixed viewpoints for a like-for-like comparison, then live first-person fire.
func flight_reel(g,n):
	var p=g.player
	if n==1:
		g.overlay.hide()
		p.position=Vector3(0.,.04,10.4)
		p.switch_to(2)
		p.hide()
	if n<=48:
		var i=int((n-1)/16)
		g.camera.position=[Vector3(-1.35,1.34,11.3),Vector3(-3.43,1.5,-8.6),Vector3(2.94,1.47,6.18)][i]
		g.camera.look_at([Vector3(.32,2.1,-13.),Vector3(1.,2.52,12.),Vector3(-4.3,1.91,-8.5)][i])
		g.camera.fov=61.
		g.reflect()
		return
	if n==49:
		p.show()
		p.always_on=true
		p.position=Vector3(1.37,.04,9.84)
		p.yaw=-.48 if g.layout==0 else -.54
		p.pitch=-.012
	if n in [66,88,111,135,156]:
		p.queued_fire=true
	if n==188: p.always_on=false
	if n>=200:
		p.hide()
		var t=smoothstep(.0,1.,float(n-200)/125.)
		g.camera.position=Vector3(-1.06+2.5*t,1.17+.28*t,10.22-7.9*t)
		g.camera.look_at(Vector3(-.15,2.85,-12.))
		g.camera.fov=65.
		g.reflect()
	if n==330: g.shutdown()

func clear_paths(f):
	for s in f.shots: f.dispose(s)
	f.shots.clear()

# Step the flight clock directly so the checks are independent of render FPS.
func flight_test(g,n):
	var p=g.player
	var f=g.field
	var h=g.hall
	if n==1:
		g.set_physics_process(false)
		p.position=Vector3(0.,.04,7.44)
		p.slow=true
	if n>=2 and n<2+p.NAMES.size():
		var slot=n-2
		if slot==p.NOVA: return # Nova has its own throwing animation.
		p.switch_to(slot)
		p.swap=0.
		p.shots=0
		var ok=true
		for sight in [0.,1.]:
			if slot==p.DORN:
				# Independent views of a loaded single-shot prop. Reload
				# timing and empty poses are covered by tests/abilities.gd.
				p.reload_time=0.
				p.ammo[slot]=p.CAP[slot]
			p.aim=sight
			p.lean=-.6 if sight>0. else .37
			p.yaw=-.14+sight*.18
			p.pitch=.035
			for i in p.hands.size():
				var hand=p.hands[i]
				p.camera_step(.011)
				var eye=g.camera.global_position
				var target=f.view_point(g.camera)
				p.fire()
				var tip=hand.light.global_position
				var count=10 if slot in [5,10] else 1
				ok=ok and f.shots.size()==count and eye.distance_to(tip)>.18
				ok=ok and p.plume.pool.any(func(a):return a.node.visible and a.origin.distance_to(tip)<.00001 and a.travel.length()>.05)
				ok=ok and hand.light.visible and p.flash.global_position.distance_to(tip)<.08
				ok=ok and p.hands.filter(func(a):return a.light.visible).size()==1
				ok=ok and f.shots.all(func(a):return a.start.distance_to(tip)<.00001)
				var shot=f.shots.front()
				ok=ok and shot.v.dot(tip.direction_to(target))>.999999
				f.update(.002,.002/p.SLOW_RATE)
				if slot==p.DORN:
					var point=shot.body.transform*(Vector3.UP*f.stakes.LENGTH*.5)
					ok=ok and absf(shot.distance-.147)<.00001 and point.distance_to(shot.p)<.00001
				else:
					ok=ok and absf(shot.distance-.1512)<.00001 and shot.body.position.distance_to(shot.p)<.00001
				var line=shot.trail.transform
				ok=ok and (line.origin-line.basis.y*.5).distance_to(tip)<.00001
				ok=ok and (line.origin+line.basis.y*.5).distance_to(shot.p)<.00001
				clear_paths(f)
		check(ok,"socket, vapor, side, aim and trail endpoints / "+p.NAMES[slot])
		return
	if n!=19: return
	var eye=g.camera.global_position
	f.launch(eye,Vector3.FORWARD,1.)
	f.update(.01,.01)
	check(absf(f.shots.front().distance-.04788)<.00001,"simultaneous press uses the slowed first tick")
	clear_paths(f)
	var start=eye+Vector3.FORWARD*5.
	f.launch(start,Vector3.BACK,1.,true)
	f.update(.01,.01/p.SLOW_RATE)
	check(absf(f.shots.front().distance-.49)<.00001,"incoming speed times 1.4")
	f.switch(true)
	f.update(.001,.01)
	check(absf(f.shots.front().distance-.721)<.00001,"field approach speed times 1.4")
	f.update(.01,.19)
	var fixed=f.held.front().p
	f.update(.01,.2)
	check(f.held.size()==1 and fixed==f.held.front().p,"no speed applied to held objects")
	f.switch(false)
	f.update(.01,.01/p.SLOW_RATE)
	check(f.shots.front().start==fixed and absf(f.shots.front().distance-.896)<.00001,"released paths keep their origin and gain 40 percent")
	p.slow=false
	f.update(.01,.01)
	check(f.shots.is_empty(),"no lingering path at normal speed")
	p.switch_to(10)
	p.swap=0.
	p.lean=0.
	p.aim=0.
	p.yaw=0.
	p.pitch=0.
	p.recoil_angle=Vector3.ZERO
	p.recoil_rate=Vector3.ZERO
	p.impulse=Vector3.ZERO
	p.position=Vector3(5.52,.04,3.54) if g.layout==0 else Vector3(4.8,.04,4.14)
	p.camera_step(.01)
	p.slow=true
	var face=f.view_point(g.camera)
	var before=f.contacts
	p.fire()
	check(p.hands[0].light.global_position.z<face.z and f.shots.all(func(s):return s.start.z>face.z and s.v.z<0.),"close cover clamps all origins in front of the surface")
	f.update(.004,.004/p.SLOW_RATE)
	check(f.contacts>before,"close surface actually receives contact")
	clear_paths(f)
	p.slow=false
	before=f.contacts
	p.switch_to(0)
	p.swap=0.
	p.camera_step(.01)
	p.fire()
	check(f.contacts>before and f.shots.is_empty(),"ordinary fire is immediate")
	check(h.transoms.size()==2 and h.transoms.all(func(b):return b.visible and b.shadow_enabled and b.light_projector!=null),"two masked shadowed sources")
	h.set_quality(1)
	check(h.transoms.all(func(b):return not b.visible),"no unshadowed beams at reduced quality")
	h.set_quality(3)
	var beam=h.transoms.front()
	var section=h.sections[beam.get_parent().get_meta("section")]
	check(beam.visible and beam.shadow_enabled and section.kind=="light","beam follows the fixture on quality changes")
	h.hit(section.id,section.p,Vector3.DOWN,1.54)
	h.set_quality(2)
	check(not beam.visible and beam.light_energy==0. and h.transoms.back().visible,"broken glass extinguishes only its own beam")
	print("RESULT ",active_checks," checks, ",fails," failures")
	g.exit_code=1 if fails else 0
	g.shutdown()

# Matched staging for inspecting the first frames and a visible background.
func response_reel(g,n):
	var p=g.player
	var segment=0 if n<136 else 1 if n<259 else 2
	var frame=n-[0,135,258][segment]
	var pillar=Vector3(3.77,.018,2.4) if g.layout==0 else Vector3(3.25,.018,3.2)
	var mark=[Vector3(8.42,.018,1.98),pillar,Vector3(-.26,.018,6.35)][segment]
	var axis=Vector3.RIGHT if segment<2 else Vector3.FORWARD
	var side=axis.cross(Vector3.UP)
	if n==1:
		g.overlay.hide()
		p.hide()
	if frame==1:
		p.position=mark-axis*2.85
		leader=g.spawn([0,1,1][segment],mark)
		leader.rotation.y=PI*.5 if segment<2 else PI
		leader.cooldown=20.
		leader.speed=0.
	if frame==11 and segment<2: p.always_on=true
	if frame==[77,70,55][segment]: p.always_on=false
	if frame==24:
		var bone=["UpperArmR","Chest","ThighL"][segment]
		var rig=leader.rig
		var pose=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id[bone])
		var at=pose*([Vector3(0,-.076,0),Vector3(.028,.116,0),Vector3(0,-.15,0)][segment])
		var hit={"distance":2.,"collider":null}
		leader.silhouette.cast(leader,at-axis*1.35,axis,hit)
		if hit.collider:
			leader.impact(hit.position,axis,[1.54,3.8,1.54][segment],hit.zone,hit.bone)
			print("Response ",segment," ",hit.bone," ",hit.position," walls ",g.effects.contacts.walls)
	var wide=smoothstep(69.,115.,float(frame)) if segment<2 else smoothstep(25.,63.,float(frame))
	g.camera.position=mark-axis*(1.85+wide*.67)+side*(1.03+wide*.71)+Vector3.UP*(1.47-.43*wide)
	g.camera.look_at(mark+axis*.38+Vector3.UP*([1.27,1.12,.88][segment]-.45*wide))
	g.camera.fov=52.
	if segment==0:
		g.camera.position=mark-axis*1.69+side*(1.12+.32*wide)+Vector3.UP*(1.46-.49*wide)
		g.camera.look_at(mark+axis*.42+Vector3.UP*(1.27-.44*wide))
		g.camera.fov=52.+wide*15.
	g.reflect()
	if n==333 or (n==107 and "--short" in OS.get_cmdline_user_args()): g.shutdown()

func response_test(g,n):
	var fx=g.effects
	var c=fx.contacts
	var r=c.response
	match n:
		1:
			g.player.position=Vector3(0.,.04,9.23)
			var p=Vector3(8.17,1.36,2.1)
			var wall=g.ray(p,p+Vector3.RIGHT*2.,1)
			c.apply(fx,p,Vector3.RIGHT,1.54,true)
			var fresh=fx.marks.front()
			var near_width=r.last_width
			check(r.wall_hits==1 and r.satellites>=4 and near_width>1.7,"wide clustered human print on side wall")
			check(fresh is Decal and fresh.get_parent()==wall.collider and absf(fresh.to_local(wall.position+.071*wall.normal).y)<fresh.size.y*.32,"visible face of raised cladding within decal")
			check(r.active.size()==1 and r.active[0].nodes[0].position==p and r.active[0].nodes[1].multimesh.instance_count==112,"mist and individual droplets start on the contact")
			var mist=r.active.front().nodes[0]
			check(mist.global_basis.z.dot(Vector3.RIGHT)>.999 and mist.get_instance_shader_parameter("reach")<p.distance_to(wall.position),"oriented volume bounded by nearby surface")
			c.apply(fx,p-Vector3.RIGHT*.61,Vector3.RIGHT,1.54,true)
			check(r.last_width<near_width,"weaker mark with increased gap")
			var total=r.wall_hits
			c.apply(fx,Vector3(0.,1.4,6.1),Vector3.FORWARD,1.54,true)
			check(r.wall_hits==total and r.active.size()==3,"airborne feedback but no phantom background in open space")
			c.apply(fx,p,Vector3.RIGHT,1.54,true,true)
			c.apply(fx,p,Vector3.RIGHT,1.54,false)
			check(r.wall_hits==total and r.active.size()==3 and fx.smoke.size()>=4,"creature and reduced effects stay on the original path")
			for i in 23: r.burst(fx,p,Vector3.RIGHT,.32,.5)
			check(r.active.size()==r.LIMIT[g.quality] and r.idle.is_empty(),"bounded simultaneous volumes")
			r.tick(.57)
			check(r.active.is_empty() and r.idle.all(func(item):return not item.nodes[1].visible and not item.nodes[0].visible),"mist expires independently of permanent prints")
			var reuse=r.idle.back()
			r.burst(fx,p,Vector3.UP,.51,.55)
			check(r.active.front()==reuse and reuse.age==0. and reuse.nodes[0].basis.is_finite(),"reuse and vertical burst orientation")
			var glass=g.hall.sections.values().filter(func(s):return s.has("pane"))[0]
			var normal=glass.body.basis.z
			var start=glass.p+normal*.09
			c.apply(fx,start,-normal,1.54,true)
			check(glass.has("stains") and glass.stains[0][4] and glass.stains[0][0].get_parent()==glass.body,"directional pattern clipped to a real pane")
			flags.old=mist
			g.start()
		4:
			check(not is_instance_valid(flags.old) and r.active.is_empty(),"round reset clears volume pool")
			g.player.position=Vector3(0.,.02,8.52)
			var pos=Vector3(3.77,.018,2.4) if g.layout==0 else Vector3(3.25,.018,3.2)
			leader=g.spawn(1,pos)
			leader.rotation.y=PI*.5
			leader.cooldown=25.
			leader.speed=0.
			var shell=leader.rig
			var at=shell.skeleton.global_transform*shell.skeleton.get_bone_global_pose(shell.id.Chest)*Vector3(0.,.08,.105)
			var chest_scale=shell.skeleton.get_bone_pose_scale(shell.id.Chest)
			var head_scale=shell.skeleton.get_bone_pose_scale(shell.id.Head)
			leader.impact(at,Vector3.RIGHT,3.8,"body","Chest")
			print("Handoff scales ",chest_scale," / ",head_scale," -> ",shell.skeleton.get_bone_pose_scale(shell.id.Chest)," / ",shell.skeleton.get_bone_pose_scale(shell.id.Head))
			check(shell.driven_bone=="Chest" and shell.stains.size()==1 and shell.dynamics.size()==17,"transfer to actual tagged body")
			check(shell.joints.KneeR is HingeJoint3D and shell.joints.ElbowL is HingeJoint3D and shell.joints.Chest.swing_span<.22,"constrained elbow, knee and spine")
			check(shell.skeleton.get_bone_pose_scale(shell.id.Chest).is_equal_approx(chest_scale) and shell.skeleton.get_bone_pose_scale(shell.id.Head).is_equal_approx(head_scale),"no artificial chest or head squash")
			var monster=g.spawn(2,Vector3(0.,.03,-4.))
			monster.impact(monster.position+Vector3.UP,Vector3.FORWARD,1.54,"body","Spine")
			check(monster.rig.joints.KneeR is ConeTwistJoint3D and monster.rig.stains.is_empty() and r.active.size()==1,"existing creature rig and cloud intact")
			var side_test=[]
			for side in [-1,1]:
				var a=g.spawn(0,Vector3(side*1.25,.02,3.12))
				var rig=a.rig
				var key="UpperArmL" if side<0 else "UpperArmR"
				var chest=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id.Chest)
				var point=chest.origin+Vector3(.19*side,.06,0.)
				a.impact(point,Vector3.FORWARD,1.54,"arms",key)
				a.ground.stop(a)
				var part=rig.dynamics[key][0]
				var other=rig.dynamics["UpperArmR" if side<0 else "UpperArmL"][0]
				side_test.append(rig.dynamics.Chest[0].angular_velocity.y)
				check(rig.driven_bone==key and part.linear_velocity.z<other.linear_velocity.z-1. and rig.stains.size()==1,"leading limb "+key)
				var previous=part.linear_velocity
				a.impact(point,Vector3.FORWARD,1.54,"arms",key)
				check(part.linear_velocity==previous and rig.stains.size()==1,"grouped contact has only one impulse "+key)
			check(side_test[0]*side_test[1]<0.,"opposite reactions on opposite sides")
		19:
			var rig=leader.rig
			var local=rig.stains.front()
			var at=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(local[0])*local[1]
			var uniform=rig.skin.get_instance_shader_parameter("mark0")
			check(Vector3(uniform.x,uniform.y,uniform.z).distance_to(at)<.004 and uniform.w>.08,"local stain follows moving bone")
		186:
			var rig=leader.rig
			var hip=rig.dynamics.Pelvis[0].position
			var head=rig.dynamics.Head[0].position
			print("Settled response ",hip," ",head)
			check(hip.y<.53 and head.y<.69 and head.distance_to(hip)>.43,"resting pose after a close wall impact")
			check(r.active.is_empty() and c.pools>0 and not fx.marks.is_empty(),"temporary mist clears and settled pools persist")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

# Staged gameplay. No pose overrides during reload or recoil.
func arsenal_reel(g,n):
	var p=g.player
	var x=5.52 if g.layout==0 else 4.8
	var z=2.4 if g.layout==0 else 3.2
	var scenes=[1,44,109,154,232,278,329,386]
	var slots=[6,5,10,p.KURIER,p.TITAN,p.ZYKLON,1,p.NOVA if g.layout else 0]
	var index=scenes.bsearch(n,false)-1
	var local=n-scenes[index]
	if local==0:
		p.position=Vector3(x-.24,.04,z+3.99) if index in [1,3] else Vector3(.1,.04,8.15)
		if index==3: p.position=Vector3(-x+.23,.04,z+4.08)
		p.switch_to(slots[index])
		p.swap=0.
		p.aim=0.
		p.yaw=0.
		p.pitch=-.106 if index in [1,3] else -.045
		if index==2: p.yaw=-atan2(x-.1,8.15-z)
		if index==4: p.yaw=atan2(x+.1,8.15-z)
		if index==5: p.yaw=-.22
		if index==6: p.pitch=-.45
		if index==7: p.pitch=.01
		p.always_on=index==6
		p.camera_step(.011)
	if index==0 and local in [8,36]:
		var aim=InputEventMouseButton.new()
		aim.button_index=MOUSE_BUTTON_RIGHT
		aim.pressed=local==8
		Input.parse_input_event(aim)
	if index==1 and local in [10,15]: p.queued_fire=true
	if index==2 and local==10: p.queued_fire=true
	if index==3:
		if local==1: p.ammo[p.KURIER]=1
		if local==12: p.queued_fire=true
	if index==4 and local in [8,12,16,20,24]: p.queued_fire=true
	if index==5 and local in [8,32]:
		var fire=InputEventMouseButton.new()
		fire.button_index=MOUSE_BUTTON_LEFT
		fire.pressed=local==8
		Input.parse_input_event(fire)
	if index==6 and local in [8,24]: p.queued_fire=true
	if index==7 and local in [6,33]:
		press_test_key(KEY_G,local==6)
		if local==6: p.key(KEY_G)
	if n==455: g.shutdown()

func arsenal_test(g,n):
	var p=g.player
	var f=g.field
	var h=g.hall
	var fx=g.effects
	var center=Vector3(5.52,1.12,2.4) if g.layout==0 else Vector3(4.8,1.12,3.2)
	var entry=center+Vector3(.23,0,2.6)
	var end=entry+Vector3.FORWARD*5.
	match n:
		1:
			check(ProjectSettings.get_setting("application/config/name")=="Uninsurable","game title")
			check(p.equip==0 and p.NAMES[p.equip]=="ARGOS","start with single Argos")
			check(g.records.settings.room==g.ROOMS[g.layout] and not g.records.settings.has("selection"),"remember room and reset equipment")
			p.position=Vector3(0.,.04,8.)
			p.key(KEY_3)
			check(p.equip==1 and p.MODEL[1]==5 and not 1 in p.MODEL,"Aureus on 3, previous model retired")
			p.key(KEY_3)
			check(p.equip==8 and p.hands.size()==2,"Aureus pair")
			p.switch_to(5)
			p.swap=0.
			p.cooldown=0.
		3:
			var hit=g.ray(entry,end,1)
			var section=h.sections[hit.collider.get_meta("section")]
			flags.section=section
			var count=h.structure_model.faces.masonry.released
			f.launch(entry,Vector3.FORWARD,p.POWER[p.KURIER],false,0.,false,"deep")
			var removed=h.structure_model.faces.masonry.released-count
			check(h.corners.tunnels==1 and removed>12,"Kurier opens core, %d cells"%removed)
			check(section.get("section_loss",0.)>.15 and h.sections.has(section.id),"localized structural loss")
			p.queued_fire=true
		5:
			check(p.ammo[5]==1 and p.flash_time>0. and p.plume.pool.size()==1,"first barrel, flash and forward mist")
			check(p.POWER[5]>p.POWER[10] and p.POWER[10]>4.94 and p.KICK[5]>p.KICK[10] and p.KICK[10]>2.03,"both scatter profiles increased, Donner leads")
			var test=g.ray(entry,end,1)
			check(test.is_empty(),"pillar tunnel remains open after collision rebuild "+str(test.get("position","")))
			check(not g.ray(entry+Vector3.UP*.43,end+Vector3.UP*.43,1).is_empty(),"solid section above tunnel")
		18:
			check(p.cooldown<=0.,"second shot available within 156 ms")
			p.queued_fire=true
		20: check(p.ammo[5]==0 and p.reload_time>0.,"second shot begins automatic reload")
		48: check(p.hands[0].part.rotation.x>.7 and p.action.shells[0].position.length()>.1,"hinge open and shells ejected")
		64: check(p.action.glove.visible and not p.hands[0].support.visible and p.action.shells.all(func(a):return a.visible and a.position.length()>.04),"incoming red pair")
		104:
			check(p.ammo[5]==2 and absf(p.hands[0].part.rotation.x)<.001,"closed and ready under one second")
			p.switch_to(p.KURIER)
			p.ammo[p.KURIER]=1
			p.swap=0.
			p.cooldown=0.
			p.queued_fire=true
		123: check(p.action.carrier.position.length()>.07 and p.action.tokens.all(func(a):return not a.visible),"empty carrier ejected")
		157: check(p.action.glove.visible and not p.hands[0].support.visible and p.action.tokens.all(func(a):return a.visible and a.position.y>.1),"five visible rounds approaching from above")
		215:
			check(p.ammo[p.KURIER]==5 and p.action.carrier.transform.is_equal_approx(Transform3D.IDENTITY),"clip seated and count restored")
			var a=g.spawn(1,Vector3(1.,.04,4.2))
			a.impact(a.position+Vector3.UP*1.25,Vector3.FORWARD,p.POWER[p.KURIER],"body","Chest")
			flags.chest=a.rig.dynamics.Chest[0]
			flags.start=flags.chest.position
			p.switch_to(p.ZYKLON)
			p.position=Vector3(0.,.04,8.)
			p.swap=0.
			p.cooldown=0.
			p.yaw=0.
			p.pitch=0.
			p.recoil_angle=Vector3.ZERO
			p.recoil_rate=Vector3.ZERO
			p.impulse=Vector3.ZERO
			flags.rolls=[]
		267:
			var distance=flags.start.z-flags.chest.position.z
			check(distance>2.,"Kurier carries chest %.2f m in 0.58s"%distance)
			check(p.position.z>8.70 and p.position.z<9.0 and p.hands[0].kick==0. and p.recoil_angle==Vector3.ZERO,"Zyklon translates capsule %.2f m, no tilt"%(p.position.z-8.))
			check(flags.rolls.max()>.021 and flags.rolls.min()<-.021,"fast oscillation in both directions")
			check(p.plume.pool.size()<=36 and p.plume.pool.any(func(a):return a.node.visible),"bounded vapor pool active")
			p.switch_to(p.TITAN)
			p.swap=0.
			p.cooldown=0.
			p.queued_fire=true
		270:
			var heavy=g.spawn(1,Vector3(-1.,.04,4.2))
			f.launch(Vector3(-1.,1.24,5.2),Vector3.FORWARD,p.POWER[p.TITAN],false,0.,false,"heavy")
			check(heavy.inactive() and heavy.rig.dynamics.Chest[0].linear_velocity.z< -5.,"Titan transfers momentum to the physics pose")
			var material=h.structure_model.faces
			var before=material.breakouts
			f.launch(entry+Vector3.UP*.95,Vector3.FORWARD,p.POWER[p.TITAN],false,0.,false,"heavy")
			check(material.breakouts>before and material.last_share>.28,"Titan breaks a broad patch of stone")
			check(p.POWER[p.TITAN]>=4.5 and p.KICK[p.TITAN]>.86 and p.recoil_angle.length()>.015,"Titan power and kick")
			f.launch(Vector3(0.,1.4,6.),Vector3(.12,-.8,-1.).normalized(),3.41,false,0.,false,"gold")
			check(f.rebounds==1,"one Aureus reflection even with another wall in range")
		312:
			check(p.plume.pool.all(func(a):return not a.node.visible),"vapor dissipates")
			press_test_key(KEY_G,true)
			p.key(KEY_G)
		362:
			check(p.cooking and p.remaining<1.15 and p.throwing_hand.visible,"hold burns fuse in game time")
			press_test_key(KEY_G,false)
		387:
			check(fx.novas.size()==1 and fx.novas[0][1]-fx.clock<.9,"release preserves elapsed time")
			if not fx.novas.is_empty(): check(fx.novas[0][0].linear_velocity.length()>18.,"long throw")
		467:
			check(fx.blast_count==1 and fx.novas.is_empty(),"cooked Nova detonates once")
			p.switch_to(p.NOVA)
			p.key(KEY_G)
		563:
			check(fx.novas.size()==1 and fx.novas[0][0].position.z<p.position.z-14.,"tap throw travels beyond 14 m")
		631:
			check(fx.blast_count==2,"tap throw ends")
			press_test_key(KEY_G,true)
			p.key(KEY_G)
		787:
			press_test_key(KEY_G,false)
			check(not p.cooking and fx.blast_count==3 and p.reload_time>0.,"automatic late release and refill")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()
	if n>=215 and n<267:
		p.queued_fire=true
		flags.rolls.append(g.camera.rotation.z)

# The old and current runs use the same camera, timing, contacts and rays.
func study_center(g):
	return Vector3(5.52,.8,2.4) if g.layout==0 else Vector3(4.8,.8,3.2)

func start_study(g,center):
	var r=g.ray(center+Vector3.BACK*1.6,center,1)
	var s=g.hall.sections[r.collider.get_meta("section")]
	flags.post=s
	flags.core=s.parts.filter(func(a):return a[0]=="concrete_side")[0]
	flags.tally=0

func sample_study(g,center):
	var at=center+Vector3(.289,.222,0.)
	var r=g.ray(at+Vector3.BACK*1.48,at+Vector3.FORWARD*1.3,1)
	var width=flags.core[2].basis.get_scale().z
	var depth=1. if r.is_empty() else clampf(.5-(r.position.z-center.z)/width,.0,1.)
	var count=flags.core[3].voids.size() if flags.core.size()>3 else 0
	print("CoreStudy contacts=",flags.tally," depth=",snappedf(depth,.001)," cells=",count," intact=",g.hall.sections.has(flags.post.id)," skin=",g.hall.structure_model.faces.cladding_hits)
	return depth

func study_contact(g,center):
	var drift=[Vector2(0,0),Vector2(.035,.021),Vector2(-.04,-.04),Vector2(.041,.019),Vector2(-.034,.03),Vector2(.032,-.027),Vector2(-.026,.018),Vector2.ZERO][flags.tally%8]
	var at=center+Vector3(.289+drift.x,.222+drift.y,1.66)
	g.field.launch(at,Vector3.FORWARD,g.player.POWER[6])
	flags.tally+=1

func core_reel(g,n):
	var center=study_center(g)
	var p=g.player
	if n==1:
		g.overlay.hide()
		p.hide()
		p.position=Vector3(0.,.04,7.)
	if n==7: start_study(g,center)
	if n>=12 and n<=33 and (n-12)%3==0: study_contact(g,center)
	if n>=14 and n<=35 and (n-14)%3==0: sample_study(g,center)
	var slide=smoothstep(29.,97.,float(n))
	g.camera.position=center+Vector3(.91-slide*.97,.46+.17*slide,2.83-slide*.56)
	g.camera.look_at(center+Vector3(.16,.18,.52))
	g.camera.fov=52.
	g.reflect()
	if n==102: g.shutdown()

func core_test(g,n):
	var center=study_center(g)
	if n==1: g.player.position=Vector3(0.,.04,7.)
	if n==7: start_study(g,center)
	if n>=12 and n<=33 and (n-12)%3==0: study_contact(g,center)
	if n>=14 and n<=35 and (n-14)%3==0:
		var depth=sample_study(g,center)
		if n==35:
			check(depth>=.4,"visible core cavity")
			check(g.hall.sections.has(flags.post.id) and not flags.post.get("severed",false),"localized cavity, support retained")
			print("Section remaining ",flags.post.integrity)
	if n==20:
		check(g.hall.structure_model.faces.cladding_hits==3,"outer facing retains its original three initial contacts")
	if n>=36 and n<=51 and n%3==0: study_contact(g,center)
	if n>=38 and n<=53 and (n-38)%3==0: sample_study(g,center)
	if n==55:
		var at=center+Vector3(.289,.222,0.)
		var d=Vector3.BACK*1.35
		check(g.ray(at+d,at-d,1).is_empty() and g.ray(at-d,at+d,1).is_empty(),"clear through both sides of the damaged shaft")
		check(g.hall.sections.has(flags.post.id),"a perforation alone does not fell a column")
		check_skims(g)
	var second=center+Vector3(-.26,.32,0.)
	if n>=60 and n<=78 and n%3==0:
		g.field.launch(second+Vector3.BACK*1.66,Vector3.FORWARD,g.player.POWER[7],false,0.,false,"cleave")
	if n==82:
		var d=Vector3.BACK*1.35
		check(g.ray(second+d,second-d,1).is_empty() and g.ray(second-d,second+d,1).is_empty(),"second window with Adler")
		check(g.hall.sections.has(flags.post.id),"pier still standing after two passages")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()

func check_skims(g):
	var f=g.field
	var sample={"style":"","hostile":false,"primary":true,"sent":false,"v":Vector3(0.,-.28,-1.).normalized()}
	var shallow=sample.v
	var first=f.gap.duplicate()
	for i in 200:
		sample.v=Vector3.DOWN
		f.can_rebound(sample,"pillar",Vector3.UP)
		sample.v=shallow
		f.can_rebound(sample,"glass",Vector3.UP)
		sample.primary=false
		f.can_rebound(sample,"floor",Vector3.UP)
		sample.primary=true
		sample.sent=true
		f.can_rebound(sample,"floor",Vector3.UP)
		sample.sent=false
	check(f.gap==first,"no tickets on steep, glass, secondary or returned contacts")
	var last=0
	var count=0
	var ok=true
	for i in range(1,10001):
		if f.can_rebound(sample,"floor",Vector3.UP):
			ok=ok and i-last>=5 and i-last<=10
			last=i
			count+=1
	check(ok and count>=1200 and count<=1460,"bounded variable spacing: %d / 10000"%count)
	check(f.gap[1]==first[1],"independent streams")
	f.gap[0]=1
	sample.style="gold"
	sample.v=Vector3.DOWN
	check(f.can_rebound(sample,"pillar",Vector3.UP) and f.gap[0]==1,"Aureus still independent")
	sample.v=shallow
	for style in ["skim","reflected","fine"]:
		sample.style=style
		check(not f.can_rebound(sample,"wall",Vector3.UP),style+" cannot chain")
	var skims=f.skims
	f.launch(Vector3(-.39,1.,7.),shallow,2.1)
	check(f.skims==skims+1 and f.shots.is_empty(),"normal time resolves in the same frame")
	var left=f.gap[0]
	f.launch(Vector3(.61,1.,6.),Vector3.DOWN,2.1)
	check(f.gap[0]==left and f.skims==skims+1,"steep contact stays on the surface")
	g.player.slow=true
	f.gap[0]=1
	f.launch(Vector3(.44,1.,5.),shallow,2.1)
	var s=f.shots.front()
	var result=f.advance(s,4.)
	check(result=="air" and s.style=="skim" and s.v.y>0. and s.leg>0. and s.leg<s.distance,"continuous reflected travel in slow motion")
	if s.has("leg"):
		var length=s.distance-s.leg
		f.display(s,s.p,s.v,length)
		var t=s.trail.transform
		check(absf(t.basis.y.length()-length)<.001 and t.basis.y.normalized().dot(s.v)>.999,"trail starts on outgoing segment")
		f.advance(s,f.RANGE)
		check(f.skims==skims+2,"at most one skip on each path")
	clear_paths(f)
	g.player.slow=false
	check(g.sound.clips.has("skim"),"short spatial cue available")

func skim_reel(g,n):
	var p=g.player
	if n==1:
		g.overlay.hide()
		p.hide()
		p.position=Vector3(-2.,.04,7.)
		p.always_on=true
	if n==10:
		# Pick a qualifying event for the comparison, never force a
		# direction change or a graphical substitute for the live path.
		g.field.gap[0]=1
		g.field.launch(Vector3(.44,1.05,8.5),Vector3(.0,-.3,-1.).normalized(),2.1)
	var slide=smoothstep(10.,79.,float(n))
	g.camera.position=Vector3(3.21-.48*slide,1.07,5.63-.72*slide)
	g.camera.look_at(Vector3(.44,.45,6.45-slide*3.47))
	g.camera.fov=49.
	g.reflect()
	if n==90:
		print("Reflection ",g.field.skims)
		g.shutdown()

# Exercise the same mouse state used in play. The test runner suppresses
# _input, so supply the press edge as well as the continuously polled state.
func feel_mouse(p,pressed):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	Input.parse_input_event(e)
	if pressed: p.queued_fire=true

func feel_start(p,slot):
	p.switch_to(slot)
	p.swap=0.
	p.cooldown=0.
	p.recoil_angle=Vector3.ZERO
	p.recoil_rate=Vector3.ZERO
	p.impulse=Vector3.ZERO
	p.position=Vector3(.1,.04,8.)
	p.velocity=Vector3.ZERO
	p.pitch=.035
	p.yaw=.0
	p.camera_step(.011)

func feel_reel(g,n):
	# A 60 fps staged sequence. Keep the HUD and normal physics active.
	var p=g.player
	if n==1:
		feel_start(p,p.DONNER)
		g.cue_time=0.
		g.say("HUD_HOLD",1.58)
	if n==20: feel_mouse(p,true)
	if n==58: feel_mouse(p,false)
	if n==122: g.say("DEMO_DOUBLE",1.03)
	if n in [134,145]: feel_mouse(p,true)
	if n in [137,148]: feel_mouse(p,false)
	if n==206:
		feel_start(p,p.KOBALT)
		p.yaw=-.14
	if n in [221,264]: p.queued_fire=true
	if n==302:
		feel_start(p,p.TITAN)
		p.yaw=.135
	if n==316 or n==423: feel_mouse(p,true)
	if n==374 or n==496: feel_mouse(p,false)
	if n==405:
		feel_start(p,p.ZYKLON)
		p.yaw=-.074
	if n==529: g.shutdown()

func feel_test(g,n):
	var p=g.player
	match n:
		1:
			feel_start(p,p.DONNER)
			flags.start_count=p.shots
		4: feel_mouse(p,true)
		5:
			check(p.shots==flags.start_count+1,"Donner starts immediately")
			flags.first=n
		31: feel_mouse(p,false)
		55:
			check(p.ammo[p.DONNER]==1 and p.reload_time<=0.,"300 ms hold and release keeps the second round")
			feel_mouse(p,true)
		56:
			check(p.ammo[p.DONNER]==0,"new click fires immediately after release")
			feel_mouse(p,false)
		145:
			check(p.ammo[p.DONNER]==2,"automatic refill after a click pair")
			feel_mouse(p,true)
		146: flags.first=n
		190: check(p.ammo[p.DONNER]==1,"continuous press still has one at 489 ms")
		191:
			check(p.ammo[p.DONNER]==0 and n-flags.first==45,"held second shot at 500 ms")
			feel_mouse(p,false)
		282: feel_mouse(p,true)
		284: feel_mouse(p,false)
		289: feel_mouse(p,true)
		291: feel_mouse(p,false)
		294: check(p.ammo[p.DONNER]==1,"second tap waits for short cadence")
		297: check(p.ammo[p.DONNER]==0,"buffered double click fires within 156 ms")
		389:
			p.always_on=true
		400: feel_mouse(p,true)
		445: check(p.slow and p.ammo[p.DONNER]==1,"hold threshold in real time even in slow motion")
		446:
			check(p.ammo[p.DONNER]==0,"real half-second in slow motion")
			feel_mouse(p,false)
			p.always_on=false
		532:
			g.set_physics_process(false)
			var strongest=[]
			for slot in [p.DONNER,p.KOBALT,p.TITAN,p.ZYKLON]:
				feel_start(p,slot)
				p.slow=true
				p.fire()
				var high=.0
				var low=.0
				for i in 30:
					p.vibration_phase+=TAU*32./90.
					p.shake_life=maxf(0.,p.shake_life-1./90.)
					p.camera_step(1./90.)
					var roll=g.camera.rotation.z-p.recoil_angle.z
					# Account for the older hand impulse separately.
					roll-=p.impulse.z*exp(12.6/90.)
					high=maxf(high,roll)
					low=minf(low,roll)
				strongest.append(high-low)
				check(high>.006 and low<-.006 and p.shake_life==0.,"alternating camera motion and decay / "+p.NAMES[slot])
				clear_paths(g.field)
			print("Shake ranges ",strongest)
			check(strongest[0]>strongest[1] and strongest[1]>strongest[2] and strongest[3]>.038,"Donner strongest, stronger rotor vibration")
			g.shake=0.
			feel_start(p,p.ZYKLON)
			p.fire()
			p.camera_step(.01)
			check(p.back_pressure>0. and absf(g.camera.rotation.z)<.00001,"zero camera shake preserves physical movement")
			clear_paths(g.field)
			for i in p.NAMES.size():
				if i==p.NOVA: continue
				feel_start(p,i)
				var ok=true
				for aim in [0.,1.]:
					p.aim=aim
					for j in p.hands.size():
						p.plume.advance(1.)
						p.ammo[i]=p.CAP[i]
						p.shots=j
						p.camera_step(.011)
						p.fire()
						var tip=p.hands[j].light
						var jets=p.plume.pool.filter(func(a):return a.node.visible)
						var outer=i==p.TITAN and aim==0.
						ok=ok and jets.size()==(2 if outer else 1)
						for jet in jets:
							var dir=jet.travel.normalized()
							var axial=dir.dot(tip.global_basis.z.normalized())
							ok=ok and jet.width<=.155 and jet.span<.30
							if axial<.999:
								ok=ok and outer and axial>.65 and dir.dot(g.camera.global_basis.x)>.25
							if aim>0.: ok=ok and jet.width<.10
						clear_paths(g.field)
				check(ok,"narrow forward mist, only outward vent / "+p.NAMES[i])
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

func fixture_near(h,kind,finish,where):
	var found
	var best=INF
	for s in h.sections.values():
		if s.kind!="light" or s.cover!=finish or h.sections[s.mount].kind!=kind: continue
		var distance=s.p.distance_squared_to(where)
		if distance<best:
			best=distance
			found=s
	return found

func fixture_wall(g,where):
	return fixture_near(g.hall,"bay","frost" if g.layout==0 else "lamp",where)

func fixture_hit_back(h,s,whole):
	var host=h.sections[s.mount]
	for index in host.get("anchors",{}):
		for a in host.anchors[index]:
			if a[0]!=s.id: continue
			var tr=host.parts[index][2]
			var n=tr.basis.z.normalized()
			var point=tr*Vector3(a[1].x-.5,a[1].y-.5,.5)
			if whole:
				# Release the plate from the opposite corner, away from the socket.
				point=tr*Vector3(-.32 if a[1].x>.5 else .32,-.32,.5)
				for k in 3:
					h.structure_model.faces.strike(h,host,point,n,2.7,false,"deep",index)
					if host.parts[index][3].loose: break
			else:
				h.structure_model.faces.strike(h,host,point,n,1.36,false,"lamp",index)
			return host.parts[index][3]
	return null

func fixture_test(g,n):
	var h=g.hall
	var fx=g.effects
	var lamp=h.pendant
	match n:
		1:
			g.player.position=Vector3(0.,.04,7.)
			check(fx.arc_mesh.visible_instance_count>=400,"denser spark batch even on lowest preset")
			var unbound={}
			for s in h.sections.values():
				if s.kind!="light" or s.has("support_count"): continue
				var name=h.sections[s.mount].kind+"/"+s.cover
				unbound[name]=unbound.get(name,0)+1
			print("Fixtures without stone anchors ",unbound)
			check(unbound.keys().all(func(k):return k.get_slice("/",0) in ["desk","frame","lift","glass"]),"all emitters on clad walls, pillars and roofs have panel anchors")
		6:
			var s=fixture_wall(g,Vector3(9.,5.,1.6))
			var host=h.sections[s.mount]
			var other=fixture_wall(g,Vector3(9.,5.,-6.4))
			var before=h.fittings.dark
			var tile=fixture_hit_back(h,s,false)
			check(tile!=null and not tile.loose and not h.sections.has(s.id) and h.sections.has(host.id),"hole directly under fitting cuts power before facing falls")
			check(h.fittings.dark==before+1 and h.sections.has(other.id),"adjacent bay remains lit")
			var tile2=fixture_hit_back(h,other,true)
			check(tile2!=null and tile2.loose and not h.sections.has(other.id) and h.sections.has(other.mount),"panel loss releases its own light")
		9:
			var s=fixture_near(h,"roof","frost" if g.layout==0 else "opal",Vector3(1.,8.,8.))
			var other=fixture_near(h,"roof",s.cover,Vector3(-1.,8.,8.))
			var deck=h.sections[s.mount]
			for id in h.dependents[deck.id]:
				var tile=h.sections[id]
				if tile.kind!="ceiling" or not tile.has("anchors"): continue
				h.remove_section(id,tile.p,Vector3.DOWN,false)
				break
			check(not h.sections.has(s.id) and h.sections.has(other.id) and h.sections.has(deck.id),"local ceiling panel loss without failure of deck or adjacent lamp")
			var f=fixture_wall(g,Vector3(-9.,5.,1.6))
			if g.layout==0:
				check(f.has("casing") and f.casing.size()==5 and fx.fragments.any(func(b):return b.has_meta("trim")),"wall light housing falls with diffuser")
				f=fixture_near(h,"roof","frost",Vector3(1.,8.,12.))
			var metal=h.fittings.metal_near(h,h.sections[f.mount],f.p)
			if metal==null:
				metal=h.fittings.metal_near(h,h.sections[f.mount],f.p+Vector3.BACK*1.14)
			check(metal!=null,"short arc finds a local conductor")
			check(h.fittings.metal_near(h,h.sections[f.mount],Vector3.ZERO)==null,"no distant conductor")
			var old=fx.beams.size()
			fx.bridge(Vector3.UP,Vector3.ZERO)
			check(fx.beams.size()==old,"no ground bolt")
			fx.bridge(Vector3.UP,Vector3.UP+Vector3.RIGHT*.5)
			check(fx.beams.size()==old+5,"short segmented arc")
		20:
			check(fx.beams.is_empty(),"arc expires")
			if g.layout==0: return
			var desk=fixture_near(h,"desk","opal",Vector3(3.,1.,13.))
			var before=fx.arcs.size()
			h.hit(desk.id,desk.p,Vector3.BACK,.3)
			check(not h.sections.has(desk.id) and fx.arcs.size()==before+1,"desk lamp breaks on first contact with sparks")
			var opposite=fixture_near(h,"desk","opal",desk.p)
			h.remove_section(desk.mount,desk.p,Vector3.UP,false)
			check(not h.sections.has(opposite.id),"no floating desk lamp")
			var ring=h.sections[lamp.rings[0][9][0]]
			h.hit(ring.id,ring.p,Vector3.BACK,.2)
			check(not h.sections.has(ring.id) and lamp.active and not lamp.detached,"local damage triggers swing only")
		49:
			if g.layout==0: return
			var hub=h.sections[lamp.hanger]
			check(hub.get("support_count",0)==4,"central shoe rests on four panels")
			var result=g.ray(Vector3(0.,1.65,7.2),hub.p,1|32)
			check(not result.is_empty() and result.collider==hub.body,"hub reachable from atrium floor")
			if "--backing" in OS.get_cmdline_user_args():
				for tile in h.sections.values():
					if tile.kind=="ceiling" and tile.has("anchors") and tile.p.distance_to(hub.p)<1.36:
						h.remove_section(tile.id,tile.p,Vector3.DOWN,false)
						break
			elif not result.is_empty() and result.collider==hub.body:
				h.surface_hit(result,1.,false,"",Vector3.UP)
			else: h.hit(hub.id,hub.p,Vector3.DOWN,1.)
			check(lamp.detached and is_instance_valid(lamp.falling) and not lamp.active,"suspension failure releases live assembly")
			check(h.sections.values().all(func(s):return s.kind not in ["halo","hanger"]),"no static ghost segments")
			check(lamp.falling.get_child_count()==68,"only surviving segments plus mesh transferred")
		90:
			if g.layout==1:
				check(is_instance_valid(lamp.falling) and lamp.falling.position.y<4.6 and lamp.falling.position.y>2.65,"actual fall under gravity")
		224:
			if g.layout==1:
				print("Fixtures impact ",lamp.landing," arcs ",lamp.remnants.size())
				check(lamp.landing!=null and lamp.landing.y<.3 and lamp.remnants.size()==8,"physical floor contact breaks assembly into curved metal pieces")
		395:
			if g.layout==1:
				var count=lamp.remnants.filter(func(b):return is_instance_valid(b) and b.position.y<.8 and b.position.y>-.1).size()
				check(count>=6,"curved metal remains on floor: %s"%count)
			check(fx.arcs.is_empty(),"spark showers and flare lights expire")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

func fixture_reel(g,n):
	var h=g.hall
	if n==1:
		g.overlay.hide()
		g.player.hide()
		g.player.position=Vector3(0.,.04,11.)
		flags.lamp=fixture_wall(g,Vector3(9.,5.,1.6)) if g.layout==0 else fixture_near(h,"desk","opal",Vector3(3.,2.,13.))
	var source=flags.lamp.p
	if n==19:
		if g.layout==0: fixture_hit_back(h,flags.lamp,true)
		else: h.hit(flags.lamp.id,source,Vector3.BACK,1.)
	if g.layout==0:
		g.camera.position=source+Vector3(-2.19,-.82,-.79)
		g.camera.look_at(source-Vector3.UP*.49)
		g.camera.fov=52.
	elif n<68:
		g.camera.position=source+Vector3(1.42,-.19,2.9)
		g.camera.look_at(source-Vector3.UP*.38)
		g.camera.fov=51.
	else:
		if n==90:
			var hub=h.sections[h.pendant.hanger]
			h.hit(hub.id,hub.p,Vector3.DOWN,1.)
		var pan=smoothstep(95.,130.,float(n))
		g.camera.position=Vector3(0.,2.05,9.-pan*2.)
		g.camera.look_at(Vector3(0.,5.42-4.9*pan,0.))
		g.camera.fov=50.
	g.reflect()
	if n==(90 if g.layout==0 else 195): g.shutdown()

func bath_reel(g,n):
	var h=g.hall
	if n==1:
		g.overlay.hide()
		g.player.hide()
		g.player.position=Vector3(0.,.04,15.3)
	var eye=Vector3(.1,1.42,16.75-.039*n)
	var target=Vector3(0.,2.15,0.)
	g.camera.fov=57.
	if n>=49:
		eye=Vector3(2.55,.88,10.-(n-49)*.026)
		target=Vector3(-1.3,1.39,-2.)
		if n in [55,60,65,68,71]:
			var p=Vector3(-.84+(n-55)*.101,-.4,4.4+sin(n))
			g.field.launch(eye,(p-eye).normalized(),2.4)
	if n>=94:
		eye=Vector3(3.82,1.4,5.1-(n-94)*.018)
		target=Vector3(.1,1.07,0.)
		if n==99: g.effects.detonate(Vector3(0.,.13,0.))
	if n>=140:
		eye=Vector3(-2.39,1.03,10.)
		var pan=smoothstep(150.,191.,float(n))
		target=Vector3(0.,7.53-7.*pan,4.8)
		if n==147:
			var id=h.spa.ribs[4][10]
			if h.sections.has(id):
				var s=h.sections[id]
				h.hit(id,s.p-Vector3.UP*.34,Vector3.DOWN,6.,false,"deep")
	if n>=208:
		eye=Vector3(.34,.89,-5.7)
		target=Vector3(-3.23,.94,-9.6)
		if n==250:
			for id in h.spa.water.bulbs:
				var bulb=h.spa.water.bulbs[id]
				if bulb.x<0. and bulb.z< -7.: h.hit(id,bulb,Vector3.RIGHT,1.)
	g.camera.position=eye
	g.camera.look_at(target)
	g.reflect()
	if n==312: g.shutdown()

# Exercise through gameplay entry points so the test also covers packaging.
func bath_test(g,n):
	var h=g.hall
	var p=g.player
	var w=h.spa.water if h.spa else null
	match n:
		1:
			check(h.layout==2 and h.spa!=null and w.lamp_total==8,"eight underwater lights")
			check(h.spa.ribs.size()==7 and h.spa.crowns.size()==168 and h.encounters.posts.size()==14,"vault, ribs and full pier rows")
			check(h.batches.water.instance_count==76 and h.floor_ids.size()==288,"76 individually supported water tiles")
			check(["wade","splash","surge"].all(func(k):return g.sound.clips.has(k) and g.sound.clips[k].get_length()>.35),"three pool sounds loaded")
			check(h.doors.size()==4 and p.position.z>12.8,"dry entry and exit")
			p.position=Vector3(2.4,.02,13.55)
			press_test_key(KEY_W,true)
		43:
			check(p.position.y<-.28 and p.is_on_floor(),"walk down into the basin")
			press_test_key(KEY_W,false)
			press_test_key(KEY_S,true)
		92:
			press_test_key(KEY_S,false)
			print("Spa walk ",p.position," ",w.counts)
			check(p.position.y>-.025 and p.position.z>12.8 and p.is_on_floor(),"step back out over the lip")
			check(w.counts.step>0,"player wakes")
			g.field.launch(Vector3(1.,1.,14.),Vector3.DOWN,1.3)
			check(w.counts.entry==0,"dry floor has no splashes")
			g.field.launch(Vector3(.5,1.4,6.6),Vector3.DOWN,1.3)
			check(w.counts.entry==1 and w.waves[-1].w>.34 and w.bursts.size()>0,"field contact creates a ripple and spray")
			p.always_on=true
			flags.clock=w.clock
		111:
			check(w.clock>flags.clock and w.clock-flags.clock<.09,"ripples use simulation time")
			p.always_on=false
			g.photo.begin()
			check(g.get_tree().paused and g.state=="photo","photo pauses spa")
			g.photo.finish()
		119:
			var bulb=h.sections[w.bulbs.keys()[0]]
			h.hit(bulb.id,bulb.p,Vector3.RIGHT,1.)
		123:
			check(w.lamp_total==7 and not w.dirty,"broken underwater emitter drops out of caustics")
			var mask=h.materials.travertine.get_shader_parameter("bank_west")
			check(is_zero_approx(mask.x) and mask.y>0. and mask==w.surface.get_shader_parameter("bank_west"),"water and stone share the damaged west bank")
			var bulb=h.sections[w.bulbs.keys()[1]]
			var host=h.sections[bulb.mount]
			h.hit(host.id,host.p+Vector3.UP*.165,Vector3.UP,1.7,false,"crush")
		128:
			check(w.lamp_total==6,"detached rim facing kills its underwater light")
			var id=h.spa.ribs[4][10]
			var s=h.sections[id]
			flags.debris=w.counts.debris
			flags.solid=w.rigid_entries
			h.hit(id,s.p-Vector3.UP*.34,Vector3.DOWN,6.,false,"deep")
			check(not h.sections.has(id) and h.roof_loss>0,"vault block breaks loose")
		311:
			print("Spa drops ",w.counts," bodies ",w.rigid_entries)
			check(w.counts.debris>flags.debris and w.rigid_entries>flags.solid,"falling vault rubble triggers actual entry")
			g.effects.detonate(Vector3(-.6,.24,-5.7))
			check(w.counts.blast>=5 and w.waves.size()<=16 and w.bursts.size()<=20,"blast front and secondary waves with bounded spray")
			var tile=h.floor_below(Vector3(2.,0.,9.2))
			h.remove_section(tile,Vector3(2.,-.3,9.2),Vector3.UP,false)
			check(not w.wet(h,Vector3(2.,0.,9.2)) and h.floor_ids.size()<288,"broken basin floor opens into void")
		317:
			var s=h.sections[h.encounters.posts[3]]
			var before=h.structure_model.faces.cladding_hits
			for i in 2:
				h.hit(s.id,s.p+Vector3(.642,.2,i*.21),Vector3.RIGHT,1.4)
			var core=s.parts[0][3]
			check(h.structure_model.faces.cladding_hits==before and core.natural,"monolithic pier has no slab")
			check(core.voids.size()>=2 and not s.has("cage"),"hewn stone loses cells immediately, no reinforcing grid")
		326:
			var s=h.sections[h.encounters.posts[0]]
			var upper=h.spa.ribs[0][0]
			h.remove_section(s.id,s.p,Vector3.RIGHT,false)
			check(h.pending.has(upper) or not h.sections.has(upper),"rib loses its pier support")
		422:
			check(not h.sections.has(h.spa.ribs[0][0]),"unsupported springing has fallen")
			g.start()
		428:
			check(w.lamp_total==8 and w.counts.blast==0 and h.floor_ids.size()==288 and w.waves.is_empty(),"clean restart with new water")
			g.go_menu()
			g.overlay.command("level+")
			check(g.layout==3 and g.hall.office!=null,"spa to office")
			g.overlay.command("level+")
			for stage in [4,5,6]:
				check(g.layout==stage and g.hall.venue!=null,"next level "+str(stage))
				g.overlay.command("level+")
			check(g.layout==0 and not g.hall.spa,"neon to lobby")
			for stage in [6,5,4]:
				g.overlay.command("level-")
				check(g.layout==stage,"previous level "+str(stage))
			g.overlay.command("level-")
			check(g.layout==3 and g.hall.office!=null,"lobby to office")
			g.overlay.command("level-")
			check(g.layout==2 and g.hall.spa!=null,"office back to spa")
			g.overlay.command("level-")
			check(g.layout==1,"spa to atrium")
			g.overlay.command("level+")
			g.overlay.command("mode2")
			g.start()
		436:
			check(g.hall.spa!=null and g.layout==2 and g.theme==2 and g.enemies.any(func(a):return a.monster),"horde in spa")
			g.go_menu()
			g.overlay.command("mode0")
			g.start()
		443:
			p.position=Vector3(0.,.04,-17.)
			g.call_lift()
			check(g.called and not g.opened and g.lift_time>0.,"call lift in classic")
			g.lift_time=.01
		537:
			check(g.opened and h.open_amount>.78,"door slides open")
			p.position.z=-18.38
		543:
			check(not g.won and g.lift_action()=="","must enter the cabin")
			p.position.z=-20.8
			p.key(KEY_F)
		655:
			check(g.won and h.open_amount==0.,"classic lift exit after closing")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()


func glass_reel(g,n):
	var atrium=g.layout==1
	if n==1:
		g.overlay.hide()
		g.player.hide()
	var point=Vector3(7.,2.11,7.36) if atrium else Vector3(3.48,1.13,15.503)
	var eye=Vector3(4.69+.006*n,1.63,8.52) if atrium else Vector3(2.84+.006*n,1.22,17.42)
	g.camera.position=eye
	g.camera.fov=52.
	g.camera.look_at(point)
	g.reflect()
	if n in [12,22,32,49,60,74,89]:
		var aim=point+Vector3.UP*sin(.41*n)*.31+(Vector3.BACK if atrium else Vector3.RIGHT)*cos(.22*n)*.39
		g.field.launch(eye,eye.direction_to(aim),1.2)
	if n==104:
		print("Glass tour ",g.hall.glazing.punctures," punctures and ",g.hall.glazing.shattered," releases")
		g.shutdown()

func office_reel(g,n):
	var h=g.hall
	if not h.office:
		glass_reel(g,n)
		return
	if n==1:
		g.overlay.hide()
		g.player.hide()
		g.player.position=Vector3(0.,.04,16.9)
	var eye=Vector3(3.38,1.42,15.77-.047*n)
	var target=Vector3(2.24,1.57,1.2)
	g.camera.fov=57.
	if n>=58:
		eye=Vector3(2.77,1.54,13.55-(n-58)*.021)
		target=Vector3(4.91,1.44,10.95)
		if n in [64,69,76,80,89,99,110]:
			var q=Vector3(4.8,1.37+sin(n*.31)*.39,11.44+cos(n*.22)*.86)
			g.field.launch(eye,eye.direction_to(q),1.81)
	if n>=119:
		eye=Vector3(2.97,1.52,15.34-(n-119)*.012)
		target=Vector3(1.05,1.18,12.57)
		if n in [125,132,137,142,147,153,158,166]:
			var q=Vector3(1.14,1.2,12.59)
			if n==125: q=Vector3(1.83,.87,12.78)
			if n in [132,137]: q=Vector3(2.202,1.0,12.73)
			if n>=147: q=Vector3(1.15,.751,12.91)
			g.field.launch(eye,eye.direction_to(q),1.72)
	if n>=183:
		eye=Vector3(-3.45,1.41,9.37-(n-183)*.013)
		target=Vector3(-2.41,3.54-smoothstep(205.,245.,float(n))*2.57,4.85)
		if n==194:
			var id=h.office.roofs[Vector2i(2,7)]
			h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)
	if n>=251:
		eye=Vector3(-2.84,1.28,5.62-(n-251)*.031)
		target=Vector3(1.06,1.39,-2.16)
		if n==267: g.effects.detonate(Vector3(.17,.61,3.21))
	g.camera.position=eye
	g.camera.look_at(target)
	g.reflect()
	if n>=316:
		eye=Vector3(-3.31,1.47,-2.36-(n-316)*.026)
		target=Vector3(1.2,1.29,-7.42)
		g.camera.fov=54.
		g.camera.position=eye
		g.camera.look_at(target)
		g.reflect()
		if n in [346,349,354,360,374,378,383,391,396]:
			var q=Vector3(-1.3,1.21+sin(n*.31)*.34,-6.27+cos(n*.22)*.28)
			g.field.launch(eye,eye.direction_to(q),1.6)
	if n==416:
		print("Office tour ",h.glazing.punctures," punctures ",h.glazing.shattered," releases ",h.office.torn," scraps ",h.office.sparks," outages")
		g.shutdown()

func office_test(g,n):
	var h=g.hall
	var o=h.office
	var p=g.player
	if n in [3,20,37,54,10,27,44,61]:
		layer_case(g,n,o)
		return
	match n:
		1:
			check(g.layout==3 and o and p.position.x>3. and h.doors.size()==4 and h.floor_ids.size()==288,"office playable, lane, lift and deck")
			check(["felt","folio","veneer"].all(func(k):return g.sound.clips.has(k) and g.sound.clips[k].get_length()>.3),"three office sounds loaded")
			check(h.batches.pane.instance_count>90 and h.batches.reeds.instance_count>=20 and h.batches.screen.instance_count==18,"partition, grass and studio batches")
			check(h.encounters.posts.size()==6 and o.roofs.size()==72 and h.fittings.total>=36,"columns, suspended lamps and concrete deck")
			check(h.materials.black.get_shader_parameter("folio") and h.materials.pane.get_shader_parameter("studio"),"map materials active")
		67:
			verify_glass(g)
			var screens=h.sections.values().filter(func(s):return s.get("finish","")=="terminal" and s.p.z>12. and absf(s.p.x)<2.)
			var monitor=screens[0]
			h.hit(monitor.id,monitor.p,Vector3.RIGHT,1.)
			check(not h.sections.has(monitor.id) and o.sparks==1 and not g.effects.arcs.is_empty(),"live display fails with spark shower")
			var top=h.supports[screens[1].id][0]
			flags.device=screens[1].id
			h.hit(top,h.sections[top].p,Vector3.UP,2.)
			h.hit(top,h.sections[top].p,Vector3.UP,2.)
			check(h.pending.has(flags.device),"unsupported desk equipment queued")
			var cloth=h.sections.values().filter(func(s):return s.get("finish","")=="cloth" and s.size.x>2. and s.p.z< -10.)[0]
			var a=cloth.p+cloth.body.basis.z*.12
			var b=cloth.p-cloth.body.basis.z*.12
			check(not g.ray(a,b,1).is_empty(),"opaque felt")
			h.hit(cloth.id,cloth.p,cloth.body.basis.z,.87)
			check(g.ray(a,b,1).is_empty() and cloth.face.mesh!=null and o.torn>=15,"torn fabric opens collision and emits scraps")
			var id=o.roofs[Vector2i(2,7)]
			flags.below=h.dependents[id].duplicate()
			h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)
			check(h.roof_loss==1 and h.fittings.dark>=1 and h.pending.size()>=4,"local roof loss cuts power and releases hanging sections")
			check(h.floor_below(Vector3(3.35,0.,0.))>=0,"intact route below")
		180:
			check(not h.sections.has(flags.device) and o.sparks>=2,"second monitor reacts to loss of support")
			check(flags.below.all(func(id):return not h.sections.has(id)) and h.dropped_panels>=4,"ceiling finishes fall")
			g.photo.begin()
			check(g.get_tree().paused and g.state=="photo","photo pauses office")
			g.photo.finish()
			g.effects.detonate(Vector3(0.,.61,-3.2))
		220:
			check(o.lost.get("leaves",0)>0 and h.glazing.shattered>1,"blast reaches central grasses and planter panes")
			g.start()
		228:
			check(h.roof_loss==0 and o.sparks==0 and o.spray.is_empty() and h.glazing.punctures==0,"restart resets office")
			g.go_menu()
			g.overlay.command("mode2")
			g.start()
		243:
			check(g.layout==3 and g.enemies.any(func(a):return a.monster),"office and horde")
			g.go_menu()
			g.overlay.command("mode0")
			g.start()
		257:
			p.position=Vector3(0.,.04,-17.)
			g.call_lift()
			check(g.called and not g.opened and g.lift_time>0.,"call lift in office")
			g.lift_time=.01
		355:
			check(g.opened and h.open_amount>.78,"door slides open")
			p.position.z=-18.38
		372:
			check(not g.won and g.lift_action()=="","must enter the cabin")
			p.position.z=-20.8
			p.key(KEY_F)
		484:
			check(g.won and h.open_amount==0.,"classic lift exit after closing")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

func district_film(g,n):
	var h=g.hall
	var v=h.venue
	if n==1:
		g.overlay.hide()
		g.player.hide()
		g.player.position=Vector3(0.,.04,17.)
	var eye=Vector3(.32*sin(n*.03),1.37+.005*n,16.9-n*.061)
	var target=v.focus
	g.camera.fov=61.
	if g.layout==4:
		if n>=70:
			eye=Vector3(1.71,2.38,14.29)
			target=Vector3(.82,14.04-(n-70)*.021,10.22)
			if n in [79,83,86,92]:
				var id=v.roof_glass[v.roof_glass.find(v.hero.roof)+[0,1,-1,24][[79,83,86,92].find(n)]]
				if h.sections.has(id): h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)
		if n>=125:
			eye=Vector3(-1.41,.84,14.05-.012*(n-125))
			target=Vector3(1.59,.48,10.84)
			if n in [139,148,156,162]: v.ripple(h,Vector3(.85,.0,11.27),8.,"impact")
		if n>=172:
			eye=Vector3(-.2,1.53,9.91-(n-172)*.021)
			target=Vector3(2.74,2.77,3.2)
			if n==181:
				var s=h.sections[v.hero.tree]
				h.hit(s.id,s.p,Vector3.BACK,15.)
	elif g.layout==5:
		if n>=69:
			eye=Vector3(1.7,2.14,12.42-(n-69)*.038)
			target=Vector3(-2.94,1.35,6.85)
			if n==76:
				var s=h.sections[v.hero.shelf]
				g.effects.detonate(s.p+Vector3.BACK*1.72)
		if n>=193:
			eye=Vector3(1.23,4.8,10.72-(n-193)*.043)
			target=Vector3(-3.1,4.74,2.1)
			if n in [220,222,226]:
				var s=h.sections.values().filter(func(a):return a.get("finish","")=="books" and a.p.x< -7. and a.p.y>3.7 and a.p.y<5.4 and a.p.z> -1.)[0]
				h.hit(s.id,s.p,Vector3.RIGHT,1.)
	elif g.layout==6:
		if n>=70:
			eye=Vector3(-3.85-.026*(n-70),1.71,-1.2)
			target=Vector3(-8.66,1.66,-3.23)
			if n in [81,87,91,93,97,103,109,113]:
				var id=v.bottles[25+int((n-80)*.54)]
				if h.sections.has(id):
					var b=h.sections[id]
					h.hit(id,b.p,Vector3.RIGHT,1.)
			if n==118:
				var host=h.supports[v.bottles[27]][0]
				h.remove_section(host,h.sections[host].p,Vector3.RIGHT,false)
		if n>=146:
			eye=Vector3(2.6,.88,-4.92-(n-146)*.057)
			target=Vector3(.0,4.52,-17.8)
			if n in [163,170,184,197,208,211]:
				var id=v.controller[[4,2,7,5,6,9][[163,170,184,197,208,211].find(n)]]
				h.remove_section(id,h.sections[id].p,Vector3.BACK,false)
		if n>=219:
			eye=Vector3(1.03,1.64,7.77)
			target=Vector3(.06,4.65-smoothstep(227.,262.,float(n))*4.,2.47)
			if n==220: h.hit(v.hero.pin,h.sections[v.hero.pin].p,Vector3.DOWN,2.)
			if n in [225,237,251] and not v.heads.is_empty():
				var rig=v.heads[-1].unit
				h.hit(rig.id,rig.p,Vector3.DOWN,1.)
	g.camera.position=eye
	g.camera.look_at(target)
	g.reflect()
	if n==270: g.shutdown()

func layer_case(g,n,o):
	var p=g.player
	var h=g.hall
	if n in [3,20,37,54]:
		var hostile=n in [37,54]
		var slow=n in [20,54]
		var label="opposing side" if hostile else "user"
		label+=" slow" if slow else " normal"
		var count=g.field.contacts
		var point=Vector3(-3.52,1.25,18.55)
		var stopper=o.reverse_wall if hostile else o.test_wall
		if hostile: point.z=15.64
		p.slow=slow
		g.field.launch(point,Vector3.BACK if hostile else Vector3.FORWARD,1.,hostile)
		if slow:
			var shot=g.field.shots.pop_back()
			var result="air"
			for i in 200:
				result=g.field.advance(shot,.026)
				if result!="air": break
			check(result=="done" and shot.through.size()==16 and is_equal_approx(shot.power,1.) and absf(stopper.p.z-shot.p.z)<.09,"all exclusions survive short steps, "+label)
			p.slow=false
		check(g.field.contacts-count==17 and is_equal_approx(stopper.hp,2.),"16 layers then one solid contact, "+label)
		check(o.sample.all(func(s):return s.has("glazing") or not h.sections.has(s.id) or s.hp<2.),"per-layer damage, "+label)
		check(h.glazing.punctures==4 and o.torn>60 and o.lost.get("paper",0)==4,"mixed glass, felt, veneer and paper, "+label)
		return
	if n in [10,27,44,61]:
		g.start()
		return

func district_test(g,n):
	var h=g.hall
	var p=g.player
	var v=h.venue
	var layout=h.layout
	if n in [3,20,37,54,10,27,44,61]:
		layer_case(g,n,v)
		return
	match n:
		1:
			check(layout>=4 and layout==g.layout and p.position.z>15. and h.floor_ids.size()==288 and h.doors.size()==4,"venue, entrance, 288 deck sections, doors")
			check(h.encounters.posts.size()==10 and v.lamps.size()>20,"support grid and individually powered lamps")
			check(h.materials.black.get_shader_parameter("venue")==layout,"venue floor active")
			var column=h.sections[h.encounters.posts[0]]
			h.hit(column.id,column.p+Vector3.BACK*.5,Vector3.BACK,1.82)
			check(column.has("shapes") and column.shapes.size()>=5 and h.structure_model.faces.cladding_hits>0,"separate pillar facade and core")
			var edge=h.sections.values().filter(func(s):return s.kind=="wall" and s.p.y<1.6 and s.p.z< -18.)[0]
			h.hit(edge.id,edge.p+edge.body.basis.z*.218,edge.body.basis.z,1.82)
			check(edge.has("shapes") and edge.shapes.size()>=2,"wall separates into panel and backing")
			check(g.sound.hall_return.predelay_msec==[37.,46.,26.][layout-4],"acoustic profile")
		65:
			var lamp=h.sections[v.lamps[0]]
			h.hit(lamp.id,lamp.p,Vector3.DOWN,2.)
			check(not h.sections.has(lamp.id) and h.fittings.dark>0,"local outage")
			if layout==4:
				check(v.roof_glass.size()==576 and v.trees.size()==8 and g.sound.bed.stream==g.sound.clips.rainhouse,"glasshouse roof and rain bed")
				var roof=h.sections[v.hero.roof]
				h.hit(roof.id,roof.p,Vector3.DOWN,1.)
				check(v.leaks.size()==1 and v.rain_batches.size()==3 and v.wet_spots.size()==1,"puncture opens one leak")
				h.remove_section(roof.id,roof.p,Vector3.DOWN,false)
				check(v.leaks[roof.id].full and v.rain_batches.size()==3 and v.wet_spots.size()==1,"full sheet expands the same leak")
				var tree=h.sections[v.hero.tree]
				h.hit(tree.id,tree.p,Vector3.BACK,16.)
				check(v.falling.has(tree.id) and tree.contents.size()==17,"tree pivots with full crown")
				v.next_storm=v.clock+.05
			elif layout==5:
				check(v.stacks.size()==20 and v.galleries.size()==48 and v.sun.shadow_enabled,"twenty stacks and three storeys with sunlight")
				var shelf=h.sections[v.hero.shelf]
				flags.first=shelf.p
				var book=h.sections[shelf.contents[2]]
				var front=book.p+Vector3.BACK*.4
				var rear=book.p-Vector3.BACK*.4
				check(g.ray(front,rear,1).get("collider")==book.body,"intact row collision")
				h.hit(book.id,book.p,Vector3.BACK,1.)
				check(v.pages>30 and not h.sections.has(book.id) and v.falling.is_empty(),"one row sheds paper, frame survives")
				check(g.ray(front,rear,1).is_empty() and g.ray(rear,front,1).is_empty(),"book opening both ways")
				var board=h.sections[shelf.boards[3][1]]
				for i in 4: h.hit(board.id,board.p,Vector3.BACK,1.)
				check(not h.sections.has(board.id) and not h.sections.has(shelf.books[3][1]) and h.sections.has(shelf.boards[3][2]),"local fracture only releases books on their own board")
				for k in [0,2]:
					var tip=h.sections[shelf.boards[4][k]]
					for i in 4: h.hit(tip.id,tip.p,Vector3.BACK,1.)
				check(not h.sections.has(shelf.boards[4][1]) and not h.sections.has(shelf.books[4][1]),"unsupported centre falls with books")
				check(v.falling.is_empty() and h.sections.has(shelf.id),"ordinary damage does not tip the case")
				g.effects.detonate(shelf.p+Vector3.BACK*1.72)
				check(v.falling.has(shelf.id),"blast starts case pivot")
				p.position=Vector3(6.91,.068,9.12)
				press_test_key(KEY_S,true)
			else:
				check(v.bottles.size()==324 and v.mirrors.size()>120 and v.stage.size()==40 and v.heads.size()==10,"bar, mirror walls, stage and moving heads")
				check(g.sound.rhythm.stream==g.sound.clips.pulse and is_equal_approx(g.sound.rhythm.stream.get_length(),16.) and g.sound.rhythm.bus=="Dancefloor","club loop and drive bus")
				var b=h.sections[v.hero.flask]
				h.hit(b.id,b.p,Vector3.RIGHT,1.)
				check(v.broken==1 and h.sections.has(b.id+1),"single bottle breaks")
				var rack=h.supports[b.id][0]
				h.remove_section(rack,h.sections[rack].p,Vector3.RIGHT,false)
				var glass=h.sections[v.hero.mirror]
				h.hit(glass.id,glass.p,Vector3.LEFT,1.)
				check(h.glazing.punctures==1 and glass.glazing.left.size()>0,"local mirror opening")
				var rig=h.sections[v.hero.rig]
				h.remove_section(rig.mount,rig.p,Vector3.DOWN,false)
				check(not h.sections.has(rig.id) and v.heads.size()==9,"support cuts spot and lasers")
				h.hit(v.hero.screen,h.sections[v.hero.screen].p,Vector3.BACK,1.)
				h.remove_section(v.hero.bank,h.sections[v.hero.bank].p,Vector3.DOWN,false)
				h.hit(v.hero.pin,h.sections[v.hero.pin].p,Vector3.DOWN,2.)
				check(h.pending.has(v.hero.ball),"ball loses suspension")
				flags.beat=v.dance_time
				flags.rot=v.heads[0].spot.global_basis
		94:
			if layout==4:
				check(v.strikes==1 and v.moon.light_energy>v.sun_base,"lightning flash")
			elif layout==5:
				check(h.sections[v.hero.shelf].body.position.distance_to(flags.first)>.08,"moving shelf collision")
			else:
				check(v.dance_time>flags.beat and not flags.rot.is_equal_approx(v.heads[0].spot.global_basis),"moving beat and spot")
		184:
			if layout==4:
				var wet=v.wet_spots[0]
				check(wet.radius>.82,"puddle spreads after falling rain")
				h.hit(h.floor_below(wet.point),wet.point,Vector3.UP,1.)
				check(v.shower_count.impact==1,"surface ripple")
				g.effects.fall_contact(wet.point,0,3.8,1.3)
				check(v.shower_count.debris>0,"debris contact ripple")
				g.effects.detonate(wet.point+Vector3.UP*.44)
				check(v.shower_count.blast>0 and v.impacts.size()>2,"blast spray")
			elif layout==5:
				press_test_key(KEY_S,false)
				print("gallery approach ",p.position)
				check(p.position.y>1.3 and p.position.z>11.8,"walk up the first flight")
				p.position=Vector3(6.91,3.246,-9.41)
				p.velocity=Vector3.ZERO
				press_test_key(KEY_W,true)
			else:
				check(v.broken==9 and h.sections.has(v.bottles[28]) and v.dark_tiles>=5 and v.flow<.9 and v.flow>.65,"broken shelf and local loss of LED feed")
				check(v.sparks>=5 and v.stage.size()+v.dark_tiles==40,"stage loses power per tile")
		197:
			if layout!=4:
				var id=v.roofs[Vector2i(1,6)]
				h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)
				check(h.roof_loss==1 and h.pending.size()>=4,"local roof fall")
			g.photo.begin()
			check(g.get_tree().paused and g.state=="photo","photo pause")
			g.photo.finish()
		342:
			if layout==5:
				press_test_key(KEY_W,false)
				print("gallery top ",p.position)
				check(p.position.y>6.25 and p.position.z< -15.85,"upper gallery accessible via second stair")
		348:
			if layout==4:
				check(v.landed>=1 and v.broken_leaves>=17 and not h.sections.has(v.hero.tree),"tree fell and foliage released")
			else:
				check(h.dropped_panels>=4,"ceiling finishes dropped")
			if layout==6:
				check(v.ball_broken and not h.sections.has(v.hero.ball) and not is_instance_valid(v.dropped) and v.floors.get_shader_parameter("glints")==0.,"ball falls, hits, fragments and extinguishes glints")
			if layout==5:
				print("Domino ",v.tipped," ",v.links," ",v.landed," ",v.pages)
				check(v.links>=2 and v.landed>=3 and v.pages>=300,"fall crosses three cases and emits hundreds of pages")
			g.start()
		355:
			check(h.roof_loss==0 and v.spray.is_empty() and h.glazing.punctures==0 and v.tipped==0,"restart resets destruction")
			p.always_on=true
			flags.clock=v.clock
		373:
			check(v.clock>flags.clock and v.clock-flags.clock<.09,"simulation slows down")
			if layout==6: check(g.sound.drive_fx.drive>.14 and g.sound.rhythm.pitch_scale<.93,"slow music bends")
			p.always_on=false
			g.go_menu()
			g.overlay.command("mode2")
			g.start()
		388:
			check(g.layout==layout and g.enemies.any(func(a):return a.monster),"session map and horde")
			g.go_menu()
			g.overlay.command("mode0")
			g.start()
		402:
			p.position=Vector3(0.,.04,-17.)
			g.call_lift()
			check(g.called and not g.opened and g.lift_time>0.,"lift call")
			g.lift_time=.01
		500:
			check(g.opened and h.open_amount>.78,"door slides open")
			p.position.z=-18.38
		517:
			check(not g.won and g.lift_action()=="","must enter the cabin")
			p.position.z=-20.8
			p.key(KEY_F)
		629:
			check(g.won and h.open_amount==0.,"classic lift exit after closing")
			print("RESULT ",active_checks," checks, ",fails," failures")
			g.exit_code=1 if fails else 0
			g.shutdown()

# Metal / headless use the same timeline at 90 Hz. The walking sections use
# input events, including the turn on the intermediate landing.
func winter(g,n):
	var h=g.hall
	var p=g.player
	var v=h.venue
	var up=Vector3.UP
	p.hp=100.
	if n==2:
		var count=0
		for zone in v.windows:
			var group=v.windows[zone]
			count+=group.size()
			check(group.all(func(id):return h.sections[id].has("pane") and h.sections[id].body.collision_layer==1 and h.sections[id].thin and h.supports.has(id)),"live glass "+zone)
		print("Eden ",count," glass fields, ",v.flights.size()," flights, ",v.walkways.size()," walkable sections, ",h.sections.size()," sections")
		check(count==860 and v.flights.size()==6 and v.terrace.size()==6,"complete conservatory")
		for flight in v.flights:
			var a=flight.from
			var b=flight.to
			var ok=not v.routes.nav.get_point_path(v.routes.lanes[a],v.routes.lanes[b]).is_empty()
			check(ok and flight.parts.all(func(id):return v.routes.supported_by.has(id)),"each flight mapped to physical supports")
		p.position=Vector3(7.94,.04,16.76)
		press_test_key(KEY_W,true)
	if n in [178,190,272,286,461,505,545,604,670]:
		print("walk ",n," ",p.position)
	if n==178:
		press_test_key(KEY_W,false)
		check(p.position.y>3.1 and p.position.z<9.5,"walk up east flight")
	if n==190: press_test_key(KEY_A,true)
	if n==272:
		press_test_key(KEY_A,false)
		check(p.position.x<3.6 and p.position.y>3.1,"turn on landing")
	if n==286: press_test_key(KEY_S,true)
	if n==467:
		press_test_key(KEY_S,false)
		check(p.position.y>6.28 and p.position.z>16.12,"reach upper terrace in one walk")
		p.position=Vector3(-5.4,3.244,-9.6)
		p.velocity=Vector3.ZERO
		press_test_key(KEY_D,true)
	if n==670:
		press_test_key(KEY_D,false)
		check(p.position.y>3.11 and p.position.x>4.65,"cross intact glass bridge")
		# Land audibly above an opaque deck. A silent teleport no longer
		# gives the walker a destination through the ceiling.
		p.position=Vector3(1.,6.94,17.)
		p.velocity=Vector3.ZERO
		flags.walker=g.spawn(0,Vector3(6.11,.08,17.1))
		flags.walker.cooldown=100.
	if n in [705,770,970,1140,1300,1450,1600,1800]:
		print("gallery route ",n," ",flags.walker.position," toward ",flags.walker.waypoint)
	if n==1800:
		check(flags.walker.position.y>6.18 and v.routes.access>3,"actor takes both flights to terrace")
		g.start()
	if n==1820:
		flags.glass={}
		for key in v.windows:
			var id=v.windows[key][2]
			if key=="fanlight": id=v.hero.fan
			if key=="bridge": id=v.hero.bridge
			var s=h.sections[id]
			var q=s.p
			if key=="fanlight": q.y-=s.size.y*.18
			if key=="bridge": q.x+=.025
			if key in ["clerestory","side"]: q.z+=.184
			if key=="end": q.x+=.281
			var axis=s.body.basis.z*.038
			var first=g.ray(q-axis,q+axis,1)
			check(first.get("collider")==s.body,"contact "+key)
			h.hit(s.id,q,s.body.basis.z,1.)
			flags.glass[id]=[q,axis,key]
		check(h.glazing.punctures==7 and h.glazing.released>0,"local fracture in seven types")
	if n==1825:
		flags.island=v.deck_at(Vector3(-5.76,3.55,2.2))
		flags.island_center=h.sections[flags.island].p
		for neighbor in v.joints[flags.island].duplicate():
			if h.sections.has(neighbor): h.remove_section(neighbor,h.sections[neighbor].p,up,false)
		for id in flags.glass:
			var data=flags.glass[id]
			var q=data[0]
			var axis=data[1]
			var a=g.ray(q-axis,q+axis,1)
			var b=g.ray(q+axis,q-axis,1)
			check(a.get("collider")!=h.sections[id].body and b.get("collider")!=h.sections[id].body,"opening both ways "+data[2])
			h.remove_section(id,q,up,false)
		check(h.glazing.shattered==7 and flags.glass.keys().all(func(id):return not h.sections.has(id)),"every type releases")
		check(h.sections.has(v.windows.bridge[5]) and not v.walkways.has(v.hero.bridge),"local bridge gap")
		var pane=h.sections[v.windows.wing[16*8+1]]
		h.remove_section(pane.id,pane.p,Vector3.DOWN,false)
		var deck=v.leaks[pane.id].landing
		flags.roof=pane.id
		check(deck>=0 and v.walkways.has(deck),"leak stops at gallery")
		if v.walkways.has(deck):
			var s=v.walkways[deck]
			h.hit(deck,s.p,up,1.)
			check(v.torn>=17 and h.sections.has(deck),"wood chips on partial damage")
			h.hit(deck,s.p,up,15.)
			h.hit(deck,s.p,up,15.)
			check(not h.sections.has(deck) and v.timber_losses>0,"load-bearing timber splits")
		var vine=h.sections[v.hanging[0]]
		h.hit(vine.id,vine.p,up,1.)
		var leaf=h.sections[h.sections[v.hero.tree].contents[0]]
		h.hit(leaf.id,leaf.p,up,1.)
		check(v.broken_leaves==1 and v.broken_boughs==1 and v.scraps.has("cutleaf"),"separate frond and trailing leaves")
		var step=v.flights[0].parts[2]
		h.remove_section(step,h.sections[step].p,up,false)
		var edge=v.flights[0].sides[2]
		h.remove_section(edge,h.sections[edge].p,up,false)
		check(not v.routes.supported_by.has(step),"lost ramp removed from routes")
		for id in v.windows.bridge:
			if h.sections.has(id): h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)
		p.position=Vector3(.34,3.27,-9.6)
	if n==1900:
		check(not h.sections.has(flags.island) and v.released_spans>0 and v.deck_at(Vector3(-5.76,3.55,3.4))>=0,"unsupported island drops, adjacent gallery remains")
		var high=flags.island_center+up*.15
		var low=flags.island_center-up*.15
		check(g.ray(high,low,1).is_empty() and g.ray(low,high,1).is_empty(),"lost island clears collision from both sides")
		check(p.position.y<1.,"fall through missing glass")
		check(v.leaks[flags.roof].landing<0 and v.wet_spots.size()>0,"rain reaches ground after deck fails")
		check(v.rail_losses>0,"lost stair drops handrail")
		g.start()
	if n==1912:
		check(v.leaks.is_empty() and v.rail_losses==0 and v.walkways.has(v.hero.bridge),"reset restores complete gallery")
		for id in v.roof_glass.slice(0,32):
			h.remove_section(id,h.sections[id].p,Vector3.DOWN,true)
		check(h.glazing.shattered==32 and v.leaks.size()==32 and v.roof_glass.slice(0,32).all(func(id):return not h.sections.has(id)),"all openings and rain survive simultaneous roof loss")
		check(h.glazing.cascades>0 and h.glazing.released>0 and h.glazing.released<=179 and g.effects.flakes.size()>0,"mixed rigid and instanced glass under load")
	if n==2015:
		var before=h.glazing.released
		var last=v.roof_glass[33]
		h.remove_section(last,h.sections[last].p,Vector3.DOWN,true)
		check(h.glazing.released>before and v.leaks.has(last),"isolated break recovers full shard physics")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()


func thermal_test(g,n):
	var h=g.hall
	var p=g.player
	var spa=h.spa
	if n==1:
		check(spa.flights.size()==8 and spa.galleries.size()==24,"four corner flights and four gallery access stairs")
		check(is_equal_approx(h.paving_height(Vector3.ZERO,h.floor_below(Vector3.ZERO)),spa.SURFACE-1.2),"120 cm between surface and floor")
		check(spa.water.wet(h,Vector3(7.,0,7.2)) and not spa.water.wet(h,Vector3(7.,0.,5.)),"side inlet and dry edge")
		for i in 4:
			var pt=Vector3(6.7 if i%2 else -6.7,1.,7.2 if i<2 else -7.2)
			spa.water.cross_surface(h,pt,pt-Vector3.UP*2.,1.4)
			spa.water.previous=-1.
		check(spa.water.counts.entry==4,"entry on all four arms")
		check(spa.water.surface.get_shader_parameter("flows")==Vector4.ONE,"four spring outlets")
		var tap=h.sections[spa.water.sources[0]]
		h.remove_section(tap.id,tap.p,Vector3.RIGHT,false)
	var k=int((n-1)/185)
	var step=(n-1)%185
	if k<8:
		var upper=k%2==1
		var side=1 if k>=4 else -1
		var end=1 if k%4>1 else -1
		var dz=-end if upper else end
		if step==0:
			p.position=Vector3(side*(7.34 if upper else 2.4),.03 if upper else -spa.BASIN+.03,end*(16.61 if upper else 9.11))
			p.velocity=Vector3.ZERO
			p.yaw=PI if dz>0 else 0.
		if step==4: press_test_key(KEY_W,true)
		if step==(164 if upper else 95):
			press_test_key(KEY_W,false)
			print("stairs ",k," ",p.position)
			var clear=(p.position.y>3.18 and absf(p.position.z)<9.6) if upper else (p.position.y>-.025 and absf(p.position.z)>12.8)
			check(clear and p.is_on_floor(),"walk flight %d without jumping"%k)
		return
	if n==1481:
		var s=h.sections[spa.piers[10]]
		flags.test_pos=s.p+Vector3(.06,.13,0.)
		for child in s.body.get_children():
			if child is CollisionShape3D and child.has_meta("panel_index"):
				check(child.shape is ConcavePolygonShape3D,"hewn collider")
	if n>=1484 and n<1514 and n%3==0:
		var at=flags.test_pos
		g.field.launch(at+Vector3.BACK*1.38,Vector3.FORWARD,g.player.POWER[6])
	if n==1518:
		var at=flags.test_pos
		check(g.ray(at+Vector3.BACK,at+Vector3.FORWARD,1).is_empty(),"hewn through-hole")
		var s=h.sections[spa.piers[10]]
		var rock=s.parts[0][3]
		var draw=rock.node.mesh.get_faces()
		var shell=rock.collider.shape.get_faces()
		var face_match=draw.size()==shell.size() and draw.size()==rock.facets.size()*12
		if face_match:
			for i in draw.size():
				if not (draw[i]*rock.size).is_equal_approx(shell[i]):
					face_match=false
					break
		check(face_match and not rock.voids.is_empty(),"chipped rim and collision match on every triangle")
		check(g.ray(at+Vector3.FORWARD,at+Vector3.BACK,1).is_empty(),"hewn through-hole from reverse side")
		h.remove_section(s.id,s.p,Vector3.RIGHT,false)
	if n==1522:
		check(spa.water.surface.get_shader_parameter("flows")==Vector4(0,1,1,1),"one outlet cut off independently")
		var saved=g.scale_id
		g.scale_id=g.AUTO
		g.apply_quality()
		g.effective=5
		for i in 16: g.sample_window(50.)
		check(g.effective==3 and is_equal_approx(g.get_viewport().scaling_3d_scale,.77),"auto steps down at 20 fps")
		for i in 165: g.sample_window(16.)
		check(g.effective==4 and g.scale_id==g.AUTO,"slow recovery with hysteresis")
		g.scale_id=saved
		g.apply_quality()
		for i in 30: g.sample_window(50.)
		check(g.effective==saved,"fixed render scale remains fixed")
		var field=spa.water.surface.get_shader_parameter("pier_rows")
		check(field[3].x>0. and field[3].y==0. and field[3].z==0. and field[10].y>0.,"water light follows surviving pier courses")
		print("RESULT ",active_checks," checks, ",fails," failures")
		g.exit_code=1 if fails else 0
		g.shutdown()
