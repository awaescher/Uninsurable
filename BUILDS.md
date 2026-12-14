# Lunacy Lobby · Build-Protokoll

## 0.9.6 · Der erste Auftritt als Lunacy Lobby

[Desktop-Pakete](https://github.com/awaescher/LunacyLobby/releases/latest) · [Spielanleitung](SPIELANLEITUNG.md) · [Bilder](README.md) · [Builds auf GitHub](https://github.com/awaescher/LunacyLobby/actions/workflows/build.yml)

### Neu

- Der Projektname, die Titelzeile, die Desktop-Pakete, das Profil und die Fotodateien heißen nun Lunacy Lobby. Der alte Profilordner bleibt unberührt.
- Beim Öffnen des Spiels ist die Lobby ausgewählt. Jeder normale Run beginnt mit einer einzelnen Argos. Alle Varianten sind im Spiel verfügbar. Die Auswahl im Hauptmenü und die Vorschau entfallen.
- Der erste Git-Stand umfasst Spielquellen, Assets, Tests, Exportwerkzeuge und Dokumentation. Lokale Referenzen, frühere Pakete, Arbeitsaufnahmen, Profile und Zugangsdaten gehören nicht ins Repository. Der GitHub-Build prüft die Historie und die sieben Karten, erzeugt fünf Desktop-ZIPs mit Prüfsummen und veröffentlicht bei erfolgreichem Hauptbranch-Build einen Tag mit Release. Branches und Pull Requests liefern Testartefakte.
- Die englische README enthält zehn verkleinerte, inszenierte Spielaufnahmen aus Godot. Die deutsche Anleitung liegt unter SPIELANLEITUNG.md.

### Ausprobieren

1. Im Hauptmenü mit Pfeil links von Lobby nach Neon wechseln und nach rechts zurückkehren. Mit Tab den Modus wechseln. Die drei Zeilen sind Schauplatz, Licht und Schwierigkeit.
2. In einem Run mit der einzelnen Argos starten. Die Auswahl mit Ziffern und Mausrad durchgehen. Die Karte wechseln, das Programm schließen und neu öffnen. Die Lobby steht wieder vorn.
3. Im Fotomodus mit P und F12 ein Bild speichern. Der Dateiname beginnt mit LunacyLobby. Der Spielstand liegt unter user://lunacylobby.cfg. Wo bisher nur das lokale Vorgängerprofil existiert, liest das Spiel daraus die übrigen Einstellungen, Bestwerte und Erfolge.
4. Zum eigenen Bauen das Projekt mit Godot 4.7.2 importieren und ./export.sh ausführen. Die ZIP-Dateien liegen zusammen mit SHA256SUMS.txt im Versionsordner unter dist.

### Rückblick

Die letzten acht Nutzernachrichten waren verfügbar. Die drei aktuellen Projektwünsche und die Freigabe zur Veröffentlichung folgten auf 0.9.5.

| Wunsch | Stand und Prüfung |
| --- | --- |
| Name und Standardeinstieg | Hauptmenü in Godot gesichtet. Der Starttest lädt abweichende Optionen im Speicher, prüft Lobby und Argos, den Kartenwechsel in beide Richtungen, den Wechsel im Run und den Neustart. Die Übernahme vorhandener Profildaten erfolgt über einen lesenden Rückgriff auf das alte Profil. |
| Loadout aus dem Menü entfernen | Auswahl, Vorschau, Tastaturziel und Wiederherstellung entfernt. Dreizeilige Navigation im Starttest geprüft. Der Arsenaltest beider Hallen kontrolliert die Varianten. |
| GitHub-Vorbereitung und Schutz vor Secrets | Leeres privates Repository, neue Historie. .gitignore, Gitleaks für Index, Nachrichten und Historie, zusätzliche Prüfung lokaler Pfade und typischer Schlüssel in Binärdateien. Ein Fehlalarm an der Belegung der Taste T wurde durch lesbarere Formatierung aufgelöst. Keine Ausnahmeregel für den Scanner. Prüfungen können unbekannte Formate übersehen. |
| Vorbereitetes Repository, Push und erster Release | Ziel ist awaescher/LunacyLobby auf main. Der Workflow ist mit actionlint geprüft. Versionsberechnung für den ersten und zweiten Lauf sowie einen manuellen Tag getestet. Der Status des jeweiligen Remote-Laufs ist über die verlinkte Actions-Seite abrufbar. Die Versionsnummer des Workflows wird beim Export in eine temporäre Projektkopie geschrieben. |
| README wie MedievalMadness mit Stimmung und Zerstörung | Aufnahmen aller sieben Karten gesichtet und Bildpfade geprüft. Die Lobby-Reihe stammt aus einem einzigen Ablauf. Der Build ist für Desktop ausgelegt. Es gibt keine Browserfassung oder Pages-Bereitstellung. Die Projektlizenz des anderen Spiels wurde nicht übernommen. |
| Frühere Wünsche zu Bildrate, Qualität und Zeichenaufwand | Darstellungsverfahren von 0.9.5 unverändert. Kein neuer Leistungstest. 601 unveränderte Dateien in art gegenüber dem Quellpaket 0.9.5. Die bisherigen Messwerte gelten für die damalige Mac-Messreihe. Die RTX 4090 bleibt ungeprüft. |
| Frühere Wünsche zu Spa, Bücherei und Grafik | Die Tests für die Treppen, das Wasser und die Kartenwechsel sowie Archiv und Eden sind weiterhin enthalten. Die offenen Punkte aus 0.9.5 bleiben bestehen, darunter ein separates zweites Becken, Vollbild-Pathtracing, DLSS 5 und die Prüfung von Hardware-Raytracing auf Vulkan. |

Je 1.272 Prüfungen in 42 Testreihen aus den Quellen und aus der Mac-App bestanden. Zusätzlich wurde der Menüstart getrennt getestet. Die fünf Desktop-Exporte lieferten lokal identische PCK-Inhalte mit den aktuellen Credits. Die Mac-App ist ad hoc signiert. Windows, Linux und ARM64-Varianten wurden hier nicht nativ gespielt. Die bekannte Metal-Warnung zu sieben Texturressourcen beim Beenden bleibt bestehen.

## Archiv der Vorgängerversionen

Die folgenden Dateinamen und relativen Links beziehen sich auf die damaligen lokalen Testpakete. Diese alten Binärdateien und die zugehörigen Medien sind nicht Teil des Git-Repositories.

## 0.9.5 · Mehr Bilder im Staub

[Mac-App starten](Bruchlicht.app) · [Windows](Bruchlicht-Windows-x64.zip) · [Linux](Bruchlicht-Linux-x64.tar.gz) · [Godot-Projekt](Bruchlicht-Godot.zip) · [4K-Messungen](Leistung.html) · [Bildvergleich](Vergleich.html) · [Vergleich zum Mitnehmen](Bruchlicht-Bildvergleich.zip)

Die Links gelten in `builds/0.9.5`. Der Leistungstest vergleicht die exportierten Mac-Apps 0.9.4 und 0.9.5. Die inszenierten Bildpaare schalten in ein und demselben eingefrorenen Spielzustand von 0.9.5 zwischen den bisherigen und den optimierten Darstellungsverfahren um.

### Neu

- **Staubwolken** kosten vor allem dann Zeit, wenn sie einen Großteil des Bildes bedecken. Die Abtastung folgt jetzt der sichtbaren Tiefe der Wolke. Auf Ultra sind es sechs bis vierzehn statt durchgehend 26 Abtastungen pro Strahl. Die beiden nächsten Bildpunkte im selben Pixelblock tragen zum Ergebnis bei, soweit die Tiefen an Ein- und Austritt zusammenpassen. Das betrifft die feine Körnung. Ausbreitung, Lebensdauer, Schichtung und Beleuchtung der Wolken bleiben erhalten.
- **Schatten der Platten** verwenden für intakte, undurchsichtige Quader dieselbe Form ohne die schmale Fase. Ein Schattenquader benötigt zwölf statt 108 Dreiecke für eine abgerundete Platte. Dadurch lassen sich weitere Zeichenaufrufe zusammenfassen. Die Vereinfachung gilt nur für die Schattenberechnung und nur für passende starre Bauteile.
- **Schatten der Stahlstreben** verwenden bei geraden Streben den mittleren Radius der gerippten Oberfläche. Beim Verbiegen übernimmt wieder die tatsächliche Form. Beide Kameras sehen die vollständigen Streben. Die Schattenkontur kann im Detail etwas glatter ausfallen.
- **Auswertung** zeigt neben Bildzeit und FPS auch die gesamte eingereichte Geometrie einschließlich Spiegelung und Schatten. Alle Messungen und der Import eigener Protokolle funktionieren lokal.

### Ausprobieren

1. Im Freispiel der Lobby **F3** drücken. Einen Einsturz auslösen und im Gegenlicht der Fenster auf die dichte Wolke und den Übergang zu den Platten im Vordergrund achten.
2. Nach dem Aufklaren mit **P** an die freiliegenden Streben und Bodenplatten heranfliegen. Die Rippen sollten in der Hauptansicht und in der Spiegelung sichtbar sein. Beim Verbiegen darf kein zweiter gerader Schatten stehen bleiben.
3. Im [Bildvergleich](Vergleich.html) **Staub · 4K** und **Staub · 02** wählen. Die Trennlinie über die Kanten der Platten ziehen. **Halle · 03** zeigt den Boden nach dem Einsturz. Für den Vergleich auf der RTX 4090 nacheinander **Ultra-Vergleich.cmd** in beiden entpackten Versionen ausführen und die beiden **Ultra-100.log** in [Leistung.html](Leistung.html) öffnen.

### Messung mit 4K-Ausgabe

Die inszenierte Lobby-Sequenz läuft auf dem Apple M4 Max mit Metal, Godot 4.7.2, Ultra, 3840 × 2160 Ausgabe und 2611 × 1468 Spiegelung. Die interne Auflösung ist pro Lauf fest. VSync und Ton sind für die Messung abgeschaltet. Je Auflösung zwei Durchläufe pro Version in der Reihenfolge alt, neu, neu, alt. Fester Simulationsschritt und gemessene reale Zeit für je 100 Bilder pro Phase. Die Werte im Text sind arithmetische Mittel der jeweiligen Läufe.

- **Natives 4K.** Beim Einsturz steigen die FPS von 33,95 auf 36,57 (+7,7 %), im dichten Staub von 27,61 auf 30,03 (+8,8 %), danach von 34,61 auf 38,82 (+12,2 %). Der intakte Raum ändert sich kaum. Dort liegen die Mittel bei 52,12 und 52,39 FPS.
- **Bildzeitspitzen.** Im langsamsten Abschnitt mit Staub liegen die neuen Läufe bei 30,07 und 29,99 FPS. Das 95. Perzentil sinkt von 47,64 auf 45,42 ms. Der Mittelwert von rund 30 FPS bedeutet also keine durchgehend eingehaltenen 33,3 ms. Nach dem Einsturz sinkt das 95. Perzentil von 36,06 auf 32,11 ms.
- **67 % intern.** Beim Einsturz steigen die FPS um 6,6 %, im dichten Staub von 46,89 auf 51,47 (+9,8 %) und danach von 55,93 auf 62,12 (+11,1 %).
- **Zeichenaufwand.** Bei nativem 4K sinken die Aufrufe im intakten Raum von 431 auf 339, beim Einsturz im Mittel um 10,1 % und nach dem Einsturz von 2.623 auf 2.383 (−9,1 %). Bei Bild 540 gehen die eingereichten Primitive über alle Ansichten und Schatten von 14,74 auf 7,95 Millionen zurück (−46,1 %). In allen Läufen sind 61 Abschnitte zerstört. Die Physik streut leicht. Bei Bild 540 liegen 6.178 bis 6.179 Kleinteile, 461 bis 463 größere Fragmente und drei verbliebene Staubvolumen vor.

Für diesen Vergleich wurde 0.9.4 erneut ausgeführt. Die Zahlen aus dem vorigen Build-Protokoll entstanden in einer anderen Messreihe. Die Ergebnisse sind für diese Sequenz auf diesem Rechner aussagekräftig. Für andere Karten und Grafikkarten ist der Gewinn noch offen.

Die ersten drei Zahlenspalten zeigen Zeichenaufrufe bei Bild 48, 298 und 540. Phase 2 umfasst den Einsturz, Phase 3 dichten Staub und Geröll, Phase 4 die Halle danach. Alle Zeitangaben in Millisekunden. p95 ist die Bildzeit, die 95 von 100 Bildern einhalten.

| Lauf | Intakt | Einsturz | Danach | FPS 2 | p95 2 | Max. 2 | FPS 3 | p95 3 | FPS 4 | p95 4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [0.9.4 · 67 % A](lauf-4-2-a.log) | 431 | 2.577 | 2.632 | 53,89 | 28,97 | 37,76 | 46,80 | 29,64 | 55,89 | 24,28 |
| [0.9.5 · 67 % A](lauf-5-2-a.log) | 339 | 2.333 | 2.376 | 57,30 | 26,70 | 36,77 | 51,56 | 28,11 | 62,45 | 22,15 |
| [0.9.5 · 67 % B](lauf-5-2-b.log) | 339 | 2.307 | 2.382 | 57,57 | 26,77 | 37,23 | 51,37 | 27,60 | 61,78 | 22,55 |
| [0.9.4 · 67 % B](lauf-4-2-b.log) | 431 | 2.565 | 2.618 | 53,90 | 28,59 | 37,33 | 46,98 | 29,65 | 55,96 | 23,77 |
| [0.9.4 · nativ A](lauf-4-5-a.log) | 431 | 2.571 | 2.622 | 33,89 | 45,33 | 49,15 | 27,52 | 48,11 | 34,74 | 36,19 |
| [0.9.5 · nativ A](lauf-5-5-a.log) | 339 | 2.315 | 2.388 | 36,53 | 41,84 | 46,50 | 30,07 | 45,78 | 38,82 | 32,38 |
| [0.9.5 · nativ B](lauf-5-5-b.log) | 339 | 2.309 | 2.378 | 36,61 | 41,46 | 46,41 | 29,99 | 45,05 | 38,82 | 31,84 |
| [0.9.4 · nativ B](lauf-4-5-b.log) | 431 | 2.572 | 2.624 | 34,01 | 44,19 | 48,52 | 27,70 | 47,16 | 34,48 | 35,93 |

### Rückblick

Alle acht letzten Nutzernachrichten waren verfügbar. Der erste Wunsch kam seit 0.9.4 hinzu. Die jüngste Vorgabe erlaubt geringe optische Unterschiede.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Möglichst viele FPS bei geringen optischen Änderungen | Die acht Vergleichsläufe prüfen die tatsächliche Bildrate mit Zerstörung. Die Körnung im Staub und feine Schattenkonturen können sich verändern. Die 17 Bildpaare zeigen den Unterschied. |
| 2 · Hohe Bildqualität erhalten | Gleiche Auflösungsvorgaben, Texturen, Spiegelungsgröße und sichtbare Geometrie. Partikelzahl, Physik und Persistenz unverändert. Zwei gezielte Vereinfachungen der Schatten und eine veränderte Abtastung der Einsturzwolken. |
| 3 · Weiter optimieren | Laufzeiten vor, während und nach dem Bruch sowie langsamste Phase ausgewertet. Für die übrigen Karten liegen Funktionstests und Bildpaare vor. |
| 4 · Zeichenaufrufe reduzieren | Hauptkamera, Spiegelbild und Schatten gemeinsam gemessen, siehe Tabelle. Bei einer entfernten Platte verschwindet auch ihr Schatten aus der Gruppe. |
| 5 · Spa und Archiv nach der Unterbrechung berücksichtigen | Beide Räume sind im Paket. Bildpaare und Tests beider Karten wiederholt. |
| 6 · Holzboden, Balken und Treppenunterseiten der Bücherei | Materialien aus 0.9.2 erhalten. Archivübersicht, „district“ und „encounter“ geprüft. Die drei Detailansichten liegen weiter bei 0.9.2. |
| 6 · Ultra auf der RTX 4090 | Windows-Test und Auswertung enthalten. Die Grafikkarte stand hier für eine Messung nicht zur Verfügung. |
| 7 · Durchbrüche in Kernen | „core“ in Lobby und Atrium bestanden. Der zusätzliche Geometrievergleich prüft die Oberflächen und Kollisionen einschließlich Durchbrüchen. |
| 7 · Spa mit Licht, Naturstein, verdeckten Kaustiken und Wasser | „bath“ und „thermal“ bestanden. Die vier Seitenarme bleiben erhalten. Ein separates zweites Becken fehlt. |
| 7 · Beckentiefe, Treppen und Balkon | „thermal“ prüft 1,20 m Tiefe sowie alle vier Beckenaufgänge und vier Treppen zur Galerie auf Begehbarkeit. |
| 7 · Darstellung, Licht, Spiegelungen und Automatik | „thermal“ prüft die Absenkung und Erholung der Auflösung. Der Leistungstest verwendet feste Stufen. Kein neues Menü, Hardware-Raytracing auf Vulkan ungeprüft. Vollbild-Pathtracing und DLSS 5 fehlen. |
| 8 · Eden mit Ebenen, Glas, Holz und Blättern | „winter“, „district“ und „encounter“ sowie die Kartenansicht geprüft. Keine neue Einzelprüfung aller 860 Scheiben. |
| Ältere Themen | „district“ und „encounter“ in Neon sowie „folio“ und „encounter“ im Büro bestanden. Lange Runden, extreme Kettenreaktionen und Controller-Vibration bleiben ungeprüft. Gesichter, Finger, Stimmen und Wege durchs Geröll bleiben offene Qualitätsthemen. |

### Bildprüfung und Grenzen

Der [Szenenvergleich](sichtpruefung.txt) enthält 285.340 Einzelprüfungen ohne Abweichung. Er vergleicht unter anderem Zuordnung, Position, Ausrichtung und Ausdehnung der Schattenformen mit den sichtbaren Platten sowie die Position der Stahlstreben. Die vier inszenierten Bruchzustände enthalten je sechs Stahlgitter. Bei den Flug- und Staubaufnahmen sind jeweils zwei große Wolken aktiv.

In den 17 [Bildpaaren aus Godot](Vergleich.html) sind keine verschwundenen Bauteile oder auffälligen Lücken in der Verschattung erkennbar. Für die sieben Kartenansichten und die drei Ansichten nach dem Einsturz liegt die strukturelle Ähnlichkeit (SSIM) zwischen 0,9991 und 0,9999. In Bewegung eingefrorene Trümmer und dichter Staub ergeben 0,8433 bis 0,9434. In den Staubaufnahmen sieht man bei Originalgröße die andere Körnung, besonders vor den hellen Platten. Im 4K-Paar beträgt die mittlere Abweichung pro Farbkanal 2,09 von 255 gegenüber 0,11 bei zwei Aufnahmen mit der alten Berechnung. Die [Messwerte](vergleichswerte.txt) erfassen das ganze Bild. Sie schließen lokale Unterschiede oder Flimmern in Bewegung nicht aus.

Der [Vergleich mit dem Originalcode aus 0.9.4](parity.txt) prüfte 56 Oberflächen und 44 Kollisionsformen mit insgesamt 129.060 Dreiecken. Alle 437 Vergleiche bestanden. Die [Mac-App](release-Mac.txt) bestand alle 1.270 Prüfungen in 42 Testreihen. Alle drei Exporte verwenden identische Spieldaten. Keine neuen externen Assets. Windows und Linux wurden nicht nativ getestet. Das Auswertungsskript wurde in Node mit acht Protokollen, 100 Balkenwerten, drei Fehlerfällen und einem Dateipaar mit Windows-Zeilenumbrüchen geprüft. Die Warnung zu sieben Texturressourcen beim Beenden unter Metal bleibt in beiden Spielversionen.

## 0.9.4 · Kürzere Ruckler beim Einsturz

[Mac-App starten](Bruchlicht.app) · [Windows](Bruchlicht-Windows-x64.zip) · [Linux](Bruchlicht-Linux-x64.tar.gz) · [Godot-Projekt](Bruchlicht-Godot.zip) · [Leistung](Leistung.html) · [Bildvergleich](Vergleich.html) · [Vergleich zum Mitnehmen](Bruchlicht-Bildvergleich.zip)

Diese Links gelten im Versionsordner `builds/0.9.4`. Der 4K-Test vergleicht die exportierten Mac-Apps 0.9.3 und 0.9.4. Die 13 Bildpaare zeigen inszenierte Godot-Szenen mit zwei Zeichenverfahren im selben eingefrorenen Spielzustand von 0.9.4.

### Neu

- Beim Bruch von Bodenplatten und Mauerwerk erzeugt das Spiel die Kollision direkt aus den berechneten Dreiecken. Dadurch muss die CPU in diesem Moment seltener auf Daten der Grafikkarte warten. Bei einem bereits vorhandenen Bauteil kann das Spiel die Form weiterhin aus dem Mesh lesen.
- Bruchstücke mit passendem Material und derselben Sichtbarkeit können über bis zu fünf Bilder hinweg zu einer Zeichenliste zusammenfinden. Bis dahin zeichnet das Spiel jedes Teil einzeln. Die Bewegung läuft weiter. Durchsichtiges Glas behält seine Sortierung.
- Helles Geröll und die Schatten von Stahl und Gestein verwenden gemeinsame Eckpunkte. Die Flächen bleiben erhalten. Die Speicherbereiche für fliegende Kleinteile wachsen vor dem Eintragen ihrer Positionen.
- [Leistung.html](Leistung.html) zeigt die Messungen und vergleicht auch zwei eigene Protokolle lokal. In allen drei Spielpaketen enthalten. Die vorhandenen Grafikstufen und die automatische Skalierung bleiben unverändert.

### Ausprobieren

1. Im Freispiel der Lobby **F3** drücken. Einen Einsturz mit vielen brechenden Bodenplatten auslösen. Besonders auf die kurzen Hänger beim ersten Bodenkontakt und die Phase mit dichtem Staub achten.
2. Mit **P** durch die Trümmer fliegen. In [Flug · 02](Vergleich.html) die Kanten der hellen Splitter vor den Fenstern und in **Halle · 03** die feinen Steine und Reflexionen am Boden kontrollieren. Zum Vergleich im Spa einen Natursteinpfeiler von beiden Seiten betrachten.
3. Auf der 4090 jeweils **Ultra-Vergleich.cmd** in den getrennt entpackten Versionen 0.9.3 und 0.9.4 ausführen. In **Leistung.html** die zwei **Ultra-100.log** laden, dann die beiden **Ultra-67.log**. Zwischen Bildzeit, FPS, längstem Bild und Zeichenaufrufen wechseln.

### 4K auf dem M4 Max

Apple M4 Max, Metal, Godot 4.7.2, Ultra, Lobby, 3840 × 2160, Reflexion 2611 × 1468, feste interne Auflösung, ohne VSync. Fünf Phasen mit je 100 Bildern, festem Simulationsschritt und gemessener Laufzeit. Pro Auflösung zwei Durchläufe je Version in der Reihenfolge alt, neu, neu, alt. Die Mittelwerte beziehen sich auf die beiden jeweiligen Läufe.

- **Nativ beim Einsturz** steigt die Bildrate von 28,59 auf 32,91 FPS (+15,1 %). Die Bildzeit am 95. Perzentil sinkt von 63,99 auf 45,65 ms. Der Mittelwert der beiden längsten Einzelbilder dieser Phase sinkt von 76,35 auf 48,53 ms.
- **Nativ bei dichtem Staub** bleibt Phase 3 mit 27,18 FPS der langsamste Abschnitt. Vorher waren es 26,63 FPS. Nach dem Einsturz steigt die Bildrate von 33,35 auf 34,23 FPS. Die Zeichenaufrufe bei Bild 540 gehen von 2.843 auf 2.624 zurück (−7,7 %).
- **Bei 67 % intern** steigt die Bildrate beim Einsturz von 42,31 auf 51,77 FPS. Das 95. Perzentil sinkt von 45,58 auf 30,30 ms. In Phase 4 steigt es leicht von 25,21 auf 25,46 ms. Die Verbesserung fällt beim Bruch am deutlichsten aus.

Die ersten drei Zahlenspalten zeigen Zeichenaufrufe bei Bild 48, 298 und 540. Phase 2 umfasst den Einsturz, Phase 3 dichten Staub und Geröll, Phase 4 die Halle danach. Alle Zeiten in Millisekunden. p95 ist die Bildzeit, die 95 von 100 Bildern einhalten.

| Lauf | Intakt | Einsturz | Danach | FPS 2 | p95 2 | Max. 2 | FPS 3 | p95 3 | FPS 4 | p95 4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [0.9.3 · 67 % A](lauf-3-2-a.log) | 431 | 2.707 | 2.878 | 41,26 | 46,43 | 57,51 | 43,61 | 31,77 | 53,18 | 25,61 |
| [0.9.4 · 67 % A](lauf-4-2-a.log) | 431 | 2.509 | 2.624 | 50,77 | 30,87 | 39,38 | 45,04 | 30,86 | 53,17 | 25,80 |
| [0.9.4 · 67 % B](lauf-4-2-b.log) | 431 | 2.511 | 2.622 | 52,77 | 29,73 | 37,88 | 46,56 | 30,16 | 55,15 | 25,11 |
| [0.9.3 · 67 % B](lauf-3-2-b.log) | 431 | 2.765 | 2.859 | 43,35 | 44,72 | 56,31 | 45,01 | 30,77 | 53,45 | 24,81 |
| [0.9.3 · nativ A](lauf-3-5-a.log) | 431 | 2.681 | 2.839 | 28,31 | 63,13 | 76,91 | 26,48 | 50,09 | 33,21 | 37,49 |
| [0.9.4 · nativ A](lauf-4-5-a.log) | 431 | 2.551 | 2.626 | 32,61 | 45,71 | 48,65 | 27,13 | 48,25 | 34,37 | 35,87 |
| [0.9.4 · nativ B](lauf-4-5-b.log) | 431 | 2.497 | 2.622 | 33,21 | 45,59 | 48,41 | 27,23 | 48,15 | 34,09 | 36,39 |
| [0.9.3 · nativ B](lauf-3-5-b.log) | 431 | 2.739 | 2.847 | 28,87 | 64,84 | 75,79 | 26,77 | 49,19 | 33,49 | 36,70 |

Im intakten Raum bleiben 431 Aufrufe. In allen Läufen sind am Ende 61 Abschnitte zerstört. Die Physik streut leicht. Bei Bild 540 liegen 6.178 bis 6.190 Kleinteile, dazu kommen 461 bis 463 größere Fragmente. Im ersten 67-Prozent-Lauf mit 0.9.3 fliegen noch 22 Kleinteile, in den übrigen Läufen keine. Bei nativem 4K liegen in allen vier Läufen genau 6.179 Kleinteile. Das Bündeln kann etwas mehr Dreiecke pro Aufruf einreichen. Bei Bild 540 sind es nativ insgesamt etwa 14,73 statt 14,57 Millionen inklusive Schatten und Spiegelung. Die Messung gilt für diesen Ablauf. Sie belegt keine allgemeine Bildrate auf anderen Karten oder Rechnern.

### Rückblick

Alle acht letzten Nutzernachrichten waren verfügbar. Die ersten beiden Wünsche sind seit 0.9.3 hinzugekommen.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Keine Einbußen bei der Qualität | Grafikstufen, Auflösungsvorgaben, Partikelgrenzen, Schatten, Reflexionen und Physikregeln beibehalten. Alle sieben Karten visuell geprüft. Geometrievergleich und Abweichungen unten. |
| 2 · Weiter optimieren | Die acht Mac-Läufe oben zeigen kürzere Spitzen beim Bruch. Dichte Staubwolken bleiben teuer. Nativ sind 30 FPS durchgehend auf dem M4 Max noch nicht erreicht. |
| 3 · Zeichenaufrufe weiter reduzieren | In der nativen Lobby bei Bild 298 im Mittel 2.524 statt 2.710, bei Bild 540 2.624 statt 2.843. Gleiche Anzahl im intakten Raum. |
| 4 · Spa und Archiv nach der Unterbrechung berücksichtigen | Beide Karten sind im neuen Paket. Spieltests und Bildpaare für beide wiederholt. |
| 5 · Holzboden, Balken und Treppenunterseiten | Holzmaterialien aus 0.9.2 erhalten. Im Archiv die Übersicht sowie „district“ und „encounter“ geprüft. Die drei Detailansichten bleiben bei 0.9.2. |
| 5 · Ultra auf der RTX 4090 | Windows-Test und lokale Auswertung enthalten. Die 4090 stand hier für eine Messung nicht zur Verfügung. |
| 6 · Brüchigere Kerne | „core“ in Lobby und Atrium bestanden. Ursprüngliches Bruchverhalten und Kollisionen zusätzlich an Testgeometrien verglichen. |
| 6 · Spa mit Naturstein, Licht, verdeckten Kaustiken und Wasser | „bath“ und „thermal“ bestanden. Die vier Seitenarme und die vorhandene Lichtstimmung bleiben erhalten. Ein separates zweites Becken fehlt. |
| 6 · 1,20 m Tiefe, Ecktreppen und Balkon | „thermal“ prüft die Tiefe, vier Beckenaufgänge und vier Treppen zur Galerie einschließlich Begehbarkeit. |
| 6 · Echtzeitlicht, Spiegelungen, Menü, RT und Automatik | Die Bildpaare zeigen die bisherigen Licht- und Materialeffekte. „thermal“ prüft Absenken und Erholung der Auflösung. Im Leistungstest war die Automatik aus. Hardware-Raytracing auf Vulkan ungeprüft. Vollbild-Pathtracing und DLSS 5 fehlen. |
| 7 · Eden mit Ebenen, Glas, Holz und Blättern | „winter“, „district“ und „encounter“ sowie die Kartenansicht geprüft. Keine neue Einzelprüfung aller 860 Scheiben. |
| 8 · Drei eigenständige Karten | Eden, Archiv und Neon mit „district“ und „encounter“ und je einem Bildpaar geprüft. |
| Ältere Themen | „folio“ und „encounter“ im Büro bestanden. Lange Runden, extreme Kettenreaktionen und Controller-Vibration bleiben ungeprüft. Gesichter, Finger, Stimmen und Wege durchs Geröll bleiben offene Qualitätsthemen. |

### Qualität und Grenzen

Die erste Umstellung auf direkte Kollisionsdaten übersprang die Rundung auf das lokale Raster von Godot. Der Test an der Spa-Säule fiel dadurch zunächst durch. Seit der Korrektur stimmt die Rundung wieder. Der [Vergleich mit dem Originalcode aus 0.9.3](parity.txt) prüfte 56 Oberflächen und 44 Kollisionsformen mit insgesamt 129.060 Dreiecken. Alle 437 Vergleiche bestanden, einschließlich der Positionen, Normalen, Farben, Indizes und der bisherigen Kollisionsdaten.

Die [119.507 internen Prüfungen](sichtpruefung.txt) umfassen Schatten, Zuordnung der Bruchstücke, Geometrie, Sichtgrenzen und die Lage von 316 bewegten Steinteilen. Keine Abweichung festgestellt. In allen 13 Bildpaaren sind die Details der geprüften Bereiche erhalten. Die [Bildähnlichkeit](vergleichswerte.txt) der inszenierten Aufnahmen in 1600 × 900 liegt bei 0,999059 bis 0,999930 (SSIM, 1 bedeutet Gleichheit). Es ist kein Nachweis pixelgleicher Darstellung in jeder Spielsituation.

Bei der [ersten Messung](erste-messung.txt) schwankte die Helligkeit direkt nach dem Laden. In Eden erreichten sogar zwei Aufnahmen mit demselben Verfahren nur 0,845891. Deshalb erhielten alle sieben Kartenansichten gleichmäßig 150 weitere eingefrorene Bilder Vorlauf. Die sechs Ansichten der zerstörten Halle hatten bereits einen langen Vorlauf und blieben unverändert.

Die [exportierte Mac-App](release-Mac.txt) bestand alle 1.270 Prüfungen in 42 Testreihen. Alle drei Pakete verwenden dieselben Spieldaten. Die 601 Dateien unter `art/` und 106 unter `shaders/` sind bytegleich mit dem Quellpaket 0.9.3. Keine neuen externen Assets. Die Auswertungslogik wurde in Node mit acht Protokollen, 80 Balkenwerten, drei Fehlerfällen und einem Dateipaar mit Windows-Zeilenumbrüchen geprüft. Windows und Linux wurden nicht nativ getestet. Beim Beenden melden beide Versionen unter Metal weiterhin sieben Texturressourcen. Der Bildtest meldet außerdem eine Umwandlung von RGB8 in RGBA8.

## 0.9.3 · Halb so viele Zeichenaufrufe in der zerstörten Lobby

[Mac-App starten](Bruchlicht.app) · [Windows](Bruchlicht-Windows-x64.zip) · [Linux](Bruchlicht-Linux-x64.tar.gz) · [Godot-Projekt](Bruchlicht-Godot.zip) · [Bildvergleich](Vergleich.html) · [Vergleich zum Mitnehmen](Bruchlicht-Bildvergleich.zip)

Die Links gelten im Versionsordner `builds/0.9.3`. Alle 13 Bildpaare stammen aus inszenierten Godot-Abläufen. Der Leistungsvergleich nutzt zwei fertige Spielversionen. Für den Bildvergleich schaltet 0.9.3 im selben eingefrorenen Moment zwischen den Zeichenverfahren um.

### Neu

- **Trümmer.** Die Grafikkarte zeichnet mehrere Betonstücke und gleichartige Zierleisten gemeinsam. Jedes Teil behält seine eigene Bewegung, Kollision und Materialausrichtung. Für durchsichtiges Glas bleibt die Zeichenreihenfolge erhalten.
- **Schatten.** Undurchsichtige Bauteile gleicher Form teilen sich beim Schattenwurf eine Zeichenliste pro Raumabschnitt. Wenn ein Teil abbricht oder sich verschiebt, folgt sein Schatten.
- **Sichtbarkeit.** Die räumlichen Grenzen von Trümmergruppen passen sich ihrer tatsächlichen Ausdehnung an. Dadurch kann Godot Gruppen außerhalb der Sicht von Kamera oder Licht überspringen. Trümmermenge, Reflexionen, Grafikstufe und Auflösung bleiben wie gewählt.

### Ausprobieren

1. Im [Bildvergleich](Vergleich.html) **Flug · 02** wählen und die Trennlinie über die Bruchstücke vor den Fenstern ziehen. Bei **Halle · 03** die Bodenreflexionen und Schatten unter den Platten vergleichen. Über die beiden Schaltflächen lässt sich zwischen den ganzen Bildern wechseln.
2. In der Lobby im Freispiel einen Einsturz auslösen und mit **P** die Kamera dicht an den Trümmern vorbeiführen. Auf die Ränder der Ansicht und die Schatten beim Schwenken achten. Im Archiv unter die Treppe gehen, im Spa von der Galerie zum Becken blicken.
3. Für eine eigene Messung unter Windows beide Versionen getrennt entpacken und jeweils **Ultra-Vergleich.cmd** starten. In **Ultra-67.log** und **Ultra-100.log** die Zeichenaufrufe bei „Trace 298“ und „Trace 540“ vergleichen. Die Bildzeiten stehen bei „phase 2“ und „phase 4“. Im Spiel zeigt **F3** die Bildrate an.

### Messung mit 4K-Ausgabe

Apple M4 Max, Metal, Godot 4.7.2, Ultra, Lobby, 3840 × 2160, Reflexion 2611 × 1468, feste interne Auflösung, ohne VSync. Jeder Lauf hat fünf Phasen zu je 100 Bildern mit festem Simulationsschritt. Die FPS beruhen auf der verstrichenen Zeit. Die Spalten zu Zeichenaufrufen sind Stichproben bei Bild 48, 298 und 540. Die Reihenfolge entspricht den Läufen.

| Version und Auflösung | Intakt | Einsturz | Danach | FPS Phase 2 | FPS Phase 4 | p95 Phase 4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [0.9.2 · 67 % A](lauf-2-2-a.log) | 689 | 5.565 | 5.605 | 41,46 | 52,48 | 24,59 ms |
| [0.9.3 · 67 % A](lauf-3-2-a.log) | 431 | 2.711 | 2.838 | 43,42 | 52,83 | 25,68 ms |
| [0.9.3 · 67 % B](lauf-3-2-b.log) | 431 | 2.709 | 2.849 | 43,37 | 53,50 | 25,19 ms |
| [0.9.2 · 67 % B](lauf-2-2-b.log) | 689 | 5.673 | 5.617 | 42,49 | 52,23 | 25,25 ms |
| [0.9.2 · nativ](lauf-2-5-a.log) | 689 | 5.750 | 5.634 | 28,59 | 33,12 | 38,33 ms |
| [0.9.3 · nativ](lauf-3-5-a.log) | 431 | 2.720 | 2.846 | 28,70 | 33,59 | 36,47 ms |

Nativ sinkt die Zahl der Zeichenaufrufe um 37,4 % im intakten Raum, 52,7 % während und 49,5 % nach dem Einsturz. Am Ende sind in allen Läufen 61 Abschnitte zerstört, 6.178 bis 6.179 Kleinteile zur Ruhe gekommen und 461 bis 463 weitere Fragmente vorhanden. Der Physikablauf streut geringfügig.

Der Gewinn an Bildrate bleibt klein. Bei 67 % stieg in einem Lauf auch die Zeit für das 95. Perzentil nach dem Einsturz. Nativ dauerte das längste Bild in Phase 2 in 0.9.3 noch 76,48 ms gegenüber 75,39 ms. Die langsamste Phase lag bei 26,77 FPS. Die Messung belegt keine durchgängig flüssigen 4K und lässt keine Hochrechnung auf eine RTX 4090 zu.

### Rückblick

Alle acht letzten Nachrichten lagen vor. Seit 0.9.2 kam der Wunsch hinzu, die Zeichenaufrufe bei gleichbleibender Optik weiter zu reduzieren.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Weniger Zeichenaufrufe | Die sechs Mac-Läufe oben vergleichen die exportierten Apps. Die Gruppierung ist auf allen Karten aktiv. Die prozentuale Einsparung ist nur für diese Lobby-Szene gemessen. |
| 1 · Keine sichtbaren Einbußen | Sieben Kartenansichten und je drei Ansichten während und nach dem Bruch visuell verglichen. Keine fehlenden Bruchstücke oder Schatten erkennbar. Details und kleine Bildabweichungen unten. |
| 2 · Nach der Unterbrechung beide Nachträge erhalten | Spa, Archiv und Optimierungen aus 0.9.2 bleiben zusammen im Paket. Alle sieben Karten erneut geladen und geprüft. |
| 3 · Holzboden, Balken und Treppenunterseiten im Archiv | Holzmaterialien unverändert, „district“ und „encounter“ bestanden. Übersicht im Bildvergleich, die Nahaufnahmen aller drei Stellen liegen weiter bei 0.9.2. |
| 3 · Ultra nach viel Zerstörung auf der 4090 | Windows-Messlauf beigelegt. Keine Messung auf der 4090 möglich. Die Bildzeitspitzen auf dem Mac sind weiter offen. |
| 4 · Leichter durchbrechende Kerne | „core“ in Lobby und Atrium bestanden. Der neue Vergleich prüft zusätzlich die Darstellung ausgebrochener Kernstücke. |
| 4 · Spa mit Naturstein, Licht, verdeckten Kaustiken und Wasser | „bath“ und „thermal“ bestanden. Gewölbe, Pfeiler und Becken im Bildvergleich. Weiterhin vier Seitenarme im bestehenden Grundriss und kein separates Becken. |
| 4 · 1,20 m Tiefe, Ecktreppen und Balkon | „thermal“ prüft Tiefe und alle acht Treppen einschließlich der Wege zu den Galerien. |
| 4 · Grafik, Echtzeitlicht, Spiegelungen, Menü und 30-FPS-Automatik | „thermal“ prüft die Anpassung der Auflösung. Der Messlauf hielt die Auflösung absichtlich fest. Die vorhandenen Lichtpfade für indirektes Licht bleiben erhalten. Vollbild-Pathtracing und DLSS 5 fehlen. Hardware-Raytracing auf Vulkan wurde hier nicht ausgeführt. |
| 5 · Eden mit Ebenen, Glas, Holz und Blättern | „winter“, „district“ und „encounter“ bestanden. Die Einzelprüfung aller 860 Scheiben aus 0.9.1 wurde nicht wiederholt. |
| 6 · Drei Karten mit eigenen Wechselwirkungen | Eden, Archiv und Neon mit „district“ und „encounter“ sowie jeweils einem Bildpaar geprüft. |
| 7 · Kartenvorschläge | Alle drei gewählten Schauplätze sind weiter spielbar und in der Auswahl enthalten. |
| 8 · Büro, Glas und leichte Materialien | „folio“ und „encounter“ bestanden. Die Regeln in AGENTS.md gelten unverändert. |

### Bildprüfung und Grenzen

Die [119.509 internen Vergleiche](sichtpruefung.txt) prüfen unter anderem Geometrie, Schattenzuordnung, aktive Plätze und räumliche Grenzen. Während des Einsturzes wurden auch die Transformationen und Grenzen von 318 bewegten Steinteilen geprüft. Keine Abweichung in diesen Prüfungen. Die Spalte „shadow“ zählt Gruppen, keine Zeichenaufrufe.

Der [Bildvergleich](Vergleich.html) wechselt die Darstellung von Kernen, Leisten und gebündelten Schatten. Die engeren Sichtgrenzen für Geröll und die Gruppierung der Platten bleiben auf beiden Seiten aktiv. Die [Bildähnlichkeit](vergleichswerte.txt) bei 1600 × 900 liegt zwischen 0,988783 im Atrium und 0,999944 im Spa (SSIM, 1 bedeutet Gleichheit). Im Atrium erreichten zwei zeitversetzte Aufnahmen mit derselben Methode 0,990926. Zeitabhängige Effekte bleiben aktiv. Eine pixelgenaue Übereinstimmung aller Ansichten ist damit nicht belegt.

Die [Mac-App bestand 1.270 Prüfungen in 42 Testreihen](release-Mac.txt). Die drei Exporte haben identische Spieldaten. Keine neuen externen Assets. Windows und Linux wurden nicht nativ getestet. In einem ersten Bildlauf im Archiv blieben beim Beenden drei Audiostreams offen. Nach dem Stoppen des Testtons vor der Pause war der Wiederholungslauf ohne diesen Fehler. Die bekannte Metal-Warnung zu sieben Texturressourcen beim Beenden bleibt in beiden Spielversionen. Lange Runden, extreme Kettenreaktionen und physische Vibration bleiben ungeprüft. Gesichter, Finger, Stimmen und Wege durchs Geröll bleiben offene Qualitätsthemen.

## 0.9.2 · Thermenlicht und Eichenholz

[Mac-App starten](Bruchlicht.app) · [Therma im Testfilm mit Ton](Therma-092.mp4) · [Blick in die Halle](Therma.png) · [Holz im Archiv](Balken.png) · [Windows](Bruchlicht-Windows-x64.zip) · [Linux](Bruchlicht-Linux-x64.tar.gz)

Die Links zu Spiel und Medien gelten im Versionsordner `builds/0.9.2`. Die Kamerafahrten, Kontakte und der Gewölbebruch im knapp 14 Sekunden langen Film sind inszeniert und in Godot aufgenommen. Die Einzelbilder stammen ebenfalls aus Godot mit vorgegebenen Kamerapositionen. 0.9.1 bleibt im eigenen Ordner erhalten.

### Neu

- **Therma.** Das 1,20 m tiefe Hauptbecken hat vier seitliche Wasserarme mit eigenen Wasserspeiern. Der Wasserspiegel bedeckt jetzt 76 statt 64 Bodenfelder. Das sind rund 195 statt 164 m² vor Abzug der Treppen. Vier Ecktreppen führen aus dem Wasser, weitere vier zu den seitlichen Galerien in 3,20 m Höhe.
- **Licht und Stein.** Warmes Licht am Rand, türkise Reflexe unter dem dunkleren Gewölbe. Die runden Pfeiler unterbrechen die Lichtmuster und werfen ab Hoch die vollständigen dynamischen Schatten der Beckenleuchten. Naturstein bricht unregelmäßig aus. Die Öffnungen im Inneren der Säulen entstehen auch in Lobby und Atrium schneller.
- **Archiv.** Der [Boden](Eiche.png), die [Treppenunterseite](Stiege.png), die Balken und die gebogenen Galerien haben eine neue Eichenmaserung mit gefilterten Fasern. Der rote Läufer und seine Einfassung bleiben erhalten.
- **Grafik und Leistung.** Unter [Optionen](Optionen.png) gibt es Lichtpfade für indirektes Licht und einen eigenen Automatikmodus mit 30 FPS als Ziel. Das Spiel fasst undurchsichtige Bruchstücke beim Zeichnen zusammen. Glas behält seine eigene Sortierung.

### Ausprobieren

1. **Spa, Freispiel, Jade.** Folge dem [Handlauf](Treppe.png) ins Wasser. Geh zu einer der vier Ecken, dann über die Außenstiege auf die [Galerie](Logen.png). Von dort sieht man die hellen Muster am Gewölbe und die Schatten hinter den Pfeilern. Stell für den direkten Vergleich die Qualität auf Hoch oder Ultra.
2. **Unter den Galerien.** Lass einen [Wasserspeier](Quelle.png) abbrechen. Die Wellen darunter klingen aus, während die übrigen Auslässe weiterlaufen. Löse über dem Becken einen Bogenstein. Beim Eintauchen folgen Gischt und ringförmige Wellen.
3. **Säulen.** Vergleiche den freien Natursteinbruch in Therma mit den Verkleidungen in Lobby und Atrium. Im Fotomodus **P** lassen sich Vorder- und Rückseite derselben Öffnung begutachten.
4. **Archiv.** Rechts am Eingang unter die Treppe gehen, dann neben dem Läufer zurückblicken. Achte beim Bewegen auf die langen Balken, die geschwungene Unterseite und den Boden neben dem Regal.
5. **4K.** Für feste Bildqualität die gewünschte Prozentzahl wählen. **Auto · 30 FPS** folgt rechts auf 100 Prozent. **F3** zeigt die Bildrate. Unter Windows startet `Ultra-Vergleich.cmd` im entpackten Ordner die zwei festen 4K-Läufe mit Protokollen.

### Rückblick

Alle acht letzten inhaltlichen Nachrichten lagen vor. Die ersten drei in der folgenden Übersicht kamen seit 0.9.1. Die Nummerierung läuft von neu nach alt.

| Wunsch | Umsetzung, Prüfung und Grenzen |
| --- | --- |
| 1 · Die unterbrochene Arbeit einschließlich beider Nachträge fortführen | Spa, Säuleninneres, Grafik, Archiv und Leistung sind im selben Paket. Spielstart, Kartenwahl und alle sieben Schauplätze wurden erneut geprüft. |
| 2 · Holz an Boden, Unterseiten und Balken | Die vorher farbig gestreckten Kanäle der Rauschtextur dienen einzeln als Struktur. Die Holzfarbe kommt aus dem Material. Eigene Nahaufnahmen aller drei Stellen und die [Raumansicht](Archiv.png) auf störende Farbstreifen geprüft. |
| 2 · Ultra nach großen Schäden beschleunigen | Architekturelemente nach Raumabschnitt gruppiert und entfernte Instanzen aus der aktiven Zeichenliste genommen. Undurchsichtige Bruchstücke werden in Gruppen von bis zu 32 mit den individuellen Physiktransformationen dargestellt. Weder Partikelbudget noch feste Renderauflösung reduziert. Vergleich unten und [Sichtkontrolle nach dem Einsturz](break257.png). Eine pixelgleiche Darstellung in allen Situationen ist ungeprüft. Die RTX 4090 stand hier nicht zur Verfügung. |
| 3 · Schnellere Öffnungen im Kern | „core“ prüft in Lobby und Atrium die ersten drei Verkleidungskontakte, danach zwei getrennte Durchgänge mit Komet und Adler. Beide sind aus beiden Richtungen frei, der Pfeiler steht im Test noch. Das Ergebnis hängt vom Ort der Kontakte ab. |
| 3 · Dunkleres, blaugrünes Licht, Schatten, verdeckte Kaustik | Godot-Ansichten von Wasser und Galerie verglichen. „bath“ prüft den Leuchtenausfall, „thermal“ die Abdeckung nach Verlust eines Säulenabschnitts. Kaustik nutzt je Pfeiler drei Höhenabschnitte. Kleine Löcher in einem noch stehenden Abschnitt sind in dieser Maske nicht einzeln aufgelöst. Balance reduziert dynamische Schatten, Tempo spart sie ein. |
| 3 · Naturstein ohne Platten | Runde Pfeiler mit unregelmäßiger Bruchkante und passender Kollision. „thermal“ prüft nach dem Bruch jedes Dreieck und den freien Durchgang von beiden Seiten. Die innere Struktur nutzt weiterhin ein verformtes Zellraster. Keine geologische Simulation. |
| 3 · 120 cm Tiefe, vier Ausstiege und Balkon | „thermal“ misst die Tiefe zwischen Oberfläche und Boden und läuft alle acht Treppen ohne Sprünge hinauf. Zwei Seitengalerien mit Geländern und Pflanzen. Angreifer können die Treppen ansteuern. Alle möglichen Wege nach Teilzerstörungen sind ungeprüft. |
| 3 · Größer und mehr Wasseraktion | Die Außenmaße bleiben erhalten. Die Wasserfläche wächst um knapp 19 Prozent mit vier Armen anstelle eines separaten Nebenbeckens. „thermal“ prüft alle vier Arme und das unabhängige Abschalten eines Auslasses. „bath“ prüft Schritte, Einschläge, Explosion und Trümmer. Es gibt keinen Schwimmmodus und keinen sinkenden Pegel bei einem Bruch. |
| 3 · Hochwertige Grafik, Echtzeitlicht, Reflexionen und UI | Größeres Lichtgitter bis über das Gewölbe, Spiegelkamera, dynamische Schatten und überarbeitete Einstellungsanzeige. Menü und alle sieben Ansichten aufgenommen. Der übrige HUD-Stil bleibt bestehen. |
| 3 · Raytracing, Pathtracing und DLSS 5 | Lichtpfade berechnen indirektes Licht mit bis zu fünf Segmenten an 7.168 Abtastpunkten. Auf Metal lief die Voxelvariante. Der Vulkan-Shader für Ray Query kompilierte zu SPIR-V, die Hardwareausführung ist ungeprüft. Vereinfachte Geometrie, kein Vollbild-Pathtracing, keine Frame Generation und kein DLSS. [NVIDIA nennt für DLSS 5 die RTX-50-Serie](https://www.nvidia.com/en-us/geforce/forums/geforce-graphics-cards/5/583738/dlss-5-faq/). |
| 3 · Mac und 30-FPS-Automatik | Tempo und Balance sind weiter auswählbar. Bei Auto passt sich die interne Auflösung von 50 bis 100 Prozent an, ab Hoch beim Hochskalieren mit FSR 2. „thermal“ prüft schnelles Absenken, verzögertes Erhöhen und unveränderte feste Einstellungen. Bei Physikspitzen kann die Bildrate unter 30 FPS fallen. |
| 4 · Eden mit Ebenen, Holz, Blattwerk und Glas | „winter“, „district“ und „encounter“ bestanden. Im Stand 0.9.1 waren alle 860 Scheiben zusätzlich einzeln geprüft worden. Diesen vollständigen Glaslauf in 0.9.2 nicht wiederholt. |
| 5 · Drei Karten mit eigenen Effekten | Für Eden, Archiv und Neon je Sonderverhalten und Begegnungen geprüft. Die eigenständigen Lichtstimmungen bleiben erhalten. |
| 6 · Kartenvorschläge | Alle drei gewählten Ideen sind in der Kartenwahl erreichbar. Sieben Karten im Starttest geprüft. |
| 7 · Folio und Durchlässigkeit leichter Stoffe | „folio“ und „district“ prüfen Büro, Glas und gemischte Materialfolgen. Die Regeln in AGENTS.md bleiben erhalten. |
| 8 · Gemeinsamer Stand, dunkleres Blut, Gegnerpfade, ursprüngliches Spa, Kartenregeln | Mit lokalem Ausgangsstand und Quellpaket 0.9.1 abgeglichen. Nicht veröffentlichte Chatstände sind nicht einsehbar. „contact“, „response“, „encounter“ und „bath“ wiederholt. Keine neue Blut- oder Stimmabmischung. Kartenregeln und Tests in AGENTS.md ergänzt. |

### Prüfstand

Die Mac-App bestand [1.270 Prüfungen in 42 Testreihen](release-Mac.txt). Davon entfielen 480 auf die Lobby, 491 auf das Atrium, 68 auf Therma, 46 auf Folio, 93 auf Eden, 44 auf das Archiv und 48 auf Neon. Der Inhalt der drei Spieldatenpakete ist laut SHA-256 identisch. Godot hat jedes Paket geöffnet und Version, Quellenverzeichnis CREDITS.md, neue Shader und Skripte sowie 24 Tondateien geprüft. Windows und Linux wurden nicht nativ gestartet.

**Vergleich im Godot-Projekt.** Apple M4 Max mit Metal, Ultra, Lobby, Ausgabe 3840 × 2160, feste 67 Prozent, Spiegelbild 2611 × 1468, jeweils fünf Zeitfenster zu 100 Bildern. Das Skript startet nach der ersten Phase dieselbe Kettenreaktion. Beim Zählen in Bild 540 waren in allen vier Läufen 61 Abschnitte zerstört und 6.179 Teile abgelagert. Die Anzahl separater Physikfragmente schwankte zwischen 461 und 463.

| Messung | Intakt | Phase 2 | Phase 4 nach dem Einsturz | Zeichenaufrufe in Bild 540 | Längstes Bild in Phase 2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Vor dem Umbau der Zeichenlisten](longbase.txt) | 76,77 FPS | 38,63 FPS | 44,35 FPS | 7.693 | 61,48 ms |
| [0.9.2 Lauf 1](longfinal.txt) | 85,93 FPS | 41,72 FPS | 52,53 FPS | 5.629 | 58,03 ms |
| [0.9.2 Lauf 2](longrepeat.txt) | 86,34 FPS | 42,07 FPS | 52,86 FPS | 5.593 | 57,12 ms |
| [0.9.2 Lauf 3](longthird.txt) | 86,57 FPS | 41,71 FPS | 51,69 FPS | 5.624 | 57,74 ms |

Nach dem Einsturz sind es rund 27 Prozent weniger Zeichenaufrufe. In der intakten Halle stieg ihre Anzahl durch die räumliche Aufteilung von 386 auf 689, während weniger Geometrie zum Zeichnen eingereicht wurde. Der Vergleich ist eine kurze Stichprobe mit einem Ausgangslauf. Während des Bruchs gibt es weiterhin einzelne längere Bilder.

**Exportierte Mac-App.** Derselbe Lobby-Ablauf mit 4K-Ausgabe und Ultra. Dieser Vergleich ist getrennt von den Projektläufen. Der automatische Lauf endete bei 77 Prozent und einem Spiegelbild von 2010 × 1130.

| Interne Auflösung | Intakt | Phase 1 | Phase 2 | Phase 3 | Phase 4 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [67 %](app-2.log) | 83,95 | 71,33 | 42,60 | 44,87 | 52,74 FPS |
| [100 %](app-5.log) | 52,27 | 47,10 | 28,91 | 27,12 | 33,79 FPS |
| [Auto](app-6.log) | 53,72 | 47,23 | 32,02 | 39,09 | 47,36 FPS |

Das längste Bild beim Bruch im automatischen Lauf dauerte 79,66 ms. Der Mittelwert erfüllt in diesem Lauf das Ziel, einzelne Bilder überschreiten das Budget. In einem separaten, kurzen [Eden-Test](eden-test.log) auf Hoch mit 67 Prozent interner Auflösung wurden 376 Abschnitte zerstört. Die letzte der drei gemessenen Phasen lag bei 47,31 FPS. Die Zahl der fallenden Teile schwankt stark. Damit ist die in 0.9.1 beobachtete Streuung bei sehr großen Einstürzen weiterhin offen.

### Grenzen und ältere offene Punkte

Die bisherigen Regeln für gruppierte Kleinteile, Scherbenflug, Geröll und Wasser bleiben erhalten. Die Spielfigur bewegt sich auf einer glatten Kollisionsfläche über den Stufen. Extreme Kettenreaktionen, lange 4K-Runden, alle Wege und Lichtvarianten, physische Vibration und Betrieb auf einer RTX 4090 bleiben ungeprüft. Gesichter, Finger, Stimmen und Bewegung zwischen Trümmern bleiben ältere Qualitätsthemen. Beim Beenden grafischer Ultra-Läufe meldet Godot unter Metal wie zuvor sieben nicht freigegebene Texturressourcen. Ob das die Leistung während einer Runde beeinflusst, ist ungeklärt.

## 0.9.1 · Eden, hoch über den Palmen

[Mac-App starten](Bruchlicht.app) · [Testfilm mit Ton, 26 Sekunden](Eden-091.mp4) · [Der Aufstieg in einem Stück](Aufstieg.mp4) · [Spielansicht](Spielansicht.png)

Die lokalen Links gelten im Versionsordner `builds/0.9.1`. Die Filme und Bilder liegen dort separat. Die Pakete enthalten Spielanleitung, Protokoll und Quellenverzeichnis. 0.9.0 bleibt erhalten.

### Neu

- [Eden im Tageslicht](Eden.png) hat jetzt ein gewölbtes Glashaus, verzierte Eisenbögen, eine große Uhr, Laternen, gefaltete Sonnensegel, Hängepflanzen und Palmen mit einzeln lösbaren Wedeln. Die Sonne zeichnet die Rippen auf die Holzstege. [Bei Mondschein](Nacht.png) leuchtet die Halle im Gewitter auf.
- Sechs Treppen verbinden den Hallenboden, zwei seitliche Galerien auf 3,2 m und die [Aussichtsterrasse auf 6,4 m](Terrasse.png). Im hinteren Drittel führt ein [Glassteg](Glassteg.png) von einer Seite zur anderen. Die Gegner können die oberen Wege nutzen. Ausgebrochene Treppenteile und Stegfelder fallen aus der Wegsuche.
- Die 860 Glasscheiben können einzeln brechen. Jedes der 576 Dachfelder kann Regen hereinlassen. Holz gibt schon vor dem Bruch Splitter ab. Verliert ein Abschnitt seinen Halt, lösen sich auch Handläufe und angehängte Pflanzen. Wo ein Steg fehlt, trifft das Wasser die Fläche darunter.

### Ausprobieren

1. **Eden, Freispiel, Jade.** Gehe vom Start ganz nach rechts. Steige die breite Treppe nach vorn hinauf. Geh auf dem Absatz nach links zur schmalen Treppe und über sie zurück Richtung Eingang. Oben öffnet sich der Blick über die Palmen zur Uhr.
2. **Über dem Mittelgang.** Folge der Galerie Richtung Aufzug. Lass eines der acht Glasfelder im Steg brechen. Kontrolliere die Öffnung von oben und unten. Spiele anschließend mit **N** eine Welle und beobachte die Wege an den Treppen.
3. **Regen auf Holz.** Öffne ein Dachfeld über einem Holzsteg. Warte, bis das Holz dunkel wird. Lass nun den Abschnitt unter dem Leck brechen. Das Wasser erreicht den Steinboden. Mit **P** lassen sich Scherben, Holzsplitter und abgerissene Blätter im Flug ansehen.
4. **In den Baumkronen.** Vergleiche einen einzelnen Palmwedel, die Hängeranken und den Bruch eines Stamms. Stelle die Halle mit der **Rücktaste** wieder her und vergleiche Jade mit Mondschein.

### Rückblick

Alle acht letzten inhaltlichen Nachrichten lagen vor. Seit 0.9.0 kam der Wunsch nach dem Umbau von Eden hinzu.

| Wunsch | Umsetzung und Prüfung |
| --- | --- |
| 1 · Detail und Stimmung des Referenzbilds | Das Gewächshaus entstand prozedural im Projekt. Die Aufnahmen von der Terrasse, aus der unteren Halle, auf der Galerie und bei Nacht wurden mit dem Bild verglichen. Kein neues Fremdmaterial. |
| 1 · Wirklich nutzbare Ebenen | „winter“ zählt 138 begehbare Abschnitte im Aufbau und prüft die Zuordnung aller sechs Treppen, den Aufstieg über zwei Treppenläufe, eine vollständige Stegquerung, den Absturz durch eine Lücke, eine unterbrochene Route und den Neustart. Ein Gegner erreicht die Terrasse über beide Läufe. Der zusätzliche Film zeigt den Aufstieg des Spielers ohne Schnitt. |
| 1 · Holz und Blätter | „winter“ prüft erste Holzsplitter, tragende Holzabschnitte, den Verlust eines Geländers, einen Wedel und eine Ranke. „district“ prüft außerdem das Kippen der Palme. Im Testfilm sind Holzbruch und der Verlust der Krone zu sehen. Kleine Blattgruppen teilen eine Befestigung. |
| 1 · Jedes Glas | Der separate Godot-Test `glass.gd` löste Kontakte in Gruppen von sechs Scheiben bei niedriger Detailstufe aus. Alle 860 Felder brachen und verloren ihre Kollision. 384 Gewölbefelder und 192 seitliche Dachfelder erzeugten 576 Lecks. Hinzu kommen 144 Seitenfenster, 48 Oberlichter, 36 gerade Stirnfenster, 48 schräge Giebelfelder und acht Stegfelder. „winter“ prüft pro Bauform eine lokale Öffnung von beiden Seiten, den Regenwechsel beim Verlust des Stegs und den gleichzeitigen Ausfall von 32 Dachfeldern. |
| 1 · Details haben Vorrang | Die Halle bleibt vollständig modelliert. Bei großen Kettenreaktionen fliegen zusätzliche Scherben in Gruppen mit vereinfachter Bodenreaktion. Der Test prüft den Wechsel zurück zu einzelnen Physikkörpern. Die Messwerte stehen unten. |
| 2 · Eden, Archiv und Neon mit eigenem Charakter | „district“ und „encounter“ auf allen drei Karten wiederholt. Regen, Regalsturz, Lichtausfall und Spiegelkugel, Aufzug, Neustart, Fotopause und Zeitlupe geprüft. |
| 3 · Kartenvorschläge | Die drei ausgewählten Ideen sind spielbar. Die Kartenwahl in beide Richtungen wurde für alle sieben Schauplätze geprüft. |
| 4 · Folio und leichte Schichten | Büroeinrichtung, Glas, Pflanzen und Stoff mit „folio“ geprüft. „district“ prüft auch in Eden die gemischte Folge aus 16 leichten Schichten in beiden Richtungen und Zeitstufen. Die Regel steht in AGENTS.md. |
| 5 · Gemeinsamer Stand, dunklere Spuren, Gegnerpfade, Spa, Kartenregeln | Den Ausgangsstand mit dem Quellpaket 0.9.0 abgeglichen. Der Abgleich erfasst lokale Dateien, keine unveröffentlichten Chats. „contact“ und „response“ für bestehende Effekte, „encounter“ für Bewegung auf allen Karten und „bath“ für Stein, Licht und Wasser wiederholt. Keine zusätzliche Farbanpassung. Die Kartenregeln im Projektstamm enthalten jetzt den Eden-Test. |
| 6 · Funken und Befestigungen | „fixtures“ und „smoke“ prüfen die Leuchten in Lobby und Atrium sowie die fallende Ringleuchte. |
| 7 · Gelegentliche Abpraller und tiefere Kernschäden | „core“ erfasst 1.336 Effekte bei 10.000 geeigneten Spielkontakten. Die Teststelle erreicht in der Lobby 59,3 Prozent und im Atrium 79,2 Prozent Tiefe. |
| 8 · Wann der Effekt auftritt | Die Regeln für die Auslösung und die variierenden Abstände wurden auf beiden ursprünglichen Karten erneut geprüft. |

### Prüfstand

Die finale Mac-App bestand 1.240 Prüfungen in 41 Testreihen. Sie umfassen Lobby 476, Atrium 487, Spa 46, Büro 46, Eden 93, Archiv 44 und Neon 48. Die PCK-Spieldaten aller drei finalen Pakete sind laut SHA-256 bytegleich. Die vollständigen Wiederholungen mit den anderen beiden PCK-Dateien auf dem Mac liefen vor der letzten Scherbenoptimierung, damals mit je 1.237 bestandenen Prüfungen. Die erneute doppelte Testserie wurde nach dem Bytevergleich beendet. Alle drei finalen Datenpakete wurden einzeln auf Version, Credits, neue Skripte und Shader sowie 24 Klangdateien kontrolliert. Für die Startprüfung liefen alle sieben Karten mit Metal bis Bild 32. Die Vorladewelt war bei Bild 3 freigegeben, die rote Probe war in keiner Startansicht sichtbar. Zusätzlich liefen 22 Audioprüfungen je Karte im Projekt.

Bilder und beide Filme sind inszenierte Godot-Aufnahmen. Für den 26-Sekunden-Film sind Kamerafahrten und Bruchereignisse vorgegeben. Er entstand vor der letzten Optimierung für Massenbruch. Schnitt, Beschriftungen und kurze Tonblenden wurden nachträglich hinzugefügt. Der separate Aufstieg verwendet ab dem Fuß der Treppe eine vorgegebene Blickrichtung und simulierte Tastendrücke mit der normalen Bewegung und Kollision. Beide Filme wurden mit 30 Bildern pro Sekunde aufgezeichnet. Ihre Bildrate ist kein Leistungsnachweis.

### Eden bei 4K-Ausgabe

Die finale Mac-App lief auf dem M4 Max mit Metal, **Hoch**, 3840 × 2160 Ausgabe, FSR 1 mit 67 Prozent interner Auflösung, Spiegelbild mit 1920 × 1080, ohne VSync und mit stummer Audioausgabe. Jede Phase umfasst 100 Bilder. Nach der ersten Phase wechselt die Kamera. Im selben Bild entfernt der Stresstest die unterste Sektion einer Stütze und alle Glasfelder links am Eingang mit z über 14 m. Je nach Verlauf der Kettenreaktion wurden insgesamt zwischen 394 und 450 Abschnitte zerstört.

| Durchlauf | Intakt, FPS | Einsturz, FPS | Folgephase, FPS | Längstes Bild |
| --- | ---: | ---: | ---: | ---: |
| 1 | 62,88 | 7,18 | 6,88 | 841,29 ms |
| 2 | 86,23 | 4,10 | 4,31 | 510,91 ms |
| 3 | 56,02 | 31,40 | 43,11 | 73,68 ms |

Das Ziel von stabilen 40 FPS ist bei Großschäden verfehlt. Der Zeitverlauf der Einbrüche schwankt. Die genaue Ursache dieser Streuung ist offen. Die drei Durchläufe sind kurze Stichproben.

Im separaten Versuch im Godot-Projekt öffneten sich über der Blickrichtung aus der Eingangshalle nacheinander sechs Dachfelder in 25 Bildern Abstand. Der Test lief im Freispiel mit denselben Grafikeinstellungen. Die 240 Bilder ergaben im Mittel 52,16 FPS. Das 95. Perzentil lag bei 44,54 ms, das längste Bild dauerte 219,18 ms. Auch hier sind einzelne Ruckler möglich.

### Grenzen und ältere offene Punkte

Die Treppen zerbrechen in je vier Abschnitten. Für die Bewegung liegt über den Stufen eine glatte Rampe. Beschläge und kleine Blätter sind teilweise gruppiert. Leichte Holz- und Pflanzensplitter verwenden bis zu 512 Plätze je Sorte. Bei hohem Glasaufkommen nutzen weitere Scherben eine vereinfachte Flugbahn. Für vollständig abgelöste Scheiben kann die Zahl der kleinen Splitter dann sinken. Regen und Pfützen verwenden die Mitte des Lecks und vereinfachte Oberflächen mit bis zu 24 Feuchtstellen pro Höhenbereich und zehn Wellen. Einzelne Wege bei extremer Zerstörung, alle Lichtvarianten und sämtliche Kontaktwinkel sind nicht vollständig geprüft. Gesichter, Finger, Stimmen und Bewegung zwischen Trümmern bleiben ältere Qualitätsthemen. Windows und Linux wurden nicht nativ gestartet. RTX 4090, physische Vibration und lange 4K-Spielsitzungen sind ungeprüft. Beim Beenden unter Metal meldet Godot weiter sieben Texturressourcen.

## 0.9.0 · Unter Glas, zwischen Büchern und im Laserlicht

[Mac-App starten](Bruchlicht.app) · [Testfilm mit Ton, 35 Sekunden](Bruchlicht-090.mp4) · [Sechs Ansichten](Bruchlicht-090.png)

Die lokalen Links gelten im Versionsordner `builds/0.9.0`. Die Plattformpakete und der Quellstand enthalten Anleitung, Protokoll und Credits. Die Spielaufnahmen liegen separat im Versionsordner.

### Neu

- [Eden](Eden.png) hat ein gewölbtes Dach aus 144 Glasscheiben. Aus einem kleinen Leck kann eine breite Regenbahn werden. Unter den Öffnungen entstehen Pfützen mit Wellen und Gischt. Palmen verlieren einzelne Wedel oder kippen mit der Krone. Die Gewitterbeleuchtung läuft mit zeitversetztem Donner.
- [Archiv](Archiv.png) verbindet den Lesesaal über Treppen mit zwei Galerieebenen. Die Ausstattung umfasst Messingleuchten, grüne Leselampen, Wandregale und zwölf frei stehende Regale. Der Rahmen kann stehen bleiben, wenn eine Buchreihe aufbricht. Kippende Regale können Nachbarn mitreißen.
- [Neon](Neon.png) hat eine spiegelnde Tanzfläche, 324 einzeln zerbrechliche Flaschen, seitliche Spiegel, zehn schwenkende Lichtköpfe, eine Spiegelkugel und 40 LED-Felder. Einzelne Module, benachbarte Gruppen und die zugehörigen Leuchten können ausfallen. Der eigene Clubtrack läuft auch im Freispiel mit aktivierter Musik. Zeitlupe verändert Tempo und Klang.
- Die Karten teilen sich den Bruch von Wänden, Stützen und Böden. Für Eden bildet das Glasdach den Deckenabschluss. Archiv und Neon haben tragende Deckensektionen mit einzeln lösbaren Verkleidungen. Die Gegner berücksichtigen breite Einbauten und geben kippende Regale als Deckung auf.

### Ausprobieren

1. **Eden** im Freispiel auswählen. Über der ersten Pflanzinsel ein Dachfeld öffnen und den Blick zu Boden senken. Ein paar Sekunden warten und auf die Spiegelkanten und ringförmigen Wellen achten. An der Seite eine Palme kippen lassen.
2. **Archiv** starten. Vom roten Läufer aus eine Buchreihe lösen. Bei einem kippenden Regal mit P die Bewegung einfrieren und das Papier aus der Nähe ansehen. Am Eingangsende seitlich zur ersten Galerie gehen. Am Aufzugende führt eine zweite Treppe zur oberen Ebene.
3. **Neon** mit Musik spielen. Die Halterung der Spiegelkugel und die Reflexe auf der Tanzfläche beobachten. Eine einzelne Flasche und einen ganzen Regalboden vergleichen. Hinter dem Pult verschiedene Bereiche der LED-Wand ausfallen lassen.
4. Über **Schauplatz** in beide Richtungen wechseln. N holt im Freispiel eine Welle, die Rücktaste setzt die Karte zurück. Im Ausbruch den Aufzug am hinteren Ende mit F rufen. In Neon geht es seitlich am Pult vorbei.

### Rückblick

Alle acht letzten inhaltlichen Nutzernachrichten waren verfügbar. Die Nummern beziehen sich auf die Reihenfolge vom aktuellen Wunsch zurück. Bei den älteren Punkten geht es um die erneuten Prüfungen des bestehenden Stands.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Drei Favoriten mit eigenem Charakter | Eden, Archiv und Neon umgesetzt. Alle drei im Menü und im normalen Spielbild geprüft. Der Spa-Test wechselt durch alle sieben Schauplätze in beide Richtungen. Die neuen Tests prüfen Neustart, gespeicherte Auswahl, Fotopause, Zeitlupe, Horde und Aufzug bis zum erfolgreichen Ausstieg. |
| 1 · Viel Detail, Zerstörbarkeit und Physik in Eden | „district“ prüft 144 Scheiben, acht Palmen, Leck und Vollbruch, Pfützenwachstum, Blitz und abgelöste Krone. Der Test löst Bodentreffer, Trümmerkontakt und Explosion getrennt aus. Der Trümmerkontakt wird im Test gezielt an den Kontaktmelder übergeben. Im Film fallen Scherben aus dem Dach. |
| 1 · Detail und Kettenreaktion im Archiv | Der Mac-Lauf zählt drei gefallene Regale, zwei Übertragungen und 428 erzeugte Seiten. Beide Treppen wurden separat mit Bewegungseingaben geprüft. Der zweite Test startet am Fuß der oberen Treppe und endet auf 6,4 m Höhe. Im Film sieht man Reihenbruch, fallende Regale und Seiten in Zeitlupe. |
| 1 · Eigenständiger Club mit Licht und Physik | „district“ überprüft Flaschenbruch, den Verlust eines Regalbodens, Spiegelöffnung, Lichtausfall an Halterung und LED-Gruppe sowie Takt und Zeitlupenklang. Bei Verlust der Aufhängung fällt die Spiegelkugel als eigener Physikkörper und zerbricht beim Kontakt. Bewegung und Funken sind im Film zu sehen. |
| 1 · Gemeinsame Prinzipien | Die Tests trennen Panel und Kern an Wand und Stütze, entfernen Leuchten und lösen Deckenbereiche. Bruchstücke bleiben innerhalb der gewählten Budgets erhalten. Ein erster Wegetest im Archiv fand keinen vollständigen Deckungswechsel. Nach Einbeziehen der Bücherregale und Überarbeitung der Wege zählte die Mac-App elf Deckungsbesuche, achtmal Hervorschauen und acht Rückzüge. |
| 2 · Passende weitere Karten | Die zur Umsetzung ausgewählten Vorschläge bestimmen den Inhalt dieses Builds. Die übrigen Ideen bleiben Vorschläge. |
| 3 · Folio, Glas, Möbel, Pflanzen, Stoff und Durchlässigkeit | „folio“ und „encounter“ erneut geprüft. Die 16 gemischten leichten Schichten mit massivem Abschluss werden auch auf den neuen Karten aus beiden Richtungen in beiden Zeitstufen geprüft. Die Regel bleibt in AGENTS.md. |
| 4 · Parallele Änderungen, dunklere Spuren, Gegnerwege, Spa und Grundprinzipien | Der Ausgangsstand wurde mit 0.8.0 abgeglichen. Der Export entspricht dem gemeinsamen Arbeitsstand für Code, Szenen, Shader und Assets. „contact“ und „response“ prüfen die bisherigen Effekte, „encounter“ alle Karten. „bath“ prüft Wasser, Trümmer, Explosionen, Stein und Beleuchtung. Keine erneute Farbänderung. Die Kartenprinzipien stehen im Projektstamm. |
| 5 · Funken und Befestigungen, fallende Atriumleuchte | „fixtures“ und „smoke“ prüfen weiter die vorhandenen Leuchten und den Ring. Die drei neuen Karten haben einzeln schaltende Leuchtkörper. In Neon endet mit dem Lichtkopf auch der zugehörige Laserfächer. |
| 6 · Gelegentliche Abpraller und tieferer Kernbruch | „core“ erfasst 1.336 von 10.000 geeigneten Spielkontakten. Die Referenzstelle erreicht in der Lobby 59,3 Prozent und im Atrium 79,2 Prozent Tiefe. |
| 7 · Wann der Effekt auftritt | Die bisherigen Bedingungen und variablen Abstände blieben erhalten. „core“ wurde auf den beiden ursprünglichen Karten erneut ausgeführt. |
| 8 · Bleibender Fleck beim Start | „defaults“ prüft alle sieben Karten bis Bild 32, einschließlich der Rückkehr ins Menü. Bei Bild 3 war die isolierte Vorladewelt bereits freigegeben. Die sieben Startbilder aus dem Spiel zeigten keine sichtbare rote Probe. |

### Prüfstand

Die Mac-App und die exportierten Datenpakete für Windows und Linux wurden jeweils auf dem Mac geprüft. Je 40 Testreihen mit 1.192 bestandenen Prüfungen umfassen Lobby 476, Atrium 487, Spa 46, Büro 46, Eden 45, Archiv 44 und Neon 48. Die beiden Datenpakete liefen über den Mac-Editor mit dem jeweiligen PCK. Bei einem gemeinsamen ersten Lauf meldete Jolt für zwei parallele Testprozesse eine volle Warteschlange. Die Einzelwiederholungen bestanden. 22 weitere Audioprüfungen je Karte und die Startprüfung liefen im Projekt. Beim Beenden während laufender Trümmerkontakte konnten erneut Klänge starten. Die Abschaltung sperrt solche späten Wiedergaben. Im letzten 4K-Durchgang gab es keine Meldungen mehr zu aktiven WAV-Dateien.

Der Film und die Vergleichsbilder sind inszenierte Godot-Aufnahmen in 1600 × 900. Kameras und Auslöser sind vorgegeben, darunter das direkte Entfernen einzelner Halterungen, Scheiben und Versorgungsträger. Die Bewegungen, Brüche, Lichtänderungen und Geräusche kommen aus dem Spiel. Die Montage verwendet Schnitte, Beschriftungen und kurze Tonblenden. Die zusätzlichen Nahaufnahmen werden mit `captures/090/director.gd` im Quellpaket gesteuert. Die drei neuen Klangdateien stammen aus eigener Synthese. Das Quellenverzeichnis wurde abgeglichen.

### Kurztest mit 4K-Ausgabe

Die Mac-App lief auf dem M4 Max mit Metal bei 3840 × 2160, Qualität **Hoch**, FSR 1 mit 67 Prozent interner Auflösung, Spiegelbild mit 1920 × 1080 Pixeln, ohne VSync und mit stummer Audioausgabe. Jede Phase umfasst nur 100 Bilder. Nach der ersten Phase wechselt die Kamera und der Test entfernt eine Stützensektion. Die Folgen unterscheiden sich je nach Karte. Die Werte sind keine Garantie für volle Gegnerwellen oder native 4K-Berechnung.

| Karte | Vor dem Bruch, FPS | Beim Bruch, FPS | Danach, FPS | Längstes Bild im letzten Lauf |
| --- | ---: | ---: | ---: | ---: |
| Eden | 120,72 | 55,56 | 48,64 | 70,86 ms |
| Archiv | 118,06 | 116,33 | 118,13 | 32,84 ms |
| Neon | 119,17 | 112,41 | 107,72 | 43,85 ms |

Im ersten Archiv-Lauf dauerte ein Bild 250,99 ms. Die beiden Wiederholungen hatten Spitzen von 34,65 und 32,84 ms. Die Ursache des ersten Ausreißers ist offen. In Eden lag das 95. Perzentil der Bilddauer nach dem Bruch bei 41,20 ms. Der Mittelwert erfüllt das 40-FPS-Ziel in dieser Stichprobe, einzelne Bilder überschreiten das Budget von 25 ms deutlich.

### Grenzen und ältere offene Punkte

Die Räume brechen in Abschnitten. Kleine Beschläge, Buchrücken, Handläufe und Etiketten gehören teilweise zu ihrem Träger. Das Regal kippt abhängig von der Kontaktseite, die Palme in eine vorgegebene freie Richtung. Beide verwenden eine vereinfachte Drehbewegung um einen Fußpunkt und geben beim Aufprall Teile frei. Regen und Pfützen nutzen Oberflächeneffekte mit 24 zusammengefassten nassen Bereichen und zehn Wellen. Die Papier- und Blattdarstellung erneuert nach 512 Instanzen pro Sorte die ältesten Plätze. Die Clubspiegel verwenden Reflexionssonden, der Boden eine eigene Kamera. Wege bei sehr dichter Zerstörung, alle Lichtvarianten und sämtliche Kontaktwinkel sind nicht vollständig geprüft. Gesichter, Finger, Stimmen und Bewegung zwischen Trümmern bleiben ältere Qualitätsthemen. Windows und Linux wurden nicht nativ gestartet. RTX 4090, physische Vibration und lange 4K-Spielsitzungen sind ungeprüft. Godot meldet nach den Metal-Läufen weiterhin sieben Texturressourcen beim Beenden. Die Version 0.8.0 bleibt separat erhalten.

## 0.8.0 · Folio, Glasbruch im Großraumbüro

[Mac-App starten](Bruchlicht.app) · [Testfilm, 23 Sekunden](Bruchlicht-080.mp4) · [Bildvergleich](Bruchlicht-080.png)

Die lokalen Links gelten im Versionsordner `builds/0.8.0`. In den Spielarchiven liegen App oder Programm direkt neben der Anleitung. Die Aufnahmen liegen separat im Versionsordner.

### Neu

- **Folio als vierter Schauplatz.** Zwei Gänge zwischen Glasbüros und fünf Arbeitsinseln führen zum Aufzug. Die Mitte hat vier bepflanzte Kästen mit gläsernen Einfassungen. Durch die Fensterfront fällt schräges Licht auf Parkett und Teppich. Sechs Stützen stehen in den Fluchten der Trennwände.
- **Risse mit offenen Kanten.** Getroffene Flächen verlieren unregelmäßige Stücke. Die Kollisionsform folgt den verbliebenen Dreiecken. Lose Inseln lösen sich, Ränder und Risse bleiben am Glas. Das gilt auch in der Lobby und im Atrium.
- **Reaktionen am Arbeitsplatz.** Geräte fallen mit Funken aus, Papier und Stoff fliegen auf, Holz bricht. Leichte Schichten lassen Projektile ohne feste Stückzahl weiterfliegen. Drei neue selbst erzeugte Geräusche und ein kürzerer Hall gehören zum Büro.

### Ausprobieren

1. **Schauplatz → Büro → Freispiel → Jade.** Im rechten Gang an der ersten Scheibe des Printbüros eine Öffnung erzeugen. In Zeitlupe mit V durch die Lücke und dann auf den verbliebenen Rand achten. Dahinter reagiert auch die Einrichtung.
2. **Erste Arbeitsinsel links.** Die seitliche Filzwand mit Glasaufsatz, Papierstapel, Bildschirm und Tischplatte vergleichen. Beim Wegbrechen der Platte verlieren die Geräte ihren Halt. Mit P die Bewegung einfrieren und die Bruchkanten von beiden Seiten ansehen.
3. **Mitte und Decke.** Am ersten bepflanzten Kasten auf die gläserne Umrandung und das Gras achten. Bei den Hängeleuchten die Aufhängung und die Decke darüber vergleichen. Einzelne Verkleidungen können sich lösen, eine fehlende tragende Sektion zieht mehrere Teile mit.
4. **Gegner und Ziel.** Mit N im Freispiel eine Welle holen. Menschen können durch klares Glas sehen, suchen zum Laufen die Durchgänge und nutzen die Pfeiler. Mit der Rücktaste neu starten. Für den Aufzug im Modus Ausbruch zum Schriftzug FOLIO laufen und F drücken.

### Rückblick

Alle acht letzten inhaltlichen Nachrichten waren verfügbar. Der frühere Änderungsverlauf und die älteren offenen Punkte stehen weiter unten.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Inspiriertes Büro mit Glasräumen, Schreibtischen und Cubicles | Eigener Grundriss und Ausstattung. „folio“ prüft 18 Bildschirme, Glas- und Pflanzeninstanzen, Start, Aufzug und Neustart. Sichtkontrolle im Godot-Film und in der normalen Spielansicht. Die zwei Nutzerbilder dienten als Stimmungsreferenzen. |
| 1 · Viel Gras oder Glas in der Mitte | Beides umgesetzt. Vier Kästen mit Ziergras, beidseitige Glasscheiben und Glasaufsätze an den Arbeitsplätzen. „folio“ prüft die Reaktion von Gräsern und Glas auf eine Explosion. |
| 1 · Bestehenden Glasbruch verbessern | Die Öffnungen wachsen unregelmäßig. Ein Verbindungstest zum Rand löst freischwebende Inseln. „smoke“ und „folio“ kontrollieren anfangs geschlossene Flächen, eine von beiden Seiten offene Stelle, intaktes Nachbarglas und das Herausfallen von Scherben. Aufnahmen aus allen drei Karten mit Trennscheiben. |
| 1 · Geräte, Funken, Papier, Stofffetzen, Splitter | „folio“ prüft Funken beim Ausfall eines Displays, den Verlust einer Tischplatte mitsamt Folgeausfällen, die echte Öffnung im Stoff und Partikel. Der Film zeigt einzelne Reaktionen und Ketten. Der Generator für die drei zusätzlichen Klänge liegt dem Quellprojekt bei. |
| 1 · Decke, wenige Pfeiler und zerstörbare Einrichtung | Sechs Stützen, 72 Deckensektionen und einzeln lösbare Verkleidungen. Der Test löst gezielt eine tragende Sektion, kontrolliert die Leuchten und den Verlust der abhängigen Teile. „encounter“ entfernt eine Stütze und prüft den Deckungswechsel. Die Zerstörung erfolgt abschnittsweise, Kleinteile wie Tasten und Stifte gehören zu ihrem Objekt. |
| 1 · Keine feste Grenze für leichte Materialien und Regel in AGENTS.md | Der gemeinsame Flugweg berücksichtigt jede leichte Schicht einmal, bis die Reichweite endet oder ein massives Objekt stoppt. „folio“ prüft eine Reihe aus 16 abwechselnden Glas-, Stoff-, Holz- und Papierschichten, gefolgt von genau einem festen Abschluss. Beide Richtungen und Zeitstufen bestanden, auch bei sehr kurzen Simulationsschritten. Die Regel steht im Projektstamm. |
| 2 · Parallele Änderungen und Grundprinzipien | Der Abgleich zeigte zwei weitere inaktive Projektchats. Die bisherigen Änderungen aus 0.7.0 bleiben im gemeinsamen Projekt. Die Tests umfassen alle vier Karten. Quellen und Regeln stehen in CREDITS.md und AGENTS.md. |
| 2 · Dunklere Spuren, langsamere Menschen und bessere Wege | „response“, „contact“ und „encounter“ erneut geprüft. Im Büro sind Sicht durch Glas und begehbare Passagen getrennt. Der Mac-Lauf zählte sechs Deckungsbesuche, fünfmal Hervorschauen und fünf Rückzüge. Keine weitere Farbänderung seit 0.7.0. |
| 2 · Spa mit bröckelndem Stein, Lichtmustern und Wasser | „bath“ prüft den Kalkstein, verlorene Leuchten, Lichtmuster, Beckenboden, Neustart und Wechsel zum Büro in beiden Richtungen. Einzelne Wasserkontakte, Explosion und Trümmereintritt werden getrennt geprüft. Das Becken bleibt flach und hat keinen simulierten Abfluss. |
| 3 · Funken, Leuchten und fallender Ring | „fixtures“ und „smoke“ prüfen erneut Lichtausfall und Ringaufhängung. In Folio ist die Leiste an der Decke aufgehängt. Der Test prüft den Ausfall mit der Decke. |
| 4 · Gelegentliche Abpraller und tieferer Kernbruch | „core“ erfasst 1.336 von 10.000 geeigneten Spielkontakten. Die Teststelle erreicht 59,3 Prozent Tiefe in der Lobby und 79,2 Prozent im Atrium. |
| 5 · Wann tritt der Effekt auf | „core“ prüft variable Abstände, Winkelauswahl und die Sonderregel für Aureus. Leichte Schichten zählen nicht als massive Kontakte. |
| 6 · Fleck blieb am Start | Auf allen vier Karten beim Start, nach zwei Rundenstarts und bei der Rückkehr ins Menü bis Bild 32 ohne sichtbare Materialprobe geprüft. |
| 7 · Ursache des Startflecks | „defaults“ kontrolliert die getrennte Vorladewelt, Kamerakinder und Freigabe. Auf allen Karten verschwand der Vorladebereich spätestens bei Bild 3. |
| 8 · Stärkere Spuren bei Menschen | „response“ und „contact“ prüfen die bisherigen Unterschiede, Wandspuren, Wolken und Größen in Lobby und Atrium. Keine neue visuelle Abstimmung der Figuren. |

**Prüfstand.** Die Mac-App und die exportierten Windows- und Linux-Spieldaten bestanden auf dem Mac jeweils 1.049 Prüfungen in 34 Testreihen. Auf Lobby, Atrium, Spa und Büro entfallen 476, 487, 40 und 46. Zusätzlich bestanden pro Karte 22 Audioprüfungen im Quellprojekt. Die Spielaufnahmen stammen aus Godot mit Metal bei 1600 × 900. Kameras und Ereignisse sind inszeniert, einschließlich der gezielt entfernten Deckensektion. Die Simulation berechnet Brüche, Bewegung und Lichtausfall. Für den Film wurden die Ausschnitte geschnitten und mit Titeln und Tonblenden versehen.

**Grenzen.** Das Spielmodell verwendet Bauteile mit Abhängigkeiten. Die Skyline liegt außerhalb des Spielraums. Zierdetails gehören zu ihrem Träger. Bei sehr vielen leichten Resten wird pro Material nach 512 Instanzen der älteste Platz neu vergeben. Einzelne Wege zwischen Trümmern, alle Trefferwinkel und alle Kettenreaktionen sind nicht vollständig geprüft. Gesichter, Finger, Stimmen und Bewegung zwischen dichtem Geröll bleiben offene Qualitätsthemen. Windows und Linux wurden nicht nativ gestartet. Die 4K-Zielbildraten auf M4 Max und RTX 4090 und physische Vibration wurden nicht geprüft. Godot meldet nach den Metal-Aufnahmen weiterhin sieben Texturressourcen beim Beenden. 0.7.0 bleibt separat erhalten.

## 0.7.0 · Therma unter dem Steingewölbe

Im lokalen Versionsordner liegen die Mac-App, der 32-sekündige Testfilm `Bruchlicht-070.mp4` und die Bildtafel `Bruchlicht-070.png` neben den vier Archiven.

### Neu

- **Spa als dritter Schauplatz.** Vierzehn Pfeiler, warme Laternen und sieben große Steinbögen über einem flachen Becken. Acht Unterwasserleuchten werfen bewegte Lichtmuster auf Wasser, Wände und Decke. Jede kann einzeln ausfallen.
- **Stein und Wasser.** Der Kalkstein bricht in größeren Stücken. Schritte, einzelne Einschläge, Explosionen und einstürzende Steine erzeugen unterschiedlich starke Wellen und Gischt. Drei Wassergeräusche und ein eigener Raumhall ergänzen das Spa.
- **Bewegung und Farbe.** Die Menschen laufen je nach Rolle bei mittlerer Schwierigkeit mit 1,64 bis 2,72 m/s Grundtempo. Auch die Kreaturen bewegen sich langsamer. Menschen wählen seitliche Etappen, halten inne und orientieren sich nach Sichtverlust bis zu 4,2 Spielsekunden an der letzten Sichtung. Blut an Kleidung, in der Luft und auf den Oberflächen ist dunkler.

### Ausprobieren

1. **Schauplatz → Spa → Freispiel.** Zum Becken laufen und am Rand wieder herausgehen. Auf die Reflexionen und die Kreise um die Schritte achten. Unter Wasser liegt an allen Rändern eine Steinschräge.
2. **Beckenrand.** Eine türkise Leuchte zerstören oder die zugehörige Randplatte lösen. Auf dem nächsten Pfeiler und am Gewölbe nimmt das bewegte Licht lokal ab. Die Leuchten auf der anderen Seite bleiben an.
3. **Gewölbe.** Einzelne Wassereinschläge mit einer Explosion im Becken vergleichen. Danach einen Schlussstein über der Beckenmitte lösen und beim Fallen mit V verlangsamen. Beim Eintauchen folgen neue Spritzer. Mit der Rücktaste den Raum zurücksetzen.
4. **Alle Karten.** Im Freispiel mit N eine Welle rufen. Auf Stopps, seitliche Wege und den Wechsel hinter Pfeilern achten. Die dunkleren Flecken lassen sich vor hellem Stein bei der Einstellung „Stark“ gut sehen.

### Rückblick

Die letzten acht inhaltlichen Nachrichten sind verfügbar. Die Arbeitsanweisungen gelten zusätzlich.

| Wunsch | Stand und Prüfung |
| --- | --- |
| 1 · Parallele Arbeiten zusammenführen | Beide weiteren Projektchats waren beim Abgleich inaktiv. Die Spieländerungen aus 0.6.6 und 0.6.7 waren im gemeinsamen Stand 0.6.8 vorhanden. Vor der Weiterarbeit stimmten alle 757 Dateien seines Quellpakets mit dem Projekt überein. Das neue Quellpaket nimmt zusätzlich die historischen Hörvergleichsskripte aus `captures/066` auf. Deren Versionsprüfung bleibt absichtlich auf 0.6.6. „feel“, „arsenal“, „flight“ und „mix“ prüfen die übernommenen Funktionen. |
| 1 · Blut wieder abdunkeln | Farbwerte von Wolke, Tropfen, Spuren, Lachen und Kleidung abgesenkt. Sichtkontrolle der inszenierten Aufnahmen in Lobby und Atrium. „response“ und „contact“ prüfen Ort, Größe und Trennung der Effekte. Bei starkem Gegenlicht bleiben Glanzlichter sichtbar. |
| 1 · Langsamere Gegner | Grundtempo und Beschleunigung geändert. „encounter“ kontrolliert die Obergrenze bei Menschen auf jeder Karte. Die Hordenfiguren verwenden niedrigere Basiswerte, behalten aber ihren direkten Bewegungsstil. Der Hordentest prüft ihren Start. |
| 1 · Natürlichere Wege | Mehrere Zwischenziele, Abstand zu anderen, Erinnerung bei Sichtverlust, Pause und erneutes Loslaufen. „encounter“ prüft den Ablauf mit Deckungsverlust, Wechsel und Rückkehr. In der Mac-App wurden in Lobby, Atrium und Spa 5, 7 und 9 Besuche an Deckungen gezählt. Inszenierte Startplätze, selbst gewählte Laufwege im Film. Einzelne Engstellen in stark zerstörten Räumen bleiben möglich. |
| 1 · Dunkles Spa mit warmem Stein, Reflexionen und Kaustiken | Eigenes Tonnengewölbe, Seitengänge und Lichtbänke. Der Test „bath“ deckt Kartenwechsel, gespeicherte Auswahl im Testspeicher, Neustart, Hordenstart, Begehen, Fotopause, Aufzugruf und Sieg ab. Der Film zeigt beim Ausfall einer Leuchte, wie die Lichtmuster verschwinden. Shader berechnen die Muster näherungsweise. |
| 1 · Großzügiger Steinbruch und vollständige Zerstörbarkeit | Im Spa bricht bei regulären Plattenkontakten jedes zweite Ereignis ein größeres Stück heraus. „bath“ prüft den lokalen Ausbruch, einen Gewölbestein, den Verlust der Abstützung, einen offenen Beckenboden und eine verlorene Leuchte. Bruch und Kollision laufen über Bauteile. Zierleisten und Schrägen gehören zum Träger. Es gibt keine Einzelprüfung aller Winkel, aller Bauteile und aller Kettenreaktionen. |
| 1 · Regeln für kommende Karten | `AGENTS.md` im Quellpaket enthält die gemeinsamen Bau-, Zerstörungs-, Test- und Quellenregeln sowie die Verpflichtung zu einer eigenen Wechselwirkung je Karte. Die Testmatrix umfasst jetzt drei Schauplätze. |
| 1 · Wasser bei Projektilen | „bath“ vergleicht ein trockenes Feld mit einem echten Kontakt im Becken. Der Film zeigt die schmale Krone und die Wellen. |
| 1 · Wasser bei Explosionen | „bath“ löst eine Detonation aus und prüft mehrere Wellen. Der Film zeigt die hohe Gischt. Die Oberfläche hält bis zu 16 Wellen und 20 Sprühgruppen gleichzeitig. |
| 1 · Wasser bei Geröll | Die Mac-Prüfung zählte neun physische Eintritte von Bruchstücken nach dem Lösen eines Gewölbesteins. Im Film folgen die Spritzer den fallenden Teilen. |
| 2 · Lange Blitze, Funken und Leuchten | „fixtures“ und „smoke“ prüfen die Funken, den direkten Ausfall, den Verlust der Trägerplatte und die fallende Ringleuchte. „metal“ ergab bei nahen Metallteilen 7 von 28 Bögen in der Lobby und 12 von 28 im Atrium. Ohne passenden Leiter gab es dort 0 von 36. |
| 3 · Gelegentliche Abpraller und tiefere Kerne | „core“ erfasst 1.336 von 10.000 geeigneten Spielkontakten. Die ursprüngliche Verkleidung brauchte im Vergleich drei Kontakte. Die lokale Tiefe erreichte 59,3 Prozent in der Lobby und 79,2 Prozent im Atrium. Das Spa hat eigene Plattenwerte. |
| 4 · Wie oft und wovon abhängig | „core“ prüft die Spielregeln für Winkel, wechselnde Abstände und die Sonderregel für Aureus. |
| 5 · Fleck blieb nach dem Start | Langsamer Godot-Starttest mit zwei Rundenstarts und Rückkehr ins Menü bis Bild 32 auf allen drei Karten ohne sichtbaren Testfleck. |
| 6 · Ursache des Startflecks | Die Materialprobe läuft in einer getrennten 3D-Welt. „startup“ prüft Kamerakinder, Trennung und Freigabe. Für die Lobby wurden die Standardwerte ohne das gespeicherte Atrium verwendet. |
| 7 · Stärkere Spuren bei Menschen | „response“ prüft die breite Wandspur bei Menschen und die getrennten Pfade für Kreaturen und reduzierte Effekte. Die jüngste Farbänderung gilt auch für gemeinsam genutzte Materialien. |
| 8 · Wandspuren, Wolke und präzisere Körperreaktion | „response“ prüft die Bindung an Oberflächen, die kurzlebige Wolke, einzelne Tropfen, Reaktion der getroffenen Körperseite und Gelenkgrenzen. |

**Prüfstand.** Die Mac-App und die exportierten Windows- und Linux-Spieldaten liefen auf dem Mac durch jeweils 1.001 Prüfungen. Davon entfielen 476 auf die Lobby, 487 auf das Atrium und 38 auf das Spa. Für Lobby und Atrium liefen je 15 Testreihen, für das Spa „bath“ und „encounter“. Hinzu kommen pro Karte 22 Audioprüfungen im Quellprojekt. Die Testaufnahmen stammen aus Godot mit Metal bei 1600 × 900. Kameras, Ausgangslagen und Bruchereignisse sind inszeniert. Wellen, herabfallende Teile, Lichtwechsel und Wege berechnet das Spiel. Der Film enthält Schnitt, Texteinblendungen und kurze Tonblenden.

**Offen.** Das Wasser ist ein begehbares Flachbecken mit lokalen Wellen, ohne Schwimmen oder abfließendes Volumen. Beim Verlust einer Bodenplatte öffnet sich die zugehörige Wasserfläche. Das Tragwerk verwendet Abhängigkeiten zwischen Bauteilen. Die Physik ist keine statische Gebäudeberechnung. Gesichter, Finger, Stimmen und natürliche Bewegung in dichtem Geröll bleiben weitere Arbeit. Native Läufe auf Windows und Linux, die RTX 4090, die 4K-Zielbildraten und physische Vibration wurden hier nicht geprüft. Beim Beenden nach Metal-Aufnahmen meldet Godot weiter sieben Texturressourcen. Der vorherige Build 0.6.8 bleibt separat erhalten.

## 0.6.8 · Funkenregen und fallende Ringleuchte

### Neu

- Ein Funke verschwindet beim Bodenkontakt als Ganzes. Bisher konnte eine Ecke des Dreiecks zurück zur Lampe springen und einen langen hellen Strich bis zum Boden ziehen. Pro Ausfall entstehen auf Hoch 640 kurze Funken in drei Schüben. Vorher waren es 321.
- Bei einem direkten Ausfall kann kurz ein Strombogen zu einem Metallteil derselben Baugruppe überspringen. Der Abstand liegt zwischen 8 und 80 cm. Bei geeignetem Metall beträgt die Chance 31 Prozent.
- Leuchten an Wänden, Säulen und Decken verlieren ihren Halt, sobald die Platte abfällt oder am Befestigungspunkt durchbricht. Die Gehäuse der rechteckigen Wandleuchten in der Lobby und der kleinen Säulenleuchten im Atrium fallen mit. Die grünen Tischlampen am Empfang gehen einzeln kaputt.
- Die Ringleuchte hat eine sichtbare Halterung mit zwei Streben. Löst sie sich, fallen beide Ringe aus ihrer aktuellen Pendelstellung. Beim Aufprall trennen sich die verbliebenen Segmente in bis zu acht gebogene Metallstücke. Glas, Staub und metallische Aufprallgeräusche begleiten den Bruch.

### Ausprobieren

1. **Lobby, Freispiel, Seitenwand.** Bei einer rechteckigen weißen Lampe die Steinplatte links oder rechts der Mitte lösen. Das Licht geht aus und das Gehäuse fällt mit der Platte. Die nächste Leuchte bleibt an.
2. **Atrium, Empfang.** Eine der grünen Tischlampen treffen und die Funken bis zum Boden verfolgen. Die zweite Lampe dient als Vergleich. Beim Verlust des ganzen Tresens verschwinden beide.
3. **Atrium, Mittelgang.** Zuerst ein Stück am äußeren Ring lösen. Die Leuchte pendelt. Danach die kleine Messinghalterung oben in der Mitte treffen. Mit der Rücktaste neu starten und anschließend eine der vier Platten direkt am Fuß der Halterung lösen. In beiden Fällen fällt die Leuchte. Mit V lässt sich der Bruch am Boden verfolgen.

### Rückblick

Alle acht letzten inhaltlichen Rückmeldungen sind verfügbar. Die Vorgaben aus AGENTS.md gelten zusätzlich.

| Rückmeldung | Umsetzung und Prüfung |
| --- | --- |
| 1 · Lange Blitze bis zum Boden | Der Shader prüft den Mittelpunkt des Funkens für alle Ecken gemeinsam. Sichtprüfung in den inszenierten Godot-Aufnahmen beider Karten. |
| 1 · Mehr Funken | Je nach Grafikstufe 400, 512, 640 oder 752 Instanzen. „fixtures“ prüft die Untergrenze und das Ende der Lichtblitze. Der Film zeigt Hoch. |
| 1 · Kurze Lichtbögen gelegentlich bei Metall | „metal“ mit festem Zufallsstart prüfte je Karte 46 direkte Ausfälle. Mit nahem Metall sprangen in der Lobby 7 von 28 und im Atrium 12 von 28 Bögen über. Alle Endpunkte lagen am ausgewählten Metallteil. Ohne passendes Metall gab es auf beiden Karten zusammen bei 36 Ausfällen keinen Bogen. |
| 1 · Ringleuchte an der Befestigung lösen | „fixtures“ trifft die Halterung aus Spielerhöhe. Der zweite Durchgang mit `--backing` löst die Deckenplatte. Ein früher Versuch zerbrach in vier Metern Höhe beim Kontakt mit einer nachfallenden Platte. In beiden korrigierten Läufen löste erst der Aufprall unten den Bruch aus. Acht Teile blieben liegen. „smoke“ prüft den lokalen Bruch und die Pendelbewegung. |
| 1 · Direkter Treffer an Lampen | „smoke“ prüft die Kollisionen an Wand und Decke, das Abschalten der Lichtquellen und den Funkenschauer. „fixtures“ prüft beide Tischlampen am Tresen. |
| 1 · Schaden hinter Lampen | Alle Leuchtflächen auf verkleideten Wänden, Säulen und Decken haben eine Plattenzuordnung. „fixtures“ prüft ein lokales Loch, eine ganz gelöste Platte, das Nachbarlicht und die Decke. Gehäuse, Rahmen, Glas und Möbel ohne Steinplatten nutzen örtlichen Kontakt oder den Verlust des Trägers. Nicht jede mögliche Blickrichtung und Schadenskombination wurde einzeln durchgespielt. |
| 2 · Abpraller und tiefere Kerne bei unverändertem Plattenbruch | „core“ erfasst 1.336 von 10.000 geeigneten Kontakten. Im Vergleichsablauf blieben drei Kontakte auf der Verkleidung. Die lokale Tiefe erreichte 59,3 Prozent in der Lobby und 79,2 Prozent im Atrium. Die Säulen blieben stehen. |
| 3 · Winkel, Zufall und Modell | „core“ prüft die wechselnden Abstände von fünf bis zehn geeigneten Kontakten, den Ausschluss steiler Kontakte und die eigenständige Aureus-Regel. |
| 4 · Der rote Fleck blieb dauerhaft | Starttest auf beiden Karten mit fünf simulierten Bildern pro Sekunde, zwei Rundenstarts und Rückkehr ins Menü bis Bild 32 ohne sichtbare Materialprobe. |
| 5 · Ursache des Startflecks | Das Vorladen aus 0.6.4.1 erfolgt weiter in einer eigenen 3D-Welt. Die Prüfung kontrolliert die Trennung von der Kamera und die anschließende Freigabe. |
| 6 · Menschliche Trefferwirkung und unveränderte Zombies | „response“ prüft die getrennten Effekte. Die Einstellungen aus 0.6.4 bleiben erhalten. |
| 7 · Wandspuren, Wolke und präzisere Körperbewegung | „response“ prüft Spuren auf echten Oberflächen, die kurzlebige Wolke, seitliche Reaktionen und das Abklingen der Bewegung. |
| 8 · Zeitlupenflug und Beleuchtung | „flight“ prüft Flugbeginn, Tempo und Licht. Die neue Arbeit betrifft die Leuchten und den Funkenflug. Die übrige Beleuchtung bleibt auf dem Stand von 0.6.7. |

**Prüfstand.** 15 Testreihen je Karte in der Mac-App und mit den exportierten Windows- und Linux-Spieldaten auf dem Mac. Jeder Durchlauf bestand 474 Prüfungen in der Lobby und 485 im Atrium. Zusätzlich je Karte 22 Tonprüfungen in der Quellfassung. Die bisherigen Prüfungen für Eingabe, Rückmeldung, Foto, Trümmer und Klang sind enthalten. Windows und Linux nativ, RTX 4090, physische Vibration und die 4K-Zielbildraten bleiben ungetestet. Beim Beenden nach Metal-Aufnahmen meldet Godot weiter sieben Texturressourcen. Auch die älteren offenen Punkte zu Gesichtern, Fingern, Stimmen und Deckungsverhalten bleiben bestehen.

**Film und Bildtafel.** Inszenierte Aufnahmen aus Godot 4.7.2 mit Ton, 1600 × 900 und 30 Bildern pro Sekunde. Die Kameras und Schadensereignisse sind vorgegeben. Die Lobby zeigt den Verlust der Wandplatte, ab 2,8 s das Atrium eine einzelne Tischlampe und ab 5 s die Aufhängung. Physik, Effekte und Ton berechnet das Spiel. Schnitt, Ortsangaben und kurze Tonblenden wurden nachträglich ergänzt. Die Bildtafel zeigt vier ausgewählte Filmframes.

**Lieferung.** 0.6.7 bleibt im eigenen Ordner spielbar. Die vier Archive enthalten Anleitung, Protokoll und [Quellen](CREDITS.md). Alle 583 Dateien unter `art/` stimmen mit 0.6.7 überein. Versionsnummer und Quellen-Prüfsumme der drei Spieldatenpakete sowie die lokale Signatur der Mac-App wurden geprüft.

## 0.6.7 · Donner wartet auf den zweiten Klick

### Neu

- Donner reagiert sofort auf den ersten Klick. Ein zweiter Klick erlaubt die schnelle Folge. Wer die Taste hält, löst den zweiten Schuss nach einer halben Sekunde aus.
- Die Blitze sind schmaler und eine kleine Dampfwolke zieht nach vorn. Nur Titan lässt aus der Hüfte zusätzlich etwas Dampf nach rechts entweichen.
- Donner, Kobalt und Titan rütteln bei jedem Schuss kurz an der Kamera. Zyklon schiebt stärker zurück und lässt das Bild bei gleichbleibender Blickrichtung kräftiger zittern.

### Ausprobieren

1. **Atrium, Freispiel, Mittelgang.** Mit 6 die linke Maustaste kurz drücken und nach etwa einer Drittelsekunde loslassen. Unten rechts bleibt 01 stehen. Mit einem weiteren Klick folgt der zweite Schuss. Nach dem Nachladen erst zweimal schnell klicken, dann beim nächsten Paar durchgehend halten. Den hörbaren Abstand auch mit V vergleichen.
2. **Lobby, vor der ersten Säule.** Abwechselnd 6 und 7 wählen. Bei Donner wackelt das Bild am stärksten. Bei Kobalt beruhigt es sich etwas früher. Der helle Blitz bleibt schmal. Auf 9 mit und ohne rechte Maustaste vergleichen. Beim Zielen verschwindet Titans seitliche Dampffahne.
3. **Lobby, freier Mittelgang.** Auf 0 wechseln, die Bewegungstasten loslassen und auf die Bodenfugen achten. Die Figur rutscht rückwärts. Unter Optionen den Kamerastoß probeweise auf null stellen. Der Schub bleibt erhalten.

### Rückblick

Von den letzten acht inhaltlichen Nachrichten sind drei im Wortlaut verfügbar. Fünf fehlen in diesem Verlauf. Für frühere Punkte dienen die bisherigen Einträge in diesem Protokoll. Die jüngste Vorgabe präzisiert die schnelle Folge bei Donner und ersetzt die bisherige Stärke des Schubs bei Zyklon.

| Wunsch | Umsetzung und Prüfung auf beiden Karten |
| --- | --- |
| Donner bei kurzem Halten nur einmal auslösen | Simulierte Maus in „feel“. Nach 300 ms losgelassen, eine Patrone übrig. Nach erneutem Druck sofortige Reaktion. |
| Zwei schnelle Klicks beibehalten | Ein früher zweiter Klick wird einmal vorgemerkt. „feel“ und „arsenal“ bestätigen den zweiten Schuss innerhalb von 156 ms und das automatische Nachladen. |
| Bei durchgehendem Druck 0,5 Sekunden warten | „feel“ prüft bei 90 Physikschritten je Sekunde nach 44 Schritten noch eine Patrone und nach 45 Schritten die leere Anzeige. Auch mit V vergehen 0,50 reale Sekunden. |
| Mündungsfeuer nach vorn und weniger breit | Die Projektion folgt dem Modell. Kürzerer Blitz in der Zielansicht. Godot-Einzelbilder der beiden Flinten, von Titan und Zyklon geprüft. „flight“ prüft die aktive Hand und den Ausgangspunkt. |
| Kleinere Dampfwolken und seitlich nur nach außen | „feel“ prüft bei allen 14 Einzel- und Paarvarianten Größe, Dauer, Richtung und beide Ansichten. Titan ist wegen der seitlichen Rippen die einzige Ausnahme mit zusätzlichem Dampf. Beim Zielen entfällt dieser. „arsenal“ prüft das Abklingen. |
| Zyklon schiebt stärker | Im festgelegten freien Lauf von 52 Physikschritten 0,80 m statt der in 0.6.5 gemessenen 0,40 m, ohne Kippen. Die Strecke hängt von Hindernissen und Eingaben ab. |
| Zyklon vibriert kräftiger | „arsenal“ misst die schnelle Bewegung in beide Richtungen. „feel“ prüft das Abklingen und den verbleibenden Schub bei abgeschaltetem Kamerastoß. |
| Donner und Kobalt verwackeln stärker | Zusätzliche kurze Drehung und seitlicher Bildversatz. „feel“ misst für den neuen Anteil zwischen beiden Ausschlägen etwa 4,2° bei Donner und 3,2° bei Kobalt. Vergleich im Atrium. |
| Schweres MG ebenfalls stärker | Titan erzeugt je Schuss ein kurzes Wackeln mit rund 1,8° zwischen den Extremen im Einzeltest. Wiederholte Impulse im Lobbyfilm. |
| Früherer Überblick und Modellwechsel | Die Tabelle in [der Spielanleitung](README.md) nennt Tasten, Werte und Unterschiede. „arsenal“ prüft die bisherigen Auswahlen, Aureus auf 3, Paarmodus und goldenen Abpraller. Komet behält die in 0.6.5 geprüfte offene Oberseite. Die Modell-Dateien sind unverändert. |
| Frühere Wünsche zu den Flinten, Kurier und Titan | „arsenal“ prüft die stärkere Donner, Klappbewegung, rote Patronen, Kurier-Durchbruch, Rückbewegung der Figur, Streifenwechsel und Titans Impuls und Steinbruch. Die Außenansicht bleibt vereinfacht. |
| Nova, Säulen, Zeitlupe und weitere ältere Wünsche | „arsenal“ prüft Wurfweite über 14 m, laufende Restzeit, Loslassen und einmalige Detonation. „core“ prüft die übernommenen Säulen und Abpraller aus 0.6.5.1. Die übrigen Reihen decken unter anderem Kontakt, Reaktionen, Trümmer und Fotomodus ab. Die Startkorrektur ist enthalten. Kein erneuter Starttest mit fünf Bildern pro Sekunde. |

**Prüfstand.** Je Karte 461 Prüfungen in 14 Reihen, zusätzlich 22 Tonprüfungen und fünf Gegneraufsätze ohne zusätzliche sichtbare Arme. Für den Klang und die Beleuchtung ist der gemeinsame Arbeitsstand von 0.6.6 enthalten. Die Mac-App und die Windows- und Linux-Spieldaten liefen auf dem Mac mit „feel“ und „arsenal“ auf beiden Karten. Die nativen Windows- und Linux-Programme, eine RTX 4090 und physische Vibration bleiben ungetestet. Das Ziel von 40 FPS bei starker Zerstörung, Gesichter, Finger, Stimmen und Deckungsverhalten sind weiter offen. Keine neue Leistungsmessung. Beim Beenden mit Metal meldet Godot weiter sieben Texturressourcen.

**Testfilm.** Inszenierte Godot-Aufnahmen in 1600 × 900 bei 60 Bildern pro Sekunde. Atrium mit Halten, zwei Klicks und Kobalt, ab etwa 5 s Lobby mit Titan und Zyklon. Schnitt und kurze Tonblenden. Die Eingaben und Standorte sind vorgegeben. Die Kamera und die Effekte kommen aus dem Spiel. Die schnelle Vibration ist im Film von der Bildrate abhängig.

**Lieferung.** 0.6.5 und 0.6.5.1 bleiben separat erhalten. Anleitung, Protokoll und [Quellen](CREDITS.md) liegen in allen vier Archiven. Die neuen Kamera- und Dampfeffekte verwenden keine externen Ergänzungen. Dateiabgleich der Archive, Signaturprüfung der Mac-App und Vergleich von Version und SHA-256 der Quellen in den drei Spieldatenpaketen.

## 0.6.6 · Schwerer Klang und Licht auf Stein

### Neu

- Zehn Modelle haben je vier eigene Stereoklänge. Ein kompletter Satz läuft in wechselnder Reihenfolge durch. Auch beim Übergang zum nächsten Satz gibt es keine direkte Wiederholung. Nova hat einen eigenen längeren Ausklang. Bei Wechsel und Nachladen sind drei neue Metallklänge zu hören.
- Die sechs räumlichen Gegnerklänge haben zwölf eigene Kanäle. Gleichzeitig fallende Trümmer können diese Klänge dort nicht mehr verdrängen. Die beiden Räume geben den Impuls unterschiedlich zurück. Der Hauptregler bleibt unverändert.
- Unter Jade fällt das Licht in der Lobby von der rechten Seite stärker auf die Pfeiler. Der Boden spiegelt direkt vor der Figur schwächer. Im Atrium trifft kühles Seitenlicht auf die Säulen unter dem warmen Ring. Weniger Dunst, schwächeres Umgebungslicht und eine neue Abstimmung der Leuchtflächen verändern die Tiefe.

### Ausprobieren

1. **Lobby, Freispiel, Jade, Hoch.** Einige Schritte in den Mittelgang gehen. Auf den Lift schauen und den Unterschied zwischen den Seiten der ersten Säulen vergleichen. Dann den Blick senken. Der Marmor bleibt nahe an der Figur durch die Spiegelung sichtbar.
2. **Lobby, Mittelgang.** Mit 1 viermal mit Abstand klicken. Den kurzen Anfang und den tiefen Ausklang anhören. Auf 6 wechseln und zweimal klicken. Beim Nachladen ist der Metallkontakt hörbar. Mit 9 kurz halten und abrupt loslassen. Zuletzt mit 8 den längeren Ausklang vergleichen.
3. **Atrium, unter dem Ring.** Dieselbe Folge wiederholen. Auf die breitere Raumantwort nach dem Loslassen achten. Mit N eine Welle rufen. Bei einer Drehung hört man die Gegner von wechselnden Seiten. Am linken Pfeiler sind die kühleren Lichtstreifen zu sehen.

### Rückblick

In diesem Verlauf liegt die aktuelle inhaltliche Nachricht vor. Für die letzten acht projektbezogenen Rückmeldungen waren zusätzlich sechs Originaltexte aus den beiden anderen Bruchlicht-Verläufen verfügbar. Die ausführliche Modellanfrage zu 0.6.5 war nur über das Protokoll rekonstruierbar. Die spätere Änderung zu Donner, Dampf und Kamera ist im parallelen Build 0.6.7 separat dokumentiert. Dessen neuere Vorgaben haben Vorrang.

| Wunsch | Änderung und Prüfung |
| --- | --- |
| Bessere Assets mit Vorrang für Ton | 34 neue und 16 ersetzte WAV-Dateien gegenüber dem Stand mit dem Patch 0.6.5.1. Die 45 Modelle, 25 Materialkarten und 63 Stimmen blieben gleich. Dateiabgleich mit dem Vorgänger und Prüfung der 50 WAV-Ressourcen in allen drei Exporten. [Quellen und Einzelzuordnung](CREDITS.md). |
| Schwerere, weniger spielzeughafte Klänge | Neu geschnittene Aufnahmen, tiefer Impuls, versetzte Reflexionen und eine eigene Raumspur. Hörvergleich mit 0.6.5 und Messung an der vollständigen Godot-Mischung beider Karten, siehe unten. Die Wirkung über verschiedene Lautsprecher bleibt subjektiv. |
| Mehr räumlicher Eindruck bei mehreren gleichzeitigen Geräuschen | 22 Audioprüfungen je Karte, darunter alle Varianten, eigene räumliche Kanäle, zwei Positionen, Überlappung, Hallwechsel und Spitzenbegrenzer. Die Hörprobe zeigt den Spieler im Freispiel. Die Gegnerkanäle wurden technisch geprüft. |
| Natürlichere Beleuchtung | Godot-Sichtprüfung aus derselben Kameraposition auf beiden Karten bei Jade, Hoch und 100 Prozent. Auf Schattenverlauf, Fensterlicht, Bodenreflexion und die Lesbarkeit des Aufzugs geachtet. „flight“ prüft die Lichtquellen und ihr Abschalten. Andere Stimmungen sind nicht vollständig durchgesehen. Der Raum bleibt stilisiert. |
| Unity, Unreal oder andere Engine und Aufwand | Skripte, Shader, Modelle und Testumfang gezählt und Herstellerangaben geprüft. Die Aufwandsschätzung steht unten. Kein Port, keine Installation und kein Leistungsvergleich mit einer Fremdengine. |
| Gelegentliche Abpraller, Winkel und Modellunterschiede | 0.6.5.1 übernommen. „core“ prüft die Abstände, Ausschlüsse, die beiden Zeitmodi und die eigene Regel für Aureus. „arsenal“ prüft den goldenen Abpraller. |
| Tiefere Schäden am Säulenkern, bisherige Platten erhalten | „core“ prüft in beiden Räumen die lokale Öffnung, drei anfängliche Plattenkontakte und den erhaltenen Halt. Der erste parallele Zwischenstand erreichte die Prüftiefe in der Lobby nicht. Die übernommene Fassung von 0.6.5.1 besteht alle 16 Prüfungen dieser Reihe je Karte. |
| Startfleck, Ursache und dauerhafte Entfernung | Der ausgelagerte Vorladebereich aus 0.6.4.1 blieb erhalten. Sichtprüfung auf beiden Karten ohne Muster im Bild. Kein neuer Langsamstart-Test. |
| Modellübersicht, Wechsel, Nachladen und Nova | Anleitung abgeglichen. „arsenal“ prüft 34 Punkte je Karte, darunter Auswahl, alte Profile, Nachladen und Restzeit. Die Paarvarianten verwenden die Klänge der Einzelmodelle. |
| Zwei schnelle Klicks, späterer zweiter Impuls beim Halten, schmalere Effekte, stärkerer Schub und Kamerabewegung | Diese spätere Rückmeldung ist in 0.6.6 noch offen. Die parallele Fassung 0.6.7 enthält die Ton- und Lichtarbeit sowie die Änderungen an Eingabe und Kamera. Die zugehörigen Prüfungen stehen dort. |
| Ältere Wünsche und Grenzen | „response“, „contact“, „echo“, „debris“, „ability“ und „studio“ prüfen unter anderem Reaktionen, Oberflächen, Trümmer, Zeitlupe und Fotomodus. Gesichter, Finger, weitere Stimmen, Deckungsverhalten und 40 FPS bei starker Zerstörung bleiben offen. |

**Inszenierter Vergleich aus Godot.** Auf der separaten Seite `Bruchlicht-066-Vergleich.html` wechseln A und B zwischen 0.6.5 und 0.6.6. Die Standbilder zeigen jeweils Bild 23. `captures/066/listen.gd` setzt im Freispiel Standort, Blick, Auswahl und Eingaben für zwölf Impulse mit Argos, Donner, Titan und Kurier. Die Oberfläche bleibt ausgeblendet. 1600 × 900, 30 Bilder/s, je 8,5 Sekunden, Regler 79 %. Die Seite spielt die unveränderten Stereospuren der vier Godot-Aufnahmen. Die eigene WAV-Datei enthält die beiden Lobby-Ausschnitte mit kurzen Blenden und einer Pause. Ab 8,35 Sekunden beginnt die neue Fassung. Keine nachträgliche Verstärkung. Der Vergleich beginnt beim letzten Stand vor der parallelen Arbeit an 0.6.5.1. Die Trümmergeräusche können sich deshalb ebenfalls unterscheiden.

| Godot-Mischung | 35–120 Hz in 0.6.5 | 35–120 Hz in 0.6.6 | Höchster Samplepegel alt / neu |
| --- | ---: | ---: | ---: |
| Lobby | −24,4 dBFS | −20,6 dBFS | −2,95 / −2,94 dBFS |
| Atrium | −24,6 dBFS | −20,3 dBFS | −2,95 / −2,95 dBFS |

Gemessen wurde der Effektivwert über beide Kanäle der gesamten 8,5 s nach einem Butterworth-Bandpass vierter Ordnung bei 48 kHz. Die Spitzenwerte beziehen sich auf das ungefilterte PCM-Signal. Die Messung gilt für diese Folge. Sie sagt wenig über die Wiedergabe sehr tiefer Frequenzen auf kleinen Lautsprechern aus.

**Enginewechsel.** 42 GDScript-Dateien mit 12.937 Zeilen einschließlich 2.746 Zeilen in `checks.gd`, 25 Shader und drei eingebundene Shader-Dateien. Die Hallen werden zur Laufzeit aufgebaut. Wiederverwendbar sind vor allem die GLB-Modelle, Materialkarten, Stimmen, Geräusche und die Entwurfsdaten. Raumaufbau, Zerfall, Physik, prozedurale Posen, Beleuchtung, Audiosteuerung, Oberfläche und Tests brauchen eine neue Integration.

Meine grobe Schätzung für eine erfahrene Vollzeitkraft mit Kenntnissen der Zielengine und ohne neue Inhalte liegt bei **3–5 Arbeitstagen** für einen reinen Lichtvergleich an einem Hallenausschnitt, **2–4 Wochen** für eine spielbare Teilstrecke und **12–24 Personenwochen** bis zum heutigen Umfang einschließlich beider Karten und Desktop-Exporte. Die Stufen sind insgesamt geschätzt und werden nicht addiert. Besonders unsicher sind Physik, Materialschäden und Optimierung auf drei Plattformen.

Für einen ersten Vergleich würde ich [Unreal mit Lumen](https://dev.epicgames.com/documentation/en-us/unreal-engine/lumen-global-illumination-and-reflections-in-unreal-engine) testen. Die indirekte Beleuchtung reagiert auf Änderungen am Raum. [Epic nennt für den Mac](https://dev.epicgames.com/documentation/en-us/unreal-engine/macos-development-requirements-for-unreal-engine) Software-Raytracing auf Apple Silicon und bezeichnet Hardware-Lumen ab M2 als experimentell. [Unity HDRP](https://docs.unity3d.com/Packages/com.unity.render-pipelines.high-definition@17.0/manual/Override-Screen-Space-GI.html) bietet auch indirektes Licht im Bildraum. Ein Wechsel allein wegen der Sounds lohnt sich derzeit nicht. Der sinnvolle Test wäre dieselbe Säule vor und nach einem Bruch bei gleicher Kamera, Auflösung und Bildzeit, einschließlich einer abschaltbaren Leuchte und der Bodenreflexion.

**Prüfstand und Lieferung.** Je Karte 431 Spiel- und 22 Audioprüfungen in der isolierten Quellfassung. Mac-App sowie Windows- und Linux-Spieldaten mit „core“ und „arsenal“ auf dem Mac geprüft. Die drei PCK-Dateien bestanden die Audioprüfungen in Godot 4.7.2. Versionsnummer, SHA-256 der Quellenangaben, Mac-Signatur und Inhalt der vier Archive geprüft. Die lokalen Pakete enthalten Anleitung, Protokoll und Quellen. 0.6.5 und 0.6.5.1 bleiben separat erhalten. Windows und Linux nativ, RTX 4090 und physische Vibration bleiben ungetestet. Keine neue FPS-Messung. Beim Beenden mit Metal meldet Godot weiterhin sieben Texturressourcen.

## 0.6.5.1 · Gelegentliche Abpraller und tiefere Säulenschäden

### Neu

- **Kurzer Richtungswechsel.** Bei flachem Kontakt auf festen Oberflächen entsteht nach jeweils fünf bis zehn passenden Kontakten ein Abpraller mit einem kurzen räumlichen Pfeifen und fünf Funken. Im normalen Tempo passiert alles sofort. In Zeitlupe setzt die Schliere am Kontaktpunkt neu an.
- **Beton bröselt früher.** Nach dem Öffnen einer Platte lösen sich an der getroffenen Stelle und den benachbarten Bruchkanten größere Stücke. Die erste Hälfte des freigelegten Kerns gibt leichter nach. Der Abgleich mit den Dreiecken der sichtbaren Bruchfläche erfasst auch schräg liegende Ränder.
- **Platten und Einsturz.** Die Platten folgen den gleichen Bruchregeln wie vorher. Die Säule verliert Halt durch tatsächlich fehlenden Beton im selben Höhenabschnitt. Die Schwelle für den Einsturz bleibt erhalten.

### Ausprobieren

1. **Freispiel, Lobby oder Atrium.** Auf dem spiegelnden Boden im Mittelgang auf einzelne kurze Funkenfächer und den hohen, abfallenden Ton achten. Mit V ist der Richtungswechsel sichtbar. Die Aureus behält die goldene Spur und ihren eigenen Klang.
2. **Rechte Säulenreihe.** Mit Komet auf 5 die Öffnung in einer Platte und das anschließende Ausbröseln des Kerns vergleichen. Nach dem Absetzen des Staubs mit P die Kamera lösen und seitlich in die Öffnung blicken. Die Rücktaste setzt den Raum zurück.

### Rückblick

| Letzte acht Rückmeldungen | Änderung und Prüfung |
| --- | --- |
| 1 · Gelegentliche flache Abpraller | „core“ ermittelte 1.336 Abpraller bei 10.000 geeigneten Testkontakten mit festem Zufallsstart. Die Abstände lagen bei fünf bis zehn. Getrennte Zähler für Spieler und Gegner. Glas, steile Kontakte, zurückgeworfene Objekte und Nebenteilchen eines Schusses verbrauchen keinen Zähler. Der normale und der verlangsamte Spielablauf wurden an echten Bodenflächen geprüft. |
| 1 · Kern schneller und tiefer beschädigen | Bei acht leicht versetzten Komet-Kontakten lösten sich in der Lobby 15 statt 2 Betonzellen, im Atrium 11 statt 4. In beiden Fällen blieb die Säule stehen. Die Messung läuft von der freiliegenden Kernfläche aus und zählt den Zwischenraum zur Steinplatte nicht mit. Details unten. |
| 1 · Bruch der Platten erhalten | Bei dem Vergleich entfielen in beiden Versionen auf beiden Karten dieselben drei Kontakte auf die Verkleidung. Schwellen und Bruchformen der Platten blieben unverändert. „smoke“ prüft den späteren Einsturz. |
| 2 · Abhängigkeit von Winkel, Zufall und Modell | Der flache Kontakt entscheidet über die Teilnahme. Die Abstände variieren. Die bestehende goldene Sonderregel bleibt unabhängig. „core“ und „arsenal“ prüfen beide Varianten und den Ausschluss von Folgeabprallern. Durchgehende Öffnungen haben Vorrang. |
| 3 und 4 · Bleibender Fleck und Ursache | Das getrennte Vorladen aus 0.6.4.1 ist enthalten. Die Godot-Aufnahmen zeigen die Halle ohne Muster an der Kamera. Der gesonderte langsame Starttest ist in 0.6.4.1 dokumentiert. |
| 5 · Menschen und Zombies | „response“ trennt die Effektpfade weiter. Keine neue Änderung an den Blutmengen. |
| 6 · Wandspuren, Trefferwolke und Körperreaktion | Die Prüfungen für Spuren, Wolken, begrenzte Gelenke und Landungen bleiben im Testpaket. |
| 7 · Zeitlupe und Licht | „flight“ prüft unter anderem die Startposition, das Tempo und die Lichtquellen. Die Schliere nach einem Abpraller erhält zusätzlich einen eigenen Test für Richtung und Länge. |
| 8 · Regelmäßige Builds, Herkunft und Rückblick | 0.6.5 bleibt separat spielbar. Die Anleitung, die [Quellen](CREDITS.md) und dieses Protokoll gehören zu allen vier Paketen. Einziger neuer Klang ist die eigene Synthese in tools/skim.py. |

**Tiefe an der Messlinie nach acht Kontakten**

| Karte | 0.6.5 | 0.6.5.1 | Verbleibende Zellen im am stärksten betroffenen Querschnitt |
| --- | ---: | ---: | ---: |
| Lobby | 15,5 % | 59,3 % | 83,7 % |
| Atrium | 62,7 % | 79,2 % | 72,0 % |

Die Tiefe beschreibt die lokale Öffnung an einem festen Messpunkt. Sie ist kein Anteil des insgesamt entfernten Volumens. Position, bereits vorhandene Schäden und Zellgrenzen beeinflussen das Ergebnis. Der Kern im Atrium ist schmaler. Die mechanischen Regeln sind Spielwerte.

**Aufnahmen aus Godot, inszeniert.** Der zwölfsekündige Film zeigt ab Beginn die Lobby und ab Sekunde sechs das Atrium. Für die Zeitlupen ist der nächste passende Kontakt als Abpraller vorgemerkt. Der Spielcode berechnet die Bewegung und die Effekte. Ab 2,7 und 8,7 Sekunden folgen die synchronen Vergleiche mit derselben Kamerafahrt und acht vorgegebenen Ereignissen, links 0.6.5 und rechts 0.6.5.1. Am alten Quellstand wurde nur der Aufnahmeablauf ergänzt. Der Ton stammt aus der neuen Fassung. Zuschnitt, Beschriftungen, Anordnung und kurze Tonblenden wurden nachträglich erstellt.

**Prüfstand und Grenzen.** 431 Prüfungen je Karte, davon 16 neu. Die Mac-App und die exportierten Datenpakete für Windows und Linux wurden auf dem Mac geprüft. Die Programme für Windows und Linux, die RTX 4090 und ein physischer Vibrationscontroller wurden nicht nativ getestet. Godot meldet beim Beenden mit Metal weiter sieben nicht freigegebene Texturressourcen. Der separate Patch basiert auf 0.6.5. Die parallelen Arbeiten an Raumklang und Beleuchtung für 0.6.6 sind darin nicht enthalten. Die neuen Spielregeln stehen auch im gemeinsamen Quellstand. Keine neue 4K-Messung. Die älteren Fragen zur Bildrate bei starker Zerstörung, Klangwirkung, Gesichtern, Händen, Stimmen und Bewegung bleiben offen.

## 0.6.5 · Zwei schnelle Schüsse und ein goldener Abpraller

### Neu

- Aureus belegt die 3 und lenkt einen Treffer an festen Flächen einmal um. Komet hat oben freie Sicht. Vektor und die separate Taste B entfallen.
- Donner hat jetzt zwei flache Läufe nebeneinander. Nach dem schnellen Doppelschuss klappt das Modell auf, wirft beide Hülsen aus, nimmt zwei rote Patronen auf und schließt. Donner und Kobalt hinterlassen größere Ausbrüche im Stein.
- Kurier öffnet einen Kanal durch die Säule und wirft Figuren zurück. Der leere Streifen springt hörbar heraus. Die Hand senkt fünf große Patronen von oben ins Modell. Titan trifft kräftiger. Zyklon schiebt die Spielfigur bei waagerechter Ausrichtung zurück.
- Die zehn Schussmodelle haben unterschiedliche Lichtblitze und Dampffahnen. Nova fliegt weiter und zeigt beim Halten die Restzeit.

### Ausprobieren

1. **Atrium, Freispiel, Mittelgang.** Mit 5 und rechter Maustaste durch die Öffnung auf den Aufzug sehen. Rechts vor der Säule mit der 6 zweimal schnell klicken oder kurz halten. Auf die roten Patronen und das Zuklappen achten. Mit 7 den Kamerastoß, die Bewegung der Hand und die Größe der Ausbrüche vergleichen.
2. **Lobby, erste freie Säule links.** Mit 8 quer auf die Mitte einer Steinplatte zielen. Nach dem Staub mit P von beiden Seiten in die Öffnung schauen. Beim fünften Schuss auf den hellen Ton und den hochspringenden Streifen achten. Mit 9 und 0 im Mittelgang die Rückwärtsbewegung an den Bodenfugen vergleichen.
3. **Lobby, Mittelgang.** 3 und V wählen und schräg auf eine intakte Bodenplatte blicken. Dem goldenen Richtungswechsel folgen. G kurz antippen und beim nächsten Wurf bis zur roten Restzeitanzeige halten. Beim zweiten Wurf fällt die Flugzeit kürzer aus.

### Rückblick

In diesem Verlauf sind zwei inhaltliche Nutzernachrichten und die Build-Vorgaben direkt verfügbar. Sechs weitere inhaltliche Nachrichten liegen hier nicht im Wortlaut vor. Die älteren Punkte sind aus den Einträgen zu 0.6.4.1 und 0.6.4 übernommen. Die neuen Wünsche ersetzen die frühere Waffenbelegung.

| Wunsch | Änderung und Prüfung |
| --- | --- |
| Überblick und Unterschiede | Die [Anleitung](README.md) nennt alle elf Modelle mit vier zusätzlichen Paaren, Spielwerten und Besonderheiten. Namen, Vorräte, Stärken und Tasten mit den Tabellen im Spielcode abgeglichen. |
| Vektor entfernen, Aureus auf 3 mit eigenem Merkmal | Die Tasten- und Profiltests prüfen die 17 früheren Auswahlwerte, 15 aktuelle Varianten und den Wechsel über 3. „arsenal“ zählt bei einem Bodenpfad genau einen Abpraller. Die goldene Spur ist in Zeitlupe sichtbar. |
| Komet ohne Platte | Oberseite neu exportiert. Sichtprüfung mit rechter Maustaste auf beiden Karten und Zentrierung beider Modellmarken im Test. |
| Donner flach und doppelläufig, schnell zweimal auslösen | Godot-Aufnahmen zeigen die nebeneinanderliegenden Läufe und den Wechsel. Intervall 0,145 s. Der Test bestätigt die zweite Aktion nach 14 Physikschritten und beide verbrauchten Einheiten. |
| Donner aufklappen, rot nachladen und schließen | 0,92 s in Normalzeit. Öffnung, Auswurf, sichtbare Ladehand, Einsetzen und voller Vorrat geprüft. Die Finger haben eine feste Pose. Kurze Überschneidungen sind möglich. |
| Mehr Wucht für beide Flinten, Donner vor Kobalt | Je zehn Kontakte mit Einzelstärke 8,4 bzw. 6,6 und Rückstoß 3,25 bzw. 2,65. Die ersten beiden Kontakte erzeugen die großen Brüche. Rangfolge geprüft, zweiteiligen Kobalt-Ausbruch gemessen und beide Abläufe in Godot angesehen. |
| Kurier auf 10, Durchbruch und Rückwurf | Bei einem inszenierten Quertreffer wurden in der Lobby 42 und im Atrium 30 Betonzellen entfernt. Die Physikabfrage kam anschließend durch die Öffnung, darüber blieb der Stein fest. Bei einem separaten freien Treffer bewegte sich der Brustkorb in 0,58 s um 7,34 m. Hindernisse und Pose ändern die Strecke. Der tiefe Schnitt ist auf den ersten quer durchquerten Pfeilerabschnitt begrenzt. |
| Kurier optisch überarbeiten, von oben laden, Auswurf | Eigenes Holz-Metall-Modell mit Fünferstreifen. Test und Sichtprüfung von Auswurf, Ladehand, fünf sichtbaren Patronen und Rückkehr in die Ausgangslage. Der Ablauf dauert 1,18 s. Beide neuen Nachladebewegungen gelten für die Egoansicht. Die Außenansicht hat eine vereinfachte feste Pose. |
| Titan über 4,5, stärkerer Rückstoß und Wirkung | 5,1 statt 2,85 und Rückstoß 1,34 statt 0,86. „arsenal“ prüft Kameraauslenkung, Bewegung des Physikkörpers und einen breiten Bruch in der Verkleidung. |
| Zyklon ohne Kippen, leichter Schub und sehr schnelles Zittern | Im Test 0,40 m rückwärts bei 52 Physikschritten, keine Neigung durch die Rückstoßfeder und wechselnde Kameraauslenkung. Das Zittern mit 32 Hz folgt dem Kamerastoßregler. Ein Film mit 30 Bildern pro Sekunde zeigt es nur eingeschränkt. |
| Modellabhängiges Feuer und Druckdampf | „flight“ prüft bei allen 14 Einzel- und Paarvarianten die aktive Hand, Licht, Dampfrichtung und Flugbeginn mit und ohne Zielansicht. „arsenal“ prüft das Abklingen und die Grenze von 36 gleichzeitigen Dampfwölkchen. Sichtprüfung an den Modellen im Film. |
| Nova weiter werfen und vorkochen | Der kurze Wurf überbrückte im Test mehr als 14 m. Beim Halten schrumpft die Restzeit von 1,65 Spielsekunden an. Loslassen, Restzeitübernahme, einmalige Detonation, automatische Freigabe kurz vor Ablauf und Wiederauffüllen geprüft. Die automatische Freigabe ist eine Spielentscheidung. Ein separater Test mit simulierter linker Maustaste bestätigte Halten, Loslassen und genau eine Detonation auf beiden Karten. |
| Frühere Wünsche und Startkorrektur | Den parallel erstellten Startfix aus 0.6.4.1 im Code abgeglichen und mit Metal bei fünf Bildern pro Sekunde einschließlich Neustart auf beiden Karten geprüft. Keine Vorschau im Kamerabild. „response“, „contact“, „ground“, „echo“, „debris“, „flight“, „ability“ und „studio“ prüfen die bisherigen Reaktionen, Spuren, Trümmer, Zeitlupe, Beleuchtung und den Fotomodus. Fünf Gegneraufsätze ohne zusätzliche sichtbare Arme. |

**Prüfstand.** Je Karte zwölf Reihen mit 415 erfolgreichen Prüfungen, darunter 34 in „arsenal“. Die signierte Mac-App sowie die Windows- und Linux-Spieldaten liefen jeweils mit „arsenal“ auf beiden Karten auf dem Mac. Die nativen Windows- und Linux-Programme, eine RTX 4090 und physische Vibration bleiben ungetestet. Die 40 FPS bei starker Zerstörung sind weiter offen. Keine neue Leistungsmessung. Beim Beenden mit Metal meldet Godot weiter sieben Texturressourcen. Auch die älteren Themen Gesichter, Fingerbewegungen, Stimmen und Deckungsverhalten bleiben offen.

**Lieferung.** 0.6.4 und 0.6.4.1 bleiben separat erhalten. Anleitung, Protokoll und [Quellen](CREDITS.md) gehören zu allen vier Paketen. Keine neuen fremden Inhalte. Die drei geänderten GLB-Dateien stammen aus dem eigenen Blender-Generator. Alle vier Archive wurden nach dem Packen dateiweise abgeglichen. In allen drei PCK-Dateien stimmen Version und SHA-256 der Quellen. Der erste Import einer frischen Quellkopie mit `--single-threaded-scene` endete in Godot 4.7.2 mit einem Threadfehler. Der erneute Import im Standardmodus und ein weiterer Erstimport in einem neuen Ordner liefen durch. Beide Kopien bestanden „arsenal“ auf beiden Karten.

**Inszenierter Testfilm aus Godot.** `captures/Bruchlicht-065.mp4` liegt außerhalb der Pakete. 15,17 s, 1600 × 900 und 30 Bilder pro Sekunde. Das Skript setzt Standort, Blick, Eingaben und eine letzte verbleibende Kurier-Einheit. Der Schnitt wechselt nach 5,1 s vom Atrium in die Lobby. Kurze Tonblenden wurden nachträglich gesetzt. Die Handbewegungen, Treffer, Brüche und Effekte kommen aus dem Spiel.

## 0.6.4.1 · Freie Sicht beim Start

### Neu

Der rote Fleck und die Punktreihe kamen von der Materialvorschau an der Kamera. Bei langsamem Start konnte eine Sekunde vor dem achten Bild vergehen. Dann löschte ein Timer das Objekt, dessen Code die Vorschau hätte aufräumen sollen. Die Vorschau selbst hing weiter an der Kamera. Meine erste Einschätzung, sie verschwinde immer nach acht Bildern, war falsch.

Die Vorbereitung der Effekte läuft jetzt einmal in einer eigenen 3D-Welt außerhalb des Spielbilds. Alle Muster einschließlich der Splitter gehören zu dieser Szene. Godot entfernt sie nach dem Rendern. Die Vorschau platziert keine Geometrie mehr vor der Spielkamera.

### Ausprobieren

1. Die alte Instanz schließen und die App aus 0.6.4.1 starten. Links oben im Menü die Version prüfen.
2. In der Lobby das Freispiel starten, auf die Bodenreflexion blicken und mit der Rücktaste neu starten. Der rote Fleck und die Punktreihe müssen von Anfang an fehlen.
3. Im Atrium wiederholen und ins Menü zurückkehren. Die echten Trefferwolken aus 0.6.4 bleiben im Spiel.

### Rückblick

Alle acht letzten Rückmeldungen liegen vor. Der Korrekturstand basiert auf dem ausgelieferten 0.6.4. Die parallel bearbeitete 0.6.5 bleibt separat.

| Rückmeldung | Stand und Prüfung |
| --- | --- |
| 1 · Der Fleck bleibt | Auf beiden Karten im alten Mac-Datenpaket bei fünf simulierten Bildern pro Sekunde nachgestellt. Noch in Bild 32 nach zwei Rundenstarts hing die Vorschau an der Kamera. Bei 0.6.4.1 waren am Start und an allen acht weiteren Messpunkten keine Muster vor der Kamera und keine Testwolke in der Spielwelt. Die separate Vorschau war ab dem dritten Bild entfernt. Beide Karten bei 5 und 60 Bildern pro Sekunde geprüft. |
| 2 · Was ist das beim Start? | Die Kamerakinder und der Effekt-Shader identifizieren die Materialproben. Mit 60 Bildern pro Sekunde verschwand die alte Vorschau in der Lobby rechtzeitig. Die Ursache war die voneinander unabhängige Zeit- und Bildzählung. |
| 3 · Menschen stärker bluten lassen, Zombies beibehalten | „response“ prüft den getrennten Effektpfad, die Tropfen und die unveränderte Reaktion der Kreaturen. Keine Änderung der Effektstärken. |
| 4 · Wandspuren, Wolke und präzisere Bewegung | „response“ prüft echte Oberflächen, den Ablauf der Wolke, Gelenkgrenzen, Kontaktseite und Landung. |
| 5 · Zeitlupe und Licht | Die „flight“-Prüfungen für den Startpunkt, das Tempo und die Beleuchtung bleiben enthalten. Keine weitere Abstimmung. |
| 6 · Build-Protokoll und Pakete | Eigene Versionsablage, Anleitung, Protokoll und Quellen für die drei Plattformen und das Godot-Projekt. Die vorherige App bleibt verfügbar. |
| 7 · Staub, Splitter und Trümmergeräusche | „debris“ prüft Ausstoß, Nachrieseln und Klanggruppen. Die neue Vorbereitung benutzt separate Splitterinstanzen. Der Klang ist unverändert. |
| 8 · Weiterarbeiten | Der Fehler wurde im bestehenden Spiel behoben und als eigener Patch mit Vergleich für beide Karten getestet. |

**Vergleich aus Godot, inszeniert.** Die Tafel zeigt denselben Bildausschnitt nach einem skriptgesteuerten Neustart in Bild 24, oben Lobby, unten Atrium. Links läuft das Mac-Datenpaket 0.6.4 und rechts 0.6.4.1. Die künstlich niedrige Bildfolge provoziert den Fehler. Zuschnitt, Beschriftung und Anordnung erfolgten nachträglich. Das Bild liegt separat beim Build.

**Prüfstand und Grenzen.** Getestet wurden die Mac-App und die exportierten Datenpakete in Godot 4.7.2 auf dem Mac. Die Windows- und Linux-Programme selbst, die RTX 4090 und physische Vibration bleiben ungetestet. In einzelnen schnellen Testfolgen meldete Jolt kurz eine volle Auftragswarteschlange. Beim Beenden meldete Metal wieder sieben Texturressourcen, bei einzelnen Durchläufen mit stummer Audioausgabe blieben zudem Audioreferenzen offen. Diese Meldungen sind separat vom Kamerafehler. Die längerfristigen Themen Bildrate bei starker Zerstörung, Hände, Gesichter, Stimmen und Klangwirkung bleiben offen.

## 0.6.4 · Deutlichere Blutspuren bei Menschen und präzisere Bewegung

### Neu

- **Mehr Blut bei Menschen auf „Stark“.** Ein dunkler Hauptfleck mit feinen Ausläufern und bis zu sieben zusätzlichen Spritzergruppen verteilt sich auf nahen Flächen. In der Lobby lagen einige vorstehende Steinplatten außerhalb der bisherigen Projektion. Jetzt erreicht der Fleck auch diese Flächen.
- **Kurze Blutwolke direkt am Kontakt.** Die Wolke dehnt sich in beide Richtungen aus und löst sich nach einem Sekundenbruchteil in Spielzeit auf. Einzelne Tropfen fliegen aus der Wolke und verblassen. Die letzten drei lokalen Spuren folgen der Figur. Zombies und die Größe der Bodenlachen bleiben wie in 0.6.3.
- **Weniger Gummieffekt.** Der getroffene Körperteil gibt die erste Bewegung vor. Die Größe von Brustkorb und Kopf bleibt konstant. Begrenzte Gelenke und weniger zufällige Drehung stabilisieren den Fall. Direkt vor einer Wand können die Füße seitlich wegrutschen.

### Ausprobieren

1. **Lobby, Freispiel, Optionen → Treffereffekte → Stark.** Mit N eine Welle starten. An der Seitenwand bei den Sitzreihen mit V verlangsamen. Bei einem Treffer vor der Wand mit P die Kamera lösen. Am Arm sollte die Wolke beginnen, dahinter auf den Steinplatten ein breiter Fleck mit kleineren Spritzern sichtbar sein.
2. **Atrium, rechte Säulenreihe.** Einen Kontakt vor dem Sockel aus seitlicher Perspektive betrachten. Nach dem Lösen der Zeitlupe die Landung und die bleibenden Spritzer auf der Säule prüfen. Im freien Mittelgang sollte keine Spur in der Luft hängen bleiben.
3. **Gegenprobe.** Unter „Dezent“ bleiben die menschlichen Blutspuren zurückhaltend. In der Horde bleiben die bisherigen Effekte der Zombies erhalten.

### Rückblick

Die letzten acht Rückmeldungen einschließlich der Build-Vorgaben wurden geprüft. Die jüngste Eingrenzung auf Menschen hat Vorrang.

| Wunsch | Änderung und Prüfung | Grenze |
| --- | --- | --- |
| 1 · Mehr Blut nur bei Menschen | „response“ trennt Menschen auf „Stark“ von Kreaturen und „Dezent“. Die ersten Wandkontakte im inszenierten Ablauf lösten in der Lobby 17 statt 9 und im Atrium 15 statt 9 Wandabdrücke aus. | Der Zähler umfasst überlappende Abdrücke. Der Bildvergleich zeigt die sichtbare Fläche. |
| 2 · Größere und mehr Wandflecken | Vier prozedurale Muster, eigene Flächenprüfung je Spritzergruppe. Die alte Projektion reichte 5,6 cm nach außen. Der Test schließt jetzt auch die 7,1 cm vorstehende Verkleidung ein. Nähe, offener Raum und Begrenzung auf echte Glasscheiben geprüft. | Der Hauptfleck wird auf die Oberfläche projiziert. Es gibt keine Flüssigkeitssimulation. |
| 2 · Blutverpuffung | Kurze räumliche Wolke mit 112 Tropfen je Gruppe. Geprüft sind Startposition, Richtung, Begrenzung an der Wand, Ablauf, Wiederverwendung und bleibende Bodenlachen. | Je nach Grafikstufe höchstens 4, 6, 9 oder 12 Wolken gleichzeitig. |
| 2 · Gezielte Reaktion statt weicher Verformung | „response“ prüft den betroffenen Knochen, Links und Rechts, konstante Größe, Gelenkgrenzen, zusammengefasste Kontakte und Ruheposition nach Wandkontakt. Drei Bewegungen im Film verglichen. | Auch „Dezent“ erhält die neue Bewegung. Bei dichtem Geröll und ungewöhnlichen Posen bleiben Überschneidungen möglich. |
| 3 · Flugbeginn, 40 Prozent mehr Tempo in Zeitlupe, Licht | 0.6.3 bleibt erhalten. 29 Prüfungen in „flight“ je Karte einschließlich Handwechsel, Tempo und Lichtausfall. | Keine weitere Lichtabstimmung in 0.6.4. |
| 4 · Testpakete, Rückblick, Quellen | 0.6.3 bleibt spielbar. Die Anleitung, dieses Protokoll und die [Quellen](CREDITS.md) gehören zu allen vier Paketen. Version und Quellen in den drei Spieldatenpaketen geprüft. | Die Vergleichsaufnahmen liegen separat. Keine neuen fremden Assets. |
| 5 · Referenz, Staub, Splitter und Trümmerklang | Die in 0.6.2 anhand der Aufnahme erstellten Effekte bleiben erhalten. „debris“ prüft Ausstoß, Nachrieseln und Landungen. Die Pakete enthalten 24 Klangvarianten. | Keine erneute Änderung des Tons oder der Steinpartikel. |
| 6 · Weiterarbeiten und regelmäßig testen | Beide Karten im selben Build aufgenommen und geprüft. | Der Vergleich ist inszeniert. |
| 7 · Mehr Druck im Klang | Die bisherige Mischung bleibt erhalten. Der Test prüft die Klangereignisse. | Die subjektive Wucht des Tons bleibt offen. |
| 8 · Rückgabe, Zeitlupe, Spuren, Geröll und Herkunft | „echo“ prüft die Verteilung und Stärke bei der Rückgabe, das Aktionstempo, die Spuren und die reversible Detailreduktion. „flight“ prüft den Flug. Die Lachen bleiben gleich groß. Die eigenen Muster und Shader sind dokumentiert. | Die zurückhaltende Effektstufe bleibt erhalten. |

**Ältere Punkte.** „contact“ und „ground“ prüfen unter anderem Kontaktzonen, Soforttreffer, Eckbruch und Bodenreaktionen. „ability“ und „studio“ prüfen das Sammeln, die Rückgabe und die freie Kamera. Die Kontrolle der sichtbaren Aufsätze bleibt wegen des früheren zusätzlichen Arms im Testablauf. Gesichter, Hände, Stimmen, Deckungsverhalten und die Leistung bei starker Zerstörung bleiben offene gestalterische oder technische Themen.

**Inszenierter Vergleich aus Godot.** 9,83 Sekunden, links 0.6.3 mit hinzugefügtem Aufnahmeablauf, rechts 0.6.4. Lobbywand ab Beginn, Atriumsäule ab 4,0 Sekunden und freier Raum ab 7,7 Sekunden. Das Skript setzt Figuren, Kamera, Zeitlupe und drei Kontakte an der animierten Silhouette. Die protokollierten Kontaktpunkte stimmen je Karte in beiden Fassungen überein. Bewegung, Wolken und Abdrücke entstehen im Spiel. Schnitt, Anordnung, Beschriftungen und kurze Blenden für den Ton aus 0.6.4 wurden nachträglich erstellt.

**Prüfstand.** Elf Reihen mit insgesamt 383 erfolgreichen Prüfungen pro Karte, davon 24 neu. Die Mac-App lief auf dem M4 Max. Die Windows- und Linux-Spieldaten liefen in Godot auf demselben Mac. Die nativen Windows- und Linux-Programme, eine RTX 4090 und physische Vibration wurden nicht getestet. Im 4K-Einsturztest mit 67 Prozent interner Auflösung lag der Mittelwert der Folgebilder bei 16,92 FPS. Bei der Kontrolle war eine zweite Spielinstanz aktiv. Die Messung erlaubt keinen isolierten Vergleich mit 0.6.3. Das Ziel von 40 FPS bleibt offen. Beim Beenden mit Metal meldet Godot weiter sieben nicht freigegebene Texturressourcen.

## 0.6.3 · Zeitlupe aus beiden Händen und Licht in der Halle

### Neu

- **Flugbeginn am Modell.** Bei Paaren wechseln Blitz und Flugbahn zwischen rechts und links. Die große Scheibe direkt vor der Kamera ist weg. Der kurze warme Lichtschein folgt der aktiven Hand.
- **40 Prozent schneller in Zeitlupe.** Das gilt für eigene, ankommende und zurückgeworfene Projektile während der Zeitlupe. Der Stillstand hält gefangene Projektile weiter fest. In Normalzeit bleiben Treffer sofort wirksam.
- **Licht mit mehr Tiefe.** In der Lobby fällt kühles Licht von den hohen Fenstern auf den grünen Marmor. Im Atrium setzt sich das warme Deckenlicht vom kühlen Licht der seitlichen Lamellen ab. Die Leuchtflächen werden zum Rand hin dunkler. Die Spiegelungen übernehmen die Änderungen.

### Ausprobieren

1. **Lobby, Freispiel, Jade.** Argos auswählen und nochmals 1 für den Paarmodus drücken. V halten und vor der rechten Säulenreihe einzelne Schüsse abgeben. Direkt beim Aufleuchten einmal links, einmal rechts auf den Beginn der Luftschliere achten. Mit P lässt sich der Flug anhalten.
2. **Nah an einer Säule.** Mit V ganz an den Stein treten und die Zielansicht und das Lehnen ausprobieren. Der Start bleibt auf der sichtbaren Seite. V loslassen und auf den unmittelbaren Kontakt ohne sichtbare Flugzeit achten.
3. **Atrium, Jade, Hoch oder Ultra.** Unter den goldenen Ringen seitlich auf den Boden und die geriffelten Lichtfelder rechts schauen. In der Lobby zum Aufzug blicken und die Abstufungen in den weißen Deckenfeldern und deren Spiegelbild vergleichen. Die zusätzlichen Lichtkegel sind auf Tempo und Balance deaktiviert.

### Rückblick

| Wunsch seit 0.6.2 | Umsetzung und Prüfung | Grenze |
| --- | --- | --- |
| Sichtbare Projektile sollen weiter vorne am Modell starten | 16 Ausrüstungsplätze mit sichtbarem Flug in beiden Ansichten, mit Lean und allen vorhandenen Paaren geprüft. Der Test vergleicht aktive Hand, Ursprung, Zielrichtung, Objektposition und beide Endpunkte der Schliere. Der Bildvergleich zeigt denselben Moment im Paarmodus. | Bei einer überlappenden Wand wird der Start zurückgenommen. Nova hat weiterhin eine eigene Wurfbewegung. Der Fotomodus zeigt ein separat animiertes Außenmodell. |
| Flug um 40 Prozent beschleunigen | Die Testreihe „flight“ prüft den zurückgelegten Weg für den eigenen Flug, ankommende Projektile, das Sammeln mit Y und die Rückgabe mit V. Der gleichzeitige Einstieg in die Zeitlupe erhält bereits im ersten Schritt das langsamere Welttempo. Der Test für die Annäherung an eine Figur misst den Zustand vor dem Kontakt entsprechend früher. | Der Faktor gilt für die Fluggeschwindigkeit. Durch den versetzten Start ändert sich auch die Weglänge. Die allgemeine Zeitlupe bleibt auf 6,33 Prozent. |
| Glaubwürdigere Beleuchtung | Vergleich aus gleichen Kamerapositionen in beiden Karten. Vier Qualitätsstufen in Jade und je ein Kontrollbild für Abendgold, Mondschein und Notlicht pro Karte. Automatisch geprüft, dass die beiden zusätzlichen Lichtquellen Schatten werfen, auf niedrigeren Stufen ausgehen und beim Verlust einer Leuchtfläche nur das zugehörige Licht erlischt. | Geformtes Licht mit Schattenkarten und volumetrischem Nebel auf Hoch und Ultra. Notlicht bleibt ohne die beiden zusätzlichen Quellen. Kein neuer Hardware-Raytracing- oder Pathtracing-Modus. |
| Testbare Versionen, Rückblick und Herkunft | 0.6.2 bleibt im Versionsordner. Die Lichtmasken und der kurze Blitz entstehen im Projekt. Die [Quellen](CREDITS.md) wurden ergänzt. In den drei exportierten Datenpaketen stimmen Version und Quellenprüfsumme. Die private Aufnahme ist ausgeschlossen. | Die Aufnahmen liegen separat im Projekt. |

**Abgleich mit den letzten acht Rückmeldungen**

1. Flugbeginn, Tempo und Licht sind oben getrennt aufgeführt.
2. Die Regeln für Testpakete, Rückblick und die Vergleichsbilder gelten weiter. Die vorige Version bleibt spielbar.
3. Die Referenzaufnahme, Partikel und Trümmerklänge wurden in 0.6.2 behandelt. Die Reihe „debris“ prüft Ausstoß, Bodenstaub, Nachrieseln, Klanggruppen und Grenzfälle weiter. Die Wucht des Tons bleibt eine Frage des Höreindrucks.
4. Die Bitte um Fortsetzung ist mit diesem gemeinsamen Paket und je einer Aufnahme beider Karten berücksichtigt.
5. Die frühere Kritik am dünnen Klang bleibt im Hörvergleich von 0.6.2 nachvollziehbar. Kein neuer Audiomix in 0.6.3. Die exportierten Pakete enthalten die 24 Varianten für Bruch und Landung.
6. Rückgabe mit einem zentralen Projektil, enger Gruppe und breitem Rest, zügigere Aktionen und Nachladen, dunklere Spuren und umkehrbare Vereinfachung verdeckter Steine bleiben in „echo“ geprüft. Die Quelle der Schliere folgt jetzt der Hand.
7. Sofortige Kontakte, kein vorzeitiges Ausweichen, mehrere Kontakte auf einem Weg, Körperzonen, Eckbruch, Oberflächen und Schritte bleiben in „contact“ und „ground“ abgedeckt. Das aktuelle Paket ändert keine Audioclips oder Körpermodelle.
8. Die Reihen „ability“ und „studio“ prüfen das Sammeln echter ankommender Objekte, die Rückgabe, die freie Kamera und die Rückkehr ins Spiel. Die Handhaltung des Felds bleibt erhalten. Der neue Lichtblitz wird beim Kopieren der Ausrüstung für die Außenfigur ausgelassen.

**Weiter offen.** Die ältere Rückmeldung zum zusätzlichen Arm bleibt Teil der Prüfung der sichtbaren Aufsätze. Die Bewegungen der Figuren, Gesichter, Hände und die natürliche Wirkung der Stimmen bleiben gestalterische Baustellen. Deckungsverhalten, Trefferreaktionen, begehbares Geröll und der Zusammenbruch der Säulen sind in diesem Paket unverändert. Die ältere Anforderung einer stabilen 4K-Bildrate bleibt offen.

**Aufnahmen aus Godot, inszeniert.** Der 20,4 Sekunden lange Testfilm beginnt mit der bisherigen Zeitlupe aus 0.6.2. Ab 2,4 Sekunden folgt 0.6.3 in der Lobby, ab 7,4 Sekunden die Fahrt über den Marmorboden und ab 11,4 Sekunden das Atrium. Die Vergleichstafel zeigt jeweils links 0.6.2 und rechts 0.6.3. Für die alte Fassung kam nur der Aufnahmeablauf hinzu. Perspektiven, Auslösezeitpunkte und Bewegung sind vorgegeben. Licht, Flug, Einschläge, Splitter und Ton entstehen im Spiel. Schnitt, Beschriftungen, Anordnung der Vergleichsbilder und kurze Tonblenden wurden nachträglich erstellt.

**Prüfstand.** Zehn Reihen mit 359 Prüfungen pro Karte in der Mac-App sowie mit den Windows- und Linux-Spieldaten in Godot auf demselben Mac. Auf dem M4 Max mit 4K-Ausgabe, Hoch und 67 Prozent interner Auflösung ergaben sich im Partikeltest während der Einschläge 62,43 FPS. Im separaten Einsturztest erreichten die Folgebilder im Mittel 44,31 FPS bei bis zu 70,24 ms pro Bild. Nativ waren es in dieser Phase 18,52 FPS. Beide Werte liegen unter dem letzten Lauf. Native Starts auf Windows und Linux, die RTX 4090 und ein physischer Vibrationscontroller sind ungetestet. Die Metal-Meldung über sieben Texturressourcen beim Beenden bleibt bestehen. [Messwerte und Befehle](README.md)

## 0.6.2 · Splitterflug und hörbares Geröll

### Neu

- **Am Stein** fliegt zuerst ein kurzer Fächer aus der Oberfläche. Helle Splitter und dunkle Schuppen taumeln quer durch den Gang. Die größere Staubwolke zieht langsamer hinterher.
- **Am Boden** prallen Platten und Beton dumpf auf und wirbeln bei starker Landung flach Staub auf. Kleinere Steine springen hörbar nach. Metall scheppert, Glas klirrt.
- **Im Raum** haben die Landungen 16 eigene Tonkanäle. 24 neue Mischungen decken den ersten Bruch, schwere Landungen, Steinchen, Geröllregen, Glas und Metall ab. [Quellen und Bearbeitung](CREDITS.md) stehen bei den Audiobeiträgen.

### Ausprobieren

1. **Lobby im Freispiel, rechte Säulenreihe.** Eine Kante schräg treffen, kurz warten und die gleiche Stelle mehrfach bearbeiten. Achte auf den zeitlichen Abstand zwischen dem Knacken oben, dem dumpfen Plattenaufprall und dem Nachrieseln.
2. **Zwischen zwei Säulen.** Mit V die Zeit verlangsamen, bei mehreren Einschlägen P drücken und mit der freien Kamera seitlich durch die Splitter gehen. Nach der Rückkehr V loslassen. Die Wolken verziehen sich, die Geröllhaufen bleiben bei „Spuren → Alle“.
3. **Glas am Lobbyeingang und an den Tischen im Atrium.** Eine Scheibe zerbrechen und kurz stillhalten. Auf die einzelnen Aufsetzer nach dem ersten Bruch achten. Mit Metall und dem Stein am Fuß der nummerierten Atriumsäule vergleichen.

### Rückblick

| Wunsch | Umsetzung und Prüfung | Grenze |
| --- | --- | --- |
| Video und Bildreferenz auswerten | Übersicht über die 127 Sekunden, dann Einzelbilder der Läufe bei 1:25–1:30 und 1:34–1:39. Um 1:26,5 setzt neben fliegenden Splittern eine neue, örtlich begrenzte Wolke ein. Überlagerung und seitliche Ausbreitung in beiden Karten per Godot-Aufnahme gegengeprüft. | Die Bildschirmaufnahme enthält keine Tonspur. Ausschließlich visuelle Referenz. |
| Viel mehr temporäre Partikel | Eigene räumliche Splittergeometrie mit verzögertem Ausstoß, Drehung, unterschiedlicher Reichweite und kurzen Bewegungsstreifen. Die Streifen verkürzen sich in Zeitlupe. Flug, Ausklang, Wiederverwendung und Grenzen automatisch geprüft. | Auf Hoch bis zu 512 zusätzliche Partikel pro vollem Fächer und 13 Fächer gleichzeitig. Überzählige alte Effekte werden wiederverwendet. |
| Viel Staub mit Wucht | Kurzer Staubring und gerichteter Kern bleiben erhalten. Neu sind ein zweites, an der Szenentiefe begrenztes Staubvolumen und eine flache Wolke nach schweren Landungen. Die Tests trennen Erstimpuls, Flug, Reststaub und bleibende Stücke. Die beiden vollständigen Aufnahmeläufe erzeugten 12 und 9 Bodenwolken. | Die Zusatzpartikel simulieren keine Einzelkollisionen. Zeitlich und räumlich nahe Einschläge teilen sich die äußere Wolke. |
| Kräftigeres Krachen, Klirren und Rumpeln | Zusätzlicher Anschlag am Stein, tiefer Impuls unter Platten und Beton, kurze Steintupfer, Geröllregen, Glas und Metall. 24 Dateien mit wechselnden Varianten geprüft. Den Ton der Landungen in der Lobby für die Pegelprüfung zusätzlich separat aufgezeichnet. | Die bestehenden Schussklänge aus 0.6.1 bleiben. Das subjektive Verhältnis an den eigenen Lautsprechern ist offen. |
| Kein lautloses Fallen | Kleine Stücke melden Kontakt mit dem Boden oder dem Haufen. Physikkörper melden Kontakt nach Geschwindigkeit und Stoß. Ein einzelner Teststein erzeugt genau eine Meldung und einen Klang. Ein Fall mit Beton, Glas und Metall löst getrennte Gruppen aus. | Sehr schwache Berührungen ruhender Körper lösen keinen Dauerton aus. Rein grafische Körner, Funken und Staub haben keine eigenen Kontaktklänge. |
| Trümmer sollen den Rest nicht überdecken | Bei 1.000 gleichzeitigen Kontakten in zwei Gruppen gehen alle 1.000 in zwei räumliche Klänge ein. Im vollständigen Lobbylauf flossen 8.034 gemeldete Kontakte in 149 Auslösungen, im Atrium 9.261 in 156. Abstand, Gewicht und gleichzeitiges Geschehen steuern den Pegel. | Keine Einzelstimme pro Stein. Sehr viele gleichzeitige Auslöser können lange Ausklänge verkürzen. |
| Regelmäßige Builds, Quellen und Testnotizen | Testpakete mit Anleitung, Protokoll und aktualisierten Nachweisen für die CC0-Aufnahmen. 0.6.1 bleibt im Versionsordner. Die private Aufnahme ist vom Export ausgeschlossen. | Filme liegen separat neben den Testpaketen im Projekt. |

**Abgleich mit den letzten acht Rückmeldungen**

1. Partikel, Referenz, Staub, wuchtige Kontakte und dezente Abstimmung sind oben einzeln behandelt.
2. Die Vorgaben zum Build-Ablauf und die Bitte um Fortsetzung sind berücksichtigt. Die neue Testreihe ergänzt die acht bisherigen Reihen. Kein Neustart des Projekts.
3. Zur früheren Kritik am Klang gibt es jetzt einen Vergleich mit demselben Kameraweg und denselben Auslösern. Die Pegel wurden im Spielmix gemessen. Keine nachträgliche Lautheitsangleichung.
4. Rückgabe, schnellere Aktionen und Nachladen in Zeitlupe, Schweife, stärkere dunkle Spuren und umkehrbare Vereinfachung verdeckter Steine bleiben im Test „echo“. Der Quellenabgleich steht in [CREDITS.md](CREDITS.md).
5. Die Tests „contact“ und „ground“ decken unmittelbare Treffer, knappe Fehlschüsse, Beinbereiche, Mehrfachkontakte, Eckbruch, abgestufte Reaktionen, Oberflächen und Schritte ab. Die bisherigen Korrekturen bleiben enthalten.
6. Das Feld sammelt echte ankommende Projektile bei weiterlaufenden Gegnern. Die neuere Verteilung bei der Rückgabe gilt. Die Reihen „ability“ und „studio“ prüfen die Kräfte und den Fotomodus. Handhaltung, Außenfigur und Darstellung im normalen Tempo bleiben erhalten.
7. Das korrigierte Armmodell blieb unverändert. Es gibt keinen neuen Modellimport. Der Test der Figuren und Aufsätze bleibt in der Projektprüfung.
8. Kobalt, getrennte Stimmen, Reaktionen, Deckung, verlangsamte Welt und begehbares Geröll bleiben im Bestand. Die Tests für Bewegungen, Gegner und Zerstörung laufen weiter. Die älteren Wünsche nach natürlicherer Animation, besserem Licht und stabiler 4K-Leistung bleiben Qualitätsziele. Es gibt in dieser Runde keine neuen Figuren, Animationen oder Strahlenberechnung.

**Inszenierte Aufnahmen aus Godot.** Der Testfilm beginnt in der Lobby. Ab 3,3 Sekunden folgt die Kamera der Spielfigur in Zeitlupe, ab 9,9 Sekunden ist Glas zu sehen, ab 12,7 Sekunden der Bruch an der Säule und ab Sekunde 16 das Atrium. Die Hörposition folgt der Filmkamera. Laufweg, Zeitlupe, Kamerafahrt und Oberflächentreffer sind vorgegeben. Geometrie, Bewegung der Bruchstücke und Aufprallklänge entstehen im Spiel. Der separate Vergleich zeigt Stein, Zeitlupe und Glas jeweils zuerst in 0.6.1 und dann in 0.6.2. Die alte Projektkopie erhielt nur den Aufnahmeablauf. Schnitte, Versionsschrift im Vergleich und kurze Tonblenden an den Schnitten kamen danach hinzu. Der fertige Testfilm erreicht −12,2 LUFS und −2,2 dBTP, der Vergleich −11,9 LUFS und −2,5 dBTP.

**Messungen und offene Punkte.** Neun Reihen mit 330 Prüfungen je Karte auf dem Mac und mit den Windows- und Linux-Spieldaten unter Godot auf demselben Mac. Auf dem M4 Max bei 4K-Ausgabe, Hoch und 67 Prozent interner Auflösung liefen die 100 Bilder mit Einschlägen bei durchschnittlich 68,16 FPS. Beim separaten Einsturztest erreichten die 100 Folgebilder 47,22 FPS und bis zu 71,02 ms pro Bild. Eine durchgehende Untergrenze von 40 FPS ist offen. Native Starts unter Windows und Linux, RTX 4090, physisches Gamepad und die bekannte Meldung über sieben Texturressourcen beim Beenden mit Metal bleiben offen. [Messwerte und Befehle](README.md)

## 0.6.1 · Druck im Klang und präzise Rückgabe

### Neu

- **Klang.** 15 neu gemischte Varianten. Die eigenen Schüsse haben reservierte Audiokanäle. Gleichzeitig ausgelöste Treffergeräusche werden gebündelt. Lautstärkeregler und Stummschaltung gelten weiterhin.
- **Stillstand.** Bei 100 gesammelten Kugeln fliegt eine in die Bildmitte, 20 in den engen Kreis und 79 in den breiten Fächer. Alle starten mit der Kraft einer einzelnen Adler.
- **Zeitlupe.** Die Hände bewegen sich mit 128 Prozent des Normaltempos. Die Welt bleibt bei 6,33 Prozent. Schlieren sitzen auf der Flugbahn.
- **Spuren.** Dunklere, dichtere Spritzer hinter dem Treffer, auch auf Glas und Boden. Die Lachen behalten ihre Größe.
- **Geröll.** Verdeckte kleine Steine haben weniger Dreiecke. Ihre Positionen bleiben gespeichert. Beim Freilegen erhalten sie die Detailgeometrie zurück.

### Ausprobieren

1. **Freispiel, Lobby.** Mit N eine Welle starten, Y halten, Blick drehen und Y loslassen. Für sichtbare Flugbahnen V vor der Freigabe gedrückt halten. Mit P die Perspektive wechseln und die Schweife von der Seite ansehen.
2. **Adler und Kobalt.** Mit 4 und 7 wechseln, V gedrückt halten und mit R nachladen. Auf die Folge der Aktionen und den Klang vor dem Raumhall achten. Ohne Zeitlupe erfolgen Treffer weiterhin sofort.
3. **Beide Karten.** Mit „Treffereffekte → Stark“ die Spuren an Glas, Säulen und auf dem Boden vergleichen. „Dezent“ behält die reduzierte Dichte.
4. **Spuren → Alle.** Im Freispiel Geröll anhäufen. Nach einem Einsturz die Abdeckung wieder aufbrechen. Die Form und die begehbare Höhe des Haufens sollen beim Wechsel der Detailstufe erhalten bleiben.

**Aufnahmen.** Der 22,7 Sekunden lange Film ist eine inszenierte Godot-Aufnahme. Kamera, Positionen, Eingaben und 20 anfliegende Projektile der letzten Szene sind vorgegeben. Die Simulation berechnet Fang, Rückgabe und Kollisionen. Der Film zeigt ab etwa Sekunde 12 den Schweif und ab Sekunde 15 das Feld. Die Hörprobe wechselt in jeder Szene von 0.6.0 zu 0.6.1. Die Aufnahmen zeigen zuerst Adler mit mehreren gleichzeitigen Reaktionen, ab 4,44 Sekunden Kobalt und ab 9,70 Sekunden Adler am Stein. Die Ausschnitte enthalten den tatsächlichen Spielmix ohne nachträgliche Lautheitsangleichung.

### Rückblick

| Wunsch | Änderung und Prüfung | Grenze |
| --- | --- | --- |
| Mehr Druck im Spielton | 15 neue Abmischungen mit kräftigerem Tiefenbereich, kurzem Anschlag und seitlichen Raumreflexionen. Eigene Kanäle, kurze Absenkung konkurrierender Geräusche und neue Spitzenbegrenzung. Frequenzbänder und Spitzen des tatsächlichen Spieltons verglichen. | Beim gleichzeitigen Auftreffen auf drei Figuren fällt die mittlere Gesamtenergie im ersten Viertel einer Sekunde geringer aus. Bei Kobalt steigt sie. Die subjektive Wirkung auf deinen Lautsprechern bleibt offen. |
| Genau eine in die Bildmitte, ein Fünftel nahe dran | Auf beiden Karten 100 Projektile eingefangen und die Schnittpunkte auf 38,4 Metern geprüft. Genau 1 / 20 / 79. Auch ein einzelnes Projektil nutzt den Punkt im Fadenkreuz. | Das zusätzliche Fünftel wird gerundet. Bei weniger als drei Kugeln bleibt keine weitere für den Innenkreis. Die Kugeln starten an ihren echten Positionen. Dazwischenliegende Hindernisse bleiben wirksam. |
| Einheitliche Stärke bei der Rückgabe | Alle 100 ursprünglichen Objekte nutzen den Einzelwert der Adler und deren Effekt auf Oberflächen. Gegnertyp und Ausgangswert spielen beim Loslassen keine Rolle. | Die bestehende Abnahme nach weiteren Kontakten gilt weiter. |
| Mehr Aktionen und schnelleres Nachladen in Zeitlupe | Drei Aktionen in Folge, vollständig nachgefüllter Vorrat innerhalb von 0,86 realen Sekunden und abgeschlossener Kobalt-Zyklus nach rund einer halben Sekunde geprüft. | Der für diesen Build gewählte Faktor 1,28 betrifft die Hände. Fortbewegung und Würfe laufen mit der Weltzeit. |
| Schweif folgt der Flugbahn | Der seitliche Versatz zwischen Kamera und Hand entfällt. Endpunkt und Achse geprüft, seitlicher Blick im Film. Verzerrung ist spiegelsymmetrisch. | Von vorn wird der Streifen schwächer, um die Sicht freizuhalten. |
| 500 Prozent mehr gerichtete Spritzer und dunklere Farbe | Sechs Gruppen je 96 Tropfen pro starkem Abdruck statt einer. Geteilter Texturspeicher begrenzt den Mehraufwand. Farbe von Spritzern, Nebel, Spuren und Lachen abgedunkelt. Glas, Boden, Wand und Lachen getestet. | Die Steigerung betrifft die gezeichnete Tropfenzahl. Die sichtbare Fläche hängt von Überlappungen und Ausschnitten ab. Die Größe der Lachen blieb unverändert. |
| Geröll erhalten und verdeckte Schichten vereinfachen | Bei 1.400 Steinen wechselten 547 auf vier Dreiecke. Die Prüfung kontrolliert Anzahl, Oberfläche, Lage, Höhe und Wiederherstellung nach Freilegung. Fliegende Splitter werden nach dem Absetzen in einem Durchgang aus der Bewegungsliste entfernt. | Die Abdeckung wird aus der Haufenhöhe und den Innenflächen liegender Säulenteile angenähert. Der Modus „Begrenzt“ und ein weggebrochener Boden behalten ihre bisherigen Regeln. |
| Externe Quellen nachführen | Pflicht zur Pflege und Paketprüfung in AGENTS.md ergänzt. [CREDITS.md](CREDITS.md) führt die verwendeten Dateigruppen und die Bearbeitung auf. | Keine neuen externen Quellen in diesem Build. |

**Abgleich mit den letzten acht Rückmeldungen**

- Fortsetzung des aktuellen Spielstands, Kritik am dünnen Klang und die Rückmeldung zu Rückgabe, Zeitlupe, Spuren und Geröll sind oben berücksichtigt.
- Sofortige Treffer, Reaktionen erst nach dem Vorbeiflug, Beinbereiche, begrenzte Rumpftrennung, Mehrfachkontakte, Eckbruch und untergrundabhängige Schritte aus 0.6.0 bleiben geprüft.
- Die tatsächlich eingefangenen Projektile, Handpose, laufende Gegnerwelle, Fotopause, Außenfigur und Darstellung nur während der Zeitlupe bleiben erhalten. Die neuere Vorgabe zur einzelnen mittigen Rückgabe ersetzt den vollständig offenen Fächer.
- Die Korrektur des zusätzlichen Arms bleibt erhalten. Der Modellbestand ist unverändert.
- Kobalt, verschiedene Reaktionen, Stimmen, Zeitlupenbewegung und begehbares Geröll bleiben erhalten. Die schnellere Bedienung in Zeitlupe und der neue Klang ersetzen die älteren Vorgaben.
- Steinmehl, Geröllhöhe, belastbare Säulenkerne, Bodenbruch, seitliche Reaktionen sowie die laufende Build-Dokumentation bleiben berücksichtigt. Die früheren Material-, Zielansichts- und Kippprüfungen sind weiter Teil der Testreihen.

### Messungen und offene Punkte

Bei 24.000 Steinen wechseln 12.388 auf die vereinfachte Geometrie. Die Zahl der Gerölldreiecke sinkt um 45,9 Prozent. Die Mediane aus drei statischen 4K-Messungen pro Stufe liegen bei 65,24 und 78,47 FPS. Der erste Lauf mit voller Geometrie war mit 88,15 FPS schneller als alle folgenden. Beim Aufschlag zweier Säulen ergibt sich kein entsprechender Gewinn. Mit 67 Prozent interner Auflösung sank der Mittelwert der letzten 100 Bilder im Vergleichslauf von 62,72 auf 53,18 FPS. Nativ waren es in 0.6.1 noch 28,88 FPS. [Alle Werte und Testbedingungen](README.md) liegen bei. Einzelne lange Bilder und die Meldung über sieben Texturressourcen beim Beenden mit Metal bleiben offen.

Acht Testreihen mit 304 Prüfungen pro Karte. Die Mac-App läuft nativ. Die Windows- und Linux-Spieldaten werden unter Godot auf dem Mac geprüft. Native Starts auf beiden Zielsystemen, RTX 4090 und physische Vibration bleiben offen. 0.6.0 bleibt im Versionsordner erhalten.

## 0.6.0 · Sofortige Treffer und hörbare Oberflächen

### Neu

- **Direkter Einschlag.** Im Normaltempo entscheidet die beim Auslösen sichtbare Pose. Nur in Zeitlupe und bei Stillstand gibt es eine Flugphase. Ein knapper Fehlschuss löst erst nach dem Vorbeiflug eine Reaktion aus.
- **Richtung und Gewicht.** Beine, Knie und Schuhe werden genauer erfasst. Der Rückstoß der Figuren folgt der getroffenen Seite. Bei Adler bleibt der Rumpf zusammen. Hintereinander stehende Figuren und die Oberfläche dahinter können von derselben Aktion getroffen werden.
- **Ecken brechen über beide Seiten.** Platte, angrenzende Verkleidung und Kern verlieren Material. Kurze Wege durch den Kantenbereich können dahinter weiterlaufen.
- **Spuren auf Stein und Glas.** Kurzer Nebel bewegt sich nach hinten. Spritzer haften an den verbliebenen Glasflächen. Lachen wachsen unter ruhig liegenden Figuren.
- **43 neue Tondateien.** Adler, Kobalt und Donner haben je drei Mischungen. Schritte wechseln zwischen Fliesen, losen Platten und Geröll. Neues Klirren und Bruchgeräusche ergänzen die Halle.

### Ausprobieren

1. **Freispiel in Lobby und Atrium.** Mit N eine Welle starten. Erst bei Normaltempo spielen, dann V halten und wieder loslassen. Im Normaltempo sollten Bewegung und Trefferanzeige unmittelbar einsetzen. Mit P lässt sich der Zustand während der Zeitlupe aus verschiedenen Blickwinkeln prüfen.
2. **Adler und Kobalt.** Mit 4 und 7 die Klänge und die Reaktionen vergleichen. Bei 4 bleiben Rumpf und Becken verbunden. Die Einstellung „Dezent“ hält alle Körperteile zusammen.
3. **Mittelgang.** Eine einzelne beschädigte Säulenecke mit P von der Seite betrachten. Der Bruch reicht über die angrenzende Fläche. Die Innenfuge zwischen zwei Platten bleibt eine normale Fuge.
4. **Eingangsbereich und Seitengang.** Auf freie Fliesen, eine gefallene Platte und über Schutt laufen. Die Schritte sollen hörbar wechseln. An der Glasabtrennung lassen sich neue und ältere Spuren nach einem weiteren Bruch prüfen.

**Testfilm und Hörprobe.** Der 15-sekündige Film ist in Godot inszeniert. Vorgaben sind die Kamerafahrten, Eingabezeitpunkte und drei ruhig platzierte Gegner. Ein Adler-Ereignis registrierte im selben Schritt drei Figuren und die Fläche dahinter. Danach folgen die Kamerafahrt um die Ecke, Kobalt und ein Zeitlupenvergleich. Der kurze Hörvergleich verwendet separat abgemischte Spielklänge. Zuerst Adler, dann ab Sekunde 5 Kobalt, jeweils einmal alt und zweimal neu. Ab Sekunde 9,7 folgen Fliesen, Platten, Geröll und zum Schluss Glas. Der Vergleich enthält keinen Spielraumhall der laufenden Engine. Die Hörwirkung auf dem Wiedergabegerät des Spielers bleibt zu beurteilen.

### Rückblick

| Wunsch | Änderung und Prüfung | Grenze |
| --- | --- | --- |
| Sofortige Treffer im Normaltempo | Eigene und gegnerische Pfade lösen direkt auf. Spieler, Gegenseite, Rückgabe und Wechsel aus laufender Zeitlupe getestet. | Die geworfene Nova bewegt sich weiterhin über die Zeit. |
| Kein Kopfausweichen im Anflug | Der Auslöser für einen Beinahetreffer liegt hinter der Figur. Getrennte Tests für den Anflug und für die Reaktion nach dem Fehlschuss. | Normale Lauf- und Deckungsbewegungen gehen in Zeitlupe weiter. |
| Übersehene Beine | Die Kleidung hat überlappende Querschnitte mit zusätzlichen Formen am Schuh. Knie beider Seiten, Oberschenkel, Schuh und ein direkter Beintreffer geprüft. Beide früheren Fehlversuche oberhalb der Schultern bleiben Fehlschüsse. | Die Formen nähern die sichtbare Geometrie an. |
| Mehr Gewicht und seitliche Reaktion | Etwas mehr Rückwärtsbewegung und seitlicher Anteil aus dem Kontaktpunkt. Die Bewegung beider Seiten wurde am Becken der jeweiligen Figur geprüft. | Physikkontakte und die vorherige Bewegung verändern die Landung. |
| Keine Rumpftrennung mit Adler | Die Art der Aktion wird getrennt von der Stärke ausgewertet. Adler an Rumpf und Bein geprüft. Zusätzlich Kobalt in zwei Entfernungen, Nova im Nahbereich und alle vier Figuren mit mehreren getrennten Gelenken. | Für die Spielabstimmung wurden vier Meter für Kobalt und Donner sowie 3,1 Meter für Nova gewählt. Feste Trennstellen. |
| Nebel, Spuren, Lachen und Fenster | Drei kurze Wolken pro stark dargestellter Reaktion, dünne Tropfen, projizierte Flecken und wachsende Lachen. Im Film und per Test geprüft. Glas nutzt die erhaltenen Dreiecke und verliert seine Spuren beim Entfernen. | Lachen sind animierte Projektionen. Nahezu zeitgleiche Kontakte werden zusammengefasst. |
| Hintereinander stehende Figuren | In beiden Zeitmodi werden nur die ersten Kontakte pro Figur gezählt. Argos erreicht im Test die dritte Figur mit abnehmender Wirkung. Bei Adler verliert auch der Pfeiler dahinter Material. | Gilt für Spieleraktionen und zurückgegebene Projektile. Gegner verletzen einander weiterhin nicht. |
| Etwa 20 cm an Kanten | 14 cm und 21 cm am Pfeiler verglichen. Zwei beschädigte Flächen, verlorene Kernzellen, intakte Tragfähigkeit und freie Öffnung nach dem Aufbau der neuen Kollision geprüft. | Maximal ein kurzer Durchgang pro Pfad. Vollständige Wände, Innenfugen, Türmetall und beliebige Gebäudeverbindungen sind davon ausgenommen. |
| Kostenlose Schuss- und Bruchgeräusche | Fünf Quellen, ausschließlich als CC0 ausgewiesene Dateien für diesen Build. Nachweise in [CREDITS.md](CREDITS.md). Variantenwechsel, Dateilängen, Pegel und Filmton kontrolliert. | Gestaltete Spielklänge aus mehreren Aufnahmen. Kein akustisches Abbild eines bestimmten realen Modells. |
| Schritte auf unterschiedlichen Untergründen | Fliesen, Steinauflage und Geröll separat mit Kollisionsform und Schutthöhe getestet. Sechs Varianten je Gruppe. | Die Abfrage erfolgt bei jedem Schritt nahe der Figur. Sehr kleine Splitter können unhörbar bleiben. |

**Abgleich mit den letzten acht Rückmeldungen**

- Aktuelles Feedback zu Zeitverhalten, Treffen, Reaktionen, Ecken und Klang siehe Tabelle.
- Die Stillstand-Hand, das Sammeln derselben Projektile, Weiterfeuern, Rückgabefächer, Fotomodus und Außenfigur aus 0.5.9 bleiben erhalten. Die Freigabe ohne V geschieht jetzt sofort. Die zugehörigen Prüfungen liefen erneut.
- Der frühere zusätzliche Arm bleibt durch die ausgeblendeten Ego-Anbauteile korrigiert. Das Modell wurde in dieser Version nicht neu erzeugt.
- Die Kobalt-Form, reine Trefferlaute, Hordenreaktionen, Deckungswechsel, Kurierklang, starke Zeitlupe, Schlieren und begehbare kleinere Trümmer bleiben erhalten. Flugzeit, Rumpftrennung und Klang folgen der jüngsten Rückmeldung.
- Steinmehl, wachsende Geröllhaufen, langsamer Verschleiß des Kerns, Schäden an Bodenplatten und die Build-Notizen bleiben erhalten. Die Zerstörungstests liefen erneut.
- Die Materialzuordnung am Aufzug und an Säulenköpfen bleibt erhalten. Die Materialprüfungen liefen auf beiden Karten.
- Texturursprung, 16 Zielansichten und Rückkehr nach Kamerastoß sind weiter geprüft.
- Geführtes Kippen und der schwere Aufprall der Säulen bleiben erhalten. Keine neue Abstimmung der Dauer.

### Testumfang

Sieben Testreihen je Karte mit 284 Prüfungen. Die Mac-App läuft nativ. Die Windows- und Linux-Spieldaten werden unter Godot auf dem Mac geprüft. Native Starts auf beiden Zielsystemen, RTX 4090, physischer Vibrationscontroller und eine durchgehende 4K-Untergrenze von 40 FPS bleiben offen. Beim Beenden mit Metal meldet Godot weiterhin sieben nicht freigegebene Texturressourcen. [Messwerte und Anleitung](README.md) liegen bei. 0.5.9 bleibt im Versionsordner erhalten.

## 0.5.9 · Der eingefrorene Augenblick

### Neu

- **Flugbahnen mit echtem Anflug.** Bei normalem Tempo siehst du die Einschläge. Flugkörper und Luftschlieren erscheinen nur während der Zeitlupe oder bei angehobenem Feld.
- **Die rechte Hand hält die Salve fest.** Die Handfläche zeigt nach vorn. Gegner feuern weiter. Das Feld fängt nur Projektile auf, die den Nahbereich erreichen. Bei der Freigabe fliegen sie von ihren einzelnen Positionen aus auseinander.
- **Fotomodus mit P.** Die Welt steht still. Du kannst um die Spielfigur, schwebende Projektile und Trümmer herumfliegen. Der Besucher hat einen geteilten Ledermantel, eine Brille und eine eigene Handpose.
- **Stärkere Körperreaktionen.** Ragdolls reagieren kräftiger, zusätzliche Spuren treffen Wände und Boden. Bei „Stark“ kann sich auch der Kopf lösen und weitere Körperteile können sich an derselben Figur trennen.

### Ausprobieren

1. **Freispiel · Lobby oder Atrium.** Geh in den freien Gang. Rufe mit N eine Welle. Vergleiche normale Geschwindigkeit mit V. Die Einschläge bleiben in beiden Fällen sichtbar.
2. **Stillstand.** Halte Y, sobald Gegner in Sicht sind. Beobachte den wachsenden Zähler und die unterschiedlichen Abstände der schwebenden Projektile. Ein Pfeiler oder Glas kann den Weg unterbrechen. Halte zusätzlich V, drehe die Blickrichtung und lasse Y los. Die Rückgabe verteilt sich über eine Fläche.
3. **Fotomodus.** Drücke im Sprung oder bei erhobener Hand P. Fliege mit WASD und Maus um die Figur. Q und E ändern die Höhe, das Mausrad den Bildwinkel. Umschalt beschleunigt, die rechte Maustaste erlaubt feine Bewegungen. Tab schaltet die Hinweise aus. Enter oder F12 speichert ein sauberes PNG. O öffnet den Ordner. P oder Esc setzt das Spiel aus der ursprünglichen Perspektive fort.
4. **Treffereffekte.** Vergleiche „Stark“ und „Dezent“ unter Optionen bei den menschlichen Gegnern und in der Horde. Beobachte die Unterschiede an einer nahen Wand und im freien Gang.

**Godot-Aufnahme mit Ton.** Der Testfilm dauert rund 13 Sekunden. Die Kamera, Startpositionen der vier Figuren und die Zeitpunkte für die Bedienung sind inszeniert. Alle sichtbaren Flugbahnen entstehen im laufenden Spiel. Ab Sekunde 1 sammeln sich Projektile, ab Sekunde 4 friert die Szene für den Kameraflug ein. Ab Sekunde 10 kehrt die Ansicht zurück und die Salve fächert sich in Zeitlupe auf. Das separate Foto wurde im Fotomodus ohne Bedienhinweise gespeichert.

### Rückblick

| Aktueller Wunsch | Umsetzung und Prüfung | Grenze |
| --- | --- | --- |
| Hand richtig ausrichten | Rechter Handschuh und Ärmel in Blender überarbeitet. Handrücken aus der Ego-Ansicht und offene Hand von vorn im Fotomodus gesichtet. | Feste Fingerpose. Die Armbewegung wird über das Skelett berechnet. |
| Ankommende Projektile einzeln stoppen | Der Flugweg schneidet eine Fangzone von etwa 1,1 bis 1,5 m um die Kamera. Im Test bleiben die zwölf ursprünglichen Objekte auf ihren Flugbahnen und ein verdecktes Projektil wird ausgeschlossen. | Projektile können außerhalb des Bildausschnitts stehen bleiben. Die räumliche Verteilung hängt vom Anflug ab. |
| Gegner sollen weiterfeuern | Eigener Zeitablauf für gegnerische Salven während Y. In regulären Wellen auf beiden Karten stiegen nach dem ersten Fang sowohl die Zahl der abgegebenen als auch die der aufgefangenen Projektile weiter. | Pausen und Deckung bleiben Teil des Verhaltens. |
| Breite Rückgabe in Blickrichtung | Kein Zielpunkt am Fadenkreuz. Objektidentität, neue Richtung, Winkelbreite und einmalige Rückgabe geprüft. Auch im Film zu sehen. | Hindernisse können einzelne Bahnen sofort beenden. |
| Keine Flugkörper oder Linien bei normaler Zeit | Darstellung nur für V, automatische Zeitlupe und Y. Direkt nach der Freigabe ohne V und nach der Rückkehr zur normalen Zeit geprüft. | Funken, Einschläge und Splitter bleiben sichtbar. |
| Welt einfrieren und mit freier Kamera erkunden | P, Bewegung, Mausblick und Rückkehr getestet. Uhr, Gegner, Projektile und ein fallender Physikkörper blieben unverändert. PNG gespeichert und gesichtet. | Die Kamera ist kollisionsfrei. Der Ordneraufruf auf anderen Betriebssystemen ist ungeprüft. |
| Eigene Spielfigur | Das animierte Besuchermodell aus der Spiegelung ist von außen sichtbar, die Ego-Modelle sind ausgeblendet. Mantel und Brille überarbeitet. | Bei extremen Posen kann der Stoff den Körper schneiden. Kein simulierter Stoff und keine Gesichtsmimik. |
| Mehr Wucht, Blutverteilung und weitere Trennstellen | Stärkere Bewegungsimpulse und zusätzliche Spuren entlang kurzer Flugbahnen. Abstände und Wand- und Bodentreffer geprüft. Bei allen vier Gegnermodellen je vier Trennungen einschließlich Kopf in derselben Physiksimulation getestet. Alle Gelenke bleiben bei „Dezent“ erhalten. | Feste Trennstellen und projizierte Spuren. Nahezu zeitgleiche Kontakte werden zu einer Reaktion zusammengefasst. |

**Abgleich mit den acht vorigen Nachrichten**

- Der zusätzliche Arm aus 0.5.7 bleibt ausgeblendet. Erneut an allen menschlichen Rollen geprüft.
- Aus 0.5.8 bleiben die kräftigere Kobalt, der Metallton, Deckungswechsel, die Reaktion auf einen Fehlschuss, die langsamere Bewegung und die begehbaren Trümmer erhalten. Die neuen Regeln für Flugbahnen, Hand und Trennungen ersetzen die alten. Die automatischen Prüfungen zu Bewegung, Ton und Deckung liefen erneut.
- Staubfächer, wachsende Haufen, tragender Betonkern, Bodenbruch, Treffereffekte und Build-Protokoll sind weiter enthalten. Die Tests für die Zerstörung liefen auf beiden Karten.
- Beton und Verkleidung an Aufzug und Säulenkopf behalten ihre Materialzuordnung. Die Tests für die früheren andersgrünen Flächen liefen erneut.
- Texturursprung, 16 zentrierte Ansichten und Kamerarückkehr wurden erneut geprüft.
- Das geführte Kippen der Säulen und der Aufprall bleiben erhalten. Keine neue Abstimmung der Fallzeit.
- Sieben beidhändige Posen, bewegter Griff und feste hohe Trümmer wurden erneut geprüft. Niedrige Kanten bleiben begehbar.
- Rückseiten, Aufzugsumfeld, Beton, Beleuchtung und Deckenschäden bleiben in den Prüfungen erfasst. Die Bewehrung hat weiterhin keine eigene Kollision.

### Testumfang

Sechs Testreihen je Karte mit insgesamt 247 Prüfungen. Die Mac-App läuft nativ. Windows- und Linux-Spieldaten werden unter Godot auf dem Mac geprüft. Native Starts auf Windows und Linux, die RTX 4090 und ein physischer Vibrationscontroller sind offen. [Anleitung und Messwerte](README.md) liegen bei. 0.5.8 bleibt im Versionsordner erhalten.

## 0.5.8 · Stillstand

### Neu

- **Die Hand hält eine Salve fest.** Y streckt die linke Hand aus. Ankommende Projektile schweben vor dir, während auf dem Stein grüne Zeichen flackern. Beim Loslassen zählt dein neuer Blickwinkel.
- **Zeitlupe mit sichtbaren Flugbahnen.** V verlangsamt auch den eigenen Sprung, die Laufbewegung und Aktionen auf 6,33 Prozent. Hinter den Projektilen verzieht sich das Bild.
- **Figuren reagieren auf die Situation.** Ein knapper Fehlschuss lässt sie zusammenzucken. Schmerzlaute gehören zu Treffern. Deckung, Seitenwechsel, Bewegungsrhythmus, Ragdolls und Spuren wurden überarbeitet.
- **Kobalt, Donner, Adler und Kurier.** Mehr Wucht für die beiden Streuvarianten, eine längere Kobalt mit Holzgriff, eine neue Chromform für Adler und ein kurzes metallisches Nachklingen für Kurier.
- **Über Geröll steigen.** Spieler und Gegner können niedrige Kanten überwinden. Die Kamera folgt den Höhenunterschieden weich.

### Ausprobieren

1. **Freispiel · Mittelgang.** Geh an den Eingangsrahmen vorbei. Rufe mit N eine Welle. Halte Y bei den ersten sichtbaren Flugbahnen. Drehe den Blick zur Seite und zurück. Die Gruppe schwebt weiter am selben Ort. Löse Y in einer neuen Blickrichtung. V hält die Flugzeit auch danach langsam. Die Tasten lassen sich unter Steuerung ändern.
2. **Lobby oder Atrium · Bewegung und Ton.** Springe mit V und Leertaste. Vergleiche einen leeren Gang mit einer Welle. Achte auf Ducken, Rufe, kurze Pausen in Deckung und den erneuten Vorstoß. Mit 7, 6 und 4 lassen sich die neuen Effekte vergleichen. Bei 8 erklingt der Metallton am Ende der Fünferanzeige.
3. **Horde und Menschen · Treffereffekte.** Vergleiche unter Optionen „Stark“ und „Dezent“. Achte auf die Reaktion an unterschiedlichen Körperstellen und den Unterschied zwischen einer nahen Wand und freiem Raum.
4. **Schuttfeld.** Über den flachen Rand eines Haufens laufen, dann an eine hohe Platte herangehen. Über der ersten Stufe hebt sich der Blick. Die hohe Kante erfordert je nach Höhe einen Sprung oder einen Umweg.

**Godot-Aufnahme mit Ton, 27,3 Sekunden.** Für diesen Film sind Kamera, Gegnerpositionen, 21 ankommende Projektile und Eingaben inszeniert. Das Feld sammelt sie ab Sekunde 2, der Blick schwenkt zur Seite. Ab Sekunde 7 folgen Freigabe und Luftschlieren. Ab Sekunde 10 sind Kobalt und der Plattenbruch zu sehen, ab 13 Adler, ab 15 Kurier, ab 17 die Horde und ab 20 die menschliche Gruppe. Das Standbild bei 2,9 Sekunden zeigt die schwebende Salve. Die separate Prüfung der normalen Gegnerwelle kommt ohne vorgegebene Flugbahnen aus.

### Rückblick

| Aktueller Wunsch | Umsetzung und Prüfung | Grenze |
| --- | --- | --- |
| Stärkere, längere Schrotflinte | Kobalt hat eine längere Silhouette, dunkles Metall, geripptes Holz und einen bewegten Griff. Kobalt und Donner haben mehr Wirkung, Kamerastoß und einen neuen Klang. Bewegung der Stützhand und Flug von zehn Teilprojektilen geprüft, Bruch im Film gesichtet. | Fünf der zehn Teilprojektile erzeugen sichtbare Schlieren. Die Wucht bleibt eine Geschmacksfrage. |
| Keine Schmerzschreie bei Fehlschüssen | Im Test löst ein Vorbeiflug Ducken ohne Schmerzaudio aus. Freie Flugbahn, echter Treffer, Warnruf bei Erschütterung und eigene Kreaturenstimmen separat geprüft. | Kommandos, Jagdrufe und Warnungen bleiben hörbar. |
| Weniger roboterhafte Menschen | Getrennte Blick- und Laufrichtung, wechselnde Schrittlänge, Körperneigung und Impulse je nach Körperstelle. Bewegungsablauf in der Aufnahme und im Deckungstest geprüft. | Prozedurale Bewegungen mit statischer Mimik und festen Fingerposen. |
| Trefferzonen, Rumpf und Gliedmaßen bei Menschen und Zombies | Fünf Arten der Trennung an jedem der vier Gegnermodelle getestet. Gelenkzahl und laufende Physik geprüft. Die Kreaturen reagieren am Rumpf stärker. | Maximal eine Trennung pro Figur an festen Stellen. Bei „Dezent“ bleibt die Figur zusammen. |
| Spuren an nahen Wänden und auf dem Boden | Größe und Abstand, nahe Wand und Boden geprüft. Zusätzliche Spritzer fächern sich auf, bei Kreaturen stärker. | Auf Oberflächen projizierte Spuren, keine Flüssigkeitssimulation. |
| Dreimal langsamere Zeitlupe, direkter Blick und Luftspuren | Lauf, Sprung, Spielzeit, Blickdrehung, sichtbarer Flug vor Kontakt und Kollision entlang der Flugbahn geprüft. Die Bildverzerrung ist ab Sekunde 7 gut sichtbar. | Die Schlieren nutzen das aktuelle Kamerabild. |
| Deckung, schnelle Paare und schwere Gegner | Sicht und beide Seiten der Deckung werden geprüft. Die bewegliche Rolle führt ein Paar, die schwere Rolle nutzt längere Salven. Wechsel nach Deckungsverlust sowie Bewegung, Rückzug und Wiederauftauchen getestet. | Die schwere Rolle erscheint in jeder dritten menschlichen Welle. Keine doppelte schwere Variante. |
| Chrommodell, kräftigerer Klang und metallisches Klingeln | Adler neu modelliert und vertont, Kurier hat zwei kurze metallische Impulse mit ausklingenden Obertönen. Sechs Stereoclips geladen und Einsatz im Film vorgesehen. | Eigenständige Spielmodelle und synthetische Klänge. Die Ähnlichkeit mit realen Vorbildern ist nicht vermessen. |
| Stillstand, Hand, Umschauen, Rückgabe und dezente Zeichen | Test mit zwölf freien und einem verdeckten Projektil, Blickwechsel, Streuung und einmaliger Freigabe. Zusätzlich je drei Projektile aus einer regulären Welle im freien Gang beider Karten gesammelt. Hand und Zeichen im Film gesichtet. | Das Feld erfasst herankommende gegnerische Projektile in freier Sicht bis 43 Spielmeter. Während des Haltens bleiben 1,4 Prozent Spieltempo nach dem ersten Fang. |
| Geröll bis Kniehöhe | Eine 32-cm-Platte wurde überquert, eine 72-cm-Kante hielt die Figur auf. Haufen und Wegfall der Unterlage separat geprüft. | 46 cm gelten pro Stufe bei freiem Platz. Form und Neigung der Landefläche beeinflussen das Ergebnis. |

**Abgleich mit den acht vorigen Nachrichten.** Die Beschreibungen und Grenzen aus 0.5.7 bleiben unten zum Vergleich erhalten.

| Thema aus dem Verlauf | In 0.5.8 nachgeprüft oder geändert |
| --- | --- |
| Steinmehl, Haufen, tragender Kern, Treffer, Aufprall und Berichte | Richtung der Staubfahnen, anwachsende Haufen, Verlust von 88 Prozent einer Betonschicht bei normalen Treffern und Schäden an benachbarten Bodenplatten geprüft. Neue Trefferreaktionen und dieser Bericht ergänzen 0.5.7. |
| Andersgrüne Blöcke neben Aufzug und Säulenkopf | Material und Licht des Betons sowie Trennung von Platten und Kern geprüft. Grünes Raumlicht bleibt sichtbar. |
| Verschobene Texturen und Zielansicht | Texturursprung, 16 zentrierte Ansichten und exemplarisch die Rückkehr der Kamera geprüft. |
| Langsamer Säulenfall | Ablauf bis zum Bodenkontakt erneut getestet. Das Kippen ist geführt. |
| Solide Trümmer und beidhändige Posen | Sieben Posen und bewegter Griff geprüft. Der jüngste Wunsch nach niedrigen begehbaren Kanten hat Vorrang. |
| Rückseiten, Aufzugsumfeld, Beton, Stahl, Lampen und Decke | Öffnungen, Bruch und herausgelöste Teile an ausgewählten Stellen geprüft. Bewehrung wird örtlich verformt und hat keine eigene Kollision. |
| Räumlicher Staub und bleibende Splitter | Lokale Staubvolumen, Rückstoß des Steinmehls, metallische Oberflächen und bleibende Ablagerungen geprüft. |
| Männerstimmen, Panik und schwere Säulen | Kommandos, Warnungen und Kreaturenstimmen getrennt geprüft. Im Zentrum bleibt die Konstruktion stabil. Der liegende Schaft ist weiter zerstörbar. Der neue Wunsch zu Fehlschüssen ersetzt die früheren Panikschreie bei Vorbeiflügen. |

### Testumfang

Je 230 Prüfungen in Lobby und Atrium bestanden pro Export. Die fünf Reihen decken Grundfunktionen, Reaktionen am Boden, Einsturz und Ton, Deckung und Bewegung sowie die neue Fähigkeit ab. Die Mac-App lief nativ, die Windows- und Linux-Spieldaten liefen mit Godot auf dem Mac. Native Starts auf Windows und Linux, RTX 4090 und physischer Vibrationscontroller sind offen. [Messwerte und technische Grenzen](README.md) sind in den Paketen enthalten.

### Nachprüfung zu 0.5.8 · Der dritte Arm

- **Neu im Vergleich zu 0.5.7** ist die ausgeblendete Stützhand der Ego-Ansicht an den Weltmodellen. Die beiden animierten Arme der Figur bleiben erhalten. Die Korrektur steckt bereits in 0.5.8.
- **Ausprobieren** lässt sich das im Freispiel mit N. Den dunkel gekleideten Gegner von vorn und schräg von der Seite ansehen. Unter seinen Händen darf kein zusätzlicher Ärmel herausragen.
- **Rückblick** auf den markierten Screenshot. Der Fehler ließ sich mit den archivierten Mac-Spieldaten von 0.5.7 in Lobby und Atrium bei drei von vier menschlichen Rollen nachstellen. Bei 0.5.8 war die Stützhand auf beiden Karten bei allen vier Rollen einschließlich der zweiten Modellkopie ausgeblendet. Die inszenierten Godot-Vergleichsbilder zeigen links 0.5.7 und rechts 0.5.8. Die älteren Punkte sind oben erfasst. Keine Änderung am Spielcode für diesen Vergleich.

## 0.5.7 · Geröll wächst, die Säule hält länger

### Neu

- **Steinmehl fächert sich auf.** Bei schrägen Treffern läuft eine Fahne zurück und eine zweite schräg nach außen. Der flache Staubring bleibt sichtbar.
- **Geröll bildet Haufen.** Weiteres Material rutscht zu den Rändern. Größere Haufen tragen Figuren. Die Unterlage passt sich an, wenn der Belag abplatzt oder der Boden wegbricht.
- **Der Kern trägt die Säule.** Abgeplatzte Verkleidung reicht für einen Einsturz nicht aus. Bei normalen Treffern müssen mindestens 88 Prozent einer einzelnen waagerechten Betonschicht fehlen.
- **Der Aufschlag zerlegt den Boden.** Unter der Säule bricht der Belag, dann splittern Nachbarplatten. Dem tiefen Schlag folgen Knacken, Scheppern und Staub. Das Spiel verteilt die Arbeit für die Bruchflächen auf mehrere Bilder.
- **Treffereffekte sind einstellbar.** Stärke und Abstand zu Wand und Boden bestimmen die Blutspuren. Bei „Stark“ kann sich pro menschlicher Figur höchstens ein Unterarm oder Unterschenkel lösen. „Dezent“ reduziert die Spuren und erhält alle Gelenke.

### Ausprobieren

1. **Lobby · Staub in Zeitlupe.** Freispiel starten, V halten und eine Steinplatte einmal frontal und einmal aus schräger Sicht treffen. Am Metall der Aufzugstür gibt es Funken und Dellen.
2. **Lobby und Atrium · Standfestigkeit und Geröll.** Unter Optionen die Spuren auf „Alle“ stellen. An einer Säule die Verkleidung über mehrere Höhen aufbrechen. Die Säule bleibt stehen, solange ihr Kern trägt. An den Haufen herangehen und die Steigung prüfen. Die Rücktaste setzt den Raum zurück.
3. **Freispiel · Bodenbruch.** Für einen kurzen Einsturztest Nova unmittelbar an einer Säule auslösen. Aus dem Seitengang auf den Boden achten. Unter der Staubwolke sollen aufgerissene Nachbarplatten, lose Stücke und ein weiter beschädigbarer Schaft zurückbleiben. Nova in der Hallenmitte lässt alle Säulen stehen.
4. **Freispiel · Figuren.** Mit N eine Welle rufen. Die Reaktionen nahe einer Wand und im freien Gang vergleichen. Unter Optionen „Treffereffekte“ wechseln. Bei „Dezent“ bleiben die Ragdolls zusammen.

**Aufnahme aus Godot.** Der Testfilm ist inszeniert. Kamera, einzelne Kontakte und der Zeitpunkt des Einsturzes sind vorgegeben. Er zeigt ab Sekunde 0 das Steinmehl, ab 3 den wachsenden Haufen, ab 10 die Figurenreaktion und ab 15 den Säulenfall. Das Standbild zeigt den Haufen bei 9,4 Sekunden. Im Film erreicht er rund 69 Zentimeter. Beim Aufschlag brechen fünf Platten direkt unter der Säule und zwölf weitere bekommen Randschäden. Der Film allein belegt keine Einsturzschwelle. Diese prüfen die automatischen Tests separat.

### Rückblick

Geprüft wurden der aktuelle Auftrag und die acht davorliegenden Nutzernachrichten. Die technische Prüfung bezieht sich auf Lobby und Atrium. Die neue Filmaufnahme zeigt die Lobby.

| Wunsch | Stand und Prüfung | Verbleibende Grenze |
| --- | --- | --- |
| Diagonaler Staub und Rückstoß des Steinmehls | Beide Richtungen und der flache Ausstoß sind im Test erfasst. Nahaufnahme in Zeitlupe gesichtet. | Die Flugrichtung ist ein gestalteter Effekt. |
| Geröll soll in die Höhe wachsen | Höhe, Gefälle, begehbare Oberfläche und Wegfall des Bodens geprüft. | Der Haufen nutzt ein Höhenraster. Die kleinsten Steine haben keine eigene Kollision. |
| Säulen halten mehr aus | Belastungsfolge mit leichten und starken Kontakten, verteilten Höhen und tatsächlichem Materialverlust getestet. | Die 88 Prozent sind ein Spielwert. Nova in unmittelbarer Nähe, Stützenverlust und Aufprall haben eigene Regeln. |
| Treffer an Menschen und Spuren auf Wand und Boden | Acht Blender-Varianten an beiden menschlichen Modellen geprüft. Abstand, Intensität, Gelenke und beide Einstellungen getestet. | Ein gelöstes Segment pro Figur, feste Trennstellen. Bei „Dezent“ bleiben kleine Blutspuren sichtbar. |
| Kräftiger Aufschlag mit Schäden in der Nähe | Schäden direkt unter der Säule, Randbrüche, erhaltene Löcher bei einem weiteren Treffer und der Klangablauf geprüft. | Die tragende Decke unter dem Belag wird getrennt berechnet. |
| Kurze Berichte pro Build und Bild | Arbeitsweise in AGENTS.md hinterlegt, erste Prüfliste hier. Die Pakete enthalten Anleitung und Protokoll. | Ältere Builds sind hier nur im Rahmen des Rückblicks erfasst. |
| Andersgrüne Blöcke neben dem Aufzug und an Säulenköpfen | Seit 0.5.6 bleiben Verkleidung und Kern getrennt. Material, Lichtzuordnung und Texturursprung an Aufzug und Trümmern geprüft. | Das grüne Hallenlicht färbt weiterhin auch Beton. An der Grenze früherer Löcher wird die Restform angenähert. |
| Verrutschte Textur oben, mittige Zielansicht und Rückkehr | Texturausschnitt nach dem Aufprall, je zwei Markierungen in 16 Ansichten und Rückkehr nach Kamerastoß geprüft. | Im Paarmodus sitzt das rechte Modell mittig. Nova hat keine Zielansicht. Die Rückkehr wird an einer Ansicht exemplarisch gemessen. |
| Langsamerer, schwerer Fall | Beschleunigtes Kippen mit geführter Drehung und anschließendem Aufprall im Film gesichtet. | Die Fallrichtung wird aus freien Bereichen gewählt. Keine vollständige Gebäudestatik. |
| Solide Trümmer, überarbeitete Hände, zweite Hand und Pumpbewegung | Große Trümmer blockieren Figuren. Sieben Posen mit zweiter Hand sowie die Griffbewegung bei Kobalt geprüft. Handschuhe und Ärmel stammen aus dem eigenen Blender-Modell. | Fingerposen sind fest. Kleine lose Splitter bleiben begehbar. |
| Platten von innen, Wände am Aufzug, Beton, Stahl, Lampen und Decke | Ausstattung aller massiven Wandfelder geprüft, schräge Rückseite und echte Öffnung am Aufzug getestet. Stäbe knicken lokal. Lampen beschädigen die Fläche dahinter. Deckenplatten lösen nachrieselndes Material und Staub aus. | Grobe Betonzellen, örtliche Verformung der Stäbe ohne eigene Kollision. Die Tests erfassen ausgewählte Blickwinkel. |
| Räumlicher Einsturzstaub und bleibende Splitter | Lokale Staubvolumen entlang der Falllinie, ausklingendes Steinmehl, Metall ohne Steinmehl und erhaltenes Geröll geprüft. | Die Wolke ist prozedural. Blickwinkel und Licht beeinflussen die Sicht. |
| Männerstimmen, Panik, schwere Säulen, bleibende Trümmer | 63 Sprach- und Kreaturenclips geladen. Männerstimmen laut Zuordnung und Quellen in CREDITS.md. Kommandos, Panik, getrennte Kreaturenrufe, zentrale Nova, fortgesetzte Schäden am liegenden Schaft und Einsturzklang geprüft. | Keine erneute Hörprobe jeder Einzeldatei. Die etwa zwanzigfache Gewichtung ist eine Spielregel für Bauteile. |
| Referenzbild der zerstörten Halle | Offener Kern, sichtbarer Stahl, dichte helle Geröllhaufen und freie Flächen auf dem spiegelnden Boden sind im Film zu sehen. | Die Nahaufnahme zeigt noch kantige Steine und eine regelmäßige Rasterung im Beton. Die Detailqualität der Filmvorlage bleibt offen. |

### Testumfang

Alle drei Exporte haben je 191 Prüfungen pro Karte ohne Fehler bestanden. Die genauen Messwerte und technischen Grenzen stehen in der [Spielanleitung](README.md). Die vier Testreihen je Karte decken Material, Spieler und Physik, Verhalten am Boden, Einsturz und Ton sowie Bewegung und Deckungswechsel ab. Auf dem Mac laufen die Mac-App und die exportierten Datenpakete für Windows und Linux. Native Starts unter Windows und Linux, die RTX 4090 und ein physischer Vibrationscontroller sind noch ungeprüft.
