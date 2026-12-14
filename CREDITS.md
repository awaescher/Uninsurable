# Lunacy Lobby · Materialien und Quellen

## 0.9.6 · Projektstart

Die Spielinhalte in `art/` entsprechen dem Quellpaket 0.9.5. Die verkleinerten Bilder unter `docs/` sind eigene, inszenierte Godot-Aufnahmen. Logo und Grundriss stammen aus dem Projekt. Keine neuen externen Assets.

Die Lobby ist eine räumliche Interpretation der vom Nutzer bereitgestellten Filmstills und der verzerrten Planansicht. Maße, Lichtsetzung und Dynamik sind Näherungen. Die Referenzbilder sind nicht in den Spieldaten enthalten.

## Änderungen in 0.9.5

Keine neuen externen Assets. Alle 601 Dateien unter `art/` sind bytegleich mit dem Godot-Quellpaket 0.9.4. Der geänderte Shader `shaders/rolling_dust.gdshader` verwendet weiterhin das prozedurale Rauschfeld `art/pumice.tres`. Die vereinfachten Formen für Schatten werden direkt aus den Maßen der Spielgeometrie erzeugt.

## Änderungen in 0.9.4

Die Änderungen betreffen die Aufbereitung von Geometrie, Kollisionen und Zeichenlisten. Alle 601 Dateien unter `art/` und alle 106 Dateien unter `shaders/` sind bytegleich mit dem Godot-Quellpaket 0.9.3. Es gibt keine neuen externen Assets.

## Änderungen in 0.9.3

Die Gruppierung von Schatten, Beton, Platten und Zierleisten verwendet die bestehenden Geometrien und Materialien. Der Build enthält keine neuen externen Assets. Der Abgleich mit dem Godot-Quellpaket 0.9.2 ergab unveränderte Dateien in `art/`.

## Änderungen in 0.9.2

Die Eichenmaserung im Archiv, der Bruch der Natursteinsäulen, die Wasserspeier, die Kaustikmasken und die Lichtpfade sind eigene prozedurale Arbeiten. Eiche verwendet gefilterte Einzelkanäle der vorhandenen Textur mineral.png. Die Natursteinflächen verwenden unter anderem die vorhandenen Karten von concrete_wall_006. Es kamen keine externen Modelle, Bilder oder Tonaufnahmen hinzu.

## Herkunft der Assets

### 0.9.1 · Eden, die große Orangerie

Das vom Nutzer bereitgestellte Bild eines hellen Wintergartens diente als gestalterische Referenz. Weder Bildteile noch Daten einer anderen Spielkarte sind im Paket enthalten. Gewölbe, Galerien, Treppen, Uhr, Beschläge, Leinensegel und Pflanzen werden in `src/conservatory.gd` und `src/eden.gd` erzeugt. Die Wegverbindungen stehen in `src/garden_paths.gd`. Die neuen Shader `teak.gdshader` und `linen.gdshader` und die Änderungen an Blattwerk, Glas, Himmel und Intarsien sind eigene Arbeit. Für die Maserung kommen das vorhandene `art/mineral.png` und die unten ausgewiesene Poly-Haven-Aufnahme `art/pbr/concrete_wall_006_Diffuse.jpg` in gestreckten Koordinaten zum Einsatz. Alle 601 Einträge in `art/` einschließlich der Importbeschreibungen wurden mit dem Quellpaket 0.9.0 verglichen. Es gibt keine neuen Fremdassets.

### 0.9.0 · Eden, Archiv und Neon

Alle drei Räume sind eigene Entwürfe. Tragwerk, Einbauten und Bewegungen entstehen in `src/venue.gd`, `src/eden.gd`, `src/archive.gd` und `src/neon.gd` mit der vorhandenen Bruch- und Glaslogik. Die Pflanzengeometrie, Bücher, Regale, Lichtanlage und Flaschen werden im Projekt erzeugt. Die Räume verwenden die bereits unten nachgewiesenen Stein- und Metallmaterialien sowie `art/mineral.png`.

