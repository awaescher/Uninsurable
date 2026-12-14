extends Node
var falls=preload("res://src/fall_mix.gd").new()
var last_strike=-1.
var voices=preload("res://src/voices.gd").new()
var clips={}
var drive_fx=AudioEffectDistortion.new()
var district=0
var bed:AudioStreamPlayer
var rhythm:AudioStreamPlayer
var collapse_tail:AudioStreamPlayer
var pool=[]
var index=0
# Keep foreground transients and their tails out of the round-robin FX pool.
var foreground=[]
var front_index=0
var distant_pool=[]
var distant_index=0
var hall_return=AudioEffectReverb.new()
var emphasis=0.
var previous_frame=-1
var simultaneous=0
var body_frame=-1
var output=1.
var music=true
var quiet=false
var spatial=[]
var sindex=0
var variants={}
var bags={}
var previous_group=-1.
const TAKES={
	"argos":4,"wespe":4,"aureus":4,"adler":4,"komet":4,
	"donner":4,"storm":4,"kurier":4,"titan":4,"zyklon":4,
	"handle":3,"shatter":3,"chinks":3,"loose":3,"report":6,"tile":6,"grit":6,"slab":6
}
var foley_rng=RandomNumberGenerator.new()
const CONTACTS=["stone","cement","steel","marble"]

func _ready():
	for sound in ["rainhouse","thunder","pulse","felt","veneer","folio","wade","splash","surge","skim","air","drive","shard","plink","switch","slide","hit","collapse","sink","rise","chime","growl","cry"]:
		var path="res://art/sound/"+sound+".wav"
		if ResourceLoader.exists(path): clips[sound]=load(path)
	for family in CONTACTS:
		for i in 3:
			var key=family+str(i)
			clips[key]=load("res://art/sound/"+key+".wav")
	for key in ["release","snap","clatter","bisect","crash","short","sizzle","nova","chord","impact_low","flex0","flex1","shaft","ring_out","suspend","catch","repulse"]:
		clips[key]=load("res://art/sound/"+key+".wav")
	foley_rng.seed=6160
	for family in TAKES:
		for i in TAKES[family]:
			var key=family+str(i)
			clips[key]=load("res://art/sound/"+key+".wav")
	var bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"Atrium")
	var verb=AudioEffectReverb.new()
	verb.room_size=.84
	verb.damping=.48
	verb.predelay_msec=37.
	verb.wet=.27
	verb.dry=.94
	AudioServer.add_bus_effect(bus,verb)
	# The close takes already contain early reflections. Only add the
	# diffuse room here. This bus never gets ducked by its own attacks.
	var direct=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(direct,"Reports")
	hall_return.dry=1.
	hall_return.hipass=.24
	AudioServer.add_bus_effect(direct,hall_return)
	var limiter=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-.9
	limiter.release=.024
	AudioServer.add_bus_effect(0,limiter)
	for i in 12:
		var front=AudioStreamPlayer.new()
		front.bus="Reports"
		add_child(front)
		foreground.append(front)
	for i in 12:
		var emitter=AudioStreamPlayer3D.new()
		emitter.bus="Reports"
		emitter.unit_size=8.5
		emitter.max_distance=54.
		emitter.max_db=-3.5
		emitter.attenuation_filter_cutoff_hz=5100.
		emitter.attenuation_filter_db=-13.
		add_child(emitter)
		distant_pool.append(emitter)
	for i in 16:
		var snd=AudioStreamPlayer.new()
		add_child(snd)
		pool.append(snd)
	for i in 24:
		var snd=AudioStreamPlayer3D.new()
		snd.bus="Atrium"
		snd.unit_size=4.5
		snd.max_distance=50.
		snd.max_db=1.
		add_child(snd)
		spatial.append(snd)
	collapse_tail=AudioStreamPlayer.new()
	collapse_tail.bus="Atrium"
	collapse_tail.stream=clips.shaft
	add_child(collapse_tail)
	falls.setup(self)
	voices.setup(self)
	bed=loop("air",-11)
	var club=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(club,"Dancefloor")
	drive_fx.mode=AudioEffectDistortion.MODE_ATAN
	drive_fx.drive=.03
	drive_fx.post_gain=-3.
	AudioServer.add_bus_effect(club,drive_fx)
	rhythm=loop("drive",-60)

func swap_loop(player,key):
	var wave:AudioStreamWAV=clips[key]
	if player.stream==wave: return
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=roundi(wave.get_length()*wave.mix_rate)
	player.stream=wave
	if not quiet: player.play()

