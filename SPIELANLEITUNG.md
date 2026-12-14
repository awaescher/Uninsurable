# Lunacy Lobby 0.9.6

[Änderungen, Testideen und offene Punkte zu diesem Build](BUILDS.md)

Einzelspieler-Prototyp für Godot 4.7.2 mit Forward+, Jolt und deutschsprachiger Oberfläche. Die Lobby orientiert sich an den bereitgestellten Referenzbildern. Das Atrium ist ein zweiter Schauplatz mit einer zerlegbaren Lichtskulptur. Das Spa Therma ergänzt die beiden Karten um ein 1,20 m tiefes Becken unter einem Steingewölbe. Als vierte Karte bringt Folio Glasbüros und möblierte Arbeitsinseln ins Spiel. Dazu kommen das tropische Glashaus Eden, der dreigeschossige Lesesaal Archiv und der Club Neon. Alle sieben Räume lassen sich mit allen Spielmodi und Lichtstimmungen kombinieren.

## Spielen

Das Hauptmenü öffnet sich bei jedem Programmstart mit der **Lobby**. **Enter** startet den Run mit einer einzelnen **Argos**. Mit den Pfeiltasten wechselst du zwischen Schauplatz, Licht und Schwierigkeit. **Tab** schaltet die Spielmodi durch. Mit den Ziffern und dem Mausrad kannst du im Spiel jederzeit wechseln. Beim ersten Start übernimmt das Spiel vorhandene lokale Einstellungen, Erfolge und Bestwerte der Vorgängerversion. Das ursprüngliche Profil bleibt erhalten.

**Schauplatz wechseln**

Im Hauptmenü wechselst du über **Schauplatz** in beide Richtungen. Ausgehend von der Lobby erreichst du mit einem Schritt nach links Neon. Wähle **Freispiel** für einen leeren Raum. **N** startet eine Welle, **P** öffnet den Fotomodus, die **Rücktaste** setzt den Raum zurück. In **Ausbruch** ruft **F** den Aufzug am anderen Ende. In **Horde** kommen die Zombies.

**Eden · Die große Orangerie**

Wähle **Eden** und **Freispiel**. Bei **Jade** fällt helles Tageslicht durch das Gewölbe. **Abendgold** holt längere Schatten auf die Holzstege. Unter **Mondschein** kommt das Gewitter besonders gut zur Geltung.

- **Auf die Terrasse**. Gehe am Eingang ganz nach rechts oder links und steige die breite Treppe in Richtung Hallenmitte hinauf. Auf 3,2 m Höhe geht es zur Mitte und über die schmalere Gegentreppe zurück Richtung Eingang. Von der Terrasse auf 6,4 m Höhe blickst du über die Palmen bis zur großen Uhr.
- **Über den Glassteg**. Folge der ersten Galerie Richtung Aufzug. Die Querbrücke im hinteren Hallendrittel hat acht gläserne Bodenfelder. Fehlende Felder hinterlassen echte Lücken. Zwei weitere Treppen führen zum Aufzug hinunter.
- **Regen und Bruch**. Ein Loch im Glasdach lässt einen schmalen Regenstreifen herein. Fehlt das ganze Feld, wird der Streifen breiter. Eine Galerie fängt Tropfen und kleine Splitter auf. Entferne den Holzabschnitt unter der Öffnung und beobachte den Boden darunter. Dort wächst eine Pfütze. Oberflächenkontakte, Trümmer und Explosionen lösen Wellen und Gischt aus. Holz splittert vor dem Bruch. Palmwedel, kleinere Pflanzengruppen und die hängenden Ranken lassen sich getrennt ablösen. Mit **P** frierst du den Moment ein.


**Archiv · Lesesaal**

Schau rechts am Eingang unter die Holztreppe, dann auf die Stirnseiten der Galerien und neben den roten Läufer. Die Eichenmaserung richtet sich an den Balken und Dielen aus. Im flachen Blickwinkel filtern die Materialien die feinen Fasern.

Folge dem roten Läufer. Die freistehenden Bücherregale beidseits des Ganges haben jeweils sechs Buchreihen. Einzelne Reihen verlieren Bücher und bedruckte Seiten, der Rahmen kann weiter stehen. Wenn ein Regal kippt, können seine Nachbarn mitfallen. Probiere den Fotomodus, während die Seiten zwischen den Messingleuchten schweben. Die Treppen am Eingangsende führen zur ersten Galerie. Am anderen Ende führt eine zweite Treppe eine Etage höher. Hinter den Fenstern fällt seitliches Licht durch den Staub.

**Neon · Club**

Aktiviere im Menü die Musik. Auch im Freispiel läuft hier ein eigener Track. In Zeitlupe verändert sich der Klang. Die Lichtköpfe über der Tanzfläche schwenken im Takt. Unter der Spiegelkugel wandern Reflexe über den Boden. Fällt die Aufhängung aus, fällt die Kugel und zerplatzt beim ersten Kontakt. Vergleiche einzelne Flaschen mit einem kompletten Regalboden an der Bar. Über dem DJ-Pult können einzelne Kacheln oder eine senkrechte Gruppe der LED-Wand dunkel werden. Der Weg zum Aufzug führt am Pult vorbei.

**Grenzen der Simulation**

Die Orangerie hat 860 Glasfelder, davon 576 im Dach. Bei einem großen Einsturz wechseln weitere Scherben auf eine vereinfachte Flugbahn mit Bodenkontakt. Jede Scheibe behält ihre eigene Öffnung. Bereits entstandene Scherben bleiben im Modus mit dauerhaften Spuren erhalten. Der Regen orientiert sich am Mittelpunkt eines Lecks. Beschädigtes Glas bleibt bis zum vollständigen Ausbruch ein möglicher Auffangbereich. Bis zu 24 Feuchtstellen auf Holz sind gleichzeitig sichtbar. Die neuen sechs Treppen zerbrechen jeweils in vier Abschnitten. Die Spielfiguren laufen über eine glatte Kollision entlang der sichtbaren Stufen. Einzelne Verzierungen und kleine Blattgruppen teilen eine Befestigung. Für die Bodenreflexe in Eden werden bis zu 24 nasse Bereiche zusammengefasst und die letzten zehn Wellen gleichzeitig berechnet. Das Wasser ist ein Oberflächeneffekt. Bäume und Regale drehen sich um einen Fußpunkt und zerbrechen am Ende der Kippbewegung. Der Spielraum ist in Bauteile gegliedert. Kleine Verzierungen, Buchrücken und Flaschenetiketten hängen am jeweiligen Objekt. Die gedruckten Seiten und Blätter haben je 512 Plätze. Nach Erreichen des Limits werden ältere Instanzen neu belegt. Die seitlichen Clubspiegel verwenden Reflexionssonden, der Fußboden eine Spiegelkamera.

**Folio · Büro**

Wähle im Hauptmenü **Schauplatz → Büro**, dazu **Freispiel** und **Jade** für warmes Seitenlicht durch die Fensterfront. Du startest im rechten Gang. Die Beschriftung „FOLIO“ und die Zahl 12 markieren die Aufzugseite. In **Ausbruch** kannst du den Aufzug dort mit **F** rufen. Die Glasbüros haben seitliche Zugänge. Um die Schreibtischgruppen und Pflanzkästen herum führen Quergänge.

