extends Control
var game
var page="home"
var hits=[]
var lens
var index=0
var cursor=0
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

func digit(slot):
	if slot==game.PLAYER.NOVA: return game.bindings.name_for(KEY_G)
	return str(game.PLAYER.DIGIT[slot])

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for f in [regular,heavy]:
		f.font_names=PackedStringArray(["Avenir Next","Segoe UI","DejaVu Sans"])
	heavy.font_weight=700
	display.font_names=PackedStringArray(["Avenir Next Condensed","Bahnschrift","DejaVu Sans Condensed","Arial"])
	display.font_weight=900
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
		word(text,x+20,y+h*.5+7.,19,INK,heavy)
		word("↗",x+w-30,y+h*.5+8.,23,INK,heavy,.5)
	else:
		box(x,y,w,h,Color("d4f5ea23") if over else Color("22403d54"))
		if over:box(x,y,3,h,AMBER)
		word(text,x+15,y+h*.5+6.,17,AMBER if over else PAPER,heavy)

func option(label,value,id,y,x=84,w=492,active=false):
	var left=target(x,y, w*.5,58,id+"-")
	var right=target(x+w*.5,y,w*.5,58,id+"+")
	if left or right or active:
		box(x,y,w,58,Color("98b5ad1a"))
		box(x,y+15,2,28,AMBER)
	word(label,x+14,y+35,16,FADE,mono)
	word("‹",x+w-225,y+38,28,AMBER if left else FADE,regular,.5)
	word(value,x+w-122,y+36,18,AMBER if active else PAPER,heavy,.5)
	word("›",x+w-24,y+38,28,AMBER if right else FADE,regular,.5)
	line(x,y+58,x+w,y+58)