func set_room(layout):
	district=layout
	swap_loop(rhythm,"pulse" if layout==6 else "drive")
	swap_loop(bed,"rainhouse" if layout==4 else "air")
	rhythm.bus="Dancefloor" if layout==6 else "Master"
	bed.volume_db=-14. if layout==4 else -11.
	# A restart can rebuild the room while a long tail is still playing.
	for snd in foreground+distant_pool: snd.stop()
	emphasis=0.
	if layout>=4:
		hall_return.room_size=[.81,.75,.66][layout-4]
		hall_return.predelay_msec=[37.,46.,26.][layout-4]
		hall_return.damping=[.52,.68,.59][layout-4]
		hall_return.wet=[.21,.17,.18][layout-4]
		return
	if layout==2:
		hall_return.room_size=.88
		hall_return.predelay_msec=41.
		hall_return.damping=.41
		hall_return.wet=.29
		return
	if layout==3:
		hall_return.room_size=.62
		hall_return.predelay_msec=22.
		hall_return.damping=.71
		hall_return.wet=.135
		return
	var atrium=layout==1
	hall_return.room_size=.86 if atrium else .71
	hall_return.predelay_msec=53. if atrium else 29.
	hall_return.damping=.48 if atrium else .62
	hall_return.wet=.27 if atrium else .17

func distant(point,rapid,slow):
	if quiet: return
	var snd=distant_pool[distant_index]
	distant_index=(distant_index+1)%distant_pool.size()
	snd.stream=clips[next_take("report")]
	snd.position=point
	snd.volume_db=-7.8 if rapid else -5.3
	snd.pitch_scale=(1.04 if rapid else .92)*(.83 if slow else 1.)*foley_rng.randf_range(.96,1.04)
	snd.play()

func slam(db,rate):
	if quiet: return
	if collapse_tail.playing and collapse_tail.get_playback_position()<.35:
		collapse_tail.volume_db=maxf(db,collapse_tail.volume_db)
		return
	collapse_tail.pitch_scale=rate
	collapse_tail.volume_db=db
	collapse_tail.play()

func loop(key,db):
	var a=AudioStreamPlayer.new()
	var wave:AudioStreamWAV=clips[key]
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=roundi(wave.get_length()*wave.mix_rate)
	a.stream=wave
	a.volume_db=db
	add_child(a)
	if not quiet: a.play()
	return a

func mix(dt,active,slow):
	emphasis=maxf(0.,emphasis-dt)
	var release=smoothstep(.0,.14,emphasis)
	# Give the attack a short window before concurrent reactions swell.
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voices"),linear_to_db(maxf(.0001,voices.gain))-9.*smoothstep(.078,.19,emphasis))
	var duck=voices.gain>.01 and voices.talking_until>voices.time and not voices.paused
	rhythm.volume_db=move_toward(rhythm.volume_db,((-16. if duck else -11.)-release*4.5) if active and music else -55.,dt*36.)
	var bus=AudioServer.get_bus_index("Atrium")
	AudioServer.set_bus_volume_db(bus,move_toward(AudioServer.get_bus_volume_db(bus),(-3.5 if duck else 0.)-release*4.,dt*72.))
	if district==6: drive_fx.drive=move_toward(drive_fx.drive,.47 if slow else .03,dt*2.)
	rhythm.pitch_scale=lerp(rhythm.pitch_scale,.68 if slow else 1.,min(1.,dt*9.))
	bed.pitch_scale=lerp(bed.pitch_scale,.72 if slow else 1.,min(1.,dt*4.))

func next_take(family):
	# Use every take before refilling. Pick a different first take across
	# the boundary as well. Never touch the gameplay random sequence.
	var bag=bags.get(family,[])
	if bag.is_empty():
		bag=range(TAKES[family])
		bags[family]=bag
	var pick=foley_rng.randi_range(0,bag.size()-1)
	if bag.size()==TAKES[family] and bag[pick]==variants.get(family,-1):
		pick=(pick+foley_rng.randi_range(1,bag.size()-1))%bag.size()
	var take=bag.pop_at(pick)
	variants[family]=take
	return family+str(take)

func surface_below(g,p):
	var pile=g.effects.deposits
	if p.y<.53:
		var k=pile.bucket(p)
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var top=pile.heights.get(k+offset,.0)
			if top>.012 and top>p.y-.125: return "grit"
	var support=g.ray(p+Vector3.UP*.15,p-Vector3.UP*.33,1|64)
	if support.is_empty(): return "tile"
	var body=support.collider
	if body.has_meta("loose_stone"): return "grit"
	if body.collision_layer&64 or body.has_meta("shaft"): return "slab"
	var id=body.get_meta("section",-1)
	var s=g.hall.sections.get(id)
	if s and (s.kind=="wreck" or (s.kind=="floor" and g.hall.paving_height(p,id)<-.014)): return "slab"
	return "tile"