- Für Eden entstanden `canopy.gdshader`, `house_sky.gdshader`, `leaf.gdshader` und `downpour.gdshader`. Für das Archiv kamen `spines.gdshader`, `folio_leaf.gdshader` und `motes.gdshader` hinzu. In Neon arbeiten `neon_wall.gdshader`, `mirror_tiles.gdshader`, `disco.gdshader` und `stage_haze.gdshader`. Die Ergänzungen am gemeinsamen Boden liegen in `shaders/onyx.gdshader` und `shaders/terrace.gdshaderinc`.
- Die eigenen Monodateien `art/sound/rainhouse.wav`, `thunder.wav` und `pulse.wav` entstehen mit `tools/venues.py` aus Oszillatoren, Hüllkurven und gefiltertem Rauschen bei 32 kHz. Die 16 Sekunden lange Clubmusik ist eine Eigenkomposition. Im Archiv werden unter anderem die eigenen Papier- und Holzklänge aus Folio erneut verwendet.
- Keine neuen Fremdassets. Beim Vergleich mit dem Godot-Archiv 0.8.0 waren alle 595 bisherigen Dateien in `art/` bytegleich. Hinzu kamen die drei Tondateien und ihre Godot-Importbeschreibungen.

### 0.8.0 · Folio

Das Büro ist ein eigener, in Godot entworfener Schauplatz. Die zwei vom Nutzer bereitgestellten Spielbilder aus Max Payne 3 dienten als Referenz für Licht, Materialkontrast und Glasbruch. Weder die Bilder noch Modelle, Texturen, Sounds oder Kartendaten aus diesem Spiel sind enthalten.

- Raum, Möbel, Pflanzen, Schriftzug und Bruchstücke entstehen in `src/office.gd` und `src/glazing.gd`. Skyline, Bildschirme, Stoff und Ziergras verwenden die eigenen `shaders/folio_*.gdshader`. Für Holz, Teppich und Faserstruktur nutzen wir die vorhandene Textur `art/mineral.png`. Die vorhandenen Stein- und Metallmaterialien sind unten dokumentiert.
- Die neuen Monodateien `art/sound/folio.wav` (Papier), `felt.wav` (Faserriss) und `veneer.wav` (Holzbruch) wurden mit dem eigenen Generator `tools/folio.py` aus gefiltertem Rauschen und Schwingungen bei 48 kHz erzeugt. Es gibt keine neuen Fremdassets.

### 0.7.0 · Therma

