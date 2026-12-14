extends SceneTree
# Generate the design sheet from the same structural shapes used in the level.
var layout=0
var svg=""
const PALETTE={"wall":"#7b9b93","bay":"#7b9b93","floor":"#10322f","seat":"#4f817a","desk":"#96b6ad","frame":"#ffc570","pillar":"#c2ffdf","lift":"#ffb74c"}

func _initialize():
	call_deferred("draw_plan")

func note(x,y,label,sz=15,ink="#dcebe1",anchor="start",bold=400):
	svg+='<text x="%s" y="%s" fill="%s" text-anchor="%s" font-size="%d" font-weight="%d">%s</text>\n'%[x,y,ink,anchor,sz,bold,label]

func draw_plan():
	var hall=preload("res://src/hall.gd").new()
	root.add_child(hall)
	hall.make(self,null,0)
	svg="""<svg xmlns="http://www.w3.org/2000/svg" width="900" height="1200" viewBox="0 0 900 1200" font-family="Helvetica Neue,Arial,sans-serif">
<title>Lunacy Lobby · Grundriss der Lobby</title>
<rect width="900" height="1200" fill="#081716"/>
<path stroke="#375852" d="M56 116 H844 M56 1122 H844"/>
<g fill="none" stroke-width="2.5"><circle cx="77" cy="69" r="19" stroke="#f6f2e4"/><path d="M67 96 L87 42" stroke="#ffb74c"/></g>
<path stroke="#749089" fill="none" d="M71.6 158V148V153H532.4V148V158 M555 175.2H567H561V1096.8H555H567"/>
<rect x="256" y="140" width="92" height="24" fill="#081716"/>
<g transform="translate(561 636) rotate(-90)"><rect x="-45" y="-10" width="90" height="20" fill="#081716"/>
<text y="5" fill="#bbd9ce" font-size="15" text-anchor="middle">38,40 m</text></g>
"""
	note(120,80,"LUNACY LOBBY",35,"#f8f2e4","start",800)
	note(844,77,"LOBBY     /     GRUNDRISS      01",16,"#acc4b9","end",600)
	note(302,158,"19,20 m",15,"#bbd9ce","middle")
	svg+='<g transform="translate(302 636) scale(24)" stroke="#224e46" stroke-width=".038">\n'
	var pillars=0
	for k in ["floor","wall","bay","desk","frame","seat","lift","pillar"]:
		for s in hall.sections.values():
			if s.kind!=k or s.p.y>1.3: continue
			if k=="pillar": pillars+=1
			svg+='<g transform="translate(%.4f %.4f) rotate(%.2f)">'%[s.p.x,s.p.z,-rad_to_deg(s.body.rotation.y)]
			svg+='<rect x="%.3f" y="%.3f" width="%.3f" height="%.3f" fill="%s"/>'%[-.5*s.size.x,-.5*s.size.z,s.size.x,s.size.z,PALETTE[k]]
			if k=="pillar":svg+='<rect x="-.71" y="-.71" width="1.42" height="1.42" fill="#83bda7"/>'
			svg+='</g>\n'
	svg+='</g>'
	svg+='<path d="M302 345V946" stroke="#93c8b7" stroke-width="1" stroke-dasharray="4 7" opacity=".65"/>'
	svg+='<circle cx="302" cy="1040.64" r="17" stroke="#ffb74c" fill="#10322f"/><path d="M302 1030 L294 1048 L302 1044 L310 1048Z" fill="#ffb74c"/>'
	note(302,221,"AUFZUG",16,"#ffc570","middle",700)
	note(302,1081,"START",16,"#ffc570","middle",700)
	note(610,195,"DIE HALLE",15,"#ffc570","start",600)
	note(608,256,str(pillars),54,"#e1fff0","start",700)
	note(610,286,"Granitpfeiler",22,"#e1fff0","start",600)
	var lines=["Je sechs an den Längsseiten,","je zwei weitere an den","Stirnseiten.","","Die freie Mitte verbindet","den Eingang mit dem Aufzug."]
	for i in lines.size():note(610,327+23*i,lines[i],16)
	note(610,541,"SPIELMASSE",15,"#ffc570","start",600)
	for i in 4:
		note(610,583+i*40,["Bodenraster","Pfeilerbreite","Längsabstand¹","Hallenhöhe"][i],16)
		note(844,583+i*40,["1,60 m","1,83 m","4,80 m","8,00 m"][i],16,"#c2ffdf","end",600)
	note(610,736,"¹ von Mitte zu Mitte",14,"#9ab5ad")
	note(610,823,"BAUTEILE",15,"#ffc570","start",600)
	for i in 4:
		svg+='<rect x="610" y="%d" width="14" height="14" fill="%s"/>'%[853+36*i,PALETTE[["pillar","desk","seat","lift"][i]]]
		note(641,866+36*i,["Pfeiler","Tresen","Sitzreihe","Eingang und Aufzug"][i],16)
	svg+='<path stroke="#dcebe1" stroke-width="2" d="M610 1061V1071V1066H730V1061V1071 M670 1061V1071"/>'
	note(610,1094,"0",14)
	note(730,1094,"5 m",14,"#dcebe1","end")
	note(56,1161,"Orthogonale Projektion der Spielgeometrie   /   Die Maße sind für das Spiel geschätzt.",16,"#9ab5ad")
	svg+="</svg>"
	var output=FileAccess.open("res://captures/Grundriss.svg",FileAccess.WRITE)
	output.store_string(svg)
	output.close()
	print("Lobby plan: ",pillars," pillars, ",hall.sections.size()," sections")
	hall.free()
	quit(0 if pillars==16 else 1)
