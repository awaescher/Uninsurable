extends RefCounted
## Combine nearby contacts over short real-time windows. Every piece
## contributes to position, energy and density, including isolated bounces.
## A distant avalanche cannot take the channels for voices and direct hits.
const STONE=0
const GLASS=1
const METAL=2
const WEIGHT=3
const NAMES=["pebble","tinkle","clang","land"]
const BASE=[-20.,-18.,-20.,-12.]
const LIMIT=[-13.,-14.,-16.,-6.]
const SPACE=[.076,.097,.083,.061]
const VOICES=16
var players=[]
var groups=[[],[],[],[]]
var waits=[.0,.0,.0,.0]
var contacts=[0,0,0,0]
var mixed=[0,0,0,0]
var plays=[0,0,0,0]
var rng=RandomNumberGenerator.new()
var recent={}
var next=0
var peak_groups=0
var peak_level=-80.
var pressure=.0
var rigid_contacts=0

func setup(sound):
	rng.seed=6202
	for family in NAMES+["scree","strike"]:
		for i in 4:
			var key=family+str(i)
			sound.clips[key]=load("res://art/sound/"+key+".wav")
	for i in VOICES:
		var snd=AudioStreamPlayer3D.new()
		snd.bus="Atrium"
		snd.max_distance=52.
		snd.attenuation_filter_cutoff_hz=7800.
		snd.attenuation_filter_db=-8.
		sound.add_child(snd)
		players.append(snd)

func take(family):
	var i=(recent.get(family,-1)+rng.randi_range(1,3))%4
	recent[family]=i
	return family+str(i)

func reset():
	for snd in players:
		snd.stop()
		snd.stream_paused=false
	for i in 4:
		groups[i].clear()
		waits[i]=0.
		contacts[i]=0
		mixed[i]=0
		plays[i]=0
	pressure=0.
	peak_groups=0
	peak_level=-80.
	rigid_contacts=0

func record(p:Vector3,kind:int,speed:float,size:float):
	contacts[kind]+=1
	var weight=clampf((.22+size*.83)*(.23+.19*speed),.045,2.1)
	var batch=groups[kind]
	# At most two sources per material. Preserve left/right separation.
	var distance=INF
	var closest
	for b in batch:
		var d=p.distance_squared_to(b[0])
		if d<distance:
			distance=d
			closest=b
	if distance>6.25 and batch.size()<2:
		batch.append([p,weight,weight,1])
		peak_groups=maxi(peak_groups,batch.size())
		return
	closest[1]+=weight
	closest[0]=closest[0].lerp(p,weight/closest[1])
	closest[2]=maxf(closest[2],weight)
	closest[3]+=1

func body_contact(pos,kind,speed,mass):
	rigid_contacts+=1
	record(pos,kind,speed,clampf(sqrt(mass)*.7,.32,1.9))

func advance(sound,real_dt,slow):
	pressure=maxf(.0,pressure-real_dt*8.)
	for kind in [WEIGHT,GLASS,METAL,STONE]:
		waits[kind]=maxf(.0,waits[kind]-real_dt)
		var batch=groups[kind]
		if waits[kind]>0. or batch.is_empty(): continue
		for b in batch:
			var family="scree" if kind==STONE and b[3]>=6 else NAMES[kind]
			# Weight the fastest, largest element most heavily. Additional
			# pieces thicken the tail without summing a peak per contact.
			var level=BASE[kind]+linear_to_db(.32+.83*b[2])+minf(8.,3.1*log(1.+b[1]))
			var db=minf(LIMIT[kind],level)-minf(5.,pressure*.69)
			pressure=minf(8.,pressure+(.24 if kind==STONE else .61))
			mixed[kind]+=b[3]
			plays[kind]+=1
			peak_level=maxf(peak_level,db)
			var key=take(family)
			if sound.quiet: continue
			var snd=players[next]
			next=(next+1)%VOICES
			snd.stream=sound.clips[key]
			snd.unit_size=5.8 if kind==WEIGHT else 3.9
			snd.volume_db=db
			snd.max_db=db+1.
			snd.pitch_scale=rng.randf_range(.94,1.12)*(.76 if slow else 1.)*lerpf(1.13,.87,b[2]*.47)
			snd.position=b[0]
			snd.play()
		waits[kind]=SPACE[kind]*rng.randf_range(.83,1.21)
		batch.clear()