Das Spa ist eine eigene, in Godot erzeugte Architektur nach zwei vom Nutzer bereitgestellten Stimmungsbildern. Die Bilder sind nicht im Spiel enthalten. Für die bröckelnden Kalksteinflächen und das Tonnengewölbe nutzen wir die vorhandenen Texturen aus [Concrete Wall 006](https://polyhaven.com/a/concrete_wall_006) von Poly Haven, [CC0](https://polyhaven.com/license/). Der Shader kombiniert `art/pbr/concrete_wall_006_{Diffuse,nor_gl,arm}.jpg` mit eigener Färbung, Fugen und Lichtmustern. Die vorhandene Textur `art/mineral.png` moduliert das Wasser. Die Quellen der weiteren wiederverwendeten Materialien stehen unten.

Neue Eigenentwicklungen sind `src/spa.gd`, `src/bath_water.gd`, die drei Shader `bath_*.gdshader` und `thermal.gdshaderinc`. Die drei Wasserklänge `art/sound/wade.wav`, `splash.wav` und `surge.wav` erzeugt `tools/water.py` aus gefiltertem Rauschen und kurzen Resonanzen. Es wurden keine fremden Tonaufnahmen ergänzt. Der Bytevergleich mit dem Quellpaket 0.6.8 ergab 583 unveränderte Dateien in `art/`. Hinzu kamen die drei WAV-Dateien und ihre drei Godot-Importbeschreibungen.

### 0.6.8 · Funken und fallende Ringleuchte

Eigene Änderungen an `shaders/arc.gdshader`, den Leuchten und ihrer Physik. Die neue Messinghalterung entsteht aus Geometrie im Spiel. Die Leuchtbögen verwenden vorhandene Materialien und die Bruchstücke die vorhandenen Glas- und Metallklänge. Der Bytevergleich mit dem Quellarchiv 0.6.7 ergab 583 unveränderte Dateien in `art/`, einschließlich Importbeschreibungen. Es kamen keine externen Inhalte hinzu.

### 0.6.7 · Donner, Dampf und Kamera

Eigene Änderungen an Eingabe, Kamerabewegung, `src/plume.gd` und `shaders/flare.gdshader`. Für den Dampf dienen weiterhin die eigene Rauschtextur `art/pumice.tres` und `shaders/vent.gdshader`. Keine neuen externen Quellen für diese Änderungen.

Abgleich der Inhalte in `art/` mit dem Quellpaket 0.6.5 per SHA-256. Die 45 Modelle, 25 Materialkarten, 63 Stimmen und die übrigen Grafikdateien stimmen überein. Unter den jetzt 154 Effekten sind die unten dokumentierten 34 neuen und 16 ersetzten Klänge von 0.6.6 sowie der eigene Zusatzklang von 0.6.5.1. Die 103 weiteren Effekte sind unverändert. Die Einzelangaben zu Stimmen und Materialien gelten weiterhin.

### 0.6.6 · Ton und Licht

Der Abgleich mit 0.6.5 umfasst auch den parallelen Patch 0.6.5.1. Zu den 119 Effekten von 0.6.5 kommen dessen eigener Klang `skim` und 34 weitere WAV-Dateien. 16 wurden ersetzt. Das ergibt 154 Effekte in 0.6.6. Die übrigen 103 Effekte von 0.6.5, 63 Sprachdateien, 25 Materialkarten und 45 Modelle sind unverändert. Alle Quelldateien der neuen Mischungen stammen aus den unten genannten CC0-Paketen. Es wurden weitere Ausschnitte aus bereits vorhandenen Archiven ausgewählt. Die abweichenden Lizenzen einzelner Stimmen gelten weiterhin.

**Schuss- und Raumklänge.** [The Free Firearm Sound Library](https://opengameart.org/node/21826) von **Ben Jaszczak, Brian Nelson, Kevin Heras und Matthew Nanney**, eingereicht von bart, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Die Kennungen stehen für Dateien in `Prepared SFX Library` mit der Endung `P.wav`. Die Reihenfolge entspricht den Dateinummern ab 0. Alle Ziele in `art/sound/` haben die Endung `.wav`. Die Raumspur stammt pro Variante aus der aufgeführten dritten Aufnahme.

| Ziel | Hauptaufnahme je Variante | Zweite Aufnahme | Raum je Variante |
| --- | --- | --- | --- |
| `argos0–3` | `A_42 D_32 H_21 C_28` | `E_25` | `D_24 B_16 I_17 W_24` |
| `wespe0–3` | `C_28 G_31 V_27 T_27` | `D_32` | `B_16 I_17 W_24 E_18` |
| `aureus0–3` | `F_47 L_23 R_35 A_42` | `N_30` | `I_17 W_24 E_18 D_24` |
| `adler0–3` | `B_24 M_21 U_14 D_32` | `W_29` | `W_24 E_18 D_24 B_16` |
| `komet0–3` | `I_22 E_25 G_31 L_23` | `B_24` | `E_18 D_24 B_16 I_17` |
| `donner0–3` | `O_17 N_26 K_22 O_21` | `M_26` | `D_24 B_16 I_17 W_24` |
| `storm0–3` | `N_30 K_22 O_21 N_26` | `L_17` | `B_16 I_17 W_24 E_18` |
| `kurier0–3` | `U_14 X_39 M_21 I_22` | `B_24` | `I_17 W_24 E_18 D_24` |
| `titan0–3` | `W_29 B_24 R_35 E_25` | `N_26` | `W_24 E_18 D_24 B_16` |
| `zyklon0–3` | `P_30 H_21 C_28 G_31` | `O_17` | `E_18 D_24 B_16 I_17` |
| `report0–5` | `D_24 B_16 I_17 W_24 E_18 L_17` | `K_22` | `D_24 B_16 I_17 W_24 E_18 D_24` |
| `nova` | `M_26` | `W_29` | `B_16` |

Eigene Bearbeitung mit [tools/reports.py](tools/reports.py). Die 96-kHz-Ausschnitte wurden geschnitten, in der Tonhöhe verändert, in Frequenzbereiche geteilt und neu gemischt. Hinzu kommen selbst berechnete tiefe Impulse, kurze seitliche Reflexionen, Faltungshall und Sättigung. Ausgabe als 16-Bit-PCM bei 48 kHz. `report0–5` sind jetzt Mono für die räumlich positionierten Gegner. Sie ersetzen die alten, mit dem Spieler geteilten Stereomischungen. `adler0–2`, `storm0–2` (Kobalt), `donner0–2` und das früher rein synthetische `nova.wav` wurden ebenfalls ersetzt. Die übrigen Einträge der Tabelle sind neue Stereo-Dateien. Der zusätzliche Hall entsteht im Spiel.

**Wechsel und Nachladen.** `art/sound/handle0.wav`, `handle1.wav` und `handle2.wav` kombinieren jeweils einen Ausschnitt aus `ShotgunSounds/Rack.mp3` von **zer0_sol** aus [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects) mit `bfh1_metal_hit_01.ogg`, `02.ogg` bzw. `03.ogg` von **rubberduck** aus [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx). Beide Beiträge stehen unter [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Eigene Schnitte, Tonhöhen, Filter, Hüllkurven und versetztes Mischen in [tools/foley.py](tools/foley.py). Die Töne lösen an diesen Stellen die synthetischen Klänge `switch` und `clatter` ab. Deren Dateien bleiben für andere Ereignisse erhalten.

**Bilder.** Eigene Lichtsetzung und geänderte Bodenreflexion in `src/hall.gd`, `src/game.gd` und `shaders/onyx.gdshader`. Unveränderte Farb-, Normalen-, Höhen- und Rauheitskarten `art/pbr/Marble002_4K-JPG_*` von **ambientCG**, [Marble 002](https://ambientcg.com/view?id=Marble002), [CC0](https://docs.ambientcg.com/license/). Der Shader ändert die Marmortönung und gewichtet die Spiegelung nach Blickwinkel und Oberflächenstruktur. Die inszenierten Aufnahmen für den Vergleich stammen aus Godot. Die Tonbeispiele aus 0.6.5 verwenden die unten für 0.6.0 und 0.6.1 genannten Aufnahmen.

**0.6.5.1.** Für den kurzen räumlichen Klang bei einem Abpraller erzeugt [tools/skim.py](tools/skim.py) die Datei `art/sound/skim.wav` aus Rauschen und Sinustönen. Eigene Synthese ohne Aufnahmen oder fremde Samples. Splitter, Funken, Betonoberflächen und Zeitlupenschlieren stammen aus dem vorhandenen Projekt. Keine neuen fremden Assets.

**0.6.5.** Abgleich mit dem Quellpaket von 0.6.4. Die 25 PBR-Karten, 119 Klangdateien und 63 Stimmen blieben unverändert. Keine neuen fremden Assets. Die Zuordnungen und Einzelbedingungen unten gelten weiter, einschließlich der CC-BY-Nennungen bei den Stimmen.

- Eigene Neumodellierung von Donner und Kurier einschließlich Ladehand, roten Einsätzen und Fünferstreifen in [tools/props.py](tools/props.py) und [tools/hands.py](tools/hands.py) für `art/arc3.glb` und `art/arc10.glb`. Komet erhielt in [tools/models.py](tools/models.py) eine offene Oberseite für `art/arc4.glb`. Die bisherigen Vektor-Dateien `arc1.glb` und `arc1_left.glb` entfallen. Aureus verwendet weiter `arc5.glb` und `arc5_left.glb`. Keine Modelle oder Animationen aus anderen Spielen übernommen.
- Die neuen Oberflächen und Effekte in `shaders/rosewood.gdshader`, `vent.gdshader`, `flare.gdshader` und `wake.gdshader` verwenden eigene Berechnungen, `art/mineral.png` und `art/pumice.tres`. Auf den neuen Modellen dienen wie bisher [Metal Plate 03](https://polyhaven.com/a/metal_plate_03) und [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) von Poly Haven unter [CC0](https://polyhaven.com/license/) als Materialkarten. Die Shader kombinieren die Dateien `art/pbr/metal_plate_03_*` und `art/pbr/fabric_leather_01_*` mit der eigenen Farbgebung.
- Die neuen Abläufe in `src/prop_motion.gd` mischen die bestehenden Klänge mit geänderter Tonhöhe und Lautstärke. `art/sound/slide.wav` basiert auf [Rack.mp3 von zer0_sol](https://opengameart.org/content/shotgun-reload-sound-effects) unter [CC0](https://creativecommons.org/publicdomain/zero/1.0/). `clatter.wav`, `switch.wav` und `ring_out.wav` sind projektinterne Syntheseklänge.

Für 0.6.4 kamen keine externen Assets hinzu. Die vier neuen Spritzmuster erzeugt `src/response.gd` im Spiel. Die räumliche Blutwolke und die einzelnen Tropfen verwenden eigene Shader in `shaders/contact_mist.gdshader` und `shaders/contact_drops.gdshader` sowie das bereits vorhandene Rauschfeld `art/pumice.tres`. Die lokalen Spuren auf den Figuren sind Teil von `shaders/skin.gdshader`.

Für 0.6.3 kamen keine externen Dateien hinzu. Die Lichtmasken für Fenster und Leuchtflächen entstehen in `src/hall.gd`. Der kurze Lichtblitz in `shaders/flare.gdshader` wird prozedural erzeugt. Die Modellpositionen in `src/player.gd` beziehen sich auf die bestehenden eigenen GLB-Dateien.

Die Figuren, Ausrüstung und Skelette entstehen aus den Geometrie- und Gewichtungsfunktionen in `tools/rig.py` und `tools/models.py`. Keine externe Figur und kein zugekaufter Bewegungsclip werden im Spiel geladen. Ein verworfener Zwischenstand basierte auf Figuren von Mint. Die neuen Figuren wurden ohne diese Meshes aufgebaut. Die früheren Schritte, Raumgeräusche, Effekte und die beiden Musikschleifen stammen aus `tools/forge.py`. Die zusätzlichen Kontakt-, Bruch-, Licht- und Impulsklänge werden mit NumPy in `tools/contacts.py` synthetisiert. Die dunkelgrüne Lobbybeleuchtung orientiert sich auch am [Kamerabericht der ASC](https://theasc.com/article/flashback-the-matrix-cinematography/).

Für 0.5.8 entstanden die geöffnete Hand, Kobalt und Adler in `tools/field.py` und die vier Gruppen mit je fünf zusätzlichen Körpervarianten in `tools/rig.py`. Als Anregung für die überlagerten Bewegungen diente der [GDC-Vortrag über prozedurale Posen](https://gdcvault.com/play/1022984/IK-Rig-Procedural-Pose). Alle Posen werden im Spiel berechnet. Die sechs Stereo-Effekte für Adler, Kobalt und Donner, Kurier sowie Anheben, Auffangen und Freigabe erzeugt `tools/field_audio.py` mit 48 kHz. Die Modelle und Klänge sind eigene Interpretationen.

Für 0.5.9 entstanden der rechte Handschuh samt separatem Ärmel in `tools/field.py` und die neuen Körpervarianten, der geteilte Mantel und die Brille in `tools/rig.py`. Der Fotomodus verwendet das animierte Besuchermodell des Spiels. Die Vergleichsbilder sind direkte Godot-Aufnahmen.

[ambientCG Marble 002](https://ambientcg.com/view?id=Marble002) liefert vier 4K-Texturen für schwarzen Marmor. Dieses Material wird prozedural erzeugt. Die Reliefkarte dient einer leichten Parallaxenverschiebung im Shader. Es gilt die [ambientCG-Lizenz CC0](https://docs.ambientcg.com/license/).

Auch die folgenden Materialien stehen unter [CC0 bei Poly Haven](https://polyhaven.com/license/).

| Material | Verwendung |
| --- | --- |
| [Granite Tile 03](https://polyhaven.com/a/granite_tile_03) | Pfeiler und Wandplatten der Lobby |
| [Granite Tile](https://polyhaven.com/a/granite_tile) | Dunkle Granitvariante für Nebenflächen |
| [Marble 01](https://polyhaven.com/a/marble_01) | Helle Steindetails |
| [Concrete Wall 006](https://polyhaven.com/a/concrete_wall_006) | Bruchflächen und Unterbau |
| [Metal Plate 03](https://polyhaven.com/a/metal_plate_03) | Metall und Beschläge |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Handschuhe und Leder |
| [Poly Wool Herringbone](https://polyhaven.com/a/poly_wool_herringbone) | Kleidung |

## Geräusche ab 0.6.0

Die folgende Auswahl steht unter [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Die Quelldateien sind auf OpenGameArt kostenlos erhältlich. Die Dateien in der Spielversion sind eigene Bearbeitungen.

| Dateien im Spiel | Aufnahme und Quelle |
| --- | --- |
| `adler0–2`, `storm0–2`, `donner0–2`, `report0–5` | [The Free Firearm Sound Library](https://opengameart.org/node/21826) von Ben Jaszczak, Brian Nelson, Kevin Heras und Matthew Nanney, bereitgestellt von bart. Je zwei Aufnahmen aus der vorbereiteten Bibliothek je Klang, siehe `tools/foley.py` im Quellpaket von 0.6.5. Ab 0.6.6 gilt die Tabelle oben. |
| `slide` | Ausschnitt aus `Rack.mp3` von zer0_sol aus [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects). |
| `tile0–5`, `grit0–5`, `slab0–5` | [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) von Fantozzi, aufbereitet von qubodup. Sechs Steinaufnahmen für linken und rechten Fuß. |
| Zusätzlich in `grit0–5` | [Gravel Footsteps](https://freesound.org/people/Ali_6868/packs/21608/) von Ali_6868, bearbeitet von congusbongus für [Footsteps on different surfaces](https://opengameart.org/content/footsteps-on-different-surfaces). Verwendet wurden ausschließlich `footsteps/gravel/0.ogg` bis `5.ogg` mit der CC0-Angabe aus `footsteps/gravel/license.txt`. Die Lizenz für das Gesamtpaket weicht davon ab. |
| `loose0–2`, `chinks0–2`, `shatter0–2`, Teile von `slab` und `grit` | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) von rubberduck. Ausgewählt wurden Aufnahmen von Stein und Glas. |

`tools/foley.py` schneidet, filtert und mischt die Aufnahmen bei 48 kHz. Die Schussklänge enthalten auch synthetische Bassanteile und eigens berechnete Raumantworten. Sie sind Sounddesign für fiktive Ausrüstung. Für den Nachbau die fünf Archive in einen gemeinsamen Quellordner entpacken, die Originalordner beibehalten und `python3 tools/foley.py QUELLORDNER` mit NumPy, SciPy und FFmpeg ausführen. Die fertigen WAV-Dateien liegen im Projekt.

**0.6.1** verwendet dieselben Ausschnitte der oben aufgeführten Bibliothek für die 15 Varianten von Adler, Kobalt, Donner und den übrigen Schussklängen. Hinzu kommen selbst erzeugte Impulse, gefiltertes Rauschen, getrennte Stereoreflexionen und neue Hallfahnen in `tools/foley.py`. Die heutige Variante `--reports-only` ruft `tools/reports.py` auf und benötigt nur den entpackten Ordner `Prepared SFX Library`. Für diesen Build kamen keine neuen externen Quellen hinzu.

### Aufpralle ab 0.6.2

Alle 24 neuen WAV-Dateien in `art/sound` verwenden Auszüge aus [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) von **rubberduck** unter [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Die Nummern in der rechten Spalte beziehen sich auf die Originaldateien mit dem Präfix `bfh1_` und der Endung `.ogg`.

| Spielklang, jeweils 0 bis 3 | Originale |
| --- | --- |
| `pebble`, einzelne Steine | `rock_falling` 01–04 und 06–09 |
| `scree`, Geröllregen | `rock_falling` 01–08 und `rock_breaking` 01–03 |
| `tinkle`, Glas | `glass_falling` 01–04 und `glass_hit` 01–02 |
| `clang`, Metallteile | `metal_falling` 01–04 und `metal_hit` 01–04 |
| `land`, Platten und Beton | `rock_breaking` 01–03, `rock_hit` 01 und `rock_falling` 06–09 |
| `strike`, erste Bruchgeräusche am Stein | `rock_breaking` 01–03, `rock_hit` 01 und `rock_falling` 02–05 |

`tools/foley.py` schneidet die Anschläge, mischt die Aufnahmen mit verschiedenen Tonhöhen, filtert und verzögert Teilgeräusche und ergänzt eigene tiefe Impulse bei `land` und `strike`. Die fertigen Mono-Dateien haben 48 kHz und 16 Bit. Für den Nachbau genügt `python3 tools/foley.py QUELLORDNER --debris-only` mit NumPy, FFmpeg und den Ogg-Dateien direkt im Quellordner. Die frühere Einzelwiedergabe von `loose` beim ersten Kontakt wurde durch die neue räumliche Mischung abgelöst. Die private Videoaufnahme ist ausschließlich Bildreferenz. Kein Bild und kein Ton daraus steckt im Spiel oder im Testfilm.

## Sprachaufnahmen

Die 63 bearbeiteten Einzelaufnahmen unter `art/voices` stammen aus den folgenden Paketen. Für alle menschlichen Rollen werden ausschließlich Männerstimmen verwendet.

| Dateien | Original und Urheber | Lizenz |
| --- | --- | --- |
| 12 englische Kommandos mit Präfix `m_` | [Voiceover Pack #1](https://opengameart.org/content/voiceover-pack-40-lines) von Kenney Vleugels, gesprochen von Jeffrey M. Smith | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `reply0` bis `reply4` und `m_hurt8` bis `m_hurt10` | [Soldier Voice Acting](https://opengameart.org/content/soldier-voice-acting) von kurt, Ausschnitte aus `aknowledgement.ogg` und `wounded.ogg` | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `m_hurt0` bis `m_hurt7` | [11 male human pain/death sounds](https://opengameart.org/content/11-male-human-paindeath-sounds) von Michel Baradari, bereitgestellt von qubodup | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `m_panic0` bis `m_panic4` | [human male scream multi](https://freesound.org/people/JohnsonBrandEditing/sounds/173944/) von JohnsonBrandEditing, Aufnahmen 3 bis 7 der Sammlung [Aargh!](https://opengameart.org/content/aargh-male-screams) von congusbongus | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) für diese fünf Aufnahmen |
| `z1` bis `z24` | [Zombies Sound Pack](https://opengameart.org/content/zombies-sound-pack) von artisticdude | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `z_panic0` bis `z_panic5` | Mischungen der oben genannten Aufnahmen von artisticdude, JohnsonBrandEditing und kurt | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) für die enthaltene Aufnahme von kurt |

Bearbeitung für LUNACY LOBBY mit `tools/voices.py` und FFmpeg. Die Aufnahmen wurden ausgewählt, geschnitten, gefiltert, komprimiert, in der Lautstärke angeglichen und nach Mono mit 32 kHz konvertiert. Die Wiedergabe im Spiel verändert Tonhöhe, Hall und räumliche Position. Die Namensnennung für Michel Baradari und kurt gilt auch für die entsprechenden Tonspuren der Testvideos. Bei Weitergabe bitte die Quellen und Lizenzhinweise beibehalten.

Für den erneuten Audiobau erwartet `tools/voices.py` die Ordner `Male` aus Kenneys Paket, `player` aus dem Paket von Michel Baradari und `zombies` von artisticdude sowie die oben genannten Ogg-Dateien direkt im Quellverzeichnis. Die Klänge der verformten Aufzugstüren stammen aus dem Syntheseskript `tools/door.py`. Der schwere Aufprall wird aus eigenen Bruch- und Kontaktgeräuschen gemischt.

## Engine

Das Spiel läuft auf [Godot Engine](https://godotengine.org/) 4.7.2. Für die Engine gelten die [MIT-Lizenz und die Lizenzhinweise der eingebundenen Komponenten](https://godotengine.org/license/).