func brand():
	emblem(102,77,16,PAPER)
	word("v"+str(ProjectSettings.get_setting("application/config/version","dev")),575,83,15,FADE,mono,1)
	var place=["AURELIA   /   LOBBY 01","AURELIA   /   ATRIUM 09","THERMA   /   SPA 03","FOLIO   /   BÜRO 12","EDEN   /   GLASHAUS","ARCHIV   /   LESESAAL","NEON   /   CLUB"][game.layout]
	word(place,139,83,15,FADE,mono)
	line(85,116,576,116)
	var fs=96
	while display.get_string_size("LUNACY LOBBY",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>509: fs-=1
	word("LUNACY LOBBY",82,219,fs,PAPER,display)
	line(91,247,139,247,AMBER,3.)
	word("E I N Z E L S P I E L E R",157,252,14,AMBER,mono)

func home():
	brand()
	var g=game
	var modes=["Ausbruch","Freispiel","Horde"]
	for i in 3:
		var x=85+164*i
		var active=g.mode==i
		var over=target(x,293,161,53,"mode"+str(i))
		if active or over: box(x,293,161,53,Color("92baa524"))
		word(modes[i],x+80,326,20,AMBER if active else PAPER,heavy,.5)
		line(x,346,x+161,346,AMBER if active else LINE,3. if active else 1.)
	var intro=[
		["Erreiche den Aufzug und rufe ihn mit %s."%g.bindings.name_for(KEY_F),"Halte durch, bis sich die Türen öffnen."],
		["Mit %s rufst du eine Welle."%g.bindings.name_for(KEY_N),"Mit %s setzt du alles zurück."%g.bindings.name_for(KEY_BACKSPACE)],
		["Überlebe, so lange du kannst.","Mehr Kreaturen pro Welle. Licht mit %s."%g.bindings.name_for(KEY_T)]][g.mode]
	for i in 2: word(intro[i],88,386+i*26,19,Color("cee1dc"))
	option("SCHAUPLATZ",["LOBBY","ATRIUM","SPA","BÜRO","EDEN","ARCHIV","NEON"][g.layout],"level",446,85,492,cursor==0)

	option("LICHT",g.THEMES[g.theme],"theme",504,85,492,cursor==1)
	option("SCHWIERIGKEIT",g.DIFFICULTY[g.difficulty],"difficulty",562,85,492,cursor==2)
	action_button("RUN STARTEN","start",85,665,492,56,true)
	action_button("Optionen","settings",85,732,151,51)
	action_button("Steuerung","controls",244,732,164,51)
	action_button("Erfolge  %02d"%g.records.earned.size(),"records",416,732,161,51)
	var end=target(85,807,160,50,"exit")
	word("BEENDEN",88,839,16,AMBER if end else FADE,mono)
	word("BESTWERT   %07d"%g.records.highs.get(g.score_key(),0),577,839,16,FADE,mono,1)

func section(title_text):
	word(title_text,85,145,67,PAPER,display)
	line(85,174,screen_size.x-85,174)
	action_button("‹    ZURÜCK","back",screen_size.x-257,88,172)

func preferences():
	section("Optionen")
	var g=game
	var labels=["QUALITÄT","3D-AUFLÖSUNG","VOLLBILD","MAUSTEMPO","KAMERASTOSS","LAUTSTÄRKE","STIMMEN","MUSIK","VIBRATION","SPUREN","INDIREKTES LICHT","TREFFEREFFEKTE"]
	var values=[g.QUALITIES[g.quality],("AUTO · 30 FPS" if g.scale_id==g.AUTO else str(roundi(g.SCALES[g.effective]*100))+" %"), "AN" if get_window().mode==Window.MODE_FULLSCREEN else "AUS","%d"%roundi(g.sensitivity*10000),"%d %%"%roundi(g.shake*100),"%d %%"%roundi(g.sound.output*100),"%d %%"%roundi(g.sound.voices.gain*100),"AN" if g.sound.music else "AUS","AN" if g.vibration else "AUS",["BEGRENZT","AUTO","ALLE"][g.retention],["AUTO","STANDARD","STRAHLEN","LICHTPFADE"][g.indirect],"STARK" if g.full_feedback else "DEZENT"]
	for i in labels.size():
		option(labels[i],values[i],["quality","scale","window","sens","shake","volume","voices","music","vibration","retention","indirect","feedback"][i],176+i*58,85,541)
	box(697,202,screen_size.x-784,657,Color("071312d9"))
	word("BILD & LEISTUNG",739,262,21,AMBER,heavy)
	line(739,287,screen_size.x-136,287)
	word("%d %%"%roundi(g.SCALES[g.effective]*100),screen_size.x-132,262,21,GREEN,mono,1.)
	for j in 6:
		box(739+j*71,390,64,3,GREEN if j<=g.effective else Color("ffffff24"))
	word("Ausgabe     %d × %d"%[get_window().size.x,get_window().size.y],739,325,20,PAPER,mono)
	word("Spiegel     %d × %d"%[g.mirror.size.x,g.mirror.size.y],739,360,20,PAPER,mono)
	word("Auto passt die 3D-Auflösung an das Ziel von 30 FPS an.",739,425,20,FADE)
	word("Auto nutzt ab Hoch FSR 2 beim Hochskalieren.",739,458,20,FADE)
	word("F3 zeigt die Bildrate. F11 wechselt ins Vollbild.",739,518,20,FADE)
	word("SPUREN IM RAUM",739,579,19,AMBER,heavy)
	word("Auto hält ab Hoch alle Spuren bis zum Rundenende.",739,616,18,FADE)
	word("Lange Runs können mehr Speicher benötigen.",739,646,18,FADE)
	word("INDIREKTES LICHT",739,699,19,AMBER,heavy)
	word("Lichtpfade simulieren mehrere diffuse Reflexionen.",739,733,18,FADE)
	word("GPU  /  Ray Query %s    RT-Pipeline %s"%["JA" if g.hw_query else "NEIN","JA" if g.hw_pipeline else "NEIN"],739,765,17,FADE,mono)
	word("Aktiv   /   "+g.hall.bounce.backend(),739,802,18,GREEN)

func records_page():
	var rec=game.records
	section("Erfolge   %02d / %02d"%[rec.earned.size(),rec.LIST.size()])
	var xstep=(screen_size.x-170)/2.
	for i in 16:
		var ix=index*16+i
		if ix>=rec.LIST.size(): break
		var r=rec.LIST[ix]
		var x=85.+int(i/8)*xstep
		var y=208.+i%8*69
		var on=rec.earned.has(r[2])
		emblem(x+20,y+27,11,AMBER if on else Color("506567"))
		word(r[2],x+55,y+25,20,AMBER if on else PAPER,heavy)
		word("%d   %s"%[r[1],rec.LABEL[r[0]]],x+55,y+49,16,FADE)
		line(x,y+62,x+xstep-45,y+62)
	action_button("‹   ZURÜCKBLÄTTERN","prev",85,793,241)
	word("%d   /   4"%(index+1),390,826,18,PAPER,mono,.5)
	action_button("WEITER   ›","next",455,793,182)
	word("Ziele gelten jeweils für einen Run.",screen_size.x-90,825,18,FADE,regular,1)

func controls():
	section("Steuerung")
	action_button("Standardbelegung","defaults",screen_size.x-519,88,236)
	var ids=game.bindings.ACTIONS.keys()
	for i in ids.size()+3:
		var x=85.+int(i/12)*(screen_size.x-170)/2.
		var y=222.+i%12*48
		var width=(screen_size.x-240)/2.
		if i<ids.size():
			var id=ids[i]
			var over=target(x,y-30,width,49,"bind"+str(id))
			if over or listening==id: box(x,y-30,width,48,Color("98b5ad1a"))
			word("DRÜCKEN …" if listening==id else game.bindings.name_for(id),x+12,y,18,AMBER,mono,0,190)
			word(game.bindings.ACTIONS[id],x+211,y,19,PAPER)
		else:
			var fixed=[["LMT / RMT","Feuern / Zielen"],["1 – 0 / RAD","Ausrüstung / erneut für Duo"],["ESC / F3 / F11","Pause / Bildrate / Vollbild"]][i-ids.size()]
			word(fixed[0],x+12,y,17,FADE,mono)
			word(fixed[1],x+211,y,18,FADE)
		line(x,y+18,x+width,y+18)
	var note="Aktion anklicken und Taste drücken. Bereits belegte Tasten werden getauscht."
	if listening!=KEY_NONE: note="Neue Taste drücken. Esc bricht die Änderung ab."
	word(note if bind_note=="" else bind_note,85,829,19,GREEN if bind_note=="" else AMBER)

func bind_key(code):
	bind_note=""
	if code!=KEY_ESCAPE:
		if not game.bindings.assign(listening,code):
			bind_note="Diese Taste ist reserviert. Andere Taste wählen oder Esc drücken."
			return
		game.save_options()
	listening=KEY_NONE

func paused():
	brand()
	var g=game
	if g.state=="pause":
		word("PAUSE",86,353,52,PAPER,display)
		action_button("FORTSETZEN","resume",85,422,481,62,true)
		action_button("Neu starten","start",85,499,481)
		action_button("Optionen","settings",85,565,236)
		action_button("Steuerung","controls",330,565,236)
		action_button("Erfolge","records",85,630,481)
		action_button("Hauptmenü","menu",85,695,481)
	else:
		word(g.title,86,352,58,GREEN if g.won else RED,display)
		word(g.reason,89,398,19,PAPER,mono)
		var values=["%07d"%g.score,"%02d"%g.wave,"%.1f s"%g.elapsed,str(int(g.records.stats.get("kill",0))),str(g.hall.destroyed)]
		for i in 5:
			word(["PUNKTE","WELLE","DAUER","GEGNER","BRUCHSEGMENTE"][i],89,454+40*i,16,FADE,mono)
			word(values[i],570,454+40*i,20,PAPER,mono,1)
		action_button("NOCH EIN RUN","start",85,664,481,65,true)
		action_button("Hauptmenü","menu",85,747,238)
		action_button("Erfolge","records",334,747,232)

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
	var title=["AUFZUG ERREICHEN","FREISPIEL","HORDE"][g.mode]
	if g.mode==0:
		if g.opened: title="EINSTEIGEN"
		elif g.called: title="DURCHHALTEN   %04.1f s"%g.lift_time
		elif p.position.distance_to(Vector3(0,0,-18.5))<3.75: title="[%s]   AUFZUG RUFEN"%g.bindings.name_for(KEY_F)
	box(44,40,299,71,PLATE)
	box(44,40,3,71,AMBER)
	word(title,61,69,18,PAPER,heavy)
	word("WELLE  %02d   /   %02d  AKTIV"%[g.wave,g.enemies.size()],62,95,14,FADE,mono)
	if g.mode==0 and not g.called:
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
	word("STIL  × %.2f"%min(5.,1.+.15*g.combo),w-64,98,15,AMBER,mono,1)
	if g.streak>0: box(w-252,109,207*g.streak/4.2,2,AMBER)
	if g.style_time>0.:
		word("%s   +%d"%[g.last_style,g.last_points],w-49,141,16,AMBER,mono,1)
	box(44,777,283,80,PLATE)
	word("+",61,815,28,RED if p.hp<28 else PAPER,heavy)
	word("%03d"%ceili(p.hp),94,815,31,PAPER,mono)
	word("ZEIT  %03d"%int(p.focus),308,814,16,GREEN,mono,1)
	box(63,829,245,4,LINE)
	box(63,829,245*p.hp*.01,4,RED if p.hp<28 else PAPER)
	box(63,839,245,4,LINE)
	box(63,839,245*p.focus*.01,4,GREEN)
	box(w-314,777,269,80,PLATE)
	word(g.PLAYER.NAMES[p.equip],w-295,809,17,PAPER,heavy)
	var hint="[%s]   %s  NOVA  %d"%[digit(p.equip),g.bindings.name_for(KEY_G),p.ammo[p.NOVA]]
	if p.equip==p.NOVA: hint="[%s]   HALTEN"%digit(p.NOVA)
	if p.cooking or p.windup>0.:
		var fraction=clampf(p.remaining/p.FUSE,0.,1.)
		var tint=RED if fraction<.4 else AMBER
		box(c.x-137,c.y+101,274,49,PLATE)
		word("NOVA    %.2f s    LOSLASSEN"%p.remaining,c.x,c.y+128,16,tint,mono,.5)
		box(c.x-123,c.y+137,246,4,LINE)
		box(c.x-123,c.y+137,246*fraction,4,tint)
	word("LADEN" if p.reload_time>0 else hint,w-295,836,15,AMBER,mono,0,180)
	word("%02d"%p.ammo[p.equip],w-65,830,39,PAPER,mono,1)
	if g.notice_time>0.:
		box(w*.5-183,41,366,62,PLATE)
		emblem(w*.5-150,72,13,AMBER)
		word("ERFOLG",w*.5-120,64,13,AMBER,mono)
		word(g.notice,w*.5-120,89,18,PAPER,heavy)
	if g.cue_time>0.:
		word(g.cue,c.x,198,21,PAPER,heavy,.5)
	if g.field.active:
		word("STILLSTAND    /    %02d"%g.field.held.size(),c.x,703,19,GREEN,mono,.5)
		word("LOSLASSEN ZUM ZURÜCKSENDEN",c.x,732,14,PAPER,mono,.5)
	elif p.slow:
		word("Z E I T L U P E",c.x,714,16,GREEN,mono,.5)
		draw_arc(c,33,-PI*.5,TAU*p.focus*.01-PI*.5,67,GREEN,1.5,true)
	if not g.field.active and not p.slow:
		word("[%s]   STILLSTAND    [%s]   FOTO"%[g.bindings.name_for(KEY_Y),g.bindings.name_for(KEY_P)],63,738,15,GREEN,mono)
	if g.show_fps:
		box(44,125,305,39,PLATE)
		word("%03d FPS   %d %%   %s"%[Engine.get_frames_per_second(),roundi(100*g.SCALES[g.effective]),g.QUALITIES[g.quality]],60,152,16,GREEN,mono)

func _draw():
	hits.clear()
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
			box(43,38,311,52,PLATE)
			box(43,38,3,52,GREEN)
			word("FOTOMODUS",65,72,21,PAPER,heavy)
			word("%02d°"%roundi(game.camera.fov),330,72,21,GREEN,mono,1.)
			var b=game.bindings
			var keys=b.name_for(KEY_W)+b.name_for(KEY_A)+b.name_for(KEY_S)+b.name_for(KEY_D)
			box(43,786,screen_size.x-86,77,PLATE)
			word("%s  Fliegen     %s / %s  Höhe     %s  Schnell     RMT  Fein     Mausrad  Bildwinkel"%[keys,b.name_for(KEY_Q),b.name_for(KEY_E),b.name_for(KEY_SHIFT)],65,816,17,PAPER,mono)
			word("ENTER  Foto speichern     O  Ordner     TAB  Anzeige     %s / ESC  Zurück"%b.name_for(KEY_P),65,845,17,GREEN,mono)
		if photo.timeout>0.:
			box(screen_size.x*.5-362,54,724,46,PLATE)
			word(photo.notice,screen_size.x*.5,84,17,GREEN,mono,.5)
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
		return
	match page:
		"settings":preferences()
		"controls":controls()
		"records":records_page()
		_:
			if game.state=="menu": home()
			else: paused()

func nav(code):
	if page=="records":
		if code==KEY_RIGHT: index=(index+1)%4
		if code==KEY_LEFT: index=posmod(index-1,4)
		return
	if page!="home" or game.state!="menu":return
	if code==KEY_DOWN: cursor=(cursor+1)%3
	if code==KEY_UP: cursor=posmod(cursor-1,3)
	if code==KEY_TAB: command("mode"+str((game.mode+1)%3))
	if code in [KEY_LEFT,KEY_RIGHT]: command(["level","theme","difficulty"][cursor]+("+" if code==KEY_RIGHT else "-"))

func click(pos,button):
	if page=="records" and button in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		command("prev" if button==MOUSE_BUTTON_WHEEL_UP else "next")
		return
	if button!=MOUSE_BUTTON_LEFT: return
	for target_area in hits:
		if target_area[0].has_point((pos-shift)/viewport_scale):
			command(target_area[1])
			return

func command(id):
	var g=game
	g.sound.play("switch",-17.,1.28)
	listening=KEY_NONE
	bind_note=""
	if id.begins_with("bind"):
		listening=int(id.trim_prefix("bind"))
		return
	var amount=1 if id.ends_with("+") else -1
	match id:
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
		"records","controls","settings": page=id
		"back":
			page="home"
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
			g.quality=posmod(g.quality+amount,4)
			g.apply_quality()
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
