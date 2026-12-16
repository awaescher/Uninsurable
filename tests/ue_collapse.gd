extends SceneTree
## Headless cost of the same three collapse waves with a staged simulation.
## Run with --fixed-fps 12 -- --smoke --menu and a final mode argument.
var game
var writer

func _initialize():
	stage.call_deferred()

func stage():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or args[-1] not in ["native","cpu","off"]:
		push_error("Expected native, cpu or off as the final argument")
		quit(1)
		return
	var mode=args[-1]
	writer=load("res://src/ue_geometry.gd").new()
	writer.particles.native_slivers=mode=="native"
	game=load("res://scenes/atrium.tscn").instantiate()
	root.add_child(game)
	game.test_type="display"
	game.mode=1
	game.start()
	game.effects.gravel.seed=718
	game.shake=0.
	seed(9214)
	var queue=[]
	for s in game.hall.sections.values():
		if s.kind=="pillar" and s.p.y<1.6: queue.append(s)
	queue.sort_custom(func(a,b):return a.p.z>b.p.z if a.p.z!=b.p.z else a.p.x>b.p.x)
	if queue.size()<12:
		push_error("Expected at least twelve Lobby pillars")
		quit(1)
		return
	var begin=Time.get_ticks_usec()
	var phy=Engine.get_physics_frames()
	var export_time=0
	var bytes=0
	for i in 168:
		if i in [24,60,96]:
			for j in 4:
				var s=queue.pop_front()
				game.hall.remove_section(s.id,s.p,Vector3.LEFT,false)
		await process_frame
		if mode!="off":
			var b=StreamPeerBuffer.new()
			var t=Time.get_ticks_usec()
			writer.append_frame(game,b,i==0)
			export_time+=Time.get_ticks_usec()-t
			bytes+=b.get_size()
		if i%12==11:
			var now=Time.get_ticks_usec()
			var ticks=Engine.get_physics_frames()-phy
			if i>=12 and ticks!=90:
				push_error("Expected 90 physics ticks per 12 iterations. Run with --fixed-fps 12")
				quit(1)
				return
			print("LAB ",mode," ",(i+1)/12," ticks ",ticks," pieces ",game.effects.fragments.size(),
				" rocks ",game.effects.deposits.count," total ",now-begin," geo ",export_time," bytes ",bytes)
			begin=now
			bytes=0
			export_time=0
			phy=Engine.get_physics_frames()
	game.shutdown()
