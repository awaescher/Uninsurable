extends RefCounted
# Map physical inputs onto stable action IDs. An occupied key swaps both actions.
const ACTIONS={
	KEY_P:"ACT_PHOTO",KEY_CTRL:"ACT_SLOW",KEY_F:"ACT_CATCH",KEY_G:"ACT_NOVA",KEY_SPACE:"ACT_JUMP",
	KEY_SHIFT:"ACT_SPRINT",KEY_ALT:"ACT_SLIDE",
	KEY_C:"ACT_CROUCH",KEY_Q:"ACT_LEAN_L",KEY_E:"ACT_LEAN_R",
	KEY_R:"ACT_RELOAD",
	KEY_W:"ACT_FORWARD",KEY_S:"ACT_BACK",KEY_A:"ACT_LEFT",KEY_D:"ACT_RIGHT",
	KEY_T:"ACT_LIGHT",KEY_MINUS:"ACT_STAKE",KEY_N:"ACT_ADD",KEY_BACKSPACE:"ACT_RESET"
}
var keys={}
# The Unreal viewport knows the layout of its headless simulation.
var after_zero_label=0

func _init():
	reset()

func reset():
	for id in ACTIONS: keys[id]=id

func allowed(code):
	if code in [KEY_NONE,KEY_UNKNOWN,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F3,KEY_F11,KEY_META,KEY_CAPSLOCK]: return false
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
	# Pre-0.9.35 profiles had separate dive and elevator actions. Migrate
	# custom bindings first, including physical Z for the old German Y.
	if saved.has(KEY_Y) or saved.has(KEY_X):
		saved=saved.duplicate()
		var slow=saved.get(KEY_V,KEY_V)
		var catch_key=saved.get(KEY_Y,KEY_Y)
		saved[KEY_CTRL]=KEY_CTRL if slow==KEY_V else slow
		saved[KEY_F]=KEY_F if catch_key in [KEY_Y,KEY_Z] else catch_key
		saved.erase(KEY_ALT)
	# Migrate the original DORN shortcut, retaining explicit rebindings.
	if saved.has(KEY_B) and not saved.has(KEY_MINUS):
		saved=saved.duplicate()
		if saved[KEY_B]!=KEY_B: saved[KEY_MINUS]=saved[KEY_B]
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
		KEY_MINUS:
			var label=after_zero_label
			if DisplayServer.get_name()!="headless":
				label=DisplayServer.keyboard_get_label_from_physical(KEY_MINUS)
			return String.chr(label) if label>=33 and label<=65535 else "-"
		KEY_SPACE:return tr("KEY_SPACEBAR")
		KEY_SHIFT:return "SHIFT"
		KEY_CTRL:return tr("KEY_CONTROL")
		KEY_BACKSPACE:return tr("KEY_BACK")
	if DisplayServer.get_name()!="headless": code=DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code).to_upper()
