extends RefCounted
## Speech has its own emitters, independent of the debris and impact pool.
## The exchange clock measures real seconds even while actors move in slow motion.
const Motion=preload("res://src/vocal_motion.gd")
const LINES={
	"arrival":["go_go_go","call_for_backup","watch_my_back"],
	"cover":["cover_me","watch_my_back"],
	"sight":["target_engaged","go_go_go"],
	"reload":["reloading"],"danger":["look_out","get_down","fire_in_the_hole"],
	"loss":["medic","get_down","call_for_backup"],
	"reply":["suppressing_fire","hold","go_go_go"],
}
const ROARS={"hunt":[16,17,18,19,20,21],"rush":[1,2,3,4,8,9,10,15],"hurt":[5,6,7,11,12,13,14,22,23,24]}
var clips={}
var sources=[]
var rng=RandomNumberGenerator.new()
var time=0.
var free_at=0.
var howl_at=0.
var panic_at=0.
var alarm_until=0.
var last_panic={}
var reply={}
var recent={}
var last_key={}
var heard={}
var gain=1.
var muted=false
var talking_until=0.
var next_call={}
var paused=false

func setup(sound):
	muted=sound.quiet
	for family in LINES.values():
		for line in family: register("m_"+line)
	for i in 11: register("m_hurt"+str(i))
	for i in 5: register("reply"+str(i))
	for i in range(1,25): register("z"+str(i))
	for i in 5: register("m_panic"+str(i))
	for i in 6: register("z_panic"+str(i))
	var idx=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(idx,"Voices")
	var verb=AudioEffectReverb.new()
	verb.room_size=.82
	verb.predelay_msec=43.
	verb.damping=.36
	verb.dry=1.
	verb.wet=.22
	AudioServer.add_bus_effect(idx,verb)
	for i in 7:
		var snd=AudioStreamPlayer3D.new()
		snd.bus="Voices"
		snd.unit_size=13.
		snd.max_db=1.
		snd.max_distance=53.
		snd.attenuation_filter_cutoff_hz=7500.
		sound.add_child(snd)
		sources.append({"node":snd,"actor":null,"until":0.,"pitch":1.,"curve":[],"cursor":0.})
	reset()

func register(key):
	if not clips.has(key): clips[key]=load("res://art/voices/"+key+".wav")

func clear_speech(src):
	if is_instance_valid(src.actor): src.actor.rig.speech=0.
	src.actor=null

func reset():
	time=0.
	free_at=0.
	howl_at=0.
	panic_at=0.
	alarm_until=0.
	last_panic.clear()
	talking_until=0.
	next_call.clear()
	reply.clear()
	recent.clear()
	last_key.clear()
	heard.clear()
	for src in sources:
		src.node.stop()
		clear_speech(src)
		src.until=0.
	set_paused(false)

func set_paused(on):
	paused=on
	for src in sources: src.node.stream_paused=on

func level(value):
	gain=clampf(value,0.,1.5)
	var bus=AudioServer.get_bus_index("Voices")
	AudioServer.set_bus_mute(bus,gain<.01)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,gain)))

func tick(dt,slow):
	if paused: return
	time+=dt
	for src in sources:
		if not is_instance_valid(src.actor): continue
		var a=src.actor
		if src.until>time:
			src.node.position=a.rig.dynamics.Head[0].position if a.inactive() and a.rig.dynamics.has("Head") else a.position+Vector3.UP*(1.55-a.crouch*.6)
			var pitch=src.pitch*((.68 if a.monster else .88) if slow else 1.)
			src.node.pitch_scale=move_toward(src.node.pitch_scale,pitch,dt*1.6)
		# Follow the pitched clip, even in silent captures. Keep the callout clock independent.
		src.cursor+=dt*src.node.pitch_scale
		var frame=src.cursor*Motion.HZ
		var i=int(frame)
		var stopped=not src.node.stream or (not muted and not src.node.playing)
		if stopped or src.cursor>=src.node.stream.get_length() or i+1>=src.curve.size():
			a.rig.speech=0.
			if src.until<=time: src.actor=null
		else:
			a.rig.speech=lerpf(src.curve[i],src.curve[i+1],frame-i)*.01
	if not reply.is_empty() and time>=reply.at:
		var a=reply.actor
		reply.clear()
		if is_instance_valid(a) and not a.inactive(): callout(a,"reply")

func pick(group,options):
	var i=rng.randi_range(0,options.size()-1)
	if options.size()>1 and last_key.get(group)==options[i]: i=(i+1)%options.size()
	last_key[group]=options[i]
	return options[i]

