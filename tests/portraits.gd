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

# Both renderers use the same atlas cell to select the full-resolution face and hair.
func check_portrait_uv(arrays,visitor):
	var st=arrays[Mesh.ARRAY_TEX_UV]
	var parts=arrays[Mesh.ARRAY_TEX_UV2]
	var seen={}
	for i in st.size():
		var part=roundi(parts[i].x)
		if not visitor and part in [14,15]: return false
		if part not in [7,8,14]: continue
		seen[part]=true
		if (st[i].x>2./3. and st[i].y<.5)!=visitor: return false
		if part==14 and (st[i].x>1. or st[i].y<0.): return false
	return seen.has(7) and seen.has(8) and seen.has(14)==visitor

func check_visitor(arrays):
	var positions=arrays[Mesh.ARRAY_VERTEX]
	var parts=arrays[Mesh.ARRAY_TEX_UV2]
	# Measure the resting seam in millimetres, independent of atlas shading.
	var seam=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO] # Sum of heights, sample count.
	var chin=0.
	var lips=0.
	var nose=0.
	for i in positions.size():
		var p=positions[i]*1000.
		match roundi(parts[i].x):
			7:
				if absf(p.x)>12.: continue
				if p.y<20.: chin=maxf(chin,p.z)
				if p.y>31. and p.y<47.: lips=maxf(lips,p.z)
				if p.y>63. and p.y<80.: nose=maxf(nose,p.z)
			13:
				if absf(p.x)<3.: seam[1]+=Vector2(p.y,1.)
				if absf(p.x)>20.: seam[0 if p.x<0. else 2]+=Vector2(p.y,1.)
	expect(chin>0. and lips>chin+3. and nose>lips+5.,"visitor chin, lips and nose in profile")
	for side in [0,2]:
		expect(seam[side].y>0. and seam[1].y>0. and
				absf(seam[side].x/seam[side].y-seam[1].x/seam[1].y)<2.,"neutral mouth corner "+str(side))
	check_lenses(positions,parts,arrays[Mesh.ARRAY_INDEX])

func check_lenses(positions,parts,indices):
	# Probe the actual lens triangles. A frame by itself also has eye-sized bounds.
	var depths={-47:0.,-35:0.,-23:0.,23:0.,35:0.,47:0.}
	for i in range(0,indices.size(),3):
		if roundi(parts[indices[i]].x)!=15: continue
		var a=positions[indices[i]]*1000.
		var b=positions[indices[i+1]]*1000.
		var c=positions[indices[i+2]]*1000.
		for x in depths:
			var hit=Geometry3D.segment_intersects_triangle(Vector3(x,106,100),Vector3(x,106,70),a,b,c)
			if hit!=null: depths[x]=maxf(depths[x],hit.z)
	for side in [-1,1]:
		var inner=depths[23*side]
		var centre=depths[35*side]
		var outer=depths[47*side]
		expect(inner>0. and centre>0. and outer>0.,"lens in front of eye "+str(side))
		expect(centre>(inner+outer)*.5+.2,"convex lens "+str(side))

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
		var arrays=head.mesh.surface_get_arrays(0)
		expect(check_portrait_uv(arrays,r.kind==4),"face, eyes and visitor hair use the right portrait")
		if r.kind==4: check_visitor(arrays)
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
