extends SceneTree
# Exercise the shipped meshes, including Godot's UV2 import and the joint swaps.
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func deformation(mesh,portrait=false):
	var mask=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var limits=Vector2(INF,-INF)
	for uv in mask:
		if portrait and uv.x!=7. and uv.x!=8.: continue
		if portrait and uv.y>.5: continue # Human jaw travel.
		limits.x=minf(limits.x,uv.y)
		limits.y=maxf(limits.y,uv.y)
	return limits

# Both renderers use the same atlas cell to select the full-resolution face.
func check_portrait_uv(mesh,visitor):
	var arrays=mesh.surface_get_arrays(0)
	var st=arrays[Mesh.ARRAY_TEX_UV]
	var parts=arrays[Mesh.ARRAY_TEX_UV2]
	var seen={}
	for i in st.size():
		var part=roundi(parts[i].x)
		if part!=7 and part!=8: continue
		seen[part]=true
		if (st[i].x>2./3. and st[i].y<.5)!=visitor: return false
	return seen.size()==2

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	seed(9217)
	var cast=[game.player.rig]
	for i in 5:
		cast.append(game.spawn(i%2,Vector3(i-2,0.,7.)).rig)
	var identities={}
	var heads=[]
	for r in cast:
		var head=r.face
		var anchor=head.get_parent().get_parent()
		expect(r.skeleton.get_bone_count()==21,"joint palette")
		expect(anchor is BoneAttachment3D and anchor.bone_name=="Head","head follows pose")
		expect(head.layers==r.skin.layers and head.layers==(4 if r.kind==4 else 16),"render layers")
		expect(head.material_override==r.skin.material_override,"shared appearance")
		expect(check_portrait_uv(head.mesh,r.kind==4),"face and eyes use the right portrait")
		expect(head.material_override.get_shader_parameter("visitor_face")==preload("res://art/visitor_face.png"),"high-resolution visitor texture")
		expect(not heads.has(head.mesh) and not identities.has(r.likeness),"distinct portrait")
		identities[r.likeness]=true
		heads.append(head.mesh)
		var limits=deformation(head.mesh,true)
		expect(limits.x<-.0001 and limits.y>.001,"opposing eyelids "+str(limits))
		r.animate(1.71-r.phase*2.83,0.,0.,0.)
		expect(head.get_instance_shader_parameter("expression").x>.98,"closed blink")
		r.animate(2.-r.phase*2.83,.5,2.,0.)
		expect(head.get_instance_shader_parameter("expression").x<.02,"open eyes")
	expect(identities.size()==6 and cast[0].likeness==2,"visitor identity reserved")
	game.photo.begin()
	expect(game.state=="photo" and game.camera.cull_mask & cast[0].face.layers,"visitor portrait in photo mode")
	game.photo.finish()
	expect(not (game.camera.cull_mask & cast[0].face.layers),"no face in first person")
	for k in [2,3]:
		var r=game.spawn(k,Vector3(k-2,0.,4.)).rig
		cast.append(r)
		expect(r.face==null and r.likeness==-1,"independent creature")
		var limits=deformation(r.skin.mesh)
		expect(absf(limits.x)<.001 and limits.y>.8 and limits.y<1.001,"jaw weights "+str(limits))
		r.animate(.6,.9,1.2,0.)
		var neutral=r.skin.get_instance_shader_parameter("mandible")
		r.animate(.6,.9,1.2,0.,1.)
		var reach=r.skin.get_instance_shader_parameter("mandible")
		expect(neutral.distance_to(reach)>.01 and reach.is_finite(),"expressive jaw")
	var voices=game.sound.voices
	voices.reset()
	voices.muted=true
	for key in voices.clips:
		var curve=voices.Motion.TRACKS.get(key,[])
		expect(curve.size()>2 and curve.front()==0 and curve.back()==0 and
				curve.min()>=0 and curve.max()<=100,"valid envelope "+key)
	var first=game.enemies[0]
	var other=game.enemies[5]
	expect(voices.play_voice(first,"m_go_go_go","command",0.,1.),"spoken cue")
	voices.tick(.28,false)
	first.rig.animate(.6,.9,1.2,0.)
	var mouth=first.rig.face.get_instance_shader_parameter("expression").z
	expect(mouth>.8 and other.rig.speech==0.,"only current speaker moves")
	voices.set_paused(true)
	voices.tick(.8,false)
	expect(is_equal_approx(first.rig.speech,mouth),"pause holds speech")
	voices.set_paused(false)
	expect(voices.play_voice(other,"z1","command",0.,1.,true),"overlapping source")
	expect(first.rig.speech==0.,"interrupted speaker at rest")
	voices.tick(.28,false)
	expect(other.rig.speech>.8,"creature voice")
	voices.tick(1.1,false)
	expect(other.rig.speech==0.,"end of recording")
	voices.play_voice(first,"m_go_go_go","command",0.,1.)
	voices.tick(.28,true)
	expect(first.rig.speech>0.,"slowed recording")
	voices.reset()
	expect(first.rig.speech==0.,"reset restores face")
	for r in [cast[1],cast[2],cast[6],cast[7]]:
		var before=r.skin.mesh
		var portrait=r.face
		r.ragdoll(Vector3.ZERO)
		expect(r.dynamics.size()==17,"articulated body")
		expect(r.release_segment("Head",Vector3.UP) and r.skin.mesh!=before,"independent head")
		if portrait:
			expect(r.face==portrait and r.face.is_inside_tree(),"portrait survives skin change")
			expect(portrait.get_instance_shader_parameter("expression").x>.9,"resting eyelids")
		else:
			expect(r.skin.get_instance_shader_parameter("mandible")==Vector3.ZERO,"jaw at rest")
			expect(deformation(r.skin.mesh).y>.8,"alternate jaw weights")
	if not failed: print("PORTRAITS OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