func play_voice(a,key,category,db,pitch,priority=false):
	# A line can be interrupted by its own actor's reaction, never by passing debris.
	var slot=sources[0] if category=="command" else sources[1]
	for src in sources:
		if src.actor==a and src.until>time:
			if not priority: return false
			src.node.stop()
			src.until=time
		if category!="command" and src!=sources[0] and src.until<slot.until: slot=src
	if slot.until>time and not priority: return false
	# Slow playback may still have a tail on an expired slot owned by this actor.
	for src in sources:
		if src.actor==a or src==slot: clear_speech(src)
	var node=slot.node
	node.stream=clips[key]
	node.position=a.position+Vector3.UP*(1.45-a.crouch*.6)
	node.volume_db=db
	node.pitch_scale=pitch
	slot.actor=a
	slot.curve=Motion.TRACKS[key]
	slot.cursor=0.
	slot.pitch=pitch
	slot.until=time+node.stream.get_length()/pitch
	if not muted: node.play()
	if category=="command":
		talking_until=slot.until
		free_at=slot.until+rng.randf_range(.27,.56)
	heard[category]=heard.get(category,0)+1
	return true

func neighbor(a):
	var best=null
	var distance=INF
	for b in a.game.enemies:
		if b==a or not is_instance_valid(b) or b.inactive() or b.monster: continue
		var d=b.position.distance_squared_to(a.game.camera.position)
		if d<distance and d<1296.: best=b; distance=d
	return best

func callout(a,event):
	if not is_instance_valid(a) or a.inactive() or a.monster: return false
	var urgent=event=="danger"
	if not urgent and (time<free_at or time<next_call.get(a.get_instance_id(),0.)): return false
	if time<recent.get(event,0.) or a.position.distance_to(a.game.camera.position)>42.: return false
	var tense=urgent or time<alarm_until
	var options=LINES[event]
	if tense and event in ["sight","reply","arrival"]: options=["get_down","look_out","go_go_go","call_for_backup"]
	var line=pick(event,options)
	var key="m_"+line
	if event=="reply" and not tense: key="reply"+str(pick("answers",range(5)))
	if not play_voice(a,key,"command",1.8,a.timbre*(1.056 if tense else 1.),urgent): return false
	if urgent: heard["warning"]=heard.get("warning",0)+1
	next_call[a.get_instance_id()]=time+3.1
	recent[event]=time+(1.4 if urgent else 4.1)
	reply.clear()
	if event in ["cover","reload","arrival"]:
		var other=neighbor(a)
		if other!=null: reply={"at":free_at+.045,"actor":other}
	return true

func shout_near(game,point):
	var nearest=null
	var best=100.
	for a in game.enemies:
		if a.monster or a.inactive(): continue
		var d=a.position.distance_squared_to(point)
		if d<best: nearest=a; best=d
	if nearest!=null: callout(nearest,"danger")

func monster(a,event):
	if event!="hurt" and time<howl_at: return
	if event=="hurt" and heard.get("monster_hurt",0)%3!=2:
		scream(a,"monster_hurt")
		return
	var key="z"+str(pick(event,ROARS[event]))
	var rate=a.timbre*(.79 if a.kind==2 else 1.07)
	if play_voice(a,key,"monster_"+event,-1.7 if event=="hunt" else .4,rate,event=="hurt"):
		howl_at=time+(.42 if event=="hunt" else .21)

func hurt(a):
	alarm_until=time+3.7
	if a.monster:
		monster(a,"hurt")
		return
	var prefix="m_hurt"
	var line=pick(prefix,range(11))
	if a.rig.rag_force>56. and heard.get("hurt",0)%3==0:
		scream(a,"hurt")
	else: play_voice(a,prefix+str(line),"hurt",.7,a.timbre,true)
	var other=neighbor(a)
	if other!=null and time>=free_at: callout(other,"loss")

func scream(a,category):
	var prefix="z_panic" if a.monster else "m_panic"
	var choice=pick(prefix,range(6 if a.monster else 5))
	var rate=a.timbre*(.87 if a.kind==2 else 1.09 if a.kind==3 else .97)
	play_voice(a,prefix+str(choice),category,2.,rate,true)
	last_panic[a.get_instance_id()]=time+2.94
	alarm_until=time+3.7

func pressure(game,start,end,shock=false):
	if not shock and game.player.slow: return
	# A close pass may interrupt movement. Only hurt() owns pain clips.
	var best=null
	var distance=81. if shock else 1.15
	for a in game.enemies:
		if a.inactive() or a.monster or a.startle_cd>0.: continue
		var point=a.position+Vector3.UP*1.28
		# Only react to a pass after it has cleared the whole moving pose.
		# Approaching segments in slow time must never warn their own target.
		if not shock:
			var axis=start.direction_to(end)
			if (end-point).dot(axis)<.48 or (start-point).dot(axis)>=.48: continue
		var nearest=end if shock else Geometry3D.get_closest_point_to_segment(point,start-start.direction_to(end)*.49,end)
		var d=point.distance_squared_to(nearest)
		if d<distance and d>.0001 and game.ray(point,nearest,1).is_empty():
			distance=d
			best=a
	if best==null: return
	best.startle(end if shock else start,shock)
	if shock and time>=panic_at:
		alarm_until=time+2.6
		if callout(best,"danger"):
			panic_at=time+2.
