extends SceneTree
# Exercise imported meshes and their live owners with the camera in play
# and in photo mode. Run headless after importing the game assets.
const COSTUME=["Gauntlet","Support","LoadingGlove","Palm","Sleeve"]
const DT=1./90.
var game
var player
var count=0
var failed=false

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

func meshes(parent):
	return parent.find_children("*","MeshInstance3D",true,false)

func costume(piece):
	for key in COSTUME:
		if piece.name.begins_with(key): return true
	return false

func in_view(piece):
	if not piece.is_visible_in_tree() or not (piece.layers & game.camera.cull_mask): return false
	var projected=0
	for s in piece.mesh.get_surface_count():
		var points=piece.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for i in range(0,points.size(),8):
			if game.camera.is_position_in_frustum(piece.global_transform*points[i]): projected+=1
			if projected>=3: return true
	return false

# A reflection with unchanged triangle order can leave the entire left hand
# inside out. Check winding against the imported normals and compare surface
# moments independently of the vertex order Blender exports.
func inspect(piece,label):
	var mesh=piece.mesh
	var area=.0
	var reversed=.0
	var volume=.0
	var weighted=Vector3.ZERO
	var mapped=false
	for s in mesh.get_surface_count():
		var active=piece.get_active_material(s)
		var key=mesh.surface_get_material(s).resource_name.to_lower()
		if key.begins_with("leather") or key.begins_with("gabardine"):
			expect(active is ShaderMaterial and active.shader==preload("res://shaders/glove.gdshader"),label+" "+key+" shader")
			mapped=true
		var arrays=mesh.surface_get_arrays(s)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for channel in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			var coords=arrays[channel]
			var valid=coords!=null and coords.size()==points.size()
			if valid:
				for uv in coords:
					if not uv.is_finite() or (channel==Mesh.ARRAY_TEX_UV2 and (uv.x<-.001 or uv.x>1.001 or uv.y<-.001 or uv.y>1.001)):
						valid=false
						break
			expect(valid,label+" "+key+" texture channel "+str(channel))
		if normals.size()!=points.size() or indices.is_empty():
			expect(false,label+" indexed surface with normals")
			continue
		for n in normals:
			if not n.is_finite() or absf(n.length_squared()-1.)>.01:
				expect(false,label+" unit normals")
				break
		for j in range(0,indices.size(),3):
			var a=indices[j]
			var b=indices[j+1]
			var c=indices[j+2]
			var face=(points[c]-points[a]).cross(points[b]-points[a])
			var size=face.length()
			area+=size
			volume+=face.dot(points[a])
			weighted+=(points[a]+points[b]+points[c])*(size/3.)
			if face.dot(normals[a]+normals[b]+normals[c])<0.: reversed+=size
	expect(mapped,label+" costume material")
	expect(area>.001 and volume>.0 and weighted.is_finite() and reversed<area*.01,label+" outward surfaces")
	return weighted/maxf(area,.0001)

func variant(slot):
	player.switch_to(slot)
	player.swap=0.
	player.camera_step(DT)
	var label=player.NAMES[slot]
	var paired=slot in player.PAIRS.values()
	var rig=player.rig
	expect(player.hands.size()==(2 if paired else 1) and paired==is_instance_valid(rig.offhand),label+" pose count")
	var right=Vector3.ZERO
	for hand in player.hands:
		var model=hand.node.get_child(0)
		var expected=[]
		var gloves=0
		for piece in meshes(model):
			if piece==hand.light: continue
			if not costume(piece):
				expected.append(piece.mesh)
				continue
			var center=inspect(piece,label+" "+piece.name)
			expect(piece.layers==8 and piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,label+" eye layer")
			if piece.name=="Gauntlet":
				if hand.side>0: right=center
				else:
					expect(absf(right.x)>.005 and center.distance_to(Vector3(-right.x,right.y,right.z))<.001,label+" mirrored glove")
			if piece.is_visible_in_tree():
				gloves+=1
				expect(in_view(piece),label+" "+piece.name+" projected")
		var supported=player.MODEL[slot] in [2,3,4,7,10,11,12] and not paired
		expect(gloves==(2 if supported else 1) and (not supported or (hand.support and hand.support.visible)),label+" unique sleeves")
		# The avatar shares accessories. Its hands belong to the skeleton.
		var holder=rig.prop if hand.side>0 else rig.offhand
		for copy in meshes(holder):
			expect(copy.layers==4 and copy.mesh in expected,label+" photo accessory")
			expected.erase(copy.mesh)
		expect(expected.is_empty() and holder.is_visible_in_tree(),label+" complete photo costume")
	if player.action.glove:
		for t in [.0,.26,.48,.65,.90,1.]:
			player.reload_time=player.reload_duration*(1.-t)
			player.camera_step(DT)
			expect(player.action.glove.visible!=player.hands[0].support.visible,label+" exclusive left hand at "+str(t))
			if t in [.48,.65]: expect(in_view(player.action.glove),label+" replacement pose projected")
	game.photo.begin()
	expect(game.state=="photo" and game.camera.cull_mask&4 and not game.camera.cull_mask&8 and not game.field.world_glove.visible,label+" photo isolation")
	game.photo.finish()

func field_pose():
	var field=game.field
	var rig=player.rig
	for piece in meshes(field.palm):
		inspect(piece,"field "+piece.name)
		expect(piece.layers==8,"field eye layer")
	var palm=field.palm.find_child("Palm",true,false)
	# The extended right thumb reaches farther to screen left than the
	# little finger reaches to the right in local palm space.
	expect(palm.mesh.get_aabb().get_center().x<-.005,"open glove handedness")
	var world=field.world_glove
	expect(world.layers==4 and world.mesh==palm.mesh and meshes(world).is_empty(),"only open glove copied to avatar")
	field.switch(true)
	for pitch in [-.9,.0,.9]:
		player.pitch=pitch
		player.camera_step(DT)
		field.update(DT,.3)
		expect(in_view(palm),"open glove in view")
		game.photo.begin()
		var wrist=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id.WristL)
		expect(world.visible and not rig.prop.visible and not rig.offhand.visible,"field replaces both accessories")
		var nearest=INF
		for s in world.mesh.get_surface_count():
			for point in world.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				nearest=minf(nearest,wrist.origin.distance_to(world.global_transform*point))
		expect(nearest<.045 and rig.skeleton.get_bone_pose_scale(rig.id.WristL).x<.1,"open glove on hidden wrist")
		game.photo.finish()
	field.switch(false)
	field.update(DT,.3)
	player.camera_step(DT)
	expect(not field.palm.visible and not world.visible and rig.prop.visible and rig.offhand.visible and rig.skeleton.get_bone_pose_scale(rig.id.WristL).is_equal_approx(Vector3.ONE),"original hands restored")

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	player=game.player
	for slot in player.NAMES.size(): variant(slot)
	var quick=player.throwing_hand.find_child("Gauntlet",true,false)
	inspect(quick,"quick pose")
	player.quick=true
	player.cooking=true
	player.camera_step(DT)
	expect(in_view(quick),"quick glove in view")
	player.cooking=false
	player.quick=false
	player.switch_to(player.PAIRS[0])
	field_pose()
	for role in 4:
		var actor=game.spawn(0 if role==0 else 1,Vector3(role,0.,0.),role)
		for piece in meshes(actor.rig.skeleton):
			if costume(piece): expect(not piece.is_visible_in_tree(),"no spare arm for role "+str(role))
	if not failed: print("VIEW_ART OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
