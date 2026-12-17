extends RefCounted
# Map physical inputs onto stable action IDs. An occupied key swaps both actions.
# Negative codes distinguish mouse buttons from physical keyboard codes.
const FIRE=-MOUSE_BUTTON_LEFT
const AIM=-MOUSE_BUTTON_RIGHT
const PREV=-MOUSE_BUTTON_WHEEL_UP
const NEXT=-MOUSE_BUTTON_WHEEL_DOWN
const WHEEL=[PREV,NEXT]
const HOLD=[KEY_CTRL,KEY_F,KEY_G,KEY_SHIFT,KEY_C,KEY_Q,KEY_E,KEY_W,KEY_S,KEY_A,KEY_D,FIRE,AIM]
const ACTIONS={
	FIRE:"ACT_FIRE",AIM:"ACT_AIM",
	KEY_P:"ACT_PHOTO",KEY_CTRL:"ACT_SLOW",KEY_F:"ACT_CATCH",KEY_G:"ACT_NOVA",KEY_SPACE:"ACT_JUMP",
	KEY_SHIFT:"ACT_SPRINT",KEY_ALT:"ACT_SLIDE",
	KEY_C:"ACT_CROUCH",KEY_Q:"ACT_LEAN_L",KEY_E:"ACT_LEAN_R",
	KEY_R:"ACT_RELOAD",
	KEY_W:"ACT_FORWARD",KEY_S:"ACT_BACK",KEY_A:"ACT_LEFT",KEY_D:"ACT_RIGHT",
	KEY_T:"ACT_LIGHT",KEY_MINUS:"ACT_STAKE",KEY_N:"ACT_ADD",KEY_BACKSPACE:"ACT_RESET",
	PREV:"ACT_PREV",NEXT:"ACT_NEXT",
	KEY_1:"",KEY_2:"",KEY_3:"",KEY_4:"",KEY_5:"",KEY_6:"",KEY_7:"",KEY_8:"",KEY_9:"",KEY_0:""
}
var keys={}
var control_click=false
var native_mac=OS.get_name()=="macOS" and DisplayServer.get_name()!="headless"

func clear_buttons():
	control_click=false

func event_code(event):
	if event is InputEventKey: return event.physical_keycode if event.physical_keycode else event.keycode
	if not event is InputEventMouseButton: return KEY_NONE
	# Cocoa sends Ctrl+left as a right button pair even when Ctrl is released first.
	if native_mac and event.button_index==MOUSE_BUTTON_RIGHT:
		var emulate=event.ctrl_pressed if event.pressed else control_click
		control_click=event.pressed and emulate
		if emulate: return FIRE
	return -event.button_index

func down(id):
	var code=keys[id]
	if code>=0: return Input.is_physical_key_pressed(code)
	if control_click and code in [FIRE,AIM]: return code==FIRE
	return Input.is_mouse_button_pressed(-code)
# The Unreal viewport knows the layout of its headless simulation.
var after_zero_label=0

func _init():
	reset()

func reset():
	for id in ACTIONS: keys[id]=id

func allowed(code):
	if code in [KEY_NONE,KEY_UNKNOWN,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F3,KEY_F4,KEY_F11,KEY_META,KEY_CAPSLOCK]: return false
	return code>0 or code in [FIRE,AIM,-MOUSE_BUTTON_MIDDLE,PREV,NEXT,-MOUSE_BUTTON_XBUTTON1,-MOUSE_BUTTON_XBUTTON2]

func assign(id,code):
	if not ACTIONS.has(id) or not allowed(code): return false
	var used=keys.find_key(code)
	if (id in HOLD and code in WHEEL) or (used in HOLD and keys[id] in WHEEL): return false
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
	# Restore a complete valid permutation atomically, including wheel swaps.
	if ACTIONS.keys().all(func(id):return saved.has(id) and saved[id] is int and allowed(saved[id]) and not (id in HOLD and saved[id] in WHEEL)):
		var occupied={}
		for id in ACTIONS: occupied[saved[id]]=true
		if occupied.size()==ACTIONS.size():
			for id in ACTIONS: keys[id]=saved[id]
			return
	for id in ACTIONS:
		if saved.has(id) and saved[id] is int: assign(id,saved[id])

func action(physical):
	var id=keys.find_key(physical)
	return KEY_NONE if id==null else id

func name_for(id):
	var code=keys[id]
	if code<0:
		if code in WHEEL: return tr("KEY_WHEEL")+(" ↑" if code==PREV else " ↓")
		return tr("KEY_MOUSE")+" "+str({-8:4,-9:5}.get(code,-code))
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
