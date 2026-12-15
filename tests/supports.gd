extends SceneTree
# Run with -- --smoke --menu --atrium. Use real maps and the live support queue.
var failed=false
var count=0

func expect(value,message):
	count+=1
	if not value:
		printerr("FAIL ",message)
		failed=true

func _initialize():
	run.call_deferred()

func remove(h,id):
	h.remove_section(id,h.sections[id].p,Vector3.DOWN,false)

func settle(h):
	for i in 240:
		await process_frame
		if h.pending.is_empty(): return
	expect(false,"support cascade did not finish")

func peel(h,post,index):
	var part=post.parts[index]
	var frame=part[2]
	h.structure_model.faces.strike(h,post,frame.origin,frame.basis.z.normalized(),12.,false,"deep",index)
	expect(part.size()>3 and part[3].loose and post.shapes[index].disabled,"facing and collision removed together")

func atrium(h):
	var post=h.sections.values().filter(func(s):return s.kind=="pillar" and s.p.y==4.)[0]
	var faces=post.anchors.keys()
	expect(faces.size()==4 and post.parts.size()-post.trim_start==20,"four clad faces with corner strips")
	peel(h,post,faces[0])
	expect(post.parts.size()-post.trim_start==14,"one face releases its four strips and two corner beads")
	for i in faces.slice(1):
		expect(not post.shapes[i].disabled and post.shapes[i].get_meta("panel_index")==i,"neighbouring colliders keep their panel indices")
	h.remove_section(post.id,post.p,Vector3.DOWN,true)
	expect(post.parts.size()-post.trim_start==14,"intact strips travel with the shaft")
	for i in 380:
		await process_frame
		if h.game.effects.shafts.is_empty(): break
	var wrecks=h.sections.values().filter(func(s):return s.kind=="wreck" and s.rest_center==post.p)
	expect(wrecks.size()==1,"damaged course lands as a wreck")
	if wrecks.is_empty(): return
	var wreck=wrecks[0]
	var initial=wreck.parts.size()
	peel(h,wreck,faces[2])
	expect(wreck.parts.size()<initial and wreck.parts.size()==wreck.rest_origins.size(),"landed strips release and preserve material origins")

func therma(h):
	var flights=h.spa.flights
	expect(flights.size()==8,"all eight stairways")
	for flight in flights:
		var foot=h.sections[flight.front()]
		var top=h.sections[flight.back()]
		var landing=h.sections[h.supports[top.id][0]]
		expect(h.supports[foot.id]==[h.floor_below(foot.p)],"foot rests on its own tile")
		expect(absf(landing.p.x-top.p.x)<.1 and absf(landing.p.z-top.p.z)<1.7,"landing touches the top step")
		if flight.size()==4:
			expect(landing.id in h.spa.galleries and h.supports[flight[1]]==[foot.id] and h.supports[flight[2]]==[top.id],"gallery carries the upper run")
		else:
			expect(landing.kind=="floor" and not landing.get("wet",false),"pool exit rests on the dry lip")
	remove(h,h.supports[flights[0].back()][0])
	remove(h,h.supports[flights[1].back()][0])
	remove(h,flights[3].front())
	await settle(h)
	expect(h.sections.has(flights[0][0]) and not h.sections.has(flights[0][1]),"pool lip failure stays local")
	expect(flights[1].map(func(id):return h.sections.has(id))==[true,true,false,false],"lost gallery drops its stair half")
	expect(flights[3].map(func(id):return h.sections.has(id))==[false,false,true,true],"lost foot drops the lower half")

func folio(h):
	var signs=h.sections.values().filter(func(s):return s.get("finish","")=="frame" and s.size.x>7.)
	expect(signs.size()==8,"eight room signs")
	for panel in signs:
		var roofs=[]
		for id in h.supports[panel.id]:
			var rod=h.sections[id]
			var roof=h.sections[h.supports[id][0]]
			roofs.append(roof.id)
			expect(roof.kind=="roof" and absf(roof.p.z-rod.p.z)<roof.size.z*.5,"rod under its actual roof tile")
		expect(roofs.size()==2 and roofs[0]!=roofs[1],"separate suspension points")
	var rods=h.supports[signs[0].id]
	var first=h.sections[rods[0]]
	h.hit(first.id,first.p,Vector3.RIGHT,2.)
	expect(not h.sections.has(first.id) and not h.pending.has(signs[0].id),"one rod can still carry the sign")
	remove(h,h.supports[rods[1]][0])
	await settle(h)
	expect(not h.sections.has(rods[1]) and not h.sections.has(signs[0].id) and h.sections.has(signs[1].id),"roof failure releases the last hanger and its sign")

