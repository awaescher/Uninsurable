extends RefCounted
# Map physical inputs onto stable action IDs. An occupied key swaps both actions.
const ACTIONS={
	KEY_P:"Fotomodus",KEY_V:"Zeitlupe halten",KEY_Y:"Stillstand halten",KEY_G:"Nova halten / werfen",KEY_SPACE:"Springen / Wandabsprung",
	KEY_SHIFT:"Sprinten / Wandlauf",KEY_X:"Hechtsprung",KEY_ALT:"Hechtsprung (alternativ)",
	KEY_C:"Rutschen / Ducken",KEY_Q:"Nach links lehnen",KEY_E:"Nach rechts lehnen",
	KEY_R:"Nachladen",
	KEY_W:"Vorwärts",KEY_S:"Rückwärts",KEY_A:"Nach links",KEY_D:"Nach rechts",
	KEY_T:"Taschenlampe",KEY_F:"Aufzug rufen",KEY_N:"Welle im Freispiel",KEY_BACKSPACE:"Freispiel zurücksetzen"
}
var keys={}

func _init():
	reset()

func reset():
	for id in ACTIONS: keys[id]=id
	if DisplayServer.get_name()!="headless" and DisplayServer.keyboard_get_keycode_from_physical(KEY_Z)==KEY_Y: keys[KEY_Y]=KEY_Z

func allowed(code):
	if code in [KEY_NONE,KEY_UNKNOWN,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F3,KEY_F11,KEY_META,KEY_CAPSLOCK]: return false
	if code==KEY_CTRL and OS.get_name()=="macOS": return false
	return code<KEY_0 or code>KEY_9

func assign(id,code):
	if not ACTIONS.has(id) or not allowed(code): return false
	var used=keys.find_key(code)
	if used!=null: keys[used]=keys[id]
	keys[id]=code
	return true

func restore(saved):
	reset()
	if not saved is Dictionary: return
	for id in ACTIONS:
		var code=saved.get(id,keys[id])
		if code is int: assign(id,code)

func action(physical):
	if physical>=KEY_0 and physical<=KEY_9: return physical
	var id=keys.find_key(physical)
	return KEY_NONE if id==null else id

func name_for(id):
	var code=keys[id]
	match code:
		KEY_SPACE:return "LEER"
		KEY_SHIFT:return "SHIFT"
		KEY_CTRL:return "STRG"
		KEY_BACKSPACE:return "RÜCKTASTE"
	if DisplayServer.get_name()!="headless": code=DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code).to_upper()
