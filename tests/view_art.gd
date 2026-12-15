extends SceneTree
# Exercise imported meshes and their live owners with the camera in play
# and in photo mode. Run headless after importing the game assets.
const COSTUME=["Gauntlet","Support","LoadingGlove","Palm","Sleeve"]
const DT=1./90.
var game
var player
var count=0
var failed=false
var art={}
var world_scale={}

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

func is_leather(mesh,s):
	return mesh.surface_get_material(s).resource_name.to_lower().begins_with("leather")

func in_view(piece):
	if not piece.is_visible_in_tree() or not (piece.layers & game.camera.cull_mask): return false
	var projected=0
	for s in piece.mesh.get_surface_count():
		# A sleeve or a stitch at the bottom of the image cannot stand in for a hand.
		if not is_leather(piece.mesh,s): continue
		var points=piece.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for i in range(0,points.size(),8):
			if game.camera.is_position_in_frustum(piece.global_transform*points[i]): projected+=1
			if projected>=3: return true
	return false

# Compare sparse samples in one model's coordinates, independent of the
# presentation scale. Several shared cells rule out a detached glove or a
# single loose thread. This is a proximity check, not a penetration test.
func gloves_adjacent(primary,secondary):
	var cells={}
	var local=primary.global_transform.affine_inverse()
	for piece in [primary,secondary]:
		var into_model=local*piece.global_transform
		for s in piece.mesh.get_surface_count():
			if not is_leather(piece.mesh,s): continue
			var points=piece.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for i in range(0,points.size(),8):
				var cell=Vector3i((into_model*points[i]/.01).floor())
				if piece==primary: cells[cell]=true
				elif cells.has(cell): cells[cell]=false
	return cells.values().count(false)>=3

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

# Inspect the same global transforms the Unreal bridge submits. Cancel
# translation and rotation only, so a scaled parent still affects the test.
func world_accessory(rig,holder,model,source,label):
	var remaining=source.duplicate()
	var frame=holder.global_transform.orthonormalized().affine_inverse()
	var bounds=AABB()
	for piece in meshes(holder):
		if not piece.is_visible_in_tree(): continue
		expect(piece.layers==rig.layer and piece.mesh in remaining,label+" unique world accessory")
		remaining.erase(piece.mesh)
		var pose=frame*piece.global_transform
		var size=pose.basis.get_scale()
		if not world_scale.has(model): world_scale[model]=size.x
		expect(size.is_equal_approx(Vector3.ONE*world_scale[model]),label+" same scale across pieces, sides and actors")
		var part=pose*piece.mesh.get_aabb()
		bounds=bounds.merge(part) if bounds.has_volume() else part
	expect(remaining.is_empty() and holder.is_visible_in_tree(),label+" complete world accessory")
	if not world_scale.has(model): return
	expect(world_scale[model]>=.45-.001 and world_scale[model]<=.85+.001,label+" world scale independent of eye art")
	var span=bounds.size[bounds.size.max_axis_index()]
	var height=rig.rest.Head.y*rig.skeleton.global_basis.y.length()
	expect(span>0. and span<height*(.25 if model in [0,2,5,6,8] else .6),label+" bounds relative to avatar")