func archive(h):
	var v=h.venue
	var direct=h.sections[h.sections[v.stacks.front()].boards[1][1]]
	var pieces=h.game.effects.fragments
	var start=pieces.size()
	for i in 4: h.hit(direct.id,direct.p,Vector3.BACK,1.)
	var chips=pieces.slice(start).filter(func(rb):return rb.get_child(0).shape is ConvexPolygonShape3D)
	expect(chips.size()>=2,"direct hit creates separate split wood hulls")
	var volume=0.
	for chip in chips:
		var mesh=chip.get_child(1)
		var vertices=mesh.mesh.get_faces()
		var fragment=0.
		for i in range(0,vertices.size(),3):
			var a=vertices[i]*mesh.scale
			var b=vertices[i+1]*mesh.scale
			var c=vertices[i+2]*mesh.scale
			fragment+=a.dot(b.cross(c))/6.
		volume+=absf(fragment)
	var expected=direct.size.x*direct.size.y*direct.size.z
	expect(volume>expected*.84 and volume<expected*1.01,"irregular pieces preserve the board volume apart from splinters")
	var flight=v.flights.values()[0].ids
	remove(h,flight[1])
	expect(h.sections.has(flight[2]) and h.sections.has(flight[3]),"stairs still attached at the top")
	remove(h,flight[4])
	expect(not h.sections.has(flight[2]) and not h.sections.has(flight[3]),"stairs fall without either end")
	var rack=h.sections[v.stacks.back()]
	for foot in rack.feet: remove(h,foot)
	expect(not h.sections.has(rack.id) and not rack.contents.any(func(id):return h.sections.has(id)),"unfastened bookcase falls apart")
	expect(v.falling.is_empty(),"local fractures never tip a whole case")
	var mounted=h.sections[v.mounted.back()]
	var middle=h.sections[mounted.boards[2][1]]
	for side in [0,2]: remove(h,mounted.boards[2][side])
	expect(not h.sections.has(middle.id) and not h.sections.has(middle.books),"wall shelf loses unsupported middle and books")
	var inner=v.galleries[12]
	var adjacent=h.dependents[inner]
	remove(h,inner)
	await settle(h)
	expect(adjacent.any(func(id):return not h.sections.has(id)) and adjacent.any(func(id):return h.sections.has(id)),"gallery overhang falls while anchored span survives")

func neon(h):
	var v=h.venue
	var shelf=h.supports[v.hero.flask][0]
	var lamp=h.dependents[shelf].filter(func(id):return h.sections[id].kind=="light")[0]
	remove(h,shelf)
	await settle(h)
	expect(not h.sections.has(lamp) and v.broken==9 and h.sections.has(v.bottles[28]),"one shelf loses its strip and its own bottles")
	var rack=h.supports[shelf][0]
	remove(h,rack)
	await settle(h)
	expect(v.broken==27 and h.sections.has(v.bottles[28]),"lost backboard releases only the rest of that bay")
	var slab=h.supports[v.bottles[76]][0]
	var base=h.supports[slab][0]
	var tiles=h.supports[base]
	expect(tiles.size()==4,"counter straddles four tiles")
	remove(h,tiles[0])
	expect(not h.pending.has(base),"three feet still carry the counter")
	for id in tiles.slice(1): remove(h,id)
	await settle(h)
	expect(not h.sections.has(base) and not h.sections.has(slab) and not h.sections.has(v.bottles[76]),"unsupported counter releases slab and bottle")
	expect(h.sections.has(v.bottles[75]) and h.sections.has(v.bottles[77]),"adjacent counters still have support")

func run():
	var args=OS.get_cmdline_user_args()
	if "--smoke" not in args or "--menu" not in args:
		quit(1)
		return
	var game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="support_test"
	game.mode=1
	for layout in [1,2,3,5,6]:
		game.layout=layout
		game.start()
		await process_frame
		match layout:
			1: await atrium(game.hall)
			2: await therma(game.hall)
			3: await folio(game.hall)
			5: await archive(game.hall)
			6: await neon(game.hall)
	game.exit_code=1 if failed else 0
	if not failed: print("SUPPORTS OK ",count," checks")
	game.shutdown()