- **Rechts am ersten Glasbüro** entstehen beim ersten Kontakt sternförmige Risse mit gezackten Löchern. Bei weiteren Treffern auf die verbliebenen Flächen brechen größere Bereiche weg. Glas hält Figuren auf, bis ausreichend Platz entstanden ist. Beobachte die Scherben mit **V** in Zeitlupe oder mit **P** im Fotomodus.
- **Links an den Arbeitsplätzen** probierst du die Stofftrennwand mit Glasaufsatz, Papierstapel, Bildschirm und Tischplatte aus. Die Filzwände bekommen echte Öffnungen. Beim Verlust der Tischplatte fallen auch die Dinge darauf aus. Papier flattert, elektrische Geräte sprühen Funken, und Holz bricht in Stücke. Die bepflanzten Inseln zwischen den Gruppen haben eigene Glaseinfassungen.
- **Über den Gängen** können Aufhängungen und Leuchten ausfallen. Die Deckenverkleidung kann sich einzeln lösen. Bricht eine tragende Sektion heraus, fallen auch verbundene Leuchten und Teile herunter. Die sechs Pfeiler sitzen in den Glasfluchten. Mit **N** rufst du Gegner, mit der **Rücktaste** setzt du die Karte zurück.
- **Auf allen Karten** setzen Spielprojektile ihren Weg durch beliebig viele als leicht markierte Schichten fort. Dazu gehören die Glasscheiben, Büroausstattung, Stoff, Papier, Pflanzen und dünnes Holz. Jede getroffene Schicht reagiert. Diese Schichten kosten keine Stärke. Die normale Reichweite, massive Bauteile und die bisherigen Sonderregeln für Ecken und Abpraller bleiben erhalten. Die Regel gilt für beide Seiten und beide Zeitstufen.
- Der Bruch arbeitet in Bauteilen. Die Tasten der Tastatur, einzelne Stifte und die Lamellen einer Jalousie gehören zum jeweiligen Objekt. Die Skyline liegt außerhalb des Spielbereichs. Pro Sorte bleiben bis zu 512 leichte Büroreste sichtbar. Danach werden die ältesten Plätze neu belegt. Große Teile und Glas nutzen die bisherigen Trümmerbudgets.

**Therma · Thermalbad**

Wähle im Hauptmenü **Spa → Freispiel → Jade**. Das Hauptbecken ist zwischen Oberfläche und Boden 1,20 m tief. Du kannst im Wasser gehen. An allen vier Ecken führen acht Stufen mit Handläufen zurück an Land. Nimm eine der vier äußeren Treppen zur Galerie auf 3,20 m. Der Aufzug liegt hinter dem Becken unter dem Schriftzug THERMA. Alle drei Spielmodi stehen zur Verfügung.

- Die vier Seitenarme reichen unter die Galerien. Am Ende fällt Wasser ins Becken. Wird der Wasserspeier abgerissen, versiegen der Strahl und seine Wellen. Die drei übrigen laufen weiter.
- Am besten auf **Hoch** oder **Ultra** vom Seitengang zurück unters Gewölbe schauen. Die Rundsäulen werfen Schatten nach außen und unterbrechen die Lichtmuster jeder einzelnen Unterwasserleuchte. Für diese Kaustik wird der Zustand der drei Höhenabschnitte jedes Pfeilers ausgewertet. Kleine Löcher in einem noch stehenden Abschnitt lassen dieses Lichtmuster weiterhin blockiert.

- Achte im Wasser auf die Wellen um deine Schritte. Ein einzelner Einschlag erzeugt eine kurze Wasserkrone. Eine Explosion verbreitert die Wellenfront und wirft deutlich mehr Gischt auf. Löse über dem Becken einen Schlussstein aus dem Bogen. Die Trümmer lösen beim Eintauchen weitere Wellen aus. Mit **V** siehst du die Bewegung in Zeitlupe.
- Schau vom Becken auf eine der acht türkisfarbenen Leuchten am Rand. Die bewegten Lichtmuster reichen bis ins Gewölbe. Geht die Leuchte oder ihre Trägerplatte kaputt, verschwindet ihr lokaler Beitrag. Nachbarleuchten können dieselbe Stelle weiter aufhellen.
- Beobachte eine seitliche Steinsäule und die darüberliegenden Bogensteine. Kalkstein bricht großflächiger aus. Der Verlust eines Pfeilers kann das Gewölbe darüber stückweise nach sich ziehen. Eine vollständig verlorene Bodenplatte reißt ein Loch in das Becken. Die Wasseroberfläche ist kachelweise aufgebaut. Es gibt keinen Schwimmmodus, keine Strömung durch die Öffnung und keine Berechnung eines sinkenden Wasserspiegels.
- Mit **N** holst du im Freispiel Gegner. Menschen bewegen sich langsamer, wählen versetzte Wege und halten kurz inne. Nach Sichtverlust orientieren sie sich für einige Sekunden an der letzten Sichtung. Andere wechseln zwischen Pfeilern. Die Laufwege hängen vom Zustand der Karte ab. Die Rücktaste baut die Karte neu auf.
- Die dunkleren Blutspuren siehst du besonders gut auf hellem Stein. **Optionen → Treffereffekte** steuert weiterhin die Stärke der Darstellung.

**Licht und Bruch in 0.6.8.** Im Freispiel kannst du in der Lobby die Wandverkleidung direkt hinter einer rechteckigen Wandleuchte entfernen. Bricht der Befestigungspunkt heraus oder löst sich die Platte, erlischt das Licht. Achte auf das abfallende Gehäuse und das Licht daneben. Im Atrium lassen sich die beiden grünen Tischlampen am Empfang einzeln zerstören. Funken lösen sich in kurzen Schüben. Nur bei nahe gelegenem Metall entsteht gelegentlich ein kurzer Lichtbogen.

**Ringleuchte im Atrium.** Ein einzelnes Ringstück kann ausbrechen, während der Rest pendelt. Die messingfarbene Halterung sitzt oben zwischen den Lichtfeldern direkt über den Ringen. Bricht die Halterung oder eine ihrer vier Deckenplatten weg, fallen beide Ringe zusammen. Die noch vorhandenen Bögen zerbrechen beim Aufprall in bis zu acht Teile. Mit der Rücktaste setzt du den Raum zurück.

Die Startkorrektur aus 0.6.4.1 ist enthalten. Die Materialproben werden außerhalb des Spielbilds gerendert.

Das Projekt lässt sich über `project.godot` in Godot öffnen und mit F5 starten. Die Desktop-Pakete aus `./export.sh` liegen unter `dist/<Version>`. Unter Windows und Linux muss die PCK-Datei neben der ausführbaren Datei bleiben. Das Mac-Paket ist lokal signiert und nicht notarisiert.

**Ausbruch.** Laufe zum gegenüberliegenden Aufzug, rufe ihn mit F und überstehe die Wartezeit. Gehe nach dem Öffnen bis zur Schwelle. Durch den Boden zu fallen oder die Aufzugstür zu zerstören beendet den Run. In Zeitlupe dauert auch die Aufzugfahrt länger.

**Freispiel.** Unbegrenzte Zeitlupe und keine Verletzungen durch Gegner. N ruft eine Welle. Die Rücktaste baut den Schauplatz neu auf. Ein Sturz ins Leere beendet den Versuch.

