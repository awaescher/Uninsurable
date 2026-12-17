extends SceneTree
# Run with -- --smoke --menu. Simulate an old selection in memory only.
var failed=false

func expect(value,message):
	if not value:
		printerr("FAIL ",message)
		failed=true

func _initialize():
	run.call_deferred()

func check_locales(game):
	var ui=game.overlay
	var lang=game.languages
	var system=lang.resolve(OS.get_locale())
	expect(lang.active==system and lang.preference=="","follow the system by default")
	expect(lang.resolve("ZH-Hans")=="zh" and lang.resolve("pt_BR")=="pt" and lang.resolve("xx")=="en","locale fallback")
	expect(game.name=="Uninsurable" and ProjectSettings.get_setting("application/config/name")==game.name,"application title")
	var sheet=FileAccess.open("res://i18n/game.csv",FileAccess.READ)
	var header=sheet.get_csv_line()
	expect(header.size()==11,"ten languages")
	var rows={}
	var font=load("res://i18n/UninsurableUI.otf")
	var glyphs={}
	while not sheet.eof_reached():
		var row=sheet.get_csv_line()
		if row.size()==1 and row[0]=="": continue
		expect(row.size()==header.size() and not rows.has(row[0]),"unique complete translation "+row[0])
		rows[row[0]]=row
	for code in lang.NAMES:
		var col=header.find(code)
		ui.nav(KEY_L)
		expect(ui.page=="languages","language shortcut")
		ui.command("locale:"+code)
		expect(lang.active==code and game.records.settings.language==code and ui.page=="home","language persists "+code)
		for label in get_nodes_in_group("translated_signs"):
			expect(label.text==label.get_meta("prefix")+game.tr(label.get_meta("message")),"sign "+code)
		for budget in [30,60]:
			for key in ["TIP_RES","OPT_AUTO_FPS"]:
				expect((game.tr(key)%budget).contains(str(budget)),"frame target "+code+" "+key)
		expect((game.tr("PHOTO_ADVANCE")%"CTRL").contains("CTRL"),"photo hint "+code)
		for key in rows:
			var message=String(game.tr(key))
			expect(not message.is_empty() and message==rows[key][col],"translation "+code+" "+key)
			for character in message:
				var cp=character.unicode_at(0)
				if not glyphs.has(cp):
					expect(font.has_char(cp),"missing character "+character)
					glyphs[cp]=true
			for token in ["%s","%02d"]:
				expect(message.count(token)==rows[key][1].count(token),"placeholder "+code+" "+key)
		for goal in game.records.LIST:
			expect(rows.has(goal[2]) and rows.has("GOAL_"+goal[0].to_upper()),"achievement "+goal[2])
	ui.command("settings")
	ui.command("languages")
	ui.language_key(KEY_DOWN)
	ui.language_key(KEY_ENTER)
	expect(lang.preference=="" and lang.active==system and ui.page=="settings","back to system language")
	ui.command("back")
	print("LANGUAGES ",header.size()-1," x ",rows.size()," messages")

func check_graphics(game):
	game.load_graphics({})
	expect(game.quality_auto and game.scale_id==game.AUTO,"new profiles start in Auto")
	game.load_graphics({"quality":game.PREVIOUS_QUALITY,"scale":game.PREVIOUS_SCALE})
	expect(game.quality_auto and game.scale_id==game.AUTO,"migrate the old default pair")
	game.load_graphics({"quality":1,"scale":3})
	expect(not game.quality_auto and game.quality==1 and game.scale_id==3,"keep custom settings")
	game.load_graphics({"quality":game.PREVIOUS_QUALITY,"scale":game.PREVIOUS_SCALE,"quality_auto":false})
	expect(not game.quality_auto and game.scale_id==game.PREVIOUS_SCALE,"explicit presets persist")
	game.load_graphics({})
	game.effective=5
	game.apply_quality()
	for i in 200: game.sample_window(10.)
	expect(game.quality==3,"sustained headroom allows Ultra")
	for i in 15: game.sample_window(75.)
	expect(game.quality==2 and game.keep_traces,"overload returns to High with debris intact")
	for i in 20: game.sample_window(50.)
	expect(game.effective<5,"auto resolution responds in the menu")
	var saved_target=game.auto_fps
	game.auto_fps=60
	game.effective=4
	game.apply_quality()
	# Finish one slow measurement window, then feed only the new scale's
	# samples during cooldown. Extra slow samples would skew the next mean.
	for i in 29: game.sample_window(22.)
	expect(game.effective==3,"60 FPS target responds at 45 FPS")
	for i in 200: game.sample_window(16.)
	expect(game.effective==3,"hold scale near 60 FPS")
	game.auto_fps=saved_target
	game.overlay.command("quality-")
	expect(not game.quality_auto and game.quality==3,"manual Ultra available")
	game.overlay.command("quality+")
	game.save_options()
	expect(game.records.settings.quality_auto and game.records.settings.scale==game.AUTO,"Auto survives save")

