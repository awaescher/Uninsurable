extends SceneTree
# Run with -- --smoke --menu. Simulate an old selection in memory only.
var failed=false

func expect(value,message):
	if not value:
		printerr("FAIL ",message)
		failed=true

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	game.records.settings={"layout":5,"selection":14,"loadout_version":3,"difficulty":1,"music":false}
	root.add_child(game)
	game.test_type="menu_test"
	var menu=game.overlay
	expect(game.tester and game.records.memory,"profile isolation")
	expect(game.state=="menu" and game.layout==0 and game.hall.layout==0,"start in Lobby")
	expect(game.difficulty==1 and not game.sound.music,"other preferences survive")
	expect(menu.cursor==0,"level selected")
	menu.nav(KEY_UP)
	expect(menu.cursor==2,"wrap to difficulty")
	menu.nav(KEY_UP)
	expect(menu.cursor==1,"light")
	menu.nav(KEY_UP)
	menu.nav(KEY_LEFT)
	expect(game.layout==6 and menu.cursor==0,"wrap to Neon")
	menu.nav(KEY_RIGHT)
	expect(game.layout==0,"back to Lobby")
	menu.command("mode1")
	menu.command("start")
	expect(game.player.equip==0 and game.player.NAMES[0]=="ARGOS","Argos on entry")
	game.player.key(KEY_2)
	expect(game.player.equip==3,"switch still available")
	game.start()
	expect(game.player.equip==0,"Argos on restart")
	expect(not game.records.settings.has("selection") and not game.records.settings.has("layout"),"no persistence of loadout or map")
	for i in 45: await process_frame
	game.exit_code=1 if failed else 0
	if not failed: print("STARTUP OK")
	game.shutdown()