**Horde.** Überstehe die Wellen. T schaltet die Leuchte. Die Standardbeleuchtung ist Notlicht und lässt sich im Hauptmenü ändern.

| Eingabe | Aktion |
| --- | --- |
| Maus und WASD | Blick und Bewegung |
| Linke / rechte Maustaste | Aktion und Zielansicht |
| 1, 2, 3, 4 | Argos, Wespe, Aureus und Adler Chrom. Erneut drücken für den Paarmodus |
| 5, 6, 7 | Komet, Donner und Kobalt |
| 8, 9, 0 | Kurier mit Fünferanzeige und Klangsignal, Titan mit 200 Einheiten und Zyklon mit Rotor und 600 Einheiten |
| G | Für Nova antippen oder halten und zum Werfen loslassen. Über das Mausrad lässt sich Nova auch in der Hand halten und mit R nachladen |
| Mausrad, R | Durch alle Varianten wechseln, nachladen |
| Q / E | Lehnen |
| V halten | Zeitlupe mit 6,33 % Spieltempo. Blick und Zielansicht bleiben direkt |
| Y halten, dann loslassen | Stillstand. Ankommende Projektile sammeln und in die aktuelle Blickrichtung freigeben |
| P | Fotomodus öffnen oder zum Spiel zurückkehren |
| Umschalt, Leertaste | Sprinten, springen |
| Umschalt + W an der Wand in der Luft | Wandlauf, Leertaste zum Abstoßen |
| X oder Alt | Hechtsprung in Bewegungsrichtung |
| C | Rutschen und Ducken |
| F, T | Aufzug rufen, Leuchte schalten |
| Esc, Enter | Pause, Start oder Fortsetzen |
| F3, F11 | Bildrate anzeigen, Vollbild umschalten |

Unter **Steuerung** kannst du die 20 angezeigten Aktionen anklicken und neu belegen. Bei einer Doppelbelegung tauschen die beiden Aktionen automatisch. Esc bricht eine Eingabe ab. Die Ziffern, Maustasten und Systemfunktionen bleiben fest. Strg ist auf dem Mac gesperrt, damit die Kombination mit einem Klick nicht die Zielansicht aktiviert. Die Einstellungen werden im Profil gespeichert.

Unter **Optionen** lassen sich Bildqualität, indirektes Licht, Renderauflösung, Kamerastoß, Maustempo und Audio einstellen. Der Regler **Stimmen** reicht von stumm bis 150 Prozent. Die englischen Kommandos, Antworten, Panik- und Schmerzlaute stammen aus Männerstimmen. Die Kreaturen haben eigene Jagd-, Angriffs- und Schmerzkulissen. Die Stimmen folgen der Figur im Raum. Auf einen knappen Fehlschuss können Gegner reagieren, sobald er an ihnen vorbeigegangen ist. Bei einem Einsturz können sie einander warnen. Schmerzlaute sind an tatsächliche Treffer gebunden. In Zeitlupe bleiben die Kommandos verständlich. Vibration steuert die beiden Motoren eines kompatiblen angeschlossenen Gamepads. Tastatur und Maus sind die Spielsteuerung. Das Spiel enthält schnelle Lichtwechsel und Gewaltdarstellungen.

Der Spielstand liegt in `user://lunacylobby.cfg`. Er enthält Einstellungen, Bestwerte und freigeschaltete Erfolge. Die 60 Ziele gelten pro Durchlauf. Der Erfolg zum vollständigen Zerlegen des Leuchtrings ist im Atrium erreichbar.

## Ausrüstung

Über das Mausrad stehen elf Modelle und vier zusätzliche Paarvarianten zur Wahl. Die Zahlen sind Spielwerte. Stärke beeinflusst unter anderem Bruch und Bewegung. Ein erster Figurentreffer unterbricht sofort die laufende Aktion. Die Zahl entspricht daher keinem Abzug von Lebenspunkten beim Gegner.

| Taste | Modell | Stärke einzeln / Paar | Vorrat einzeln / Paar | Merkmal |
| --- | --- | --- | --- | --- |
| 1 | Argos | 1,54 / 1,35 | 16 / 32 | Schneller Handwechsel im Paar |
| 2 | Wespe | 0,93 / 0,84 | 36 / 64 | Kleine, schnelle Lichtblitze |
| 3 | Aureus | 3,41 / 2,58 | 8 / 16 | Ein goldener Abpraller an festen Flächen |
| 4 | Adler Chrom | 5,25 / 4,27 | 6 / 12 | Durchdringt mehrere Figuren mit geringem Wirkungsverlust |
| 5 | Komet | 2,1 | 30 | Freie Sicht zwischen den oberen Stegen |
| 6 | Donner | 10 × 8,4 | 2 | Zwei Klicks ab etwa 0,145 s Abstand, beim Halten 0,50 s |
| 7 | Kobalt | 10 × 6,6 | 7 | Kräftiger Kamerastoß, bewegter Griff und breiter Steinbruch |
| 8 | Kurier | 10 | 5 | Tiefenwirkung, sichtbarer Auswurf und Ladestreifen |
| 9 | Titan | 5,1 | 200 | Kurze Kamerastöße bei jedem Schuss, große Steintreffer |
| 0 | Zyklon | 2,41 | 600 | Stärkerer Schub nach hinten und schnelles Kamerazittern |
| G | Nova | Fläche | 3 | Wurf mit laufender Restzeit |

**Gelegentliche Abpraller.** Bei flachen Kontakten an festen Flächen gibt es in wechselnden Abständen einen kurzen Funkenfächer und ein abfallendes Pfeifen. In Zeitlupe beginnt am Kontakt eine neue Schliere. In Normalzeit bleibt die Auflösung unmittelbar. Es gibt höchstens einen Richtungswechsel pro Flug. Für Spieler und Gegner zählt jeweils ein eigener Zufallsabstand von fünf bis zehn geeigneten Kontakten. Ein Schuss mit mehreren Teilprojektilen zählt höchstens einmal. Durchbrüche, Glas und die Rückgabe mit Y zählen nicht mit. Die goldene Sonderregel von Aureus gilt unabhängig davon.

**Säulenkerne.** In Lobby und Atrium gibt die Verkleidung im bisherigen Rhythmus nach. Am freigelegten Kern entstehen schneller durchgehende Öffnungen, die von beiden Seiten nutzbar sind. Wie früh sie entstehen, hängt von der Stelle und der Überlappung der Kontakte ab. Der Einsturz bleibt an den Verlust eines tragenden Querschnitts gekoppelt. Die Rundsäulen im Spa bestehen aus Naturstein. Hier liegt der unregelmäßige Bruch direkt an der Oberfläche. Die Kollision folgt den neu entstandenen Flächen.

**Aureus.** Taste 3 ersetzt die frühere Auswahl über B. Im Mittelgang mit V den goldenen Weg nach dem ersten Kontakt mit einer intakten Bodenplatte verfolgen. Ein kurzer Klang markiert den Richtungswechsel. Scheiben lösen ihn nicht aus.

**Donner auf 6.** Kurz klicken lässt eine Patrone übrig. Für die schnellste Folge zweimal klicken. Ein sehr früher zweiter Klick bleibt bis zum Ende der kurzen Pause gespeichert. Beim Gedrückthalten liegen genau 0,50 Sekunden zwischen beiden Schüssen, auch mit V. Vorher loslassen, um den zweiten Schuss aufzuheben.