func check_arrows(menu,game):
	menu.hits.clear()
	menu.option_targets("level",446,85,492)
	menu.click(Vector2(352,475),MOUSE_BUTTON_LEFT)
	expect(game.layout==6,"visible left map arrow")
	menu.click(Vector2(553,475),MOUSE_BUTTON_LEFT)
	expect(game.layout==0,"visible right map arrow")
	menu.command("settings")
	menu.hits.clear()
	menu.settings_rows.clear()
	menu.option_targets("quality",176,85,541)
	menu.option_targets("scale",234,85,541)
	menu.click(Vector2(401,205),MOUSE_BUTTON_LEFT)
	expect(not game.quality_auto and game.quality==3,"visible left quality arrow")
	menu.click(Vector2(602,205),MOUSE_BUTTON_LEFT)
	expect(game.quality_auto,"visible right quality arrow")
	menu.nav(KEY_DOWN)
	menu.nav(KEY_LEFT)
	expect(game.scale_id==game.AUTO-1,"keyboard previous scale")
	menu.nav(KEY_RIGHT)
	expect(game.scale_id==game.AUTO,"keyboard next scale")
	menu.click(Vector2(602,263),MOUSE_BUTTON_RIGHT)
	expect(game.scale_id==game.AUTO-1,"right click reverses")
	menu.click(Vector2(401,263),MOUSE_BUTTON_WHEEL_DOWN)
	expect(game.scale_id==game.AUTO,"wheel forward")
	menu.command("back")

func run():
	var game=load("res://scenes/atrium.tscn").instantiate()
	game.records.settings={"layout":5,"selection":14,"loadout_version":3,"difficulty":1,"music":false}
	root.add_child(game)
	game.test_type="menu_test"
	var menu=game.overlay
	check_locales(game)
	check_graphics(game)
	expect(game.tester and game.records.memory,"profile isolation")
	expect(game.state=="menu" and game.layout==0 and game.hall.layout==0,"start in Lobby")
	expect(game.difficulty==1 and not game.sound.music,"other preferences survive")
	expect(menu.cursor==0,"level selected")
	menu.nav(KEY_UP)
	expect(menu.cursor==3,"select game modes")
	menu.nav(KEY_LEFT)
	expect(game.mode==2,"previous mode wraps")
	menu.nav(KEY_RIGHT)
	expect(game.mode==0,"next mode wraps")
	menu.nav(KEY_TAB,true)
	expect(game.mode==2,"reverse tab")
	menu.nav(KEY_TAB)
	expect(game.mode==0,"regular tab")
	menu.nav(KEY_UP)
	expect(menu.cursor==2,"wrap to difficulty")
	menu.nav(KEY_UP)
	expect(menu.cursor==1,"light")
	menu.nav(KEY_UP)
	menu.nav(KEY_LEFT)
	expect(game.layout==6 and menu.cursor==0,"wrap to Neon")
	expect(game.records.settings.room=="NEON","map saved on selection")
	menu.nav(KEY_RIGHT)
	expect(game.layout==0,"back to Lobby")
	check_arrows(menu,game)
	menu.command("mode1")
	menu.command("theme+")
	expect(game.records.settings.theme=="THEME_GOLD" and game.records.settings.mode=="MODE_SANDBOX","lighting and mode saved immediately")
	menu.command("theme-")
	menu.command("music+")
	expect(game.records.settings.music,"options persist without using Back")
	menu.command("start")
	expect(game.player.equip==0 and game.player.NAMES[0]=="ARGOS","Argos on entry")
	game.player.key(KEY_2)
	expect(game.player.equip==3,"switch still available")
	game.start()
	expect(game.player.equip==0,"Argos on restart")
	expect(not game.records.settings.has("selection") and game.records.settings.room=="MAP_LOBBY" and game.records.settings.mode=="MODE_SANDBOX","persist room and mode, reset loadout")
	for i in 45: await process_frame
	game.exit_code=1 if failed else 0
	if not failed: print("STARTUP OK")
	game.shutdown()
