extends RefCounted
# Per-run challenges use the same event counters as the score HUD.
const LIST=[
	["kill",1,"Guten Abend"],["kill",10,"Ausverkauft"],["kill",25,"Alle auf einmal"],["kill",50,"Nachtschicht"],
	["kill",100,"Hundert Stimmen"],["slowkill",1,"Augenblick"],["slowkill",10,"Gegen die Uhr"],["slowkill",30,"Zeitdieb"],
	["dive",1,"Abflug"],["dive",9,"Flugverbot"],["slide",3,"Frisch gewischt"],["wall",1,"Andere Schwerkraft"],
	["wall",6,"Wandertag"],["airkill",1,"Freier Fall"],["airkill",8,"Schwerelos"],["divekill",3,"Sternschnuppe"],
	["wallkill",1,"Hochkant"],["slidekill",1,"Unter dem Radar"],["time",45,"Ein langer Moment"],["break",1,"Nur eine Kleinigkeit"],
	["break",25,"Kaution weg"],["break",100,"Totalsanierung"],["break",300,"Denkmalschutz"],["break",600,"Abrissbirne"],
	["glass",5,"Glücksscherben"],["glass",20,"Glasermeister"],["halo",1,"Sonnenfinsternis"],["halo",68,"Licht aus"],
	["floor",1,"Bodenlos"],["floor",20,"Fußbodenheizung"],["roof",5,"Open Air"],["roof",50,"Sternwarte"],
	["pillar",5,"Stützen der Gesellschaft"],["pillar",25,"Keine Säule bleibt"],["chain",15,"Domino"],["chain",60,"Lawine"],
	["fall",1,"Eine Etage tiefer"],["lostlift",1,"Bitte Treppe benutzen"],["drop",1,"Versenkung"],["drop",5,"Bühnenmeister"],
	["combo",5,"Im Takt"],["combo",10,"Crescendo"],["combo",18,"Prestissimo"],["points",10000,"Bronze"],
	["points",25000,"Silber"],["points",50000,"Gold"],["points",100000,"Obsidian"],["points",250000,"Sonnenkönig"],
	["call",1,"Ich habe gedrückt"],["escape",1,"Letzter Aufzug"],["elite",1,"Die neunte Etage"],["swift",1,"Expressfahrt"],
	["pristine",1,"Ohne Kratzer"],["horde",1,"Erstes Grauen"],["horde",3,"Kellerkinder"],["horde",5,"Kurz vor Mitternacht"],
	["horde",10,"Morgengrauen"],["horde",20,"Unsterblich"],["variety",4,"Wechselhaft"],["variety",8,"Volles Programm"]
]
const LABEL={"kill":"Gegner","time":"Sekunden Zeitlupe","slowkill":"Siege in Zeitlupe","dive":"Hechtsprünge","slide":"Rutschmanöver","wall":"Sekunden Wandlauf","airkill":"Siege im Sprung","divekill":"Siege im Hechtsprung","wallkill":"Siege beim Wandlauf","slidekill":"Siege im Rutschen","break":"Bruchsegmente","glass":"Glasscheiben","halo":"Lichtbogensegmente","floor":"Bodenplatten","roof":"Deckenelemente","pillar":"Pfeilersegmente","chain":"Folgebrüche","fall":"Sturz in die Tiefe","lostlift":"Aufzug verloren","drop":"Gegner abgestürzt","combo":"Serie","points":"Punkte","call":"Aufzug rufen","escape":"Flucht","elite":"Flucht auf Extrem","swift":"Flucht unter 60 s","pristine":"Flucht ohne Schaden","horde":"Wellen überlebt","variety":"Varianten mit Sieg"}
var stats={}
var earned={}
var highs={}
var settings={}
var memory=false
var notices=[]
var loadouts={}
const FILE="user://lunacylobby.cfg"

func read(testing):
	memory=testing
	if memory: return
	var cfg=ConfigFile.new()
	var path=FILE
	# Read the previous local profile once. Never modify the older install.
	if not FileAccess.file_exists(path):
		path=OS.get_user_data_dir().get_base_dir().path_join("BRUCHLICHT/bruchlicht.cfg")
	if cfg.load(path)==OK:
		earned=cfg.get_value("profile","earned",{})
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