**Blitz und Dampf.** In der Lobby mit 9 in Richtung Aufzug blicken und die rechte Maustaste abwechselnd halten und loslassen. Die kleine Wolke wandert nach vorn. Nur Titan zeigt aus der Hüfte rechts zusätzlich einen seitlichen Hauch. Beim Zielen entfallen diese seitlichen Schwaden und der Blitz wird kleiner.

**Nachladen.** In Normalzeit klappt Donner in 0,92 Sekunden auf und wieder zu. Nach der zweiten Aktion oder mit R siehst du die roten Patronen. Bei Kurier dauert der Wechsel 1,18 Sekunden. Der leere Streifen springt zum Klangsignal hoch. Der gefüllte kommt von oben. Ein Treffer quer durch eine intakte Säulenlage kann vor und hinter dem Betonkern die Verkleidung öffnen. Nur der erste durchbohrte Pfeiler erhält diesen tiefen Schnitt. Die Animationen sind für die Egoansicht ausgelegt.

**Kamera und Bewegung.** Im Freispiel im Mittelgang des Atriums auf 6 und 7 wechseln. Donner wackelt am stärksten, Kobalt etwas kürzer. Bei Titan auf 9 folgen kleinere Stöße dicht aufeinander. Bei Zyklon auf 0 zittert die Kamera schnell und die Figur wird im Dauerfeuer nach hinten geschoben. Der mittlere Blickwinkel bleibt stabil. Unter **Optionen → Kamerastoß** lässt sich das Wackeln bis auf null reduzieren. Die Rückwärtsbewegung bleibt bestehen und berücksichtigt Kollisionen.

**Nova.** G antippen für einen weiten Wurf. G halten startet die Anzeige mit 1,65 Sekunden Spielzeit. Loslassen beginnt die Wurfbewegung. Die angezeigte Zeit läuft dabei weiter. Kurz vor Ablauf wirft die Figur selbstständig. Der erste Aufprall begrenzt die Restzeit auf höchstens 0,22 Sekunden. V verlangsamt den Ablauf. Bei ausgewählter Nova funktioniert auch die linke Maustaste. Während des Haltens und Werfens bleibt die Auswahl gesperrt. Bei leerem Schnellvorrat Nova mit dem Mausrad auswählen und R drücken.

## Grundriss und Grafik

Der [Grundriss](docs/Grundriss.svg) zeigt die Lobby von oben. Im Projektordner liegt die Grafik unter `docs/Grundriss.svg`. Der Plan stammt direkt aus dem Spiel. Die Abmessungen von 19,2 × 38,4 Metern sind eine Schätzung, abgeleitet aus den bereitgestellten Bildern. Je sechs Pfeiler stehen an den Längsseiten, je zwei zusätzliche an den Stirnseiten. Die Lobby enthält 2.267 Abschnitte einschließlich Lichtleisten und Blenden. Die beiden Eingangsrahmen mit Glasflächen sind Kulissen mit Kollisions- und Bruchverhalten. Eine eigene Interaktion mit dem Wachpersonal gibt es bisher nicht. Die Ausrüstung ist für dieses Spiel entworfen.

Beim ersten Start läuft das Spiel im Fenster mit 85 % interner Renderauflösung. Für die gemessene Einstellung wähle unter Optionen die Qualität **Hoch** und **100 %**. Die Ausgabegröße im Vollbild hängt vom Display ab.

## Zeitlupe und Stillstand

**Normaltempo.** Die Treffer von Spieler und Gegnern werden im selben Simulationsschritt ausgewertet. Das gilt auch für die Rückgabe mit Y und für den Restweg beim Wechsel von Zeitlupe zurück zu Normaltempo. Die Wurfbewegung von Nova bleibt davon unabhängig.

**V** verlangsamt das Spiel auf 6,33 Prozent. Lauf, Sprung und Hechtsprung folgen der Spielzeit. Die Hände arbeiten in dieser Zeit mit 128 Prozent des normalen Tempos pro realer Sekunde. Das betrifft die Aktionsfolge, den Wechsel, die Griffbewegung, den Rückstoß und das Nachladen. Das Nachladen dauert dann im Regelfall ungefähr 0,81 statt 1,04 Sekunden. Donner und Kurier haben eigene Zeiten. Erst in Zeitlupe und bei aktivem Stillstand gibt es eine sichtbare Flugzeit mit Luftschlieren. Der Blick und der Wechsel in die Zielansicht bleiben direkt. Der kurze automatische Einstieg beim Hechtsprung lässt sich durch Halten von V verlängern.

**Flug in 0.6.3.** Im Freispiel mit Argos auf 1 in den Paarmodus wechseln, V halten und mehrere Schüsse abgeben. Lichtblitz und Flug beginnen abwechselnd am linken und rechten Modell. Der Schweif endet am bewegten Projektil. In unmittelbarer Wandnähe rückt der Start vor das Hindernis. Die ursprüngliche Blickrichtung bestimmt den Zielpunkt. Der tatsächliche Weg dorthin kann durch eine andere Kante verdeckt sein. Der Flug ist während der Zeitlupe um 40 Prozent schneller als in 0.6.2. Das betrifft auch ankommende Projektile bei aktivem Feld und die Rückgabe mit gehaltenem V. Gefangene Projektile bleiben stehen.

**Y** streckt die rechte Hand aus, die Handfläche zeigt nach vorne. Solange das Feld leer ist, läuft die Welt mit 38 % Tempo oder mit der langsameren V-Zeitlupe. Nach dem ersten Fang sinkt das Tempo auf 6,33 %. Die menschlichen Gegner behalten für ihre Salven und Pausen ein eigenes Tempo. Neue Projektile kommen weiter an. Sie halten an ihrer eigenen Flugbahn in etwa 1,1 bis 1,5 Metern Entfernung. Der Zähler zeigt die tatsächlich gesammelten Projektile an. Wer sich umdreht, kann die Gruppe aus dem Blick verlieren.

**Y loslassen** gibt dieselben Projektile von ihren jeweiligen Positionen aus frei. Sie fliegen in einem breiten Fächer in Blickrichtung. Genau eine der gesammelten Kugeln fliegt zum sichtbaren Punkt in der Bildmitte. Der erste Kontakt entlang der Blickachse bestimmt die Tiefe. Hindernisse zwischen der schwebenden Kugel und diesem Punkt können sie weiterhin abfangen. Ein zusätzliches Fünftel der Gesamtzahl, auf ganze Kugeln gerundet, zielt innerhalb von zwei Metern um die Blickachse auf 38,4 Metern Lobbylänge. Die anderen verteilen sich in einem breiteren, flachen Fächer. Bei 100 sind das 1, 20 und 79. Jede startet mit dem Einzelwert der Adler. Die Leuchtspur folgt der berechneten Bahn, mit einer symmetrischen Verzerrung, die bei frontaler Sicht abnimmt. Halte während der Freigabe zusätzlich **V**, um die Flugbahnen zu sehen.

