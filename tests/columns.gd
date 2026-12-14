extends SceneTree
# Test the core independently of the face material. The regular core suite also
# exercises complete impacts through the cladding using the live game camera.
var failed=false
var count=0

func _initialize():
	run.call_deferred()

func expect(ok,label):
	count+=1
	if not ok:
		failed=true
		printerr("FAIL ",label)

# A scar crosses several blocks. The exposed lip must survive a rebuild
# without incrementing wear, opening another cell or moving the seam.
func chipped_edges():
	var faces=preload("res://src/spall.gd").new()
	var panel={"size":Vector3(1.14,1.14,.072),"veneer":true,"skin":5,"node":MeshInstance3D.new(),
		"sides":{},"loose":false,"origin":Vector3(1.21,.32,4.27),"collider":CollisionShape3D.new()}
	var patch=PackedVector2Array([Vector2(.23,.36),Vector2(.86,.24),Vector2(.78,.93),Vector2(.42,.71)])
	faces.stamp(panel,5,Vector2(.5,.5),.03,.024,patch,.014,true)
	var surface=panel.sides[5]
	var shoulder=0
	var seams=0
	var joined=true
	var peak=0.
	for key in surface.lip:
		var field=surface.lip[key]
		for k in field.size():
			if field[k]<=0.: continue
			peak=maxf(peak,field[k])
			if surface.cuts[key][k]==0.: shoulder+=1
			if k%faces.SIDE==0:
				seams+=1
				joined=joined and field[k]==surface.lip[key+Vector2i.LEFT][k+faces.GRID]
			if k<faces.SIDE:
				seams+=1
				joined=joined and field[k]==surface.lip[key+Vector2i.UP][k+faces.GRID*faces.SIDE]
	expect(shoulder>60 and peak<.022 and peak>.015,"raised mineral edge independent of wear")
	expect(joined and seams>3,"shared edges aligned across cut blocks")
	var state=faces.rng.state
	faces.rebuild(panel)
	var visible=panel.node.mesh.get_faces()
	var shell=Transform3D(Basis.from_scale(panel.size),Vector3.ZERO)*visible
	expect(panel.pierced and shell==panel.collider.shape.get_faces(),"fracture relief matches collision")
	faces.rebuild(panel)
	expect(visible==panel.node.mesh.get_faces() and faces.rng.state==state,"stable rebuilt fractures")
	panel.node.free()
	panel.collider.free()

func core_hit(h,s,strong):
	h.expose_core(s)
	var faces=h.structure_model.faces
	faces.masonry.split(s)
	var a=s.parts[0]
	var t=a[2]
	var dims=a[3].grid if a.size()>3 else Vector3i((t.basis.get_scale().abs()/.224).ceil())
	var col=dims.x>>1
	var row=dims.y>>1
	var x=(col+.5)/dims.x-.5
	var y=(row+.5)/dims.y-.5
	var pos=t*Vector3(x,y,.498)
	h.hit(s.id,pos,Vector3.BACK,5.25 if strong else 2.1,false,"cleave" if strong else "",Vector3.BACK,0)
	faces.flush()
	var panel=a[3]
	var depth=0
	for z in range(dims.z-1,-1,-1):
		if not panel.voids.has(Vector3i(col,row,z)): break
		depth+=1
	print("layout ",h.layout," strong ",strong," grid ",dims," depth ",depth," removed ",panel.voids.size())
	expect(depth==mini(dims.z,5 if strong else 3),"channel length")
	expect(panel.voids.size()>depth if strong else panel.voids.size()==depth,"width")
	expect(h.sections.has(s.id) and not s.get("severed",false),"rim carries the load")
	var from=t*Vector3(x,y,.505)
	var to=t*Vector3(x,y,-.505)
	if depth<dims.z:
		expect(h.game.ray(from,to,1).get("collider")==s.body,"rear wall retains collision")
	for i in 4:
		var r=h.game.ray(from,to,1)
		if r.is_empty() or r.collider!=s.body: break
		h.surface_hit(r,2.1,false,"",Vector3.BACK)
		faces.flush()
	expect(h.game.ray(from,to,1).is_empty() and h.game.ray(to,from,1).is_empty(),"opening both ways")
	var visible=Transform3D(Basis.from_scale(panel.size),Vector3.ZERO)*panel.node.mesh.get_faces()
	expect(not visible.is_empty() and panel.collider.shape.get_faces()==visible,"mesh and shell coincide")
	expect(h.sections.has(s.id) and h.game.effects.shafts.is_empty(),"through hole without toppling")

