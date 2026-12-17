extends Control
var game
var page="home"
var hits=[]
var lens
var index=0
var cursor=0
var settings_rows=[]
var setting="quality"
var viewport_scale=1.
var shift=Vector2.ZERO
var hot=Vector2.ZERO
var regular=SystemFont.new()
var heavy=SystemFont.new()
var mono=SystemFont.new()
var display=SystemFont.new()
var screen_size=Vector2(1600,900)
const PAPER=Color("f3f4ea")
const AMBER=Color("ffb456")
const FADE=Color("a0b4b1")
const GREEN=Color("78e4cd")
const INK=Color("081415")
const LINE=Color("adc4c542")
const RED=Color("ff7958")
const PLATE=Color("061110cc")
var listening=KEY_NONE
var bind_note=""
var controls_origin="home"

func digit(slot):
	if slot==game.PLAYER.DORN: return game.bindings.name_for(KEY_MINUS)
	if slot==game.PLAYER.NOVA: return game.bindings.name_for(KEY_G)
	return game.bindings.name_for(KEY_0+game.PLAYER.DIGIT[slot])

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for f in [regular,heavy]:
		f.font_names=PackedStringArray(["Avenir Next","Segoe UI","DejaVu Sans"])
	heavy.font_weight=700
	display.font_names=PackedStringArray(["Avenir Next Condensed","Bahnschrift","DejaVu Sans Condensed","Arial"])
	display.font_weight=900
	for font in [display,regular,heavy,mono]:
		font.fallbacks=[preload("res://i18n/UninsurableUI.otf")]
	mono.font_names=PackedStringArray(["Menlo","Consolas","DejaVu Sans Mono"])
	lens=ColorRect.new()
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens.show_behind_parent=true
	add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.material=ShaderMaterial.new()
	lens.material.shader=preload("res://shaders/lens.gdshader")

func word(s,x,y,fs=20,col=PAPER,font=null,align=0,length=-1):
	if font==null: font=regular
	if length>0:
		while fs>11 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>length:
			fs-=1
	if align!=0: x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*align
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,length,fs,col)

func box(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),col)

func line(x,y,x2,y2,col=LINE,thick=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),col,thick,true)

func target(x,y,w,h,action):
	var r=Rect2(x,y,w,h)
	hits.append([r,action])
	return r.has_point(hot)

func emblem(x,y,r,col):
	for a in [0.,PI]:
		draw_arc(Vector2(x,y),r,a-1.09,a+1.64,55,col,2.4,true)
	line(x+r*.51,y-r*1.25,x-r*.51,y+r*1.25,AMBER,2.6)

func action_button(text,id,x,y,w=256,h=54,selected=false):
	var over=target(x,y,w,h,id)
	if selected:
		box(x,y,w,h,PAPER if over else AMBER)
		word(text,x+20,y+h*.5+7.,19,INK,heavy,0,w-70)
		word("↗",x+w-30,y+h*.5+8.,23,INK,heavy,.5)
	else:
		box(x,y,w,h,Color("d4f5ea23") if over else Color("22403d54"))
		if over:box(x,y,3,h,AMBER)
		word(text,x+15,y+h*.5+6.,17,AMBER if over else PAPER,heavy,0,w-26)

func option_targets(id,y,x,w):
	if page=="settings": settings_rows.append(id)
	# The arrows flank the value, not the entire row. This also applies
	# to the wider renderer options added by the Unreal viewport.
	var split=w-122
	var left=target(x,y,split,58,id+"-")
	var right=target(x+split,y,w-split,58,id+"+")
	return -1 if left else 1 if right else 0

func option(label,value,id,y,x=84,w=492,active=false):
	if page=="settings": active=id==setting
	var hover=option_targets(id,y,x,w)
	var left=hover<0
	var right=hover>0
	if left or right or active:
		box(x,y,w,58,Color("98b5ad1a"))
		box(x,y+15,2,28,AMBER)
	word(label,x+14,y+35,16,FADE,mono,0,w-260)
	word("‹",x+w-225,y+38,28,AMBER if left else FADE,regular,.5)
	word(value,x+w-122,y+36,18,AMBER if active else PAPER,heavy,.5,177)
	word("›",x+w-24,y+38,28,AMBER if right else FADE,regular,.5)
	line(x,y+58,x+w,y+58)

