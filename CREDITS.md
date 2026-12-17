# Uninsurable · Credits and licenses

## Type and photography

[**Noto Sans CJK JP Regular**](https://github.com/notofonts/noto-cjk/blob/main/Sans/OTF/Japanese/NotoSansCJKjp-Regular.otf) © 2014–2021 Adobe (http://www.adobe.com/). Distributed under the [SIL Open Font License 1.1](i18n/OFL.txt). The game uses a renamed subset, `i18n/UninsurableUI.otf`, for interface fallback and signs. The source font SHA-256 is `68a3fc98800b2a27b371f2fb79991daf3633bd89309d4ffaa6946fd587f375b5`. To regenerate the subset after editing the translations, run `python3 tools/subset_font.py NotoSansCJKjp-Regular.otf` with fontTools (tested with 4.69.1).

The logo, floor plan, screenshots and animation are project work. The pictures in the README are staged Godot captures. In 0.9.7 the lobby sequence uses the game's surface damage, lights and falling debris. Through 0.9.8 the 601 files in `art/`, including import settings, matched version 0.9.6. In 0.9.8 the project added procedural bindings in `src/archive.gd` and `shaders/spines.gdshader`. The new split boards use the existing project textures and wood shaders in `src/venue.gd`, `shaders/teak.gdshader` and `shaders/library_joinery.gdshader`.

The 1.0.2 UI font subset was regenerated from the same Noto source for the revised debris settings in all ten languages.

## Architecture, characters and sound design

DORN reuses the project’s original KURIER pose and housing in `art/arc10.glb` with an original animated steel bolt and rails in `src/stakes.gd` and `src/prop_motion.gd`. The wave geometry in `src/shockwave.gd` is also generated in-game. In 0.9.36 the in-game model received a faceted steel profile and contrasting gold markings using the same project materials. In 0.9.37 the rails and bolt sit lower on the housing. The original visitor in `art/visitor.glb` uses a new procedural dive pose in `src/rig.gd`. Versions 0.9.35, 0.9.39, 1.0.0 and 1.0.1 refresh the UI subset from the same Noto source credited above.

The elevator cabin in `src/cabin.gd` is original procedural geometry by the Uninsurable project. Its lighting, control panels and brass trim use the existing materials in `src/hall.gd` and the metal surface maps credited above. Version 1.0.0 keeps each original finish and its texture coordinates on deformed metal in `src/metal.gd`.

The levels, props, rigs and motion are built in the project. The references for the lobby, the glass offices, the baths and the conservatory were supplied by the creator. They informed the lighting and proportions. The reference footage, other games' models and motion clips are excluded. The lobby lighting also draws on [the ASC cinematography article](https://theasc.com/article/flashback-the-matrix-cinematography/). Procedural poses draw on [the GDC talk on IK rigs](https://gdcvault.com/play/1022984/IK-Rig-Procedural-Pose).

* Lobby and Atrium use custom architecture, lighting, glass, structural damage, metalwork, hanging fixtures, and generated impact and dust shaders. The library's oak grain uses filtered channels from `art/mineral.png`. The library, club and greenhouse are generated in `src/archive.gd`, `neon.gd`, `eden.gd`, `conservatory.gd`, `garden_paths.gd` and `venue.gd`. The teak and linen shaders also use stretched mineral and Concrete Wall 006 textures.
* The stone and water in Therma use the existing Concrete Wall 006 maps and mineral texture, procedural cracks, caustics and waves. The office skyline, screens, fabric, paper, grass and glass use custom shaders and geometry. `art/pumice.tres` is the project's procedural noise field for dust, mist and vapor.
* `tools/rig.py`, `models.py`, `props.py`, `hands.py` and `field.py` generate the characters, skins, gloves and equipment. An early experiment used meshes by Mint. The shipped characters were built independently. Animation is computed in the game.
* The project's own sound generators include `tools/forge.py`, `contacts.py`, `door.py`, `field_audio.py`, `skim.py`, `water.py`, `folio.py` and `venues.py`. They produce music, ambience, door and impact sounds, room responses, movement and time effects, `skim`, `wade`, `splash`, `surge`, `folio`, `felt`, `veneer`, `rainhouse`, `thunder` and `pulse`. The 16-second club loop is an original composition. The remaining contributions are listed below.

## The visitor in 0.9.18

[OpenAI image generation](https://openai.com/) in Codex edited the original Uninsurable portrait from [v0.9.17](https://github.com/awaescher/Uninsurable/blob/v0.9.17/art/visitor_face.png) under the applicable [OpenAI terms](https://openai.com/policies/terms-of-use/). The new `art/visitor_face.png` replaces the smiling expression with relaxed cheeks and a closed mouth. The source and registration details are in `tools/portraits.md`.

The Uninsurable project modelled the head, hair, ears, neck and fitted sunglasses in `tools/visitor.py`, `tools/portraits.py` and `tools/rig.py`. Blender exported `art/portrait_2.glb` and `art/visitor.glb`. The project supplies the surface shading in `shaders/skin.gdshader` and `Unreal/Tools/materials.py`. No external model or eyewear texture was used.

## Previous visitor source at v0.9.17

[OpenAI image generation](https://openai.com/) in Codex generated the original fictional adult portrait in `art/visitor_face.png` for Uninsurable under the applicable [OpenAI terms](https://openai.com/policies/terms-of-use/). That version used the original image unchanged. The Uninsurable project mapped its colour and eye detail to a new sculpt in `tools/portraits.py`, updated the collar and removed the glasses in `tools/tailoring.py`, and regenerated `art/portrait_2.glb` and `art/visitor.glb` with Blender. Godot and Unreal use the same portrait. The five other faces still use `art/portraits.png`.

## Character work in 0.9.16

The Uninsurable project modelled the new coat, glasses, hair and facial detail in `tools/tailoring.py`, `tools/portraits.py` and `tools/rig.py` and exported `art/visitor.glb` and `art/portrait_2.glb` in Blender. The existing face atlas and fabric and leather scans retain the sources and terms listed under Character work in 0.9.9 and Surface maps. The changes to prop scale and poses reuse the original project meshes. No new external assets were added.

## First-person art in 0.9.15

The Uninsurable project reshaped the thumbs, fingers, cuffs and open hand and created supporting glove poses in `tools/hands.py`, `tools/field.py`, `tools/models.py` and `tools/casing.py`. The updated models are `art/arc*.glb` and `art/palm.glb`. The leather response in `shaders/glove.gdshader` and `Unreal/Tools/materials.py` uses the same sources credited below. No new external assets were added.

## First-person art in 0.9.14

The Uninsurable project created the glove patterns, sleeves, silhouettes, inlays and hardware in Blender with `tools/hands.py`, `tools/casing.py`, `tools/field.py`, `tools/props.py` and `tools/models.py`. The output is `art/palm.glb` and `art/arc*.glb`, including the four left-hand variants. `tools/patina.py` bakes local visibility and edge wear into a second texture channel. No external model or animation was added.

The project adapted the existing Poly Haven CC0 scans Fabric Leather 01, Metal Plate 03 and Poly Wool Herringbone listed under Surface maps. The files are `art/pbr/fabric_leather_01_*`, `art/pbr/metal_plate_03_*` and `art/pbr/poly_wool_herringbone_*`. Colour, relief and roughness are combined with the new bake in `shaders/glove.gdshader`, `shaders/finish.gdshader` and `Unreal/Tools/materials.py`. The grain in `shaders/rosewood.gdshader` and its Unreal counterpart uses the project's mineral pattern.

## Character work in 0.9.9

* The Uninsurable project made the 3D geometry, weights and motion with Blender and Godot. `tools/rig.py`, `tools/tailoring.py` and `tools/undead.py` replace `art/visitor.glb` and the four sets `art/usher*.glb`, `art/sentinel*.glb`, `art/hollow*.glb` and `art/feral*.glb`. Each set includes the regular body and the ElbowL, ElbowR, KneeL, KneeR, Spine and Multi variants. `tools/portraits.py` produces `art/portrait_0.glb` through `art/portrait_5.glb`. These original meshes have no separate stock model license.
* [OpenAI image generation](https://openai.com/) in Codex generated the original six fictional male faces for this project in `art/portraits.png`. The output is used under the applicable OpenAI terms. The repository records the exact prompt and checksum in `tools/portraits.md`. The shader maps the original image onto the human heads and blends it with procedural pigment. The two creatures use project geometry, vertex colours and procedural surface detail. `src/rig.gd` and `shaders/skin.gdshader` reuse the project's mineral noise and the two CC0 fabric sets credited below.
* `tools/vocal_motion.py` derives jaw animation in `src/vocal_motion.gd` from the existing recordings in `art/voices/`. Their authors and licenses are listed in the voice credits below. The sound files are unchanged.

## Character motion and import in 0.9.10

The Uninsurable project implemented procedural foot placement, gaze and turns in `src/footwork.gd`, `src/attention.gd` and `src/rig.gd`. The Godot import settings for the four Spine and four Multi meshes above and the Hollow and Feral ElbowL meshes preserve their original disconnected geometry at all distances. The source models, textures, animation inputs and audio are unchanged. This work adds no third-party assets.

## Surface maps

[Marble 002](https://ambientcg.com/view?id=Marble002) by ambientCG, [CC0](https://docs.ambientcg.com/license/). The four original 4K maps in `art/pbr/Marble002_4K-JPG_*` supply color, normals, displacement and roughness. The shader adds tint, parallax and view-dependent reflections.

The following maps in `art/pbr/` are from [Poly Haven, CC0](https://polyhaven.com/license/). The project combines diffuse, normal and packed surface channels with custom shaders and colors.

| Material | Use |
| --- | --- |
| [Granite Tile 03](https://polyhaven.com/a/granite_tile_03) | Lobby columns and wall panels |
| [Granite Tile](https://polyhaven.com/a/granite_tile) | Dark granite accents |
| [Marble 01](https://polyhaven.com/a/marble_01) | Light stone trim |
| [Concrete Wall 006](https://polyhaven.com/a/concrete_wall_006) | Fracture faces, backing, limestone and vaults |
| [Metal Plate 03](https://polyhaven.com/a/metal_plate_03) | Metal surfaces and fittings |
| [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01) | Gloves and leather |
| [Poly Wool Herringbone](https://polyhaven.com/a/poly_wool_herringbone) | Clothing |

## Effects

The following sources are [CC0](https://creativecommons.org/publicdomain/zero/1.0/). The edited files are in `art/sound/`. The project uses NumPy, SciPy and FFmpeg for editing, layering, filtering, timing, pitch changes, synthesized low frequencies and room reflections.

[**The Free Firearm Sound Library**](https://opengameart.org/node/21826) by Ben Jaszczak, Brian Nelson, Kevin Heras and Matthew Nanney, contributed by bart. The table maps the numbered files in the game to the original `Prepared SFX Library` IDs ending in `P.wav`. These mixes by `tools/reports.py` have been in use since 0.6.6. The 96 kHz sources were cut, pitch-shifted, filtered and mixed with generated impulses, reflections, convolution reverb and saturation. Output is 48 kHz, 16-bit PCM. The `report` variations are spatial mono, the others stereo.

| Output | Main recording by variation | Second recording | Room recording |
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

* `handle0–2` and `slide` use `ShotgunSounds/Rack.mp3` by **zer0_sol** from [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects). The three handle clips mix it with `bfh1_metal_hit_01–03.ogg` by **rubberduck** from the collection below. `tools/foley.py` handles timing, envelopes, filtering and pitch. The original synthesized `switch`, `clatter` and `ring_out` still serve other events.
* `tile0–5`, `grit0–5` and `slab0–5` use six stone steps from [Fantozzi’s Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) by **Fantozzi**, prepared by **qubodup**.
* `grit0–5` also uses [Gravel Footsteps](https://freesound.org/people/Ali_6868/packs/21608/) by **Ali_6868**, edited by **congusbongus** for [Footsteps on different surfaces](https://opengameart.org/content/footsteps-on-different-surfaces). The CC0 grant in `footsteps/gravel/license.txt` covers the six used clips, `0.ogg` through `5.ogg`. The wider collection has different terms.
* [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) by **rubberduck** provides the stone and glass layers in `loose0–2`, `chinks0–2`, `shatter0–2`, `slab` and `grit`. The 24 additional mono clips below use cuts from the same collection. Original filenames start with `bfh1_` and end in `.ogg`. `tools/foley.py` adds delays, filtering, pitch changes and new bass impulses for `land` and `strike`.

| Game files, variations 0–3 | Original IDs |
| --- | --- |
| `pebble`, small stones | `rock_falling` 01–04, 06–09 |
| `scree`, cascading rubble | `rock_falling` 01–08, `rock_breaking` 01–03 |
| `tinkle`, glass | `glass_falling` 01–04, `glass_hit` 01–02 |
| `clang`, metal | `metal_falling` 01–04, `metal_hit` 01–04 |
| `land`, panels and concrete | `rock_breaking` 01–03, `rock_hit` 01, `rock_falling` 06–09 |
| `strike`, initial stone impact | `rock_breaking` 01–03, `rock_hit` 01, `rock_falling` 02–05 |

## Voice recordings

The 63 edited clips in `art/voices/` use the following recordings. `tools/voices.py` and FFmpeg cut, filter, compress and level the clips and convert them to 32 kHz mono. The game changes pitch, reverberation and spatial position. Please retain these credits and license links when sharing the recordings or footage with their audio.

| Files | Recording and contributor | License |
| --- | --- | --- |
| 12 English calls prefixed `m_` | [Voiceover Pack #1](https://opengameart.org/content/voiceover-pack-40-lines) by Kenney Vleugels, voiced by Jeffrey M. Smith | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `reply0–4` and `m_hurt8–10` | [Soldier Voice Acting](https://opengameart.org/content/soldier-voice-acting) by **kurt**, excerpts from `aknowledgement.ogg` and `wounded.ogg` | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `m_hurt0–7` | [11 male human pain/death sounds](https://opengameart.org/content/11-male-human-paindeath-sounds) by **Michel Baradari**, contributed by qubodup | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `m_panic0–4` | [human male scream multi](https://freesound.org/people/JohnsonBrandEditing/sounds/173944/) by JohnsonBrandEditing, recordings 3–7 from [Aargh!](https://opengameart.org/content/aargh-male-screams) by congusbongus | [CC0 for these five recordings](https://creativecommons.org/publicdomain/zero/1.0/) |
| `z1–24` | [Zombies Sound Pack](https://opengameart.org/content/zombies-sound-pack) by artisticdude | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `z_panic0–5` | Mixes of the above clips by artisticdude, JohnsonBrandEditing and **kurt** | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) for kurt’s contribution |

## Engine

The optional desktop renderer uses [Unreal Engine 5.9](https://www.unrealengine.com/) by Epic Games, Inc. under the [Unreal Engine license](https://www.unrealengine.com/eula/unreal). Unreal® Engine, Copyright 1998–2026, Epic Games, Inc. All rights reserved. Unreal® is a trademark or registered trademark of Epic Games, Inc. in the United States of America and elsewhere.

The Unreal edition bundles the unmodified [Godot 4.7.2 release templates](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) by the Godot Engine contributors under the MIT license. The Windows runtime is `Uninsurable/Content/Simulation/Simulation.exe`. The Linux runtime is `Uninsurable/Content/Simulation/Simulation`. Only the Mac runtime has a local ad hoc signature. The game pack and the Godot variant use the same project assets credited above. `Unreal/Tools/materials.py` imports the surface maps, mineral, verde, portraits and fallout images into the generated `Content/Surfaces` library. The project creates its own Unreal material graphs and adapts normal maps during import. It uses Unreal's bundled UI typefaces with the project's Noto subset as fallback. No sample game content is required.

[Godot Engine](https://godotengine.org/) 4.7.2. See the [MIT license and notices for bundled components](https://godotengine.org/license/).

In 0.9.12 the project adapts the window and diffuser patterns from `src/hall.gd` and the stone, metal and pane shading in `shaders/` to Unreal material graphs in `Unreal/Tools/materials.py`. The updated surfaces reuse the credited stone, marble, concrete, metal, leather and mineral textures. The hemisphere used for room fill is generated in `Unreal/Source/Uninsurable/SceneLights.cpp`. No additional third-party assets are included.

In 0.9.13, the project adapts its own water and book shaders (`shaders/bath_water.gdshader`, `shaders/thermal.gdshaderinc` and `shaders/spines.gdshader`) for Unreal in `Unreal/Tools/materials.py`. The cut surfaces, floors and carpets reuse the concrete, marble and herringbone scans credited above. The new dust, splash, spark and debris effects in `src/ue_particles.gd` use project geometry and procedural masks. No third-party assets were added or replaced.