**Schnelltest im Freispiel.** Geh zwischen den Rahmen hindurch in den Mittelgang und rufe mit N eine Welle. Halte Y, sobald sich die Gegner zeigen. Schau zur Seite, schwenke zurück und lasse Y los. Ein massiver Pfeiler kann ein Projektil abschirmen. Scheiben lassen es weiterfliegen. Nur gegnerische Projektile, deren Weg das Feld tatsächlich erreicht, werden gestoppt. Eigene Projektile und Nova bleiben außerhalb des Felds. Die Fähigkeit ist auch in Ausbruch und Horde verfügbar. Nahkampfangriffe der Kreaturen lassen sich damit nicht sammeln.

## Fotomodus

**P** friert das laufende Spiel ein. Die Kamera beginnt leicht versetzt hinter der Spielfigur. Aus dieser Ansicht siehst du den Mantel, die Brille und während Stillstand die offene rechte Hand. Mit der Maus und den Bewegungstasten kannst du die Szene frei erkunden. Die Kamera darf durch Wände fliegen.

| Eingabe im Fotomodus | Funktion |
| --- | --- |
| Maus und WASD | Blick drehen und frei fliegen |
| Q / E | Sinken und steigen |
| Umschalt / rechte Maustaste | Schnell fliegen oder fein positionieren |
| Mausrad | Bildwinkel zwischen 18° und 98° einstellen |
| Tab | Hinweise ein- und ausblenden |
| Enter oder F12 | PNG in Ausgabeauflösung ohne Bedienhinweise speichern |
| O | Lokalen Fotoordner öffnen |
| P oder Esc | Zur vorherigen Perspektive und Spielgeschwindigkeit zurückkehren |

Die Bilder landen in `user://Fotos`, auf dem Mac normalerweise unter `~/Library/Application Support/Godot/app_userdata/Lunacy Lobby/Fotos`. Die Kamera folgt den unter Steuerung belegten Bewegungstasten. Für ein Bild der eingefrorenen Flugbahnen im Freispiel mit **N** eine Welle starten, **Y** halten und dann **P** drücken. Wenn du Y in der Pause loslässt, folgt die Freigabe nach der Rückkehr zur Ego-Ansicht. Die Position der Fotokamera beeinflusst die Freigabe nicht.

## Klang

Im Spa gibt es eigene Klänge für das Waten, kleine Wassereinschläge und große Wellen. Der Hall der Arkaden setzt nach 41 Millisekunden ein.

**Hörprobe in 0.6.6.** Im Freispiel mit 1 einen einzelnen Impuls auslösen. Dann 6 für Donner wählen, zweimal kurz klicken und auf den kurzen Doppelschlag und die Metallgeräusche beim Nachladen achten. Mit 9 kurz halten und wieder loslassen. Im Atrium setzt der zusätzliche Nachhall nach 53 ms ein, in der Lobby nach 29 ms. Der Unterschied ist am Ende der Serie am deutlichsten. Mit N kommen Gegner hinzu. Sie sind im Raum zu hören.

Alle zehn Schussmodelle haben je vier eigene Stereomischungen. Jeder Vierersatz wird vollständig durchlaufen. Auch an der Grenze zwischen zwei Durchläufen gibt es keine direkte Wiederholung. Die Paarvarianten verwenden denselben Satz wie das einzelne Modell. Nova hat einen eigenen längeren Ausklang. Sechs Monoklänge laufen über zwölf getrennte räumliche Kanäle für Gegner. Die zwölf Kanäle im Vordergrund bleiben auch bei vielen Aufprallgeräuschen verfügbar. Wechsel und Nachladen nutzen zusätzlich drei kurze Metallaufnahmen. Die Regler für Ausgabe, Musik und Stimmen gelten weiter. Der Spitzenbegrenzer ist aktiv.

Die Schritte von Spieler und Gegnern hängen vom Untergrund ab. Es gibt je sechs Varianten für feste Fliesen, beschädigte oder lose Platten und Geröll. Der erste Glasbruch und das Klirren haben jeweils drei Varianten.

**Landungen.** In 0.6.2 gibt es 24 zusätzliche Varianten für den ersten Bruch am Stein, einzelne Steinchen, Geröllregen, Platten, Glas und Metall. Ein einzelnes Stück löst bei der Landung seinen eigenen Klang aus. Bei vielen Kontakten mischt das Spiel je Material in kurzen Zeitfenstern bis zu zwei räumliche Gruppen. Der größte Stoß gibt den Pegel vor, weitere Stücke tragen zur Lautstärke und zum Schwerpunkt bei. Das Nachrieseln läuft über 16 eigene Kanäle im Raumhall. Sehr schwache Berührungen ruhender Bruchstücke bleiben still. Die normalen Lautstärkeregler gelten weiter. Die [Quellen](CREDITS.md) sind dokumentiert.

## Gegner und Treffer

Unter **Optionen → Treffereffekte** kannst du zwischen **Stark** und **Dezent** wechseln. Auf beiden Stufen richten sich Größe und Lage der Blutspuren nach der Trefferstärke und der Entfernung zur nächsten Wand oder zum Boden. **Dezent** verkleinert die Spuren und lässt das Skelett zusammen. Bei **Stark** (Voreinstellung) können sich bei starken Treffern Kopf, Oberkörper, Arme, Beine und Teilstücke davon lösen. Getrennte Stellen bleiben bei weiteren Kontakten erhalten. Die zusätzlichen Blutspuren folgen kurzen Flugbahnen zu den tatsächlich getroffenen Flächen. Auf „Stark“ gibt es zusätzlich einen kurzen Nebel in Bewegungsrichtung, Spritzer auf Glas und langsam wachsende Lachen unter zur Ruhe kommenden Figuren.

**Menschen in 0.6.4.** Auf „Stark“ entsteht am Kontaktpunkt eine kurze, dunkelrote Wolke mit einzelnen Tropfen. Nahe Wände bekommen einen breiteren Hauptfleck mit unregelmäßigen Ausläufern und bis zu sieben zusätzlichen Spritzergruppen. Das Spiel prüft für jede Gruppe, ob dort eine passende Fläche liegt. Die Wolke löst sich auf. Die Abdrücke auf Stein und Glas und die Spuren an der Figur bleiben sichtbar. Die Größe der Bodenlachen, die Effekte der Zombies und die Blutdarstellung auf „Dezent“ bleiben unverändert.

Der getroffene Körperteil bewegt sich zuerst. Knie und Ellbogen beugen sich um eine Achse, der Rumpf verdreht sich weniger stark. Der Kopf und der Brustkorb behalten ihre Größe. Diese Bewegungsänderungen gelten für Menschen auf beiden Effektstufen. Bei mehreren fast gleichzeitigen Kontakten kann die Physik Bewegungsimpulse zusammenfassen.

Eine Trennung am Rumpf ist im Spiel Kobalt und Donner aus der Nähe sowie Nova im Nahbereich vorbehalten. Adler kann bei einem entsprechenden Kontakt Kopf oder Gliedmaßen lösen. Die Rumpfverbindung bleibt erhalten. Für die vier gegnerischen Figuren gibt es insgesamt 24 zusätzliche Blender-Varianten. Die gelösten Teile bleiben in der Physiksimulation.