func variant(slot):
	var previous=player.hands.duplicate()
	var previous_world=[player.rig.prop,player.rig.offhand]
	player.switch_to(slot)
	player.swap=0.
	player.camera_step(DT)
	var label=player.NAMES[slot]
	var paired=slot in player.PAIRS.values()
	var rig=player.rig
	# All switches run before the end-of-frame deletion queue drains.
	# The bridge must never submit the old sleeves along with the new pair.
	for old in previous:
		expect(not is_instance_valid(old.node) or not old.node.is_visible_in_tree(),label+" retired sleeves")
	for old in previous_world:
		expect(not is_instance_valid(old) or not old.is_visible_in_tree(),label+" retired world accessories")
	expect(player.hands.size()==(2 if paired else 1) and paired==is_instance_valid(rig.offhand),label+" pose count")
	var supported=slot!=player.NOVA and not paired
	var right=Vector3.ZERO
	for hand in player.hands:
		var model=hand.node.get_child(0)
		expect(model.global_basis.get_scale().is_equal_approx(Vector3.ONE*.39),label+" independent eye scale")
		var expected=[]
		var gloves=[]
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
				gloves.append(str(piece.name))
				expect(in_view(piece),label+" "+piece.name+" projected")
		gloves.sort()
		expect(gloves==(["Gauntlet","Support"] if supported else ["Gauntlet"]),label+" unique sleeves")
		expect(supported==(hand.support!=null and hand.support.is_visible_in_tree()),label+" support visibility")
		if player.MODEL[slot] in [0,5,6]:
			if hand.side<0:
				expect(hand.support==null,label+" mirrored asset omits spare sleeve")
			elif supported and hand.support:
				var primary=model.find_child("Gauntlet",true,false)
				expect(primary!=null and gloves_adjacent(primary,hand.support),label+" adjacent leather panels")
				player.aim=1.
				player.camera_step(DT)
				expect(in_view(primary) and in_view(hand.support),label+" both hands in close view")
				player.aim=0.
				player.camera_step(DT)
		# The avatar shares accessories. Its hands belong to the skeleton.
		var holder=rig.prop if hand.side>0 else rig.offhand
		if hand.side>0: art[player.MODEL[slot]]=expected
		world_accessory(rig,holder,player.MODEL[slot],expected,label)
	if player.action.glove:
		for t in [.0,.26,.48,.65,.90,1.]:
			player.reload_time=player.reload_duration*(1.-t)
			player.camera_step(DT)
			expect(player.action.glove.visible!=player.hands[0].support.visible,label+" exclusive left hand at "+str(t))
			if t in [.48,.65]: expect(in_view(player.action.glove),label+" replacement pose projected")
			if t==.48: quick_pose(label+" during hand swap",false)
	game.photo.begin()
	expect(game.state=="photo" and game.camera.cull_mask&4 and not game.camera.cull_mask&8 and not game.field.world_glove.visible,label+" photo isolation")
	expect(rig.layer==4 and rig.skin.layers==4 and rig.skin.is_visible_in_tree() and rig.face.layers==4 and rig.face.is_visible_in_tree(),label+" visible photo avatar")
	expect(rig.prop.is_visible_in_tree() and (not paired or rig.offhand.is_visible_in_tree()),label+" visible photo accessories")
	game.photo.finish()
	expect(game.camera.cull_mask&8 and not (game.camera.cull_mask&4),label+" photo avatar excluded from eye layer")
	if slot!=player.NOVA:
		quick_pose(label,paired)

func quick_pose(label,paired):
	# Quick gestures replace the second arm in both single and paired poses.
	var hand=player.hands[0]
	var secondary=player.hands[1].node if paired else hand.support
	if player.action.glove and player.action.glove.visible:
		secondary=player.action.glove
	if not is_instance_valid(secondary):
		expect(false,label+" secondary required")
		return
	var quick=player.throwing_hand.find_child("Gauntlet",true,false)
	player.quick=true
	player.cooking=true
	player.camera_step(DT)
	expect(in_view(quick) and not secondary.is_visible_in_tree(),label+" quick gesture replaces secondary")
	player.cooking=false
	player.windup=.12
	player.camera_step(DT)
	expect(not secondary.is_visible_in_tree(),label+" no secondary during transition")
	player.windup=0.
	player.quick=false
	player.camera_step(DT)
	expect(not quick.is_visible_in_tree() and secondary.is_visible_in_tree(),label+" secondary restored")

