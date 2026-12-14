extends RefCounted
# Map physical inputs onto stable action IDs. An occupied key swaps both actions.
const ACTIONS={
	KEY_P:"ACT_PHOTO",KEY_V:"ACT_SLOW",KEY_Y:"ACT_CATCH",KEY_G:"ACT_NOVA",KEY_SPACE:"ACT_JUMP",
	KEY_SHIFT:"ACT_SPRINT",KEY_X:"ACT_DIVE",KEY_ALT:"ACT_DIVE_ALT",
	KEY_C:"ACT_SLIDE",KEY_Q:"ACT_LEAN_L",KEY_E:"ACT_LEAN_R",
	KEY_R:"ACT_RELOAD",
	KEY_W:"ACT_FORWARD",KEY_S:"ACT_BACK",KEY_A:"ACT_LEFT",KEY_D:"ACT_RIGHT",
	KEY_T:"ACT_LIGHT",KEY_F:"ACT_LIFT",KEY_N:"ACT_ADD",KEY_BACKSPACE:"ACT_RESET"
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
		KEY_SPACE:return tr("KEY_SPACEBAR")
		KEY_SHIFT:return "SHIFT"
		KEY_CTRL:return tr("KEY_CONTROL")
		KEY_BACKSPACE:return tr("KEY_BACK")
	if DisplayServer.get_name()!="headless": code=DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code).to_upper()