var language_origin="home"
var language_row=0
var language_codes=[""]+preload("res://src/languages.gd").NAMES.keys()

func language_button(x,y):
	var lang=game.languages
	action_button(tr("UI_LANGUAGE")+"    /    "+lang.active.to_upper()+"    [L]","languages",x,y,233,54)

func language_page():
	section(tr("UI_LANGUAGE"))
	var lang=game.languages
	for i in language_codes.size():
		var code=language_codes[i]
		var y=196+59*i
		var w=screen_size.x-170
		var over=target(85,y,w,56,"locale:"+code)
		var picked=code==lang.preference
		if i==language_row or over:
			box(85,y,w,56,Color("98b5ad24"))
			box(85,y+10,3,36,AMBER)
		var label=lang.NAMES[code] if i else tr("UI_SYSTEM")+"   /   "+lang.NAMES[lang.resolve(OS.get_locale())]
		word(code.to_upper() if i else "OS",108,y+36,17,FADE,mono)
		word(label,189,y+37,23,AMBER if picked else PAPER,heavy)
		if picked: emblem(screen_size.x-122,y+28,12,AMBER)
		line(85,y+57,screen_size.x-85,y+57)

func language_key(key):
	match key:
		KEY_UP,KEY_DOWN:
			language_row=posmod(language_row+(1 if key==KEY_DOWN else -1),language_codes.size())
		KEY_ENTER,KEY_KP_ENTER: command("locale:"+language_codes[language_row])
		KEY_ESCAPE: command("back")