func field_transition(on,hz):
	# Keep the real order of camera motion followed by time-field motion.
	# An extra hand can be visible between two otherwise correct poses.
	var field=game.field
	var palm=field.palm.find_child("Palm",true,false)
	var primary=player.hands[0].node.find_child("Gauntlet",true,false)
	var other=player.hands[1].node.find_child("Gauntlet",true,false) if player.hands.size()==2 else player.hands[0].support
	field.switch(on)
	if not on: field.rebound=1.
	var overlap=false
	var delta=1./hz
	for _frame in ceili((.22 if on else .32)*hz):
		player.camera_step(delta)
		field.update(delta,delta)
		if other and primary.is_visible_in_tree() and in_view(palm) and in_view(primary) and in_view(other):
			overlap=true
	expect(not overlap,"no third glove on field "+("entry" if on else "exit")+" at "+str(hz)+" Hz")

func field_pose():
	var field=game.field
	var rig=player.rig
	var paired=player.hands.size()==2
	for piece in meshes(field.palm):
		inspect(piece,"field "+piece.name)
		expect(piece.layers==8,"field eye layer")
	var palm=field.palm.find_child("Palm",true,false)
	# The extended right thumb reaches farther to screen left than the
	# little finger reaches to the right in local palm space.
	expect(palm.mesh.get_aabb().get_center().x<-.005,"open glove handedness")
	var world=field.world_glove
	expect(world.layers==4 and world.mesh==palm.mesh and meshes(world).is_empty(),"only open glove copied to avatar")
	field_transition(true,30)
	field_transition(false,30)
	field_transition(true,90)
	for pitch in [-.9,.0,.9]:
		player.pitch=pitch
		player.camera_step(DT)
		field.update(DT,.3)
		player.camera_step(DT)
		expect(in_view(palm),"open glove in view")
		for hand in player.hands:
			expect(not hand.node.is_visible_in_tree(),"field hides first-person sleeves")
		game.photo.begin()
		var wrist=rig.skeleton.global_transform*rig.skeleton.get_bone_global_pose(rig.id.WristL)
		expect(world.visible and not rig.prop.visible and (not paired or not rig.offhand.visible),"field replaces accessories")
		var nearest=INF
		for s in world.mesh.get_surface_count():
			for point in world.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				nearest=minf(nearest,wrist.origin.distance_to(world.global_transform*point))
		expect(nearest<.045 and rig.skeleton.get_bone_pose_scale(rig.id.WristL).x<.1,"open glove on hidden wrist")
		game.photo.finish()
	field_transition(false,90)
	player.pitch=0.
	player.camera_step(DT)
	expect(not field.palm.visible and not world.visible and rig.prop.visible and (not paired or rig.offhand.visible) and rig.skeleton.get_bone_pose_scale(rig.id.WristL).is_equal_approx(Vector3.ONE),"original hands restored")
	for hand in player.hands:
		expect(hand.node.is_visible_in_tree() and (hand.support==null or hand.support.visible!=paired),"restored sleeve count")

func run():
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="show"
	game.mode=1
	game.start()
	game.set_physics_process(false)
	player=game.player
	for slot in player.NAMES.size(): variant(slot)
	inspect(player.throwing_hand.find_child("Gauntlet",true,false),"quick pose")
	for slot in [0,player.PAIRS[0]]:
		player.switch_to(slot)
		player.swap=0.
		field_pose()
	for role in 4:
		var actor=game.spawn(0 if role==0 else 1,Vector3(role,0.,0.),role)
		var rig=actor.rig
		var model=[0,2,2,12][role]
		var label="NPC "+str(role)
		expect(rig.layer==16 and (is_instance_valid(rig.offhand)==(role==2)),label+" world layer and accessory count")
		world_accessory(rig,rig.prop,model,art[model],label)
		if rig.offhand: world_accessory(rig,rig.offhand,model,art[model],label+" left")
		var hidden=0
		for piece in meshes(actor.rig.skeleton):
			if costume(piece):
				expect(not piece.visible,"no spare arm for role "+str(role))
				hidden+=1
		expect(hidden>0,"NPC fixture contains first-person art for role "+str(role))
	if not failed: print("VIEW_ART OK ",count," checks")
	game.exit_code=1 if failed else 0
	game.shutdown()