Die Gegner kommen an den Seiten der Hallenenden ins Spiel. Manche laufen vor, andere suchen Deckung an Säulen, schauen seitlich heraus und ziehen sich zurück. Sie prüfen die Sichtlinie hinter der Säule, weichen auf die andere Seite aus oder wechseln die Deckung, wenn der Schutz wegbricht. Die bewegliche Variante trägt ein Paar, die schwere Variante in jeder dritten menschlichen Welle ein rotierendes Modell. Schritttempo, Blick, Oberkörper und Reaktion auf einen Kontakt variieren. In der Horde bleiben die Kreaturen auf Bewegung ausgelegt.

Die Bewegungskapsel der Gegner zählt beim Zielen nicht. Die Abfrage verfolgt Kopf, Rumpf, Arme und Beine mit dem animierten Skelett. Der erste Treffer wirft die Figur zu Boden und beendet ihre laufende Aktion. Niemand steht wieder auf. Es gibt keine automatische Zielkorrektur. Die Mitte folgt dem Blick, bei den Streuvarianten verteilen sich die zusätzlichen Treffer. Die Trefferzonen sind geometrische Näherungen an die Figur. Überlappende Teilformen bilden jetzt den Verlauf der Beine bis zum Schuh ab. Die Bewegungsrichtung und die getroffene Seite steuern gemeinsam die Reaktion. Auch mehrere direkt hintereinander stehende Figuren können bei derselben Aktion getroffen werden. Jede Figur zählt pro Projektil einmal. Die Wirkung nimmt pro Figur ab. Bei Adler kann auch hinter drei Figuren noch ein sichtbarer Schaden entstehen. Diese Regeln sind für das Spiel abgestimmt.

Bei leichteren Beintreffern können 78 Prozent der normalen menschlichen Gegner nach einer Pause von 2,45 bis 3,8 Spielsekunden vom Boden aus noch kurz Gegenwehr leisten. Bei leichten Armtreffern sind es 62 Prozent. Die Figur bleibt als Ragdoll liegen. Ein Arm wird über der Physikpose animiert. Sichtkontakt und eine stabile Lage sind erforderlich. Ein weiterer Treffer oder das Ende der kurzen Gegenwehr beendet diese Phase. Die Welle zählt den Gegner dann genau einmal. Starke Treffer, Kopf und Rumpf, der schwere Gegnertyp und die Horde sind von diesem Verhalten ausgenommen.

## Hände und Zielansicht

Die Handschuhe, Ärmel und die ausgestreckte Hand entstehen in Blender aus eigenen Geometrien in `tools/hands.py` und `tools/field.py`. Sieben Einzelmodelle haben eine zweite, separat bewegliche Hand. Bei Kobalt folgt diese dem bewegten Griff. Die Finger haben eine feste Pose und kein eigenes Skelett. Für die 14 Zielansichten gibt es jeweils zwei Markierungen am Modell. In Ruhe liegen beide auf der Bildmitte. Der Rückstoß klingt über eine gedämpfte Feder ab. Im Doppelmodus rückt das rechte Modell in die Mitte, das linke weicht nach unten aus. Nova bleibt von dieser Zentrierung ausgenommen.

## Zerstörung

Seit 0.5.6 zerfallen Verkleidung und Kern auch beim kompletten Einsturz getrennt. Nur die ursprünglichen Platten tragen den polierten Stein. Jede Platte behält beim Kippen, Ablösen und Zersplittern ihren Texturausschnitt. Auf frischen Bruchflächen erscheint raues Material. Der Schutt aus dem Kern verwendet denselben Beton und dasselbe indirekte Licht wie die offene Wand. Das Grün der Hallenbeleuchtung bleibt auch auf den Trümmern sichtbar. Bereits abgelöste Platten entfallen beim Einsturz. Für den Beton prüft das Spiel die Mittelpunkte der Bruchstücke gegen die bereits ausgebrochenen Zellen. Die geometrische Übereinstimmung an den Rändern der Löcher ist näherungsweise.

Bei Steintreffern bewegt sich ein Teil des Steinmehls etwa 20 bis 30 Zentimeter zurück zur Quelle. Bei schrägen Treffern fächert sich ein zweiter Teil in der gespiegelten Richtung auf. Ein flacher Staubring läuft über die Oberfläche. Bei frontalen Treffern gehen die beiden Fahnen ineinander über. Der Staub wird direkt im Raum berechnet und von den sichtbaren Oberflächen verdeckt. Der erste kurze Ausstoß dauert höchstens 0,54 Spielsekunden. Dahinter fliegen taumelnde Splitter mit unterschiedlicher Verzögerung und Reichweite. Nach dem Ausstoß zieht noch bis zu 1,86 Spielsekunden lang ein räumlicher Schleier vorbei. Schwere Platten und Beton wirbeln beim Landen erneut bodennahen Staub auf. Diese Effekte folgen der Spielzeit und halten im Fotomodus an. Auf Tempo, Balance, Hoch und Ultra enthält ein voller zusätzlicher Fächer jeweils bis zu 114, 256, 512 und 768 Splitter. Gleichzeitig können 5, 8, 13 oder 18 dieser Fächer aktiv sein. Die feinsten temporären Flugpartikel haben keine eigenen Kollisionen oder Tonkanäle. In Zeitlupe dauert das entsprechend länger. Auf Metall gibt es wenige Funken. Das Spiel verwaltet die Spuren und festen Splitter unabhängig vom Staub.

Stein und Beton häufen sich am Fuß der Wände und Säulen an. Das Spiel speichert die Höhe in zehn Zentimeter breiten Feldern. An steilen Stellen verteilt sich neues Geröll hangabwärts. Ab etwa elf Zentimetern Höhe erhält der Haufen eine gemeinsame, geglättete Kollisionsfläche für Figuren. Einzelne feine Splitter bleiben begehbar. Fällt die tragende Bodenplatte weg, verschwindet auch die zugehörige Kollisionsfläche. Im Modus **Begrenzt** gibt das Spiel ab 3.000 abgelegten Kleinteilen den jeweils ältesten belegten Bodenabschnitt frei. Zum Testen großer Schutthaufen eignet sich **Spuren → Alle**.

Unter den oberen Schichten dichter Haufen und unter der Innenfläche intakter, liegender Säulenteile werden kleine Steine mit vier statt 36 Dreiecken und ohne eigenen Schatten gezeichnet. Die obere und die seitliche Schicht bleiben detailliert. Position, Orientierung, Material und Beitrag zur Höhe bleiben erhalten. Wenn die Abdeckung wegbricht, kehrt die Detailgeometrie zurück. Das Spiel prüft betroffene Bereiche schrittweise. Feine Glassplitter, große physische Platten und bewegte Teile behalten ihre eigenen Modelle. Der Modus „Begrenzt“ und der Verlust des tragenden Bodens entfernen Teile weiterhin nach den bisherigen Regeln.

Bei normalen Treffern entscheidet der tatsächlich fehlende Beton über den Bruch einer Säule. Mindestens 88 Prozent einer einzelnen waagerechten Schicht des Kerns müssen fehlen. Schäden an der Verkleidung und an unterschiedlichen Höhen werden dafür nicht addiert. Die anderen Lastfälle wie Nova und der Aufprall einer Nachbarsäule haben eigene Regeln.