func passage(game,pose):
	var point=pose*Vector3(0.,.0625,0.)
	var reach=pose.basis.z*.505
	return game.ray(point+reach,point-reach,1).is_empty() and game.ray(point-reach,point+reach,1).is_empty()

# All cages share a straight template. Bending every bar in several
# courses and walls must never transfer damage between instances.
func reinforcement(h):
	var rest=h.rebar.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var normals=h.rebar.steel_source[Mesh.ARRAY_NORMAL].duplicate()
	var remaining={"pillar":10,"wall":2}
	var anchored=true
	var moved=0.
	var tilt=0.
	var embedded=true
	var count_before=h.rebar.bends
	for s in h.sections.values():
		if not remaining.get(s.kind,0) or s.has("cage"): continue
		remaining[s.kind]-=1
		h.expose_core(s)
		if s.kind=="pillar":
			for p in s.grain_pos:
				if maxf(absf(p.x),absf(p.z))>.735: embedded=false
		for local in s.steel_rest:
			var pose=s.steel.global_transform*local
			h.rebar.reveal(s,pose.origin,pose.basis.z.normalized())
		for bar in s.steel.get_children():
			if not bar is MeshInstance3D: continue
			var data=bar.mesh.surface_get_arrays(0)
			var bent:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var shading:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var basis=bar.global_transform.basis
			for i in bent.size():
				if absf(rest[i].y)>.799 and bent[i]!=rest[i]: anchored=false
				moved=maxf(moved,(basis*(bent[i]-rest[i])).length())
				tilt=maxf(tilt,shading[i].distance_to(normals[i]))
	expect(embedded,"all fresh aggregate centers embedded in concrete")
	expect(h.rebar.aggregate_mesh.get_faces().size()==36,"aggregate detail stays within twelve triangles")
	print("Steel bends ",h.rebar.bends-count_before," max displacement ",moved," m")
	expect(h.rebar.bends-count_before==174,"ten pillar cages and two wall grids")
	expect(h.rebar.steel_source[Mesh.ARRAY_VERTEX]==rest and h.rebar.steel_source[Mesh.ARRAY_NORMAL]==normals,"straight steel template stays intact")
	expect(anchored and moved>.1 and moved<.149,"bar ends stay fixed and local bends remain bounded (%f m)"%moved)
	expect(tilt>.1 and tilt<1.,"lighting normals follow the bend")