func brand():
	emblem(102,77,16,PAPER)
	var build=tr("UI_BUILD_GODOT")%ProjectSettings.get_setting("application/config/version","dev")
	var build_width=mono.get_string_size(build,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	word(build,575,83,15,FADE,mono,1)
	var place=["AURELIA   /   "+tr("MAP_LOBBY")+" 01","AURELIA   /   "+tr("MAP_ATRIUM")+" 09","THERMA   /   "+tr("MAP_SPA")+" 03","FOLIO   /   "+tr("MAP_OFFICE")+" 12","EDEN   /   "+tr("MAP_GREENHOUSE"),tr("MAP_ARCHIVE")+"   /   "+tr("MAP_LIBRARY"),"NEON   /   "+tr("MAP_CLUB")][game.layout]
	word(place,139,83,15,FADE,mono,0,575-build_width-20-139)
	line(85,116,576,116)
	word(String(ProjectSettings.get_setting("application/config/name")).to_upper(),82,219,96,PAPER,display,0,509)
	language_button(screen_size.x-318,51)
	line(91,247,139,247,AMBER,3.)
	word(tr("UI_SOLO"),157,252,14,AMBER,mono)

func home():
	brand()
	var g=game
	for i in 3:
		var x=85+164*i
		var active=g.mode==i
		var over=target(x,293,161,53,"mode"+str(i))
		if active or over: box(x,293,161,53,Color("92baa524"))
		word(tr(g.MODES[i]),x+80,326,20,AMBER if active else PAPER,heavy,.5,151)
		line(x,346,x+161,346,AMBER if active else LINE,3. if active else 1.)
	var prev=target(46,293,39,53,"mode-")
	var next=target(574,293,39,53,"mode+")
	word("‹",65,327,26,AMBER if cursor==3 or prev else FADE,regular,.5)
	word("›",594,327,26,AMBER if cursor==3 or next else FADE,regular,.5)
	var intro=[
		[tr("INTRO_LIFT"),tr("INTRO_WAIT")],
		[tr("INTRO_WAVE")%g.bindings.name_for(KEY_N),tr("INTRO_RESET")%g.bindings.name_for(KEY_BACKSPACE)],
		[tr("INTRO_SURVIVE"),tr("INTRO_TORCH")%g.bindings.name_for(KEY_T)]][g.mode]
	for i in 2: word(intro[i],88,386+i*26,19,Color("cee1dc"),regular,0,486)
	option(tr("UI_MAP"),tr(g.ROOMS[g.layout]),"level",446,85,492,cursor==0)

	option(tr("UI_LIGHT"),tr(g.THEMES[g.theme]),"theme",504,85,492,cursor==1)
	option(tr("UI_DIFFICULTY"),tr(g.DIFFICULTY[g.difficulty]),"difficulty",562,85,492,cursor==2)
	action_button(tr("UI_START"),"start",85,665,492,56,true)
	action_button(tr("UI_OPTIONS"),"settings",85,732,151,51)
	action_button(tr("UI_CONTROLS"),"controls",244,732,164,51)
	action_button(tr("UI_ACH")+"  %02d"%g.records.earned.size(),"records",416,732,161,51)
	var end=target(85,807,160,50,"exit")
	word(tr("UI_QUIT"),88,839,16,AMBER if end else FADE,mono)
	word(tr("UI_BEST")+"   %07d"%g.records.highs.get(g.score_key(),0),577,839,16,FADE,mono,1)

func section(title_text):
	word(title_text,85,145,67,PAPER,display,0,screen_size.x-645)
	line(85,174,screen_size.x-85,174)
	action_button("‹    "+tr("UI_BACK"),"back",screen_size.x-257,88,172)

func preferences():
	action_button(tr("UI_CONTROLS"),"controls",screen_size.x-784,88,247,54)
	language_button(screen_size.x-510,88)
	section(tr("UI_OPTIONS"))
	var g=game
	var labels=[tr("OPT_QUALITY"),tr("OPT_RES"),tr("OPT_FULL"),tr("OPT_SENS"),tr("OPT_SHAKE"),tr("OPT_VOLUME"),tr("OPT_VOICES"),tr("OPT_MUSIC"),tr("OPT_VIBRATION"),tr("OPT_TRACES"),tr("OPT_GI"),tr("OPT_HITS")]
	var values=[tr(g.QUALITIES[g.quality]),(tr("OPT_AUTO_FPS")%g.auto_fps if g.scale_id==g.AUTO else str(roundi(g.SCALES[g.effective]*100))+" %"), tr("OPT_ON") if get_window().mode==Window.MODE_FULLSCREEN else tr("OPT_OFF"),"%d"%roundi(g.sensitivity*10000),"%d %%"%roundi(g.shake*100),"%d %%"%roundi(g.sound.output*100),"%d %%"%roundi(g.sound.voices.gain*100),tr("OPT_ON") if g.sound.music else tr("OPT_OFF"),tr("OPT_ON") if g.vibration else tr("OPT_OFF"),[tr("OPT_LIMIT"),tr("OPT_AUTO"),tr("OPT_ALL")][g.retention],[tr("OPT_AUTO"),tr("OPT_STANDARD"),tr("OPT_RAYS"),tr("OPT_PATHS")][g.indirect],tr("OPT_STRONG") if g.full_feedback else tr("OPT_SUBTLE")]
	if g.quality_auto: values[0]=tr("OPT_AUTO")+" · "+values[0]
	for i in labels.size():
		option(labels[i],values[i],["quality","scale","window","sens","shake","volume","voices","music","vibration","retention","indirect","feedback"][i],176+i*58,85,541)
	box(697,202,screen_size.x-784,657,Color("071312d9"))
	word(tr("OPT_DISPLAY"),739,262,21,AMBER,heavy)
	line(739,287,screen_size.x-136,287)
	word("%d %%"%roundi(g.SCALES[g.effective]*100),screen_size.x-132,262,21,GREEN,mono,1.)
	for j in 6:
		box(739+j*71,390,64,3,GREEN if j<=g.effective else Color("ffffff24"))
	word(tr("OPT_OUTPUT")+"     %d × %d"%[get_window().size.x,get_window().size.y],739,325,20,PAPER,mono)
	word(tr("OPT_MIRROR")+"     %d × %d"%[g.mirror.size.x,g.mirror.size.y],739,360,20,PAPER,mono)
	word(tr("TIP_RES")%g.auto_fps,739,425,20,FADE,regular,0,screen_size.x-870)
	word(tr("TIP_FSR"),739,458,20,FADE,regular,0,screen_size.x-870)
	word(tr("TIP_KEYS"),739,518,20,FADE,regular,0,screen_size.x-870)
	word(tr("OPT_TRACES"),739,579,19,AMBER,heavy)
	word(tr("TIP_KEEP"),739,616,18,FADE,regular,0,screen_size.x-870)
	word(tr("TIP_RAM"),739,646,18,FADE,regular,0,screen_size.x-870)
	word(tr("OPT_GI"),739,699,19,AMBER,heavy)
	word(tr("TIP_PATHS"),739,733,18,FADE,regular,0,screen_size.x-870)
	word("GPU  /  Ray Query %s    RT-Pipeline %s"%[tr("OPT_YES") if g.hw_query else tr("OPT_NO"),tr("OPT_YES") if g.hw_pipeline else tr("OPT_NO")],739,765,17,FADE,mono)
	word(tr("OPT_ACTIVE")+"   /   "+g.hall.bounce.backend(),739,802,18,GREEN)

func records_page():
	var rec=game.records
	section(tr("UI_ACH")+"   %02d / %02d"%[rec.earned.size(),rec.LIST.size()])
	var xstep=(screen_size.x-170)/2.
	for i in 16:
		var ix=index*16+i
		if ix>=rec.LIST.size(): break
		var r=rec.LIST[ix]
		var x=85.+int(i/8)*xstep
		var y=208.+i%8*69
		var on=rec.earned.has(r[2])
		emblem(x+20,y+27,11,AMBER if on else Color("506567"))
		word(tr(r[2]),x+55,y+25,20,AMBER if on else PAPER,heavy)
		word("%d   %s"%[r[1],tr("GOAL_"+r[0].to_upper())],x+55,y+49,16,FADE,regular,0,xstep-108)
		line(x,y+62,x+xstep-45,y+62)
	action_button("‹   "+tr("UI_PREV"),"prev",85,793,241)
	word("%d   /   4"%(index+1),390,826,18,PAPER,mono,.5)
	action_button(tr("UI_NEXT")+"   ›","next",455,793,182)
	word(tr("UI_GOALS"),screen_size.x-90,825,18,FADE,regular,1,screen_size.x-776)

func controls():
	section(tr("UI_CONTROLS"))
	action_button(tr("BIND_DEFAULT"),"defaults",screen_size.x-519,88,236)
	var ids=game.bindings.ACTIONS.keys()
	for i in ids.size():
		var x=85.+int(i/17)*(screen_size.x-170)/2.
		var y=207.+i%17*35
		var width=(screen_size.x-214)/2.
		var id=ids[i]
		var over=target(x,y-24,width,34,"bind"+str(id))
		if over or listening==id: box(x,y-24,width,34,Color("98b5ad28"))
		word(tr("BIND_PRESS") if listening==id else game.bindings.name_for(id),x+10,y,16,AMBER,mono,0,152)
		var label=game.bindings.ACTIONS[id]
		if label.is_empty():
			var slot=game.PLAYER.SLOTS[9 if id==KEY_0 else id-KEY_1]
			label=game.PLAYER.NAMES[slot].replace("CHROME",tr("ITEM_CHROME"))
			if game.PLAYER.PAIRS.has(slot): label+="  /  "+tr("ITEM_DUAL")
		else: label=tr(label)
		if id==KEY_SPACE: label+="   /   "+tr("ACT_DIVE")+" (+"+game.bindings.name_for(KEY_CTRL)+")"
		word(label,x+174,y,17,PAPER,heavy,0,width-181)
		line(x,y+10,x+width,y+10)
	var x=85.+(screen_size.x-170)/2.
	word("ESC / F3 / F4 / F11",x+10,767,14,FADE,mono,0,155)
	word(tr("BIND_FIXED"),x+174,767,16,FADE,regular,0,(screen_size.x-214)/2.-181)
	var note=tr("BIND_HELP")
	if listening!=KEY_NONE: note=tr("BIND_WAIT")
	word(note if bind_note=="" else bind_note,85,829,19,GREEN if bind_note=="" else AMBER)

func bind_key(code):
	bind_note=""
	if code!=KEY_ESCAPE:
		if not game.bindings.assign(listening,code):
			bind_note=tr("BIND_RESERVED")
			return
		game.save_options()
	listening=KEY_NONE

func paused():
	brand()
	var g=game
	if g.state=="pause":
		word(tr("UI_PAUSE"),86,353,52,PAPER,display)
		action_button(tr("UI_RESUME"),"resume",85,422,481,62,true)
		action_button(tr("UI_RESTART"),"start",85,499,481)
		action_button(tr("UI_OPTIONS"),"settings",85,565,236)
		action_button(tr("UI_CONTROLS"),"controls",330,565,236)
		action_button(tr("UI_ACH"),"records",85,630,481)
		action_button(tr("UI_HOME"),"menu",85,695,481)
	else:
		word(tr(g.title),86,352,58,GREEN if g.won else RED,display,0,484)
		word(tr(g.reason),89,398,19,PAPER,mono)
		var values=["%07d"%g.score,"%02d"%g.wave,"%.1f s"%g.elapsed,str(int(g.records.stats.get("kill",0))),str(g.hall.affected)]
		for i in 5:
			word([tr("UI_SCORE"),tr("UI_WAVE"),tr("UI_DURATION"),tr("UI_ENEMIES"),tr("HUD_OBJECTS")][i],89,454+40*i,16,FADE,mono)
			word(values[i],570,454+40*i,20,PAPER,mono,1)
		action_button(tr("UI_RETRY"),"start",85,664,481,65,true)
		action_button(tr("UI_HOME"),"menu",85,747,238)
		action_button(tr("UI_ACH"),"records",334,747,232)

func live():
	var g=game
	var p=g.player
	var w=screen_size.x
	var c=Vector2(w*.5,450.)
	var gap=lerpf(6.+p.speed*.62+absf(p.impulse.x)*99.,4.,p.aim)
	for d in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		if p.aim<.89:
			draw_line(c+d*gap,c+d*(gap+6.),Color("07100fab"),3.,true)
			draw_line(c+d*gap,c+d*(gap+6.),PAPER,1.4,true)
		if p.hit_time>0.:
			var diag=d.rotated(.7854)
			draw_line(c+diag*10.,c+diag*18.,AMBER,2.1,true)
	draw_circle(c,1.7-.64*p.aim,PAPER)
	var title=tr(["HUD_REACH","MODE_SANDBOX","MODE_HORDE"][g.mode]).to_upper()
	var lift=g.lift_action()
	if g.closing: title=tr("HUD_CLOSING")
	elif g.hall.cabin.retry>0.:
		title=tr("HUD_BLOCKED") if g.hall.cabin.blocked or g.hall.open_amount<1. else tr("HUD_RETRY")%ceili(g.hall.cabin.retry)
	elif lift=="ACT_CLOSE": title=tr(lift).to_upper()
	elif g.opened: title=tr("HUD_ENTER")
	elif g.called: title=tr("HUD_CALLED" if g.mode==1 else "HUD_WAIT")+"   %04.1f s"%g.lift_time
	box(44,40,299,71,PLATE)
	box(44,40,3,71,AMBER)
	word(title,61,69,18,PAPER,heavy,0,271)
	word(tr("HUD_ACTIVE")%[g.wave,g.enemies.size()],62,95,14,FADE,mono)
	# Keep the action on screen even at point blank range or facing out
	# of the cabin. Only the distant waypoint depends on the camera.
	if lift!="":
		box(c.x-184,c.y+82,368,54,PLATE)
		box(c.x-184,c.y+82,4,54,AMBER)
		word("[%s]   "%g.bindings.name_for(KEY_F)+tr(lift).to_upper(),c.x,c.y+117,21,AMBER,heavy,.5,338)
	elif g.mode==0 and not g.called:
		var goal=Vector3(0,3.54,-18.8)
		if not g.camera.is_position_behind(goal):
			var raw=g.camera.unproject_position(goal)
			var pos=(raw-shift)/viewport_scale
			if pos.distance_to(c)>42:
				pos.x=clamp(pos.x,50,w-50)
				pos.y=clamp(pos.y,114,731)
				draw_polyline(PackedVector2Array([pos+Vector2(-7,-3),pos+Vector2(0,4),pos+Vector2(7,-3)]),AMBER,2.,true)
	box(w-252,40,207,71,PLATE)
	word("%07d"%g.score,w-62,76,30,PAPER,mono,1)
	word(tr("HUD_STYLE")+"  × %.2f"%min(5.,1.+.15*g.combo),w-64,98,15,AMBER,mono,1)
	if g.streak>0: box(w-252,109,207*g.streak/4.2,2,AMBER)
	box(w-252,111,207,69,PLATE)
	var counts=[int(g.records.stats.get("kill",0)),p.shots,g.hall.affected]
	var labels=["HUD_KILLS","HUD_SHOTS","HUD_OBJECTS"]
	for i in 3:
		word(tr(labels[i]),w-236,131+19*i,14,FADE,regular,0,115)
		word(str(counts[i]),w-63,131+19*i,15,PAPER,mono,1,55)
	if g.style_time>0.:
		word("%s   +%d"%[tr(g.last_style).to_upper(),g.last_points],w-49,204,16,AMBER,mono,1)
	box(44,777,283,80,PLATE)
	word("+",61,815,28,RED if p.hp<28 else PAPER,heavy)
	word("%03d"%ceili(p.hp),94,815,31,PAPER,mono)
	word(tr("HUD_TIME")+"  %03d"%int(p.focus),310,814,16,GREEN,mono,1,118)
	box(63,829,245,4,LINE)
	box(63,829,245*p.hp*.01,4,RED if p.hp<28 else PAPER)
	box(63,839,245,4,LINE)
	box(63,839,245*p.focus*.01,4,GREEN)
	box(w-314,777,269,80,PLATE)
	var item=g.PLAYER.NAMES[p.equip].replace("DUO",tr("ITEM_DUAL")).replace("CHROME",tr("ITEM_CHROME"))
	word(item,w-295,809,17,PAPER,heavy,0,176)
	var hint="[%s]   %s  NOVA  %d"%[digit(p.equip),g.bindings.name_for(KEY_G),p.ammo[p.NOVA]]
	if p.equip==p.NOVA: hint="[%s]   "%digit(p.NOVA)+tr("HUD_HOLD")
	if p.cooking or p.windup>0.:
		var fraction=clampf(p.remaining/p.FUSE,0.,1.)
		var tint=RED if fraction<.4 else AMBER
		box(c.x-137,c.y+101,274,49,PLATE)
		word("NOVA    %.2f s    "%p.remaining+tr("HUD_RELEASE"),c.x,c.y+128,16,tint,mono,.5,259)
		box(c.x-123,c.y+137,246,4,LINE)
		box(c.x-123,c.y+137,246*fraction,4,tint)
	word(tr("HUD_RELOAD") if p.reload_time>0 else hint,w-295,836,15,AMBER,mono,0,180)
	word("%02d"%p.ammo[p.equip],w-65,830,39,PAPER,mono,1)
	if g.notice_time>0.:
		box(w*.5-183,41,366,62,PLATE)
		emblem(w*.5-150,72,13,AMBER)
		word(tr("HUD_UNLOCK"),w*.5-120,64,13,AMBER,mono)
		word(tr(g.notice),w*.5-120,89,18,PAPER,heavy,0,286)
	if g.cue_time>0.:
		var line_text=tr(g.cue)
		if g.cue=="INTRO_WAVE": line_text=line_text%g.cue_arg
		elif not g.cue_arg.is_empty(): line_text+="   "+g.cue_arg
		word(line_text,c.x,198,21,PAPER,heavy,.5,screen_size.x-120)
	if g.field.active:
		word(tr("HUD_FREEZE")+"    /    %02d"%g.field.held.size(),c.x,703,19,GREEN,mono,.5)
		word(tr("HUD_RETURN"),c.x,732,14,PAPER,mono,.5)
	elif p.slow:
		word(tr("HUD_SLOW"),c.x,714,16,GREEN,mono,.5)
		draw_arc(c,33,-PI*.5,TAU*p.focus*.01-PI*.5,67,GREEN,1.5,true)
	if not g.field.active:
		var hint_photo="[%s]   %s"%[g.bindings.name_for(KEY_P),tr("HUD_PHOTO")]
		var charge=g.field.charge
		if lift=="" and not g.closing and g.hall.cabin.retry<=0.:
			var verb=tr("HUD_FREEZE")
			if charge==g.field.REQUIRED: verb+="  /  "+tr("HUD_HOLD")
			hint_photo="[%s]   %s  %d/%d      "%[g.bindings.name_for(KEY_F),verb,charge,g.field.REQUIRED]+hint_photo
		word(hint_photo,63,738,15,GREEN if charge==g.field.REQUIRED else PAPER,mono,0,510)
	if g.show_fps:
		box(44,125,305,39,PLATE)
		word("%03d FPS   %d %%   %s"%[fps(),roundi(100*g.SCALES[g.effective]),tr(g.QUALITIES[g.quality])],60,152,16,GREEN,mono,0,279)

func fps():
	return Engine.get_frames_per_second()

func corner_fps():
	var y=900.+shift.y/viewport_scale
	box(screen_size.x-72,y-26,64,18,Color("061110ab"))
	word("%d FPS"%fps(),screen_size.x-13,y-13,12,PAPER,mono,1.,56)

func _draw():
	hits.clear()
	settings_rows.clear()
	viewport_scale=min(size.x/1440.,size.y/900.)
	if viewport_scale<=0.: return
	screen_size=Vector2(size.x/viewport_scale,900)
	shift=Vector2(0,(size.y-900.*viewport_scale)*.5)
	draw_set_transform(shift,0.,Vector2.ONE*viewport_scale)
	hot=(get_local_mouse_position()-shift)/viewport_scale
	if game.state=="photo":
		var photo=game.photo
		if photo.writing: return
		if photo.hints:
			corner_fps()
			box(43,38,311,52,PLATE)
			box(43,38,3,52,GREEN)
			word(tr("ACT_PHOTO").to_upper(),65,72,21,PAPER,heavy)
			word("%02d°"%roundi(game.camera.fov),330,72,21,GREEN,mono,1.)
			var b=game.bindings
			box(43,92,311,35,PLATE)
			word(tr("PHOTO_ADVANCE")%b.name_for(KEY_CTRL),65,115,16,AMBER if photo.advancing else GREEN,heavy,0,268)
			var keys=b.name_for(KEY_W)+b.name_for(KEY_A)+b.name_for(KEY_S)+b.name_for(KEY_D)
			box(43,786,screen_size.x-86,77,PLATE)
			word(tr("PHOTO_MOVE")%[keys,b.name_for(KEY_Q),b.name_for(KEY_E),b.name_for(KEY_SHIFT)],65,816,17,PAPER,mono,0,screen_size.x-130)
			word(tr("PHOTO_SAVE")%b.name_for(KEY_P),65,845,17,GREEN,mono,0,screen_size.x-130)
		if photo.timeout>0.:
			box(screen_size.x*.5-362,54,724,46,PLATE)
			word(photo.notice,screen_size.x*.5,84,17,GREEN,mono,.5,695)
		return
	var playing=game.state=="live"
	lens.material.set_shader_parameter("timewarp",float(playing and game.player.slow))
	lens.material.set_shader_parameter("overlay",0. if playing else 1.)
	lens.material.set_shader_parameter("damage",game.player.hurt_time*1.95 if playing else 0.)
	lens.material.set_shader_parameter("blackout",.56 if page!="home" else 0.)
	if playing and game.checks.caption!="":
		box(46,733,619,118,PLATE)
		box(46,733,4,118,AMBER)
		word(game.checks.caption,76,772,19,AMBER,mono)
		word(game.checks.details,76,818,25,PAPER,heavy)
		box(46,853,619*minf(game.frame/249.,1.),2,AMBER)
		return
	if playing:
		live()
		corner_fps()
		return
	match page:
		"languages":language_page()
		"settings":preferences()
		"controls":controls()
		"records":records_page()
		_:
			if game.state=="menu": home()
			else: paused()
	corner_fps()

func nav(code,reverse=false):
	if code==KEY_L and page in ["home","settings"]:
		command("languages")
		return
	if page=="records":
		if code==KEY_RIGHT: index=(index+1)%4
		if code==KEY_LEFT: index=posmod(index-1,4)
		return
	if page=="settings" and not settings_rows.is_empty():
		var row=maxi(0,settings_rows.find(setting))
		if code in [KEY_UP,KEY_DOWN,KEY_TAB]:
			var step=-1 if code==KEY_UP or (code==KEY_TAB and reverse) else 1
			setting=settings_rows[posmod(row+step,settings_rows.size())]
		if code in [KEY_LEFT,KEY_RIGHT]:
			command(settings_rows[row]+("+" if code==KEY_RIGHT else "-"))
		return
	if page!="home" or game.state!="menu":return
	if code==KEY_DOWN: cursor=(cursor+1)%4
	if code==KEY_UP: cursor=posmod(cursor-1,4)
	if code==KEY_TAB: cycle_mode(-1 if reverse else 1)
	if code in [KEY_LEFT,KEY_RIGHT]:
		if cursor==3: cycle_mode(1 if code==KEY_RIGHT else -1)
		else: command(["level","theme","difficulty"][cursor]+("+" if code==KEY_RIGHT else "-"))

func cycle_mode(step):
	command("mode"+str(posmod(game.mode+step,game.MODES.size())))

func click(pos,button):
	if listening!=KEY_NONE:
		bind_key(-button)
		return
	if page=="records" and button in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		command("prev" if button==MOUSE_BUTTON_WHEEL_UP else "next")
		return
	var previous=button in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_WHEEL_UP]
	if button not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_WHEEL_DOWN] and not previous: return
	for target_area in hits:
		if target_area[0].has_point((pos-shift)/viewport_scale):
			var id=target_area[1]
			if id.ends_with("+") or id.ends_with("-"):
				var row=id.left(-1)
				if page=="settings": setting=row
				command(id if button==MOUSE_BUTTON_LEFT else row+("-" if previous else "+"))
			elif id.begins_with("mode") and button!=MOUSE_BUTTON_LEFT:
				cycle_mode(-1 if previous else 1)
			elif button==MOUSE_BUTTON_LEFT: command(id)
			return

