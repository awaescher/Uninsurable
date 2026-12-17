extends SceneTree

func _initialize():
	var version=ProjectSettings.get_setting("application/config/version","")
	var credit=FileAccess.get_sha256("res://CREDITS.md")
	var expected=OS.get_cmdline_user_args()[0]
	var locales=load("res://src/languages.gd").new()
	locales.setup("")
	var complete=locales.NAMES.size()==10 and ResourceLoader.exists("res://i18n/UninsurableUI.otf")
	for locale in locales.NAMES:
		var catalog=load("res://i18n/game.%s.translation"%locale)
		complete=complete and catalog!=null and catalog.locale==locale
		for id in ["UI_BUILD_GODOT","UI_BUILD_UNREAL","UI_LANGUAGE","INTRO_LIFT","ACT_LIFT","HUD_ENTER","ACT_CLOSE","HUD_CLOSING","HUD_BLOCKED","HUD_RETRY","BIND_HELP","PHOTO_SAVE","ACH_BREAK_25"]:
			complete=complete and catalog and not catalog.get_message(id).is_empty()
	var count=0
	for family in ["pebble","scree","tinkle","land","clang","strike"]:
		for i in 4:
			var p="res://art/sound/%s%d.wav"%[family,i]
			if ResourceLoader.exists(p) and load(p) is AudioStreamWAV: count+=1
	var hero=load("res://art/visitor_face.png") is Texture2D and load("res://art/portrait_2.glb") is PackedScene
	var excluded=not DirAccess.dir_exists_absolute("res://_reference") and not DirAccess.dir_exists_absolute("res://captures")
	print("Content ",version," languages=",complete," credits_equal=",credit==expected," clips=",count," reference_excluded=",excluded," hero=",hero)
	quit(0 if ResourceLoader.exists("res://art/sound/skim.wav") and ResourceLoader.exists("res://art/sound/splash.wav") and ResourceLoader.exists("res://art/sound/wade.wav") and ResourceLoader.exists("res://art/sound/surge.wav") and ResourceLoader.exists("res://art/sound/felt.wav") and ResourceLoader.exists("res://art/sound/folio.wav") and ResourceLoader.exists("res://art/sound/veneer.wav") and ResourceLoader.exists("res://src/office.gd") and ResourceLoader.exists("res://src/eden.gd") and ResourceLoader.exists("res://src/neon.gd") and ResourceLoader.exists("res://src/archive.gd") and ResourceLoader.exists("res://src/venue.gd") and ResourceLoader.exists("res://art/sound/rainhouse.wav") and ResourceLoader.exists("res://art/sound/thunder.wav") and ResourceLoader.exists("res://art/sound/pulse.wav") and ResourceLoader.exists("res://src/conservatory.gd") and ResourceLoader.exists("res://src/garden_paths.gd") and ResourceLoader.exists("res://shaders/teak.gdshader") and ResourceLoader.exists("res://shaders/linen.gdshader") and ResourceLoader.exists("res://shaders/library_joinery.gdshader") and ResourceLoader.exists("res://src/path_cache.gd") and ResourceLoader.exists("res://src/shard_draw.gd") and ResourceLoader.exists("res://src/trim_draw.gd") and ResourceLoader.exists("res://src/section_batch.gd") and version==OS.get_cmdline_user_args()[1] and ProjectSettings.get_setting("application/config/name")=="Uninsurable" and credit==expected and excluded and complete and hero and count==24 else 1)