func foot(g,actor,level,pace):
	if g.hall.spa and g.hall.spa.water.foot(g.hall,actor): return
	if quiet: return
	var family=surface_below(g,actor.position)
	# Choose a different take for each foot. Keep individual cadences
	# independent, including distant actors on the 3D bus.
	var previous=actor.get_meta("foot_index",0)
	var i=(previous+foley_rng.randi_range(0,2)*2+1)%6
	actor.set_meta("foot_index",i)
	var key=family+str(i)
	if actor==g.player: play(key,level,pace)
	else: at(key,actor.position,level,pace)

func foreground_sound(key,level,pitch):
	if TAKES.has(key): key=next_take(key)
	if quiet: return
	var snd=foreground[front_index]
	front_index=(front_index+1)%foreground.size()
	# Leave room for sustained bursts. Only the mix changes, never the
	# user's master, voice or system level.
	var overlap=smoothstep(.074,.21,emphasis)
	emphasis=.21
	snd.stream=clips[key]
	snd.volume_db=level-(5.5 if key.begins_with("zyklon") else 3.)*overlap
	snd.pitch_scale=pitch*foley_rng.randf_range(.986,1.014)
	snd.play()

func play(key,db=-3.,rate=1.):
	if TAKES.has(key): key=next_take(key)
	if quiet or not clips.has(key): return
	if key=="impact_low":
		if body_frame==Engine.get_process_frames(): return
		body_frame=Engine.get_process_frames()
	var snd=pool[index]
	index=(index+1)%pool.size()
	snd.stream=clips[key]
	snd.bus="Atrium" if key.begins_with("tile") or key.begins_with("grit") or key.begins_with("slab") or key=="slide" else "Master"
	snd.volume_db=db-(8. if key=="impact_low" and emphasis>.085 else 0.)
	snd.pitch_scale=rate*randf_range(.956,1.04)
	snd.play()

func surface(mat,pos,load_factor,scatter,now):
	if quiet: return
	if scatter:
		if previous_group>now: previous_group=-1.
		if now-previous_group<.045: return
		previous_group=now
	var family="stone"
	if mat in ["bronze","slate","lift","frame","halo","seat","iron","alloy","smoked"]: family="steel"
	if mat in ["marble","onyx","black","floor","limestone"]: family="marble"
	if mat in ["concrete","concrete_side","roof"]: family="cement"
	var choice=(variants.get(family,-1)+1+randi_range(0,1))%3
	variants[family]=choice
	var level=clampf(-1.7+(load_factor-1.)*3.,-4.1,-.15)
	var mineral=family!="steel"
	at(family+str(choice),pos,level-(2.1 if mineral else .0),.86 if Engine.time_scale<.5 else 1.,true)
	if mineral and (now<last_strike or now-last_strike>.052):
		last_strike=now
		at(falls.take("strike"),pos,level+2.2,.78 if Engine.time_scale<.5 else .98,true)

func at(key,pos,db=0.,rate=1.,contact=false):
	if TAKES.has(key): key=next_take(key)
	if quiet or not clips.has(key): return
	# A volley can trigger dozens of synchronous wall events. Avoid
	# stealing every channel and summing many identical transients.
	var extra=.0
	if contact or key in ["snap","hit","shard","crash","loose","release"]:
		var frame=Engine.get_process_frames()
		if frame!=previous_frame:
			previous_frame=frame
			simultaneous=0
		if simultaneous>=5: return
		extra=2.8*simultaneous+(4.5 if emphasis>.095 else 0.)
		simultaneous+=1
	var snd=spatial[sindex]
	sindex=(sindex+1)%spatial.size()
	snd.stream=clips[key]
	snd.unit_size=7.6 if contact or key in ["crash","bisect","release"] else 4.5
	snd.max_db=(-1.5 if contact else 1.)-extra
	snd.volume_db=db-2.6-extra
	var variation=falls.rng.randf_range(.946,1.064) if key.begins_with("strike") else (randf_range(.946,1.064) if contact else randf_range(.86,1.13))
	snd.pitch_scale=rate*variation
	snd.position=pos
	snd.play()

func set_volume(fraction):
	output=fraction
	AudioServer.set_bus_volume_db(0,linear_to_db(max(.0001,fraction)))

func stop_all():
	# Rigid-body callbacks can still arrive while the viewport is draining.
	# Do not create fresh playback objects after disconnecting their streams.
	quiet=true
	voices.muted=true
	for snd in get_children():
		snd.stop()
		snd.stream=null
