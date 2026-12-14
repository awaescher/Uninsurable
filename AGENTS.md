# Lunacy Lobby

Diese Arbeitsweise gilt für jeden spielbaren Build und für jeden dazu gelieferten Bildvergleich oder Testfilm.

- Änderungen in sinnvollen Batches bündeln. Die nächste Version mit kurzer deutscher Überschrift und direktem Startlink ausliefern.
- Unter „Neu“ kurz benennen, was sich im Spiel wirklich geändert hat. Unter „Ausprobieren“ konkrete Orte, Aktionen und sichtbare oder hörbare Ergebnisse nennen.
- Unter „Rückblick“ alle Nutzerwünsche seit dem vorherigen Build einzeln prüfen. Für den Kontext auch die letzten acht Nutzernachrichten lesen, soweit verfügbar. Nicht verfügbare Nachrichten kenntlich machen. Auch ältere offene Wünsche weiterführen und bei widersprüchlichem Feedback dem jüngsten Wunsch folgen.
- Pro Wunsch angeben, was umgesetzt und wie es geprüft wurde. Teilumsetzung, ausgelassene Wünsche, technische Grenzen und ungetestete Plattformen offen nennen. Erledigung nur mit einem passenden Test oder einer nachvollziehbaren Sichtprüfung behaupten.
- Die kurzen Überschriften, Tests und offenen Punkte mit Versionsnummer in BUILDS.md ergänzen. Das Protokoll und die Spielanleitung in die Testpakete aufnehmen. Bei Bildern oder Filmen angeben, ob der Ablauf inszeniert wurde.
- Bei sichtbaren Änderungen Spielaufnahmen aus Godot verwenden. Alle Karten prüfen, die Version und den Inhalt der Pakete kontrollieren und die letzte spielbare Version erhalten.
- Für jeden Build CREDITS.md mit den tatsächlich verwendeten externen Assets abgleichen. Neue, geänderte und ersetzte Beiträge mit Originalquelle, Link, Urheber, Lizenz, Dateizuordnung und eigenen Bearbeitungen dokumentieren. Abweichende Einzellizenzen und erforderliche Namensnennungen berücksichtigen. Die aktuelle Datei in alle Pakete aufnehmen und nach dem Packen prüfen.

## Prinzipien für jede Karte

- Alle erreichbaren Bauteile sind zerstörbar. Verkleidung, tragender Kern, Boden, Decke, Leuchten, Einbauten und Zielbereich müssen auf direkte Treffer und den Verlust ihrer Befestigung reagieren. Keine unzerstörbare Kulisse im Spielbereich. Sichtbare Öffnungen und Kollision müssen übereinstimmen.
- Auf jeder Karte lassen leichte oder dünne Materialien wie Glas, Stoff, Papier, Pflanzen und dünne Holzplatten die Spielprojektile weiterfliegen. Jedes durchquerte Bauteil erhält seinen eigenen Schaden und passende Effekte. Keine feste Schichtzahl und kein Stärkeverlust durch solche Schichten. Die normale Reichweite und massive Hindernisse bleiben wirksam. Die Regel für beide Seiten, Normalzeit und Zeitlupe mit einer gemischten Folge und einem festen Abschluss prüfen. Durchlässigkeit für Projektile und Begehbarkeit getrennt behandeln.
- Schäden und Trümmer bleiben gemäß gewählter Detailstufe erhalten. Große Teile blockieren, niedrige Hindernisse sind übersteigbar. Strukturschäden bleiben lokal, bis tragende Teile versagen. Den Verlust des Aufzugs und den Absturz durch den Boden als mögliche Niederlagen erhalten.
- Jede Karte bekommt eine eigene Material- und Lichtstimmung und mindestens eine besondere Wechselwirkung. Beispiele sind die fallende Ringleuchte im Atrium, bröckelnder Naturstein und reaktives Wasser im Spa sowie splitternde Glaswände, Stofftrennwände und Bürogeräte in Folio. In Eden führen beschädigte Dachscheiben zu Regen und Pfützen. Die Glasbrücke, die gestuften Wege, die Galerie und die Neuberechnung der Regenhöhe bei Holzausfall mit `--smoke --winter --eden` prüfen. Im Archiv kippen Regale in Reihen, in Neon hängen Licht, Spiegelkugel und Anzeigen von ihren Halterungen ab. Bei Wasser sind einzelne Kontakte, Explosionen und fallende Trümmer getrennt zu testen. Das Abschalten einer Lampe muss ihre Lichteffekte mit abschalten.
- Menü, Kartenwechsel in beide Richtungen, Spielmodi, Start- und Zielorte, Gegnerwege, Zeitlupe, Fotomodus, Neustart, gespeicherte Optionen und den festen Start mit Lobby und einzelner Argos berücksichtigen. Neue Karten in die Testmatrix, Anleitung und Godot-Aufnahmen aufnehmen. Grenzen des jeweiligen Stands offen dokumentieren.
- Bei parallelen Arbeiten vor dem Export die jüngsten Projektstände und Quellpakete abgleichen, vorhandene Änderungen erhalten und gemeinsam prüfen.

- Ab 0.9.2 im Spa mit `--smoke --spa --thermal` Tiefe, alle acht Treppen, Bruch und Licht prüfen. Im Archiv Böden, Balken und Unterseiten auch im Streiflicht kontrollieren. Für den Leistungsvergleich vor, während und nach viel Zerstörung dieselbe Auflösung, Grafikstufe, Kamerafahrt und Trümmermenge verwenden. Messwerte je Plattform und verbleibende Spitzen festhalten.

- Für den Bildvergleich der Zeichenlisten in 0.9.3 mit `captures/093/vergleich.gd` denselben eingefrorenen Physikzustand verwenden. Schatten und sichtbare Bauteile auch nach Ausfall und Versetzen abgleichen. Zeichenaufrufe und Bildzeiten getrennt angeben.

- Ab 0.9.4 bei Änderungen am Bruch die Kollisionsdreiecke mit den sichtbaren Flächen vergleichen (`captures/094/parity.gd`). Bei Änderungen an den Zeichenlisten dieselbe Szene im Flug und im Ruhezustand mit und ohne Gruppierung prüfen. Für Leistungstests die Reihenfolge der Versionen wechseln und den langsamsten Abschnitt mit ausweisen.

- Ab 0.9.5 mit `captures/095/vergleich.gd` auch den dichten Staub vor einer Tiefenkante und die Schatten vereinfachter Formen kontrollieren. Die sichtbaren Originale in beiden Kameras erhalten. Für die geometrische Übereinstimmung der Kollision mit dem Vorgänger dient `captures/095/parity.gd`. Bei Änderungen an der Leistungsauswertung den Test mit gleich aufgelösten Windows-Protokollen und den Negativtest bei unterschiedlichen Auflösungen beibehalten.