**Ecken.** Im etwa 20 Zentimeter breiten Rand einer Außenecke kann die Verkleidung um die Ecke herum aufbrechen. Die angrenzende Platte und der Kern verlieren Geometrie. Führt der Spielpfad kurz durch die Kante desselben Abschnitts, geht er dahinter weiter. Die Form der Öffnung bleibt für weitere Kontakte erhalten. Innenfugen, Aufzugstüren und Glas verwenden ihre eigenen Regeln.

In Lobby und Atrium gibt bei normalen Treffern auf die Säulen und Seitenwände ungefähr jedes dritte Ereignis ein größeres Stück der Verkleidung frei. Im Spa geschieht das bei jedem zweiten regulären Plattenkontakt. Die Bruchfläche wird an den Plattenrand angepasst. Überlappungen mit früheren Öffnungen verringern den neu abgelösten Anteil. Eine dünne Kante und die Rückseite bleiben der jeweiligen Platte zugeordnet. An den Wänden neben dem Aufzug besitzen die Verkleidung und der Beton separate Kollisionsflächen. Sobald die Vorderseite durchbrochen ist, können weitere Treffer den Beton aushöhlen. Größere Ausbrüche entfernen grobe Zellen und aktualisieren die sichtbare Oberfläche sowie die Kollision. Der Ausfall eines großen Teils eines Querschnitts kann den oberen Säulenteil zum Kippen bringen. Die Bewehrung wird erst durch die Öffnung sichtbar. Nahe einer Bruchstelle können einzelne Stäbe bleibend abknicken. Der Plattenbelag von Boden und Decke kann sich unabhängig vom tragenden Abschnitt lösen. Die Stoßgeschwindigkeit beeinflusst die Aufteilung beim Aufprall. Ein großer fallender Plattenkörper kann bei direktem Kontakt einen Gegner ausschalten.

Nova kann nahe an einer Säule deren Kern ausfallen lassen. Die Detonation mitten in der Halle löst die Säulen nicht. Bei einem Einsturz kippt der obere Teil um die Bruchstelle. Das Spiel berücksichtigt die freie Fläche zwischen Pfeilern und bereits liegende Abschnitte. Der Aufschlag erzeugt Bruchstücke, tieffrequenten Klang, Panikrufe und eine räumliche Staubwolke. Unter der Aufprallfläche werden der Boden und getroffene Bauteile beschädigt. Die 20-fache Gewichtung bezeichnet den Verschleiß an getroffenen Bauteilen gegenüber einem einzelnen sekundären Nova-Kontakt. Sie ist kein physikalischer Energievergleich. Liegen gebliebene Teile bleiben feste Deckung mit weiter ablösbaren Platten und zerstörbarem Kern.

Direkt unter der aufschlagenden Säule zerspringt der Bodenbelag. An den Rändern brechen zeitversetzt Stücke aus den Nachbarplatten. Dem tiefen Aufprall folgen räumlich verteilte Bruchgeräusche. Die tragende Decke unter dem Belag wird gesondert geprüft.

Die Einsturzwolke folgt der Aufschlaglinie. Eine niedrige Staubfront läuft zuerst über den Boden. Dahinter steigen mehrere vom Hallenlicht beleuchtete Volumen auf und lösen sich nach rund 4,5 Spielsekunden auf. Ein zusätzlicher Shader tastet die feineren Wirbel entlang der Blickrichtung ab. Die Sicht hängt vom Standort und den Hindernissen ab. Die Bewegung der Luft ist prozedural gestaltet, eine Strömungssimulation findet nicht statt. Ultra zeigt die großen Staubvolumen auch im Bodenspiegel. Auf Tempo und Balance ist der volumetrische Nebel nur während des Einsturzes aktiv.

Aufzugstüren bekommen breite, geschlossene Dellen im Metall. Wiederholte Treffer vertiefen sie. Die Kollisionsfläche bleibt bis zur Zerstörung des gesamten Türsegments geschlossen. An den Glasfeldern entstehen Löcher, deren Geometrie auch für die Kollision genutzt wird. Große Splitter fallen als eigene Physikkörper. Die Ringe im Atrium schwingen nach einem Treffer gedämpft um einen gemeinsamen Aufhängepunkt. Lichtquellen und die zugehörigen Leuchtflächen gehen gemeinsam aus. Ein direkter Treffer kann auch die Wand oder Deckenplatte dahinter aufreißen. Nach dem Lösen einer Deckenplatte rieseln zeitversetzt Stücke nach. Beim Aufschlag steigt eine kleinere Staubwolke auf.

**Spuren** lässt sich in den Optionen zwischen Begrenzt, Auto und Alle wechseln. Bei Auto bleiben ab Hoch die Einschläge, festen Splitter und gefallenen Figuren bis zum Rundenende erhalten. Bewegte Trümmer unterhalb der Karte werden entfernt. Ruhende kleine Splitter werden je Bodenabschnitt zusammengefasst. Wenn die Platte herausbricht, werden sie abgesenkt oder mit der Bodenfläche entfernt. Funken, Lichtblitze, Rauch und der feine Schwebestaub klingen ab. Begrenzt setzt unter anderem Obergrenzen von 64 großen Trümmern, 128 Platten- und Ausstattungsstücken sowie 220 separaten Flecken. Lange Läufe mit allen Spuren benötigen mehr Arbeitsspeicher und Physikobjekte.

Die tragenden Abschnitte verwenden ein vereinfachtes Raster pro Querschnitt. Dachfelder verteilen Last gewichtet auf nahe Pfeiler und Randwände. Ein Ausfall kann zeitversetzt einen lokalen Einsturz auslösen. Feine Krater sind rein optisch. Bei Durchbrüchen und ausgebrochenen Betonblöcken ändert sich die Kollisionsform. Spieler und Gegner können über einzelne Geröllstufen bis etwa 46 cm steigen, wenn der Platz darüber und die Landefläche frei sind. Die Kamera gleicht den Anstieg weich aus. Höhere Kanten blockieren den Weg und lassen sich je nach Höhe mit einem Sprung überwinden. Die Stäbe haben keine eigene Kollision. Der Kippvorgang wird über ein geführtes Drehmodell mit zunehmender Winkelgeschwindigkeit berechnet. Trümmer und Einzelplatten verwenden Jolt. Es gibt keine vollständige Simulation der Spannungen im Stahlbeton, freier Verformungen der Stahlstäbe oder statischer Lasten aufeinanderliegender Trümmer.

## Technische Grenzen

### Eden 0.9.1 mit 4K-Ausgabe

Die finale Mac-App lief auf dem M4 Max mit Metal, **Hoch**, 3840 × 2160 Ausgabe, FSR 1 mit 67 Prozent interner Auflösung, Spiegelbild mit 1920 × 1080, ohne VSync und mit stummer Audioausgabe. Jede Phase umfasst 100 Bilder. Nach der ersten Phase wechselt die Kamera. Im selben Bild entfernt der Stresstest die unterste Sektion einer Stütze und alle Glasfelder links am Eingang mit z über 14 m. Je nach Verlauf der Kettenreaktion wurden insgesamt zwischen 394 und 450 Abschnitte zerstört.

| Durchlauf | Intakt, FPS | Einsturz, FPS | Folgephase, FPS | Längstes Bild |
| --- | ---: | ---: | ---: | ---: |
| 1 | 62,88 | 7,18 | 6,88 | 841,29 ms |
| 2 | 86,23 | 4,10 | 4,31 | 510,91 ms |
| 3 | 56,02 | 31,40 | 43,11 | 73,68 ms |