func command(id):
	var g=game
	g.sound.play("switch",-17.,1.28)
	listening=KEY_NONE
	bind_note=""
	if id.begins_with("bind"):
		listening=int(id.trim_prefix("bind"))
		return
	if id.begins_with("locale:"):
		g.languages.select(id.trim_prefix("locale:"))
		g.hall.localize_signs()
		g.save_options()
		page=language_origin
		return
	var amount=1 if id.ends_with("+") else -1
	match id:
		"mode-","mode+":
			cursor=3
			cycle_mode(amount)
			return
		"mode0","mode1","mode2":
			g.mode=int(id.right(1))
			if g.mode==2: g.theme=2
			elif g.theme==2: g.theme=0
			if g.theme!=g.hall.theme: g.clean()
		"defaults":
			g.bindings.reset()
			g.save_options()
		"voices-","voices+": g.sound.voices.level(g.sound.voices.gain+.1*amount)
		"start": g.start()
		"resume": g.pause_game()
		"menu": g.go_menu()
		"controls":
			controls_origin=page
			page=id
		"records","settings": page=id
		"languages":
			language_origin=page
			language_row=language_codes.find(g.languages.preference)
			page="languages"
		"back":
			page=language_origin if page=="languages" else controls_origin if page=="controls" else "home"
			g.save_options()
		"next","prev": index=posmod(index+(1 if id=="next" else -1),4)
		"exit":
			g.save_options()
			g.shutdown()
		"level-","level+":
			g.layout=posmod(g.layout+amount,7)
			cursor=0
			g.clean()
		"theme-","theme+":
			g.theme=posmod(g.theme+amount,4)
			cursor=1
			g.clean()
		"difficulty-","difficulty+":
			g.difficulty=posmod(g.difficulty+amount,3)
			cursor=2
		"window-","window+": g.toggle_window()
		"indirect-","indirect+":
			g.indirect=posmod(g.indirect+amount,4)
			g.apply_quality()
		"quality-","quality+":
			g.choose_quality(amount)
		"scale-","scale+":
			g.scale_id=posmod(g.scale_id+amount,7)
			g.apply_quality()
		"sens-","sens+": g.sensitivity=clampf(g.sensitivity+.0002*amount,.0004,.007)
		"shake-","shake+": g.shake=clampf(g.shake+.1*amount,0.,1.5)
		"volume-","volume+": g.sound.set_volume(clampf(g.sound.output+.1*amount,0.,1.))
		"retention-","retention+":
			g.retention=posmod(g.retention+amount,3)
			g.update_retention()
		"feedback-","feedback+": g.full_feedback=not g.full_feedback
		"vibration-","vibration+": g.vibration=not g.vibration
		"music-","music+": g.sound.music=not g.sound.music
	# Persist on change even if the player leaves with Escape or Alt+F4.
	if id.begins_with("mode") or ((id.ends_with("+") or id.ends_with("-")) and not id.begins_with("window")):
		g.save_options()
