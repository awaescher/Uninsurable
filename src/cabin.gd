extends RefCounted
## The shared car sits directly behind each room's four sliding leaves.
## Hall coordinates are in metres. The existing landing ends at z = -19.2.
const SILL=-19.2
const BACK=-22.2
const MID=(BACK+SILL)*.5
var deck=-1

func at_door(p):
	return absf(p.x)<2.95 and p.z>=SILL and p.z<=-14.65 and p.y>=-.2 and p.y<2.8

func in_bounds(p):
	return absf(p.x)<1.6 and p.z<=SILL and p.z>=BACK

func inside(p):
	# Clear the rear face of the door plus the player's capsule radius.
	return in_bounds(p) and p.z<SILL-.62 and p.y>=-.15 and p.y<3.2

func build(h):
	var base=h.section("frame",Vector3(0,-.12,MID),Vector3(3.2,.24,3.),8.)
	deck=base.id
	h.depend(base,[h.floor_below(Vector3(-.8,0,-18.4)),h.floor_below(Vector3(.8,0,-18.4))])
	h.part(base,Vector3(0,-.018,0),Vector3(3.2,.2,3.),"iron")
	h.part(base,Vector3(0,.1,0),Vector3(3.18,.04,2.995),"slate")
	h.part(base,Vector3(0,.12,1.34),Vector3(3.17,.008,.3),"alloy")
	for i in 3:
		h.part(base,Vector3(0,.125,1.26+i*.08),Vector3(3.12,.004,.024),"iron")
	for side in [-1,1]:
		h.part(base,Vector3(1.34*side,.121,0),Vector3(.026,.004,2.35),"bronze")
		h.part(base,Vector3(0,.121,1.16*side),Vector3(2.68,.004,.026),"bronze")

	var walls=[]
	for side in [-1,1,0]:
		var rear=side==0
		var mid=Vector3(0,1.6,BACK-.08) if rear else Vector3(1.6*side,1.6,MID-.1)
		var wall=h.section("frame",mid,Vector3(3.1 if rear else 2.8,3.2,.16),7.,Vector3(0,-side*PI*.5,0))
		walls.append(wall.id)
		h.depend(wall,[deck])
		var width=wall.size.x
		h.part(wall,Vector3(0,0,-.026),Vector3(width,3.2,.108),"iron")
		for i in range(-1,2):
			var x=i*width/3.
			h.part(wall,Vector3(x,.015,.05),Vector3(width/3.-.017,2.88,.06),"bronze" if i or not rear else "slate")
		for edge in [-1,1]:
			h.part(wall,Vector3(edge*(width*.5-.105),0,.085),Vector3(.086,3.17,.025),"iron")
			h.part(wall,Vector3(edge*(width*.5-.105),0,.102),Vector3(.029,2.91,.013),"amber")
			h.part(wall,Vector3(0,edge*1.48,.065),Vector3(width,.085,.055),"alloy")
			h.part(wall,Vector3(edge*.73,-.6,.126),Vector3(.058,.058,.103),"iron")
		h.part(wall,Vector3(0,-.6,.192),Vector3(width-.44,.055,.054),"alloy")
		if rear:
			# Brass ribs frame a pair of illuminated descending chevrons.
			for edge in [-1,1]:
				for i in 7:
					h.part(wall,Vector3(edge*(.62+.095*i),0,.094),Vector3(.026,2.86,.037),"slate")
				for y in [.18,.39]:
					h.part(wall,Vector3(edge*.131,y,.097),Vector3(.318,.043,.024),"amber",Vector3(0,0,edge*.56))
		else:
			# Interior control plate, beside the opening on both sides.
			var x=side*1.06
			h.part(wall,Vector3(x,-.155,.109),Vector3(.24,.89,.048),"iron")
			for i in 3:
				for j in [-1,1]:
					h.part(wall,Vector3(x+.049*j,-.11-i*.1,.14),Vector3(.061,.059,.02),"alloy")
			h.part(wall,Vector3(x,.135,.138),Vector3(.145,.044,.018),"amber")

	var top=h.section("frame",Vector3(0,3.3,MID),Vector3(3.2,.2,3.),6.)
	h.depend(top,walls)
	h.part(top,Vector3.ZERO,top.size,"iron")
	h.part(top,Vector3(0,-.11,0),Vector3(2.54,.04,2.12),"bronze")
	h.part(top,Vector3(0,-.14,0),Vector3(2.44,.032,2.02),"opal")
	h.lamp(top,Vector3(0,-.47,0),Color("ffdfb5"),3.65,3.22)