Das Ziel von stabilen 40 FPS ist bei Großschäden verfehlt. Der Zeitverlauf der Einbrüche schwankt. Die genaue Ursache dieser Streuung ist offen. Die drei Durchläufe sind kurze Stichproben.

Im separaten Versuch im Godot-Projekt öffneten sich über der Blickrichtung aus der Eingangshalle nacheinander sechs Dachfelder in 25 Bildern Abstand. Der Test lief im Freispiel mit denselben Grafikeinstellungen. Die 240 Bilder ergaben im Mittel 52,16 FPS. Das 95. Perzentil lag bei 44,54 ms, das längste Bild dauerte 219,18 ms. Auch hier sind einzelne Ruckler möglich.

### Kurztest mit 4K-Ausgabe in 0.9.0 vor dem Umbau

Die Mac-App lief auf dem M4 Max mit Metal bei 3840 × 2160, Qualität **Hoch**, FSR 1 mit 67 Prozent interner Auflösung, Spiegelbild mit 1920 × 1080 Pixeln, ohne VSync und mit stummer Audioausgabe. Jede Phase umfasst nur 100 Bilder. Nach der ersten Phase wechselt die Kamera und der Test entfernt eine Stützensektion. Die Folgen unterscheiden sich je nach Karte. Die Werte sind keine Garantie für volle Gegnerwellen oder native 4K-Berechnung.

| Karte | Vor dem Bruch, FPS | Beim Bruch, FPS | Danach, FPS | Längstes Bild im letzten Lauf |
| --- | ---: | ---: | ---: | ---: |
| Eden | 120,72 | 55,56 | 48,64 | 70,86 ms |
| Archiv | 118,06 | 116,33 | 118,13 | 32,84 ms |
| Neon | 119,17 | 112,41 | 107,72 | 43,85 ms |

Im ersten Archiv-Lauf dauerte ein Bild 250,99 ms. Die beiden Wiederholungen hatten Spitzen von 34,65 und 32,84 ms. Die Ursache des ersten Ausreißers ist offen. In Eden lag das 95. Perzentil der Bilddauer nach dem Bruch bei 41,20 ms. Der Mittelwert erfüllt das 40-FPS-Ziel in dieser Stichprobe, einzelne Bilder überschreiten das Budget von 25 ms deutlich.

### Beleuchtung

**Licht in 0.6.6.** Für den Vergleich Jade, Hoch und 100 Prozent wählen. In der Lobby zwischen den ersten Pfeilern in Richtung Aufzug blicken. Das kühlere Licht von links und die hellere rechte Seite formen die Steinflächen. Der Blickwinkel beeinflusst, wie stark sich die Decke im Boden spiegelt. Im Atrium trifft das seitliche Licht auf die linke Säule unter dem warmen Ring. Weniger gleichmäßiges Umgebungslicht und Dunst erhalten die dunkleren Flächen. Das Tageslicht ist inszeniert. Die Spiegelkamera und die Berechnung des indirekten Lichts haben weiter die unten beschriebenen Grenzen.

**Licht in 0.6.3.** Die Lobby behält unter Jade den grünen Marmor. Den Unterschied sieht man an den Rändern der Deckenfelder und am Licht auf dem Boden vor dem Aufzug. Im Atrium fallen jetzt warme Deckenreflexe und kühles Seitenlicht auf die Säulen. Auf Hoch und Ultra kommen pro Karte zwei gerichtete Lichtquellen mit Schatten und einer weichen Fensterstruktur hinzu. Sie hängen an zerstörbaren Leuchtflächen. Tempo und Balance verwenden die günstigere Raumbeleuchtung. Notlicht bleibt ohne die beiden zusätzlichen Lichtquellen.

Der Boden nutzt eine separate Spiegelkamera. Auf Hoch kommen Reflexionssonden, Umgebungsverdeckung, indirekte Beleuchtung im Bildraum, volumetrischer Nebel und Schatten zusammen. Ultra erhöht die Spiegelauflösung, ergänzt Reflexionen im Bildraum und schaltet unter **Indirektes Licht → Auto** zusätzlich die GPU-Strahlenberechnung ein. **Strahlen** aktiviert diese auch auf anderen Stufen, **Standard** schaltet sie ab.

**3D-Auflösung → Auto · 30 FPS** folgt im Menü auf 100 Prozent. Auto passt die interne Auflösung und die Spiegelauflösung stufenweise an. Es reduziert früher und erhöht erst nach mehreren schnellen Messfenstern. Die Grenzen liegen bei 50 und 100 Prozent. Unterhalb von 100 Prozent verwendet Auto ab Hoch FSR 2, auf Tempo und Balance FSR 1. Feste Werte unter 100 Prozent bleiben bei FSR 1. Die Oberfläche bleibt in Ausgabeauflösung. Das Menü nennt den aktuellen Prozentwert, **F3** zeigt die Bildrate. Bei hoher Physiklast kann die Bildrate trotz Auto unter das Ziel fallen. Für den Mac mit **Balance** beginnen. Für die aufwendigeren Wasserschatten **Hoch** ausprobieren.

**Indirektes Licht → Lichtpfade** berechnet für 7.168 Abtastpunkte bis zu fünf Wegabschnitte. Wenn Godot unter Vulkan Ray Query meldet, versucht das Spiel 192 Pfade je Punkt mit vereinfachten, ausgerichteten Quadern. Auf dem M4 Max mit Metal läuft die Voxelvariante mit 144 Pfaden durch ein Raster von 48 × 42 × 96 Zellen. Bei **Strahlen** und **Auto** unter Ultra sind es maximal zwei Abschnitte mit 48 bzw. auf Ultra 96 Strahlen. Größere Brüche, Lampenausfälle und die Aufzugbewegung aktualisieren das indirekte Licht. Kleine Löcher, Personen, bewegte Kleinteile und Einzelblitze werden in der Lichtberechnung nur eingeschränkt berücksichtigt. Licht kann an Kanten durchscheinen. Die Hauptansicht bleibt rasterisiert. Vollbild-Pathtracing, DLSS und Frame Generation sind nicht integriert.

Das Optionsmenü zeigt rechts die von Godots [RenderingDevice](https://docs.godotengine.org/en/4.7/classes/class_renderingdevice.html) gemeldeten Hardwarefunktionen und darunter die aktive Berechnung. Auf dem M4 Max meldet Metal in Godot 4.7.2 Ray Query und RT-Pipeline als inaktiv. Der Vulkan-Shader wurde kompiliert. Der Hardwarebetrieb ist auf diesem Rechner ungeprüft.

Die fünf Figuren verwenden jeweils 21 Knochen, prozedurale Bewegungen und für die Gegner 17 Physikkörper mit 16 Gelenken. Jede Trennung deaktiviert das entsprechende Gelenk. Die Gesichter sind statisch. Die Animation umfasst keine Gesichtsmuskeln oder Einzelgelenke der Finger. Der Testfilm zu 0.6.3 zeigt einen inszenierten Ablauf mit vorgegebenen Positionen, Kamerafahrten und Eingaben. Das Spiel berechnet die Treffer und die Zerstörung zur Laufzeit. Diese Vorgaben sind im normalen Spiel inaktiv.