func fall(h,low):
	var above=h.sections.values().filter(func(s):return s.kind=="pillar" and s.p.distance_to(low.p+Vector3.UP*1.6)<.01)[0]
	core_hit(h,above,false)
	var opening=above.body.transform.affine_inverse()*above.parts[0][2]
	expect(passage(h.game,above.parts[0][2]),"open upper course")
	var faces=h.structure_model.faces
	var masonry=faces.masonry
	var core=low.parts[0]
	var panel=core[3]
	var island=Vector3i(0,5,0)
	for delta in [Vector3i.RIGHT,Vector3i.BACK,Vector3i.DOWN,Vector3i.UP]:
		masonry.release_cell(h,low,panel,core[2],island+delta,Vector3.BACK)
	masonry.finish_cut(h,low,panel,core[2],Vector3.BACK)
	expect(panel.voids.has(island) and not low.get("severed",false),"loose corner drops from the intact shaft")
	# A stepped cut leaves solid cells in every row. Only the last connecting
	# cell breaks the load path across the step.
	var last=Vector3i(0,1,0)
	for x in panel.grid.x:
		for z in panel.grid.z:
			var cell=Vector3i(x,1 if x<3 else 2,z)
			if cell!=last: masonry.release_cell(h,low,panel,core[2],cell,Vector3.BACK)
	masonry.finish_cut(h,low,panel,core[2],Vector3.BACK)
	expect(not low.get("severed",false),"remaining connection on a staggered row")
	var point=core[2]*((Vector3(last)+Vector3.ONE*.5)/Vector3(panel.grid)-Vector3.ONE*.5)
	h.hit(low.id,point,Vector3.BACK,2.1,false,"",Vector3.BACK,0)
	expect(not h.sections.has(low.id) and h.game.effects.shafts.size()==1,"staggered cut releases upper shaft")
	if h.game.effects.shafts.is_empty(): return
	var shaft=h.game.effects.shafts[0]
	var y=shaft.carrier.position.y
	for i in 25: await physics_frame
	expect(shaft.carrier.position.y<y-.1 and shaft.angle==0. and not shaft.settled,"vertical drop")
	expect(passage(h.game,shaft.landing[0].global_transform*opening),"opening while dropping")
	for i in 40: await physics_frame
	expect(shaft.settled and is_zero_approx(shaft.surface_y),"contact before rotation")
	for i in 40: await physics_frame
	expect(shaft.angle>0. and shaft.carrier.collision_layer!=0,"tilt with live shapes")
	expect(passage(h.game,shaft.landing[0].global_transform*opening),"opening while tipping")
	for i in 360:
		if h.game.effects.shafts.is_empty(): break
		await physics_frame
	expect(h.game.effects.shafts.is_empty() and not h.game.effects.wrecks.is_empty(),"settled wreck")

	var landed=h.sections.values().filter(func(s):return s.kind=="wreck" and s.rest_center==above.p)
	expect(landed.size()==1 and passage(h.game,landed[0].parts[0][2]),"opening after impact")

func pool(h):
	var fx=h.game.effects
	var post=h.sections[h.spa.piers[9]]
	var count_before=h.spa.water.counts.debris
	fx.detonate(post.p+Vector3.LEFT*1.1)
	expect(fx.shafts.size()==1 and not fx.shafts[0].settle_first,"close blast triggers a direct tip")
	for i in 410:
		if fx.shafts.is_empty(): break
		await physics_frame
	var wet=false
	var dry=false
	for id in fx.wrecks:
		if not h.sections.has(id): continue
		var wreck=h.sections[id]
		var floor_id=h.floor_below(wreck.p)
		var water=h.sections[floor_id].get("wet",false)
		wet=wet or water
		dry=dry or not water
		expect(wreck.get("natural",false) and absf(wreck.p.y-wreck.size.x*.5-h.paving_height(wreck.p,floor_id))<.1,"travertine rests on its own surface")
	expect(wet and dry and fx.shafts.is_empty(),"one shaft lands across the pool edge")
	expect(h.spa.water.counts.debris>count_before,"landing disturbs the pool")

func run():
	var args=OS.get_cmdline_user_args()
	if "--smoke" not in args or "--menu" not in args:
		quit(1)
		return
	chipped_edges()
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="columns_check"
	game.mode=1
	for layout in [1,2,3,4,5,6,0]:
		game.layout=layout
		game.start()
		await physics_frame
		var h=game.hall
		var posts=h.encounters.posts
		expect(posts.size()>=2,"test courses present")
		var low=h.sections[posts[0]]
		core_hit(h,low,false)
		core_hit(h,h.sections[posts[1]],true)
		if layout==2: await pool(h)
		if layout==0:
			await fall(h,low)
			reinforcement(h)
	game.exit_code=1 if failed else 0
	if not failed: print("COLUMNS OK ",count," checks")
	game.shutdown()
