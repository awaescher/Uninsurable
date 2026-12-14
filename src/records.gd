extends RefCounted
# Per-run challenges use the same event counters as the score HUD.
const LIST=[
	["kill",1,"ACH_KILL_1"],["kill",10,"ACH_KILL_10"],["kill",25,"ACH_KILL_25"],["kill",50,"ACH_KILL_50"],
	["kill",100,"ACH_KILL_100"],["slowkill",1,"ACH_SLOWKILL_1"],["slowkill",10,"ACH_SLOWKILL_10"],["slowkill",30,"ACH_SLOWKILL_30"],
	["dive",1,"ACH_DIVE_1"],["dive",9,"ACH_DIVE_9"],["slide",3,"ACH_SLIDE_3"],["wall",1,"ACH_WALL_1"],
	["wall",6,"ACH_WALL_6"],["airkill",1,"ACH_AIRKILL_1"],["airkill",8,"ACH_AIRKILL_8"],["divekill",3,"ACH_DIVEKILL_3"],
	["wallkill",1,"ACH_WALLKILL_1"],["slidekill",1,"ACH_SLIDEKILL_1"],["time",45,"ACH_TIME_45"],["break",1,"ACH_BREAK_1"],
	["break",25,"ACH_BREAK_25"],["break",100,"ACH_BREAK_100"],["break",300,"ACH_BREAK_300"],["break",600,"ACH_BREAK_600"],
	["glass",5,"ACH_GLASS_5"],["glass",20,"ACH_GLASS_20"],["halo",1,"ACH_HALO_1"],["halo",68,"ACH_HALO_68"],
	["floor",1,"ACH_FLOOR_1"],["floor",20,"ACH_FLOOR_20"],["roof",5,"ACH_ROOF_5"],["roof",50,"ACH_ROOF_50"],
	["pillar",5,"ACH_PILLAR_5"],["pillar",25,"ACH_PILLAR_25"],["chain",15,"ACH_CHAIN_15"],["chain",60,"ACH_CHAIN_60"],
	["fall",1,"ACH_FALL_1"],["lostlift",1,"ACH_LOSTLIFT_1"],["drop",1,"ACH_DROP_1"],["drop",5,"ACH_DROP_5"],
	["combo",5,"ACH_COMBO_5"],["combo",10,"ACH_COMBO_10"],["combo",18,"ACH_COMBO_18"],["points",10000,"ACH_POINTS_10000"],
	["points",25000,"ACH_POINTS_25000"],["points",50000,"ACH_POINTS_50000"],["points",100000,"ACH_POINTS_100000"],["points",250000,"ACH_POINTS_250000"],
	["call",1,"ACH_CALL_1"],["escape",1,"ACH_ESCAPE_1"],["elite",1,"ACH_ELITE_1"],["swift",1,"ACH_SWIFT_1"],
	["pristine",1,"ACH_PRISTINE_1"],["horde",1,"ACH_HORDE_1"],["horde",3,"ACH_HORDE_3"],["horde",5,"ACH_HORDE_5"],
	["horde",10,"ACH_HORDE_10"],["horde",20,"ACH_HORDE_20"],["variety",4,"ACH_VARIETY_4"],["variety",8,"ACH_VARIETY_8"]
]
var stats={}
var earned={}
var highs={}
var settings={}
var memory=false
var notices=[]
var loadouts={}
const FILE="user://uninsurable.cfg"

func read(testing):
	memory=testing
	if memory: return
	var cfg=ConfigFile.new()
	var path=FILE
	# Read the previous local profile once. Never modify the older install.
	if not FileAccess.file_exists(path):
		var parent=OS.get_user_data_dir().get_base_dir()
		for former in ["Lunacy Lobby/lunacylobby.cfg","BRUCHLICHT/bruchlicht.cfg"]:
			path=parent.path_join(former)
			if FileAccess.file_exists(path): break
	if FileAccess.file_exists(path) and cfg.load(path)==OK:
		var saved=cfg.get_value("profile","earned",{})
		# Older profiles stored the original German titles as keys.
		# From now on both progress and pending toasts use stable IDs.
		var old=load("res://i18n/game.de.translation")
		for goal in LIST:
			var id=goal[2]
			if saved.get(id,false) or saved.get(String(old.get_message(id)),false):
				earned[id]=true
		highs=cfg.get_value("profile","highs",{})
		settings=cfg.get_value("profile","settings",{})

func write():
	if memory: return
	var cfg=ConfigFile.new()
	cfg.set_value("profile","earned",earned)
	cfg.set_value("profile","highs",highs)
	cfg.set_value("profile","settings",settings)
	cfg.save(FILE)

func stat(key,amount=1,largest=false):
	var v=stats.get(key,0.)
	stats[key]=max(v,amount) if largest else v+amount
	for a in LIST:
		if key==a[0] and stats[key]>=a[1] and not earned.has(a[2]):
			earned[a[2]]=true
			notices.append(a[2])
			write()

func reset():
	stats.clear()
	loadouts.clear()
	notices.clear()
