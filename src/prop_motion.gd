extends RefCounted
# Animated first-person parts use the same local origin as their GLB.
var shells=[]
var glove
var bolt
var carrier
var tokens=[]

func bind(p,hand):
	shells.clear()
	tokens.clear()
	carrier=null
	var model=hand.node.get_child(0)
	glove=model.find_child("LoadingGlove",true,false)
	if glove: glove.hide()
	if p.equip==p.DORN:
		bolt=model.find_child("SteelBolt",true,false)
	elif p.equip==5:
		for label in ["RedLeft","RedRight"]: shells.append(model.find_child(label,true,false))
	elif p.equip==p.KURIER:
		carrier=model.find_child("Carrier",true,false)
		for j in 5: tokens.append(model.find_child("Token"+str(j),true,false))

func cues(p,before):
	if p.equip not in [5,p.KURIER,p.DORN]: return
	for beat in [.23,.61,.86]:
		var threshold=p.reload_duration*(1.-beat)
		if before>threshold and p.reload_time<=threshold:
			if beat==.23: p.game.sound.play("slide",-6.,1.4)
			if beat==.61: p.game.sound.play("handle",-8.,1.05)
			if beat==.86: p.game.sound.play("slide",-4.,.88)

func pose(p,h,t):
	var reach=smoothstep(.22,.38,t)*(1.-smoothstep(.82,.98,t))
	var withdraw=smoothstep(.685,.84,t)
	var away=Vector3(.34,.08,-.12)*withdraw
	glove.visible=t>.34 and t<.84
	h.support.visible=not glove.visible and reach<1.
	h.support.position=Vector3(.26,-.32,0.)*reach
	if p.equip==p.DORN:
		var insert=smoothstep(.42,.74,t)
		var approach=Vector3(.34,.10,-.1)*(1.-smoothstep(.34,.53,t))
		bolt.visible=t>.34
		bolt.position=preload("res://src/stakes.gd").REST+approach+Vector3(0,.097,-.13)*(1.-insert)
		glove.position=bolt.position+Vector3(-.019,.025,-.17)+away
		p.rig.loaded_bolt.visible=bolt.visible
	elif p.equip==5:
		var open=smoothstep(.08,.31,t)*(1.-smoothstep(.72,.93,t))
		var pivot=Vector3(0,-.013,.253)
		var rot=Basis(Vector3.RIGHT,open*.79)
		var hinge=Transform3D(rot,pivot-rot*pivot)
		h.part.transform=hinge
		h.support.transform=hinge.translated(h.support.position)
		var insertion=smoothstep(.45,.695,t)
		var approach=Vector3(.39,.075,0.)*(1.-smoothstep(.34,.5,t))
		var offset=Vector3(0,.134,-.16)*(1.-insertion)+approach
		glove.position=hinge*(Vector3(-.023,.053,.151)+offset)+away
		for i in 2:
			var shell=shells[i]
			var delay=i*.021
			var out=smoothstep(.24+delay,.44+delay,t)
			var enter=smoothstep(.45+delay,.69+delay,t)
			var side=2.*i-1.
			var lift=Vector3(side*.005,.134,-.16)*(1.-enter)+approach
			var tilt=.32*(1.-enter)
			if t<.44+delay:
				lift=Vector3(side*.23*out*out,.28*out*out,-.46*out)
				tilt=out*out*3.1
			var center=Vector3(side*.032,.021,.194)
			var turn=Basis(Vector3.RIGHT,tilt)
			shell.transform=hinge*Transform3D(turn,center-turn*center+lift)
			shell.visible=t<.425+delay or t>.44+delay
	else:
		var pull=smoothstep(.015,.16,t)*(1.-smoothstep(.75,.91,t))
		h.part.position.z=-.155*pull
		var out=smoothstep(.08,.36,t)
		var enter=smoothstep(.39,.73,t)
		var travel=Vector3(.084,.237,.016)*(1.-enter)+Vector3(.37,0,0)*(1.-smoothstep(.38,.51,t))
		var spin=-.34*(1.-enter)
		if t<.36:
			travel=Vector3(-.32*out*out,.43*out-.099*out*out,.08*out)
			spin=out*4.4
		var pivot=Vector3(0,0,.135)
		var turn=Basis(Vector3.BACK,spin)
		if t>.36: turn*=Basis(Vector3.UP,-.94*(1.-enter))
		carrier.transform=Transform3D(turn,pivot-turn*pivot+travel)
		carrier.visible=t<.36 or t>.39
		glove.position=pivot+travel+Vector3(-.025,.069+.03*(1.-enter),0.)+away
		if t<.36: glove.visible=false
		for j in 5:
			tokens[j].visible=carrier.visible and (t>.39 or j<p.ammo[p.equip])
			tokens[j].transform=carrier.transform
			if t>.39: tokens[j].position.y+=.008*j*(1.-enter)
