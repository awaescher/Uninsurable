# Uninsurable · Build log

## 1.0.2 · Room for the next wave

Archive starts with 9,471 physics bodies. The old limit of 10,240 could leave a ragdoll half built, stretch an arm across the room or stop newly spawned enemies. The new limit is 65,536. Fallen enemies stay in the room and can still be hit, even on Limited. Small debris cleanup leaves decals on surviving surfaces alone.

Settled pieces measuring at most 40 cm along each local axis are removed in small batches, oldest first. More keeps up to 1,024 small pieces and Limited keeps 128. Auto uses the higher budget on High and Ultra. All three settings preserve large debris, including long thin pieces. Shots now push loose large chunks without changing the path or strength of the round.

### macOS verification

- With 614 extra fragments in Archive, 1.0.1 stretched a limb in wave 3 and left four new enemies motionless in wave 4. In the same staged test, 1.0.2 kept the joints together through five waves. All 20 bodies and 1,500 test decals remained in the scene. Simultaneous visibility depends on the camera and rendering limits.
- In Eden, a staged wave 69 moved and fell normally after 123 kills and 1,429 damaged objects. A separate 70-wave run retained all 280 bodies. Both packaged simulations passed 262 retention checks, 34 input and photo checks and 158 elevator checks.
- Standalone Godot passed 1,300 checks across seven rooms. The bundled Unreal simulation passed 251 checks. The Unreal renderer passed the room tour, column damage, wardrobe, camera and photo checks. The extracted app passed mouse input, elevator obstruction and retry tests. Staged Godot captures covered debris removal and all ten languages.

Tests ran on an M4 Max using scripted input. Physics capacity and memory remain finite. Limited still caps surface marks at 220. Godot reported seven texture handles on capture shutdown. Unreal path tracing still showed grain. The Mac apps are signed ad hoc and have not been notarized. Unreal requires Apple silicon and macOS 14 or later. Intel, Windows, Linux, physical controls and audio were not tested for this version.

## 1.0.1 · Follow the shot

Hold the slow motion control in Photo Mode to advance the scene. Release it to freeze again. The camera moves independently. Hide the overlay with Tab or save a clean shot with Enter. The corner FPS readout is separate from the F3 or F4 detail panel.

The score panel tracks kills, rounds fired and distinct objects damaged or broken, including fixtures, cladding and collateral damage. Options now links directly to the keyboard and mouse controls, including aim, fire and weapon slots. On macOS, Control-click fires during play. Standalone Godot receives the same button event for Control-right-click.

Folio has breakable drawer fronts, finite towers and a street below. Strong impacts leave a wider spray on the surrounding surfaces. Unreal projects marks onto opaque geometry with native decals.

Windows checks cover seven rooms, ten languages, photo advance and refreeze, controls, counters, breakable furniture, impact marks and packaged input. Captures use staged inputs. Linux remains untested here.

### Unreal for macOS on Apple silicon

The Unreal 5.9 Development app uses the v1.0.1 game code and requires macOS 14 or later. It is signed ad hoc and has not been notarized. Tests ran on an M4 Max with macOS 27.2.1.

- The bundled simulation passed 251 checks across all seven rooms. Another 34 checks covered photo timing, remapping, simulated Control-click, object counts and Folio damage. The elevator test passed 158 checks.
- The packaged Unreal renderer passed the room tour, column damage, poses, camera framing and photo mode tests. The extracted app passed menu clicks, mouse look and elevator obstruction and retry. Staged frames showed the new impact marks and counters. Path tracing still showed grain. Tests used scripted input with audio disabled. Physical Control-click remains untested.
- The standalone Godot app passed 1,300 checks in 42 runs. Staged captures covered options, controls and photo hints in all ten languages. Godot reported seven texture handles at capture shutdown.

## 1.0.0 · Hold the doors

The elevator takes six seconds in Sandbox. Calling it in Escape or Horde brings a wave and a 14, 21 or 28 second wait based on difficulty. A person or a physical object in the doorway reverses the closing doors. The three-second retry starts once the doors are fully open and the way is clear. A passing round leaves the doors moving. Walking back out cancels departure.

Metal dents retain the surface finish, bevels and original texture coordinates on either side of the elevator. Menu arrows now follow their visible positions. Use the arrow keys, mouse wheel or right click to go back, or press Shift+Tab for the previous game mode.

Godot now waits for the first indirect light grid before sampling it. This prevents bright or black patches in corridor reflections after rapid room and quality changes. The Lobby view from the elevator was checked after cycling through Neon, Ultra and Auto.

Windows checks cover seven rooms, ten languages, held and remapped input, material continuity, a visitor in the opening, a flying prop, a passing round, automatic retry and the final exit. Staged Godot and Unreal captures use isolated profiles. Godot capture shutdown can report seven texture handles. The Unreal Linux package remains untested.

### Unreal for macOS on Apple silicon

The Unreal 5.9 Development app was built from v1.0.0 for arm64. It requires macOS 14 or later and has an ad hoc signature. Apple has not notarized it. Tests ran on an M4 Max with macOS 27.2.1.

- The bundled simulation passed 251 checks across all seven rooms. The elevator test ran 158 additional checks against the same simulation pack. The standalone Godot app passed 1,300 checks in 42 runs.
- The packaged Unreal renderer passed the room tour, column damage, camera framing, pose and photo mode tests. The extracted app also passed menu clicks, mouse look, door obstruction, retry and exit. The tests used scripted input and offscreen rendering without audio. Path tracing still showed grain in dense dust.

## 0.9.39 · Step inside the elevator

Approach the elevator in any room or mode to see the current action key. Press F to call it, walk into the lit cabin, then press F again to close the doors. Stepping back onto the sill reopens them. The run ends when both leaves meet with the player inside. Escape keeps its defence timer and rewards. Sandbox and Horde offer a quick exit without an extra wave or Escape bonuses.

Windows checks cover physical entry on all seven maps, remapped and held inputs, charge retention, reopening, the back of the cabin, destroyed supports, restart and the end screen. The Godot and Unreal captures use staged input. Godot capture shutdown can report seven texture handles. macOS and Linux were not tested.

## 0.9.38 · Long carries and slower dives

DORN carries a struck character to the first obstacle along the flight path. The whole pose checks for obstructions as it moves. The old 4.15 m cutoff is gone. A wall holds the struck limb while the bolt still reaches it. Breaking the support releases the pose.

Dives now follow the same clock as the room throughout takeoff, steering, flight and landing. Holding Ctrl keeps the entire jump in slow motion. Releasing it restores normal speed. The horizontal pose and P side view are unchanged.

Windows checks cover a 32 m crossing, slow motion, a moving obstruction, distant support removal, all eight dive directions, Ctrl release, steering, photo freeze and resume, seven rooms, localized menus and packaged applications. Inputs and captures are staged. Godot capture runs can report seven texture handles at shutdown. macOS and Linux were not tested.

## 0.9.37 · Airborne dives and separate preferences

Hold Ctrl and press Space with a movement direction to dive. The jump follows an arc with a horizontal body pose, limited steering and a landing transition. Press P in flight for a side view of the frozen pose. DORN sits lower in its housing. Bolts and the initial backward motion travel 3.5 times as fast as in 0.9.36. The body moves together until a wall, obstruction or the end of the short carry.

Each app saves changed settings immediately, including the selected room, mode, lighting, FPS overlay and fullscreen choice. A fresh profile still opens the Lobby. Each run starts with a single Argos.

Windows coverage includes eight directions, midair corrections, photo freeze and resume, normal jumps, wall and divider contact, profile reload, seven rooms, localized menus, Godot captures and packaged Unreal checks. Inputs are simulated. macOS and Linux were not tested. Godot capture runs may report seven texture handles on shutdown.

## 0.9.36 · DORN stays grounded

Use the key immediately to the right of 0 to select DORN (ß on a German keyboard, minus on US keyboards). The old B default migrates automatically. Explicit custom bindings remain available. The new faceted steel silhouette has a split tail and gold markings.

The bolt now gives the whole pose a short push. Only a limb that actually reaches a nearby wall can stay attached. Obstructions stop the body and distant walls cannot pull on an arm. Fresh fragments from the same impact no longer wedge that pose against the wall. The wall attachment still releases when the supporting material breaks.

Windows checks cover joint separation throughout flight and landing, reachable and obstructed wrists, upper arms, legs, support removal, normal and slow motion, saved bindings, localized labels, packaged views and all seven maps. Keyboard input is simulated. Other physical layouts, macOS and Linux remain unverified.

## 0.9.35 · Directional dives, shockwaves and DORN

Hold Ctrl for slow motion, then press Space to dive along the movement direction. Hold C to crouch. Alt slides. Passing shots no longer trigger evasive reactions during slow motion. Three defeats charge the field. Hold F to catch incoming rounds and release to return them with a ten-metre shockwave. Some opponents can still fire from the ground. At the elevator, F calls it without spending the field.

B selects DORN. Its single visible steel bolt reloads in twice the Adler time, carries the struck limb and falls when its support gives way. Strong contacts can now release multiple joints together. Reduced feedback keeps the skeleton connected.

Windows checks cover the seven maps, ten languages, input migration, the elevator, diagonal dives, the wave in a clear aisle, DORN reload, local wall damage, simultaneous hits, destruction and photo mode. Throw distance depends on obstacles and pose. The two builds share the simulation. Physical keyboard layouts, macOS and Linux remain unverified.

## 0.9.34 · Faster fracture and lighting on Windows

Godot and Unreal share a parallel cut pass for damaged panels. Indexed faces keep the original triangle order, wear and collision hulls. Repeated impacts reuse the same floor or wall grid. Godot submits larger groups of opaque shards. Unreal keeps sleeping debris in place until Jolt wakes it. On Windows at dual UHD or above, High with automatic ray tracing uses Unreal's 2×2 MegaLights sampling pattern. Lumen settings, explicit tracing modes, photo mode, resolution choices and fragment limits are unchanged.

Checks cover 192 comparisons with the previous fracture code, grouped fragments, repeated wear, sleep and wake, the seven maps, localized menus, input, photo mode and alternating Windows performance runs. The lighting pattern may change fine shadow noise. Simultaneous collapses can still stall the simulation. The experimental Godot render thread and separate physics thread failed shutdown or collision checks and remain disabled. Physical input, macOS and Linux remain unverified.

## 0.9.33 · Smoother motion through collapses in Unreal

On Windows, Unreal receives camera, character and debris poses from intermediate physics ticks during heavy destruction. Up to three small packets can travel between complete scene updates. Collision, damage and the physics rate remain shared with Godot. High with automatic ray tracing and reflections uses Lumen's radiance cache sooner for distant rough reflections. Explicit Lumen, Ultra and photo mode keep their previous tracing distances. Unreal's automatic 3D resolution now targets 60 FPS on Windows. The ten language catalogs display the active target. Fixed resolution choices and standalone Godot's target remain unchanged.

Checks cover alternating Windows runs, repeated collapses and a fixed column replay, pose updates, room changes, mouse input, photo mode and the localized menus. Pose packets cannot introduce new meshes or damage before the next scene update. Automatic scaling can choose a lower internal resolution and cached reflections may differ on rough surfaces. Physical input, macOS and Linux remain unverified.

## 0.9.32 · Faster updates during column collapses

The Windows builds use a seven-worker pool for the shared simulation. Debris processes contact data with typed vectors and reuses body properties. Flying chips keep their material and batch information throughout flight. Fresh stone breaks share vertices across triangles and preserve the original collision hulls. The Unreal simulation packs dense effects together and removes settled pieces from its active traversal until they wake or change visibility. Lighting, resolution choices and debris limits are unchanged.

Checks include alternating Windows runs with repeated collapses, a fixed column replay, seven maps, ten languages, input and photo mode. A comparison of 156 fresh cuts matched triangle order, vertex attributes and collision points. Tests exercise mixed fragment pages in motion and at rest. The most severe simultaneous collapses still update the world less often than Unreal draws the scene. The Windows performance results apply to the test PC. Physical input, macOS and Linux remain unverified.

## 0.9.31 · Local camera movement and stone spray in Unreal

The Unreal camera responds to mouse motion between simulation packets. Each update confirms the motion already included in the shared pose. Unreal also animates short-lived stone spray from compact emitter data. Godot retains the game simulation, collision bodies, damage and persistent debris. The standalone game keeps its previous controls and rendering.

On Windows DX12, High with automatic ray tracing reuses Lumen radiance for rough reflections. Large 32∶9 displays use output-sized TSR history and an adjusted reflection sampling pattern. Try Lumen Cache under Reflections for additional speed on hardware with ray tracing. Cached reflections may miss details on procedural surfaces. The default retains hit lighting. Photo mode keeps full sampling.

Windows checks cover four viewport ticks without new scene data, convergence after input confirmation, seven rooms, column damage, particle pose comparisons, photo mode and ten languages. The scripted captures use simulated input. Heavy simultaneous collapses still limit world updates. Cold graphics pipelines can cause startup delays. Physical mouse use, macOS and Linux remain unverified.

## 0.9.30 · Faster lighting on High in Unreal

On Windows DX12 with hardware ray tracing, High now uses Unreal MegaLights for local lights and shares reflection samples between pixels. The game keeps hit lighting, the selected 3D resolution, all fixtures and the full debris simulation. Frozen fragments reuse their Unreal placements until they wake or leave the view. Godot gameplay is unchanged.

Try Raytracing in Options. Auto selects the new High renderer. On keeps the previous per-light shadows and reflection sampling. Off uses virtual shadow maps and screen space lighting during play. Reflections and photo path tracing have separate controls. The active lighting readout comes from Unreal. Ultra and photo mode retain the original sampling.

Windows checks cover the seven rooms, mouse input, the three lighting controls, fallback without hardware tracing, destruction, photo mode and ten languages. The 7680 × 2160 Lobby comparison on an RTX 4090 uses fixed resolution scales. Shadows and fine reflections can differ. Massive collapses still limit fresh simulation updates. The automated captures use scripted input. Physical mouse use, macOS and Linux remain unverified.

## 0.9.29 · Mouse input through Unreal Slate

Unreal takes menu clicks from the viewport at the instant of the event. The pointer and HUD use the same centered layout at 16∶9 and 32∶9. Sparse changes to rubble groups now keep existing Unreal instance transforms. The standalone Godot game and both graphics presets are unchanged.

Try Options, Back, both map arrows and Start with the mouse. Press Escape and click Resume. Windows checks cover Slate hit testing, clicks after a stale hover, all seven rooms, destruction, photo mode and the ten menu languages. Paired geometry tests reproduced the same 238 scene states with 13.5% fewer geometry bytes. Heavy collapses still limit fresh scene updates. The wide menu remains GPU-bound, particularly in Lumen reflections and shadow denoising. Automated pointer tests use the game window offscreen. Physical mouse input, macOS and Linux were not tested.

## 0.9.28 · Clean shutdown after a collapse

Late wake notifications no longer update released trim or stone draw slots in Godot. This keeps the automatic menu settings and both engine labels from the preceding builds.

Try leaving a room or quitting while a large pile settles. The Windows tests cover a late notification after removal, destruction, all seven rooms and the ten menu languages. The 32∶9 Unreal menu comparison used the same adaptive renderer and simulation in 0.9.27. Auto can change the internal 3D resolution. Heavy destruction and the existing Godot texture warning on capture shutdown remain open. No Linux or macOS run is included.

## 0.9.27 · Adaptive graphics from the main menu

### New

New profiles start with automatic quality and 3D resolution in both editions. The previous default pairs also switch to Auto once. Other saved presets and new manual choices persist. Auto works in the menu and during play. It starts at High and can use Ultra with sustained headroom. It keeps the menu text at output resolution, full shadow coverage and the existing debris settings. Unreal samples the renderer once per acknowledged frame.

The Unreal simulation reuses unchanged mesh bindings while continuing to send movement, damage and visibility changes. Fast-moving debris skips the stability checks it cannot pass.

### Try it

Open Options from the main menu. Quality shows Auto with the current preset, and 3D resolution can adjust independently. Select a fixed preset or resolution to override either control.

### Verification and limits

The Windows menu comparison uses the Lobby at 7680 × 2160. The automatic preset can change fine detail and the internal rendering resolution. A comparison of 238 geometry packets during and after three groups of column collapses matched byte for byte. Heavy destruction can still bring the frame rate below the target. No macOS or Linux run is included.

## 0.9.26 · Engine name in the main menu

### New

The main menu now shows Godot or Unreal Engine beside the game version. Long location names fit the remaining space in the header.

### Try it

Open the main menu in each edition and look above the title. Switch to Archive and change the language to French to check the longer location name.

### Verification and limits

Windows checks cover the menu, all ten language catalogs and the seven locations. The Unreal package uses its own label when the shared interface is staged. No changes to gameplay or graphics settings. Linux and macOS remain untested.

## 0.9.25 · Settled rubble after a collapse

### New

Both editions keep resting debris in the scene with its original mesh and collision shape. After a sustained low-motion contact on a support, a piece can stop participating in the dynamic solver. Debris reacts again when its support changes or disappears, when a moving piece strikes it or when a nearby blast moves it. The debris budget, graphics defaults and 90 Hz physics target are unchanged.

### Try it

In Lobby, watch the debris after several columns fall. Inspect a settled pile in photo mode, then break the floor under it. Pieces above the opening should fall again. For a demanding ultrawide display, the existing High quality, Auto 3D resolution and Standard indirect lighting options can reduce GPU work at the cost of visual detail.

### Verification and limits

- The Windows stress test staged three groups of four column failures during successive encounters. Both runs reached 458 broken sections at 7680 × 2160. The number of individual fragments and the order in which they settle can vary. The shared simulation processed the aftermath faster on the test PC. Brief drops below 10 FPS remain possible during the collapse.
- The new support fixture checks colliders, stacked pieces, renewed motion and floor loss. In Unreal the renderer can repeat the last simulation state. Native Ultra remained GPU-limited on the RTX 4090 at this resolution even before destruction. No Linux or macOS run is included.

## 0.9.24 · Less work as debris settles

### New

- Both editions reuse contact positions and pile heights and skip empty debris batches. Pile collisions still update after the last chip lands. The benchmark now fixes the separate gravel seed for repeatable comparisons. Regular play keeps its randomness.
- The Unreal edition packs complete groups of instance and bone transforms together. Geometry, shadows, resolution and debris limits are unchanged.

### Try it

In Lobby, watch the falling fragments and inspect the settled pile in photo mode with P. Return to the menu, visit Therma and check reflections and ripples around the steps.

### Verification and limits

- Windows comparisons ran in A–B–B–A order on an RTX 4090. Godot at 3840 × 2160 matched all nine samples for debris, primitives and draws. The mean of the two median frame times in the last interval fell from 13.89 to 13.49 ms. The preceding interval rose from 14.11 to 14.40 ms.
- The staged Unreal column test at 1280 × 720 reached the same 160 bends, 9,760 deposits and final displacement in each run. Packing full transforms produced identical bytes. The mean time through simulation steps 85–141 fell from 3.85 to 3.42 seconds. Individual frame times varied. These short runs do not establish an overall frame rate gain. Linux and macOS were not run.

## 0.9.23 · Unreal desktop preview

Extract the full Windows archive and open `Uninsurable.exe`. The packaged Windows tour, input, photo mode, destruction and column tests passed. Windows and Linux simulation packs passed the geometry checks on the Windows host. Native Linux rendering remains untested.

## 0.9.18 · A steady gaze

### New

- The visitor has a neutral resting expression. New cheek, nose, jaw and neck contours soften the profile. A swept hair mesh now follows the temples and ears.
- The narrow sunglasses have curved smoke lenses, rolled metal rims, a raised bridge, nose pads and hinged temple pieces. Both renderers use the same head and a view-dependent sheen.

### Try it

In Lobby, press P and move in front of the visitor. Check the relaxed mouth from the front and at an angle. Orbit past either ear to see the light travel across the lenses and follow the arms of the frame back to the ears. Press P again to resume.

### Verification and limits

- Godot checks the imported mouth corners, profile, hair UVs and lens coverage and curvature. Staged photo-mode views compare the previous and current heads from the same camera positions. The capture script reports seven texture handles on shutdown.
- The local Mac review covers the seven locations, destruction, photo mode and the Unreal cameras at 16∶9 and 32∶9. The glasses use opaque tinted surfaces with an approximate indoor reflection. No physical ultrawide display, Windows or Linux run is included in this Mac build.

### Unreal desktop preview

The Windows and Linux x64 build tools pair Unreal Engine 5.9 rendering with the same Godot 4.7.2 simulation. Extract the entire archive and launch `Uninsurable.exe` on Windows or `Uninsurable.sh` on Linux. Keep the Engine and Uninsurable directories together.

On Windows, the two simulation packs each passed 5,271 geometry checks with the host runtime. The session tests covered all seven rooms, ten languages, input and freezing and resuming water in photo mode. The shared Godot map suite passed on Windows. The cross-build checks do not establish Linux GPU or input compatibility.

## 0.9.17 · A familiar face

### New

- The visitor has hazel eyes, a relaxed brow, fuller cheeks and a small, uneven smile. The dark glasses are gone. Fine strands break up the hairline, and the rolled collar leaves more space for the neck.
- Godot and Unreal use the same new portrait. The other five human faces keep their original artwork. The first-person camera and equipment sizes are unchanged from 0.9.16.

### Try it

Start in Lobby and press P. Move in front of the visitor, then arc around either shoulder. Look for the glint in the eyes, the lift at one corner of the mouth and the transition from stubble to cheek. Resume to check the normal first-person framing.

### Verification and limits

- Godot on Apple silicon passed 157 portrait checks and 1,494 view art checks. Staged views cover the face, both sides, the back and the full figure. The capture script still reports seven texture handles at shutdown.
- The package test now loads the new texture and head from the exported game data. The Mac review covers both aspect ratios, the seven locations and destruction. The Unreal edition uses a Mac development build with the shared Godot simulation. Windows and Linux packages use Godot. No physical ultrawide panel, Windows or Linux gameplay test was performed on the build Mac.

## 0.9.16 · A closer look at the visitor

### New

- The visitor has a new swept haircut, stubble, fitted smoke lenses, a lined collar, a stitched shoulder panel, a fitted belt and a divided coat with shaped folds.
- The player in photo mode, reflections and the other characters use a shared set of smaller model proportions. The hands follow the size of the prop. The old box overlays on NPC models are gone.
- The regular first-person view gives Wespe, Nova, Titan and Zyklon more space. The single Argos, Aureus and Adler keep their framing, as do the other foreground models. The field of view is unchanged.

### Try it

1. Start Lobby and press P. Move around the shoulder and compare the profile, collar and hand silhouette with the old build.
2. Resume and compare the single, paired and large models in the same position. Look at nearby characters from the side in photo mode.
3. Switch between 16:9 and 32:9. The sides of the room should open up while the visitor retains the same height.

### Verification and limits

- Godot on Apple silicon passed 1,494 view art checks, including independent eye and world scales, visible mesh counts, layer ownership and paired hands. Staged Godot images cover all 15 player variants and four NPC roles. A second Blender export reproduced both character files byte for byte.
- The Mac package review now includes a side view and a portrait in addition to the five existing projection checks at each aspect ratio. Captures use fixed camera positions and rendered viewports. No physical ultrawide panel, Windows or Linux was tested. The scripted Godot capture still reports seven texture handles on exit.

## 0.9.15 · A steadier pair of hands

### New

- Reshaped the leather around the thumbs, knuckles and wrists and softened the highlights. A second glove now sits below the primary hand on the single Argos, Aureus and Adler. Paired poses and the open hand use separate silhouettes.
- Switching poses now hides the outgoing arms immediately. Unreal preserves the vertical field of view as the screen widens. The room and the foreground use the same vertical angle.

### Try it

1. Start in Lobby and compare the single Argos at 16:9 and 32:9. The sides of the room should open up while the hands keep their height.
2. Switch between single and paired poses. Open the time field, enter photo mode, then return to the first-person view. Check the contours of both thumbs and the transition at the cuff.

### Verification and limits

- Godot 4.7.2 on an M4 Max passed 1,270 view art checks including transitions at 30 and 90 Hz. The source suite also passed across all seven rooms. Scripted Godot capture has a known warning about seven texture handles on exit.
- Staged Unreal 5.9 Editor captures at 2560 × 720 measured 72° vertically for the room and foreground, 51° in the close view and 52° in photo mode. The packaged review now checks five views at both 1280 × 720 and 2560 × 720.
- These are local Mac builds. The tests use rendered viewports. A physical 32:9 monitor, Windows and Linux remain untested.

## 0.9.14 · Cut and stitched

### New

- A continuous leather shell joins the fingers to the hand. Thumb panels, folded cuffs, piping, stitches and press studs are modelled in 3D. The open hand, support hand and replacement poses share the same finish.
- Eleven original prop designs and four left-hand counterparts have distinct profiles, bevels, engraved inlays and finishes. A second texture channel darkens creases and picks out exposed edges as light moves across them.
- Unreal gives leather, wool, painted metal and polished wood their own materials. A soft light reaches the foreground alone. The renderer requests short-range first-person self-shadows. Both editions still use the same animations, timing and simulation.

### Try it

1. Hold the time field in Lobby. Turn slowly from a lit panel towards a dark wall. Look for grain along the fingers and stitching across the cuff.
2. Compare Argos with its paired pose. Check the chrome of Adler, the blue finish of Komet and the grain of Kurier in the same light.
3. Switch to photo mode during the gesture. Orbit the avatar to check the wrist, then return to the first-person view.

### Verification and limits

- Godot 4.7.2 on an M4 Max passed 933 art checks covering projected poses, handedness, material assignment, both texture channels, normals, photo transitions and actor visibility. Staged Godot captures cover all 15 variants and the open hand. The standalone scripted capture still reports seven texture handles on exit.
- The packaged Unreal 5.9 review adds a separate fixed-step sequence with 16 staged views. The Mac check compares the reported poses with the expected order, checks fresh captures and keeps the existing column sequence independent.
- Both editions use original game art. The hand poses are authored meshes. They do not simulate deformable leather. These changes do not alter gameplay parameters. Windows and dedicated hardware ray tracing were not tested.

## 0.9.13 · Vault the wreckage

### New

- Sprint and jump to clear a freestanding waist-high obstacle. A full standing capsule and both feet must fit. A falling block can interrupt the crossing. A jump pressed up to 120 ms before landing carries into the next stride, including in slow motion. Footfalls follow distance travelled and the camera settles with the body.
- Ground-floor crowds check for new obstructions, holes and other characters before committing to a route. Low chips are still walkable. Stairs, galleries and pool exits keep their dedicated routing.
- Broken surfaces have irregular shoulders and exposed aggregate in both renderers. Unreal now draws tumbling flakes, directional bursts, layers of soft dust, cooling sparks and moving water crowns from the simulation.
- In Unreal, Therma sends up to 16 simultaneous surface disturbances to a displaced water mesh. Individual pool lights project moving caustics on stone. The water and animated materials follow simulation time and freeze in photo mode.
- High and Ultra use rectangular ceiling lights in Lobby, Atrium and Folio. Each room has a separate shadow grade. Ultra uses faster Lumen light updates and front-layer reflections when Lumen is active. New material detail includes worn stone, etched panes, polished floors, woven carpets and varied bindings in Archive.

### Try it

1. Approach an isolated low obstacle at a sprint. Press jump roughly a metre before contact. With a clear landing you should carry your momentum across. Try again under a low ceiling.
2. In Lobby, break a column face from an angle. Freeze the dust and orbit the torn edges. Watch a group approach a blocked aisle after debris settles.
3. In Therma, compare ripples from a step, a large splash and falling rubble. Pause the spray in photo mode. Break a pool light and check the neighbouring columns. Compare Archive shelf heights and the reflections on Folio's floor.

### Verification and limits

- Godot 4.7.2 on macOS passed 42 room runs and nine source fixtures, including 25 traversal, 33 perception and 133 column checks. The scripted vault tests use a 98 cm obstacle, blocked landings and an obstruction introduced mid-flight.
- Against 0.9.12, 261 checks across 56 surfaces and 44 shells found matching visible and collision faces, with no degenerate triangles. The fixed scar scene costs 149,312 collision triangles, up from 129,060. The repeated column test still limits lateral steel displacement to 0.125 m.
- Unreal 5.9 Editor rendered all seven rooms on an M4 Max. The staged Lobby sequence retained 160 bends and 9,760 settled deposits. The staged Therma tour adds two water disturbances. The session test covers water, photo freeze, resume, language selection and all seven rooms. Dust uses layered surfaces and water uses a wave field. Neither is a fluid solver.
- A second cold launch exposed a Mac memory tracker race before the first frame, even with the allocator change in 0.9.12. Ordinary Unreal game launches now finish tracker shutdown before the game thread starts. Fixed-rate simulation shutdown allows real time for the audio thread to release streams. A separate standalone Godot capture still reports seven Metal texture handles at exit.
- Both Mac apps use Godot simulation and Jolt physics. The new lighting and material graphs are specific to Unreal. Ray tracing depends on hardware support and path tracing is confined to photo mode. Windows and Linux were not tested.

## 0.9.12 · Steel stays in the concrete

### New

- Bent reinforcement in both games starts from the original mesh every time. The ends stay embedded and the highlights follow the local bend. Previously each bend could become the starting shape for the next bar, even on a different column.
- Unreal loads common damage materials with the room. This moves the initial load out of the first fracture.
- Unreal restores the simplified shadow casters used by the simulation. The lighting follows the room, broken surfaces and openings. Concrete, stone, metal and the window diffusers have new shading, loose pieces keep their texture coordinates and the color fringes are gone.

### Try it

1. Start Lobby and strip several adjacent columns. Look up along the exposed steel, then walk around to the shadowed side. Check that the bends stay close to the concrete as damage spreads.
2. Follow a falling slab with the photo camera. Check the texture and shadow after it lands. Compare a backlit opening in Lobby with the warm interior in Archive.

### Verification and limits

- On macOS, 42 Godot source runs covered seven rooms. The repeat-bend test covers 174 bars on columns and walls. Maximum lateral displacement fell from 9.53 m to 0.125 m. Against 0.9.11, 437 comparisons passed for 56 surfaces, 44 shells and 129,060 collision triangles. The scripted Godot capture reported seven unreleased texture handles at shutdown.
- The staged Unreal Lobby comparison uses a fixed camera, 160 bends, 1,434 deposits during damage and 9,760 after settling. The Mac package check also verifies the transmitted geometry, debris growth and the three capture stages.
- Unreal 5.9 Editor, M4 Max, Metal, 1280 × 720 offscreen, Ultra, old/new then new/old. Median viewport tick times in ms for 0.9.11 → 0.9.12 were 58.6 → 59.8 intact, 62.6 → 61.4 during destruction and 70.8 → 58.3 settled. Worst ticks were 61.9 → 62.2, 132.7 → 63.6 and 74.8 → 60.5 respectively. Metal reported no usable draw counts. These short tests do not establish packaged frame rates.
- Before preloading, two packaged test runs stalled for 1.22 s and 1.35 s on the first break. The new package check rejects late loads of metal, gravel and dust. The two editor runs with preloading showed no such stall. The simulation passed 4,807 geometry checks. Package validation includes the 1,287 Godot map checks and 248 simulation checks, menu, play and pause on all seven maps, plus the staged photo and fracture tests.
- Three automated Mac launches stopped in Unreal's Binned3 memory tracker during AppKit startup. This build selects the engine's ANSI allocator for the Unreal app through Launch Services and the Mac test harness. A direct executable launch needs `-ansimalloc`. In a separate packaged column run with that option the first break took 58 ms.
- Both apps still share Godot gameplay and Jolt physics. The Unreal version renders the scene in Unreal. Windows and Linux remain untested.

## 0.9.11 · Two views of the same collapse

### New

- A second Mac build renders the seven rooms in Unreal Engine 5.9. Both games use the existing Godot gameplay and Jolt simulation. The Unreal app bundles the simulation and draws the scene from meshes, instance changes, skin palettes and lighting data. It shares the source artwork, audio and ten language catalogs and keeps separate preferences.
- The Unreal renderer uses Lumen on High and Ultra with hardware ray tracing where supported. Light Paths selects progressive path tracing for a frozen photo on compatible hardware. Ordinary play uses real-time lighting.

### Try it

1. Start Lobby in both builds. Compare a damaged column, a visible opening and the rubble after it settles. Move the photo camera to check the silhouette and shadows.
2. Compare the hanging lights in Atrium, the vaults in Therma and the upper paths in Eden. Return to the menu and switch languages.
3. In Unreal select Light Paths and enter photo mode. Hold the camera still while samples accumulate. Return to play and check that motion resumes.

### Verification and limits

- Godot on macOS passed 1,743 checks, 42 map runs, the startup and translation suite, and seam checks on 28 skins across 172 mesh levels. The packaged Godot game passed 1,287 map checks. The Unreal simulation passed 4,456 stream checks including moving debris, instance updates and actor poses, plus 248 focused gameplay checks across seven rooms.
- Captures are staged. Unreal's Mac renderer loaded each room in the menu and in play, including pause and return. The staged input test exercised ten language menus, walking, camera motion and the photo transition. A separate scripted Lobby run forced a structural failure, rendered the falling section and switched between real-time and path-traced views.
- This is a hybrid port. Gameplay, AI, Jolt, save data and sound still run in the bundled process. The renderer approximates animated surface effects, water, skin details and shader particles. Runtime geometry lacks precomputed distance fields for software Lumen. Photo samples can be noisy while accumulating. Shader startup, scene changes and heavy destruction can hitch. A standalone Godot capture reported seven unreleased texture handles during renderer shutdown. There is no controlled performance comparison, full campaign playthrough or Windows/Linux Unreal validation.

## 0.9.10 · Out of sight

### New

- Dust no longer carries a floating copy of the mark on a wall. Surface marks and transparent effects use separate render layers. Ten damage variants retain their original mesh at a distance to keep separated parts from stretching thin triangles across the room.
- Guards take a moment to recognise movement in their field of view. A sound draws attention to an approximate location. Once a player is out of sight, guards search the last confirmed area, look around and eventually resume patrol. They check the space available at cover and reconsider it when another actor arrives or the cover breaks.
- The eyes and head lead a turn. Shoulders and hips follow, and the feet take short steps to catch up. Stride follows actual travel, including slides and stops. Each foot samples steps and rubble independently. On stairs in Eden, Therma and Archive the soles follow the visible steps above the smooth collision ramp. Hollow and Feral approach at different rhythms and check contact again at the end of a reach.

### Try it

1. In Lobby, watch the edge of a column through the dust and again as the dust clears. Move the photo camera sideways. The mark should stay on the stone.
2. Move out of view, change direction quietly and watch the search. Land on the upper terrace in Eden and watch the route up both flights. In Folio, compare a clear glass wall with an opaque partition.
3. In Horde, step out of reach while an infected character winds up. Use **P** to inspect the planted foot during a turn or a step over debris.

### Review

All eight recent requests were available. This local build covers the rendering report, behaviour and movement. It extends the previous character work, exercises the revised map destruction and keeps all ten languages. The release permission applied to 0.9.7. The English README, corrected repository address and rename remain in place.

| Check | Result on macOS, Apple M4 Max |
| --- | --- |
| Rendering | Staged Metal captures used the same camera, column, dust and mark in 0.9.9 and 0.9.10. The extra projection disappeared. A separate mesh check found 74 faulty levels before the change and none among the 172 retained levels across 28 skins. |
| Movement and behaviour | 54 gait, 19 awareness and 20 perception checks cover planting, turns, uneven ground, lost support, interrupted sight, sound, broken cover, passing and reach. Eden uses an audible landing to start the terrace test. |
| Stairs | Sixteen checks compare bone positions with the tops of the rendered steps. All 519 planted samples on ascent and 367 on descent in Eden and Therma measured within 5 mm of the target. Archive uses the same sampling code but lacks an equivalent measurement. |
| Regression | 1,287 checks in 42 scenarios across all seven rooms, plus 123 column, 79 support and 145 character checks passed in the project. |
| Visual review | Staged Godot images cover all maps. The 15-second local preview and the separate Eden ascent use live AI with arranged starting positions, cameras and lighting. Both clips are silent. |

Sound uses distance and a position estimate. Motion remains procedural and crowded passages can still produce contact. The two reproduced defects do not account for every possible thin line. The ten full meshes can cost more triangles at a distance. Metal reported seven texture resources at capture shutdown. The macOS build uses ad hoc signing. Native Windows and Linux execution, RTX 4090 performance, extended destruction benchmarks, linguistic review and earlier rendering work remain open.

## 0.9.9 · Faces in the crowd

### New

- Five individual faces rotate across both guard uniforms. The visitor has a sixth identity. Different skulls, ears, profiles, hairlines, eyes and stubble stay with the same character when their pose or costume mesh changes. Coats, collars, ties, gloves, boots and sleeve folds have been rebuilt.
- Hollow has a damaged cheek, a cloudy eye, a loose tie and an uneven gait. Feral crouches lower, with a heavier upper body, a distinct jaw and a two-handed reach. Both have modelled eyelids, gums, teeth and torn clothes.
- A 25 Hz track derived from each of the 63 existing recordings controls jaw movement. A change of speaker releases the preceding expression. Eyes blink, brows tighten and the head turns independently of the stride. The 21-joint rig solves hand and foot placement and transfers the pose to 17 physics bodies.

### Try it

1. Start in the Lobby. Press **P** and move around the visitor to inspect the profile, glasses and coat. Compare two guards in the same uniform. Resume and watch for a blink or a spoken call.
2. In Horde, compare Hollow and Feral as they approach and reach forward. Switch from the cool Lobby to Archive for a different view of the fabric and skin. Freeze mid-stride to check the arms, tilted heads and jaw.

### Review

All eight recent messages were available. The character request covers the visitor, guards and infected. The other seven messages cover the previous map work, localization, the 0.9.7 release authorization, README changes, corrected address, rename and name choice. The preceding two entries cover those changes. The new build is local. It keeps the existing first-person hands, menus, ten languages, README and map behaviour.

| Check | Result on macOS, Apple M4 Max |
| --- | --- |
| Models | Blender checked weights and separation boundaries for 29 body variants. Six heads passed mesh validation with finite coordinates and no zero-area triangles. |
| Faces and motion | 145 checks cover identity selection, eyelids, voice curves, pauses, photo mode and ragdoll transitions. A separate run covered all 63 clips at normal and slowed playback. Ankle heights were checked during the support phase on flat ground. |
| Gameplay | All 1,283 checks across 42 map scenarios passed in the project, plus 123 column checks and 79 support checks. |
| Visual review | Staged Godot captures cover all seven rooms. Close-ups and the local 14-second reel use controlled poses, camera moves and additional lighting. The reel mixes the existing pulse track with voice clips. The still comparison uses the same camera setup in both versions. |

Motion is procedural. Speech follows loudness and timing. It does not distinguish phonemes. The feet do not yet adapt independently to steps and rubble. Hair, shoulder folds and the neck seam can still look stylized in close-up. The Mac app is ad hoc signed. Metal reports seven texture resources at shutdown during capture. Native Windows and Linux execution, high-density performance on the RTX 4090, extended destruction benchmarks, full linguistic review and earlier rendering work remain open.

## 0.9.8 · A hole through a column, a gap in a bookshelf

### New

- All seven rooms share a directional cut through the exposed column core. An ordinary central impact removes three consecutive intact cells. Stronger impacts take up to five and chip the sides. A narrow core can have only four cells across. The outer finish keeps its own wear. The existing special deep cut still makes a continuous opening.
- Isolated pieces of the core fall out. A column with a connected path from bottom to top can carry a large opening. A nearby blast can tip it directly. Sever the last connection in a course and the upper shaft drops onto the stump or floor before tipping. Openings travel with the falling geometry.
- Eden has separately supported planks, narrow stair sections, rails, glazing and roof members. Gaps affect movement, routes and the landing height of rain. Archive has 20 freestanding bookcases, up from 12, plus 104 wall cases. Each frame has 35 wooden parts. Books move in groups of seven, with loose volumes and paper on impact. A blast can start a domino fall.
- Direct hits split timber along uneven edges. Neighbours that lose support use simpler fragments. Atrium trim follows its facing. Therma stairs rest on the pool bed, rim or gallery. Folio signs hang from two roof points. Neon counters have three separate bays with local bottles, shelves and light strips.

### Try it

1. In Archive, break both ends of a shelf on the left of the central aisle. Watch the middle and its books drop while the rest stays upright. Compare with a blast beside the row.
2. On the upper walkways in Eden, isolate a group of boards. Watch the rail and any plants attached to it. Check the glass bridge and the path of rain through a damaged roof.
3. In the Lobby, compare a small opening with a cut across an entire course. Inspect it from both sides in photo mode. In Therma, watch the pieces settle at different heights near the water.

### Review

All eight recent messages were available. The earlier name discussion, corrected repository address, English release documents, staged README media, v0.9.7 publication and language selection are covered by the previous entry. This build is local. No new external assets were added.

| Request | Verification on macOS, Apple M4 Max |
| --- | --- |
| Local destruction across all maps | 42 source suites passed, with 1,283 checks. They cover movement, mixed materials, map interactions, encounters, slow motion and photo mode. The support fixture passed 79 additional checks, including loose stairs, lamps, signs, trim and counters. |
| Slower, finer breaks in Eden | A timber section survives partial damage. Removing the four neighbours of an isolated board opens a gap in both directions. The adjacent gallery remains. The winter test also checks the bridge, handrails, paths and falling water. |
| Denser, breakable shelves | Check row openings in both directions, loose book groups, fragment volume, both feet, wall fixings and a chain of toppling cases triggered by a blast. Inspect the stairs, beams and floor in side light. |
| Deeper column damage without early collapse | The column fixture passed 123 checks. It covers both widths in each room, an isolated corner, staggered cuts, vertical movement, moving and landed openings and pool entry. With identical Lobby contacts, the first visible core cut reached 43% depth versus 15.5% in 0.9.7. The 56 frozen surfaces and 129,060 collision triangles in the geometry comparison matched the prior build. |
| Preserve existing features | Startup checks cover 262 messages in each of ten languages, the Lobby and single Argos defaults, map cycling and restart. A redirected profile check confirms migration and saved settings. The README and its nine media files remain unchanged. |

Godot captures of the seven rooms and the destruction sequences were staged. This is a grid and support model with guided collapse motion. It does not solve continuous loads. A lost floor can still remove a support. Individual volumes within a group do not each have a separate collider. Performance under prolonged destruction has not been benchmarked. Native Windows and Linux runs, full translation review and the earlier rendering items below remain open. The Mac app is ad hoc signed. Metal still reports seven texture resources at shutdown during capture.

## 0.9.7 · Ten languages and a new name

### New

- Uninsurable is the project, menu, window, package, photo and application name. Profiles use `user://uninsurable.cfg`. On first use the game reads the previous profile if available. All 60 achievements now use stable identifiers.
- The system language selects the initial interface. A saved override takes priority. Menus, controls, objectives, results, feedback, achievements, photo messages and room signs use a shared translation table. A bundled font subset covers the game text.
- The English README opens with staged in-engine footage. Both lobby stills use the same camera. The capture applied damage to 228 of 602 sections in the staged area, dropped 37 ceiling panels and left all columns standing. The count measures affected sections, not pixel area.

### Try it

1. Press **L** in the menu. Use the arrow keys and Enter or select a language with the mouse. Reopen the game, then select the system default again.
2. Start in the Lobby, pause, change language in Settings and resume. Check the sign, objective and current score. Open photo mode with **P** and save a photo. New pictures use the Uninsurable prefix in the Photos folder.
3. Switch between the seven rooms in both directions. Check the achievement pages before and after switching language.

### Review

The last eight requests and replies were available. Naming discussions concluded with **Uninsurable**. The confirmed project address is [awaescher/Uninsurable](https://github.com/awaescher/Uninsurable).

| Request | Verification |
| --- | --- |
| Rename the game, code and paths | Check the project and scene names, export presets, macOS identifier, filenames, local remote, workflow and version. Retain legacy paths only for profile import and ignore rules. |
| Remove German companion resources and the manual | English README, build log, credits, floor plan and Windows benchmark. German remains a selectable game language. Check the documentation and media inside each ZIP. |
| Simplify the README | One desktop download link, no setup walkthrough or release chapter. The old third column and image are gone. |
| New damage comparison and GIF | Inspect both staged stills and the loop. Check the capture log against the requested approximate 40% damage. |
| Ten selectable languages and OS default | The startup test exercises every language, 262 messages each, formatting, glyphs, room signs, keyboard navigation and system fallback. A separate redirected-profile test checks scores, achievements, persistence and the old file checksum. |
| Publish v0.9.7 and protect the repository | Verify the workflow, export checksums, secret scan, Git tag and assets. The secret check now has a tracked filename. No changes to billing or spending limits. |

The regression matrix covers 42 suites across all seven rooms. The local test host is macOS on Apple silicon. Windows and Linux builds need native testing. The Mac app is ad hoc signed. A known Metal warning about seven texture resources remains at shutdown. The translations have technical checks and visual spot checks. They have not had native-speaker review in every language. Spoken recordings remain unchanged.

## Earlier versions

The [complete historical test log through 0.9.6](https://github.com/awaescher/Uninsurable/blob/v0.9.6/BUILDS.md) remains in the tagged source and earlier packages.

- **0.9.6** introduced the desktop export pipeline, profile import, Lobby start and a single Argos on entry. The separate loadout menu was removed.
- **0.9.3–0.9.5** reduced draw calls and destruction stalls and refined dust and shadows.
- **0.9.0–0.9.2** added Eden, Archive and Neon and expanded the conservatory, spa lighting, stairs and library finishes.
- **0.7.0–0.8.0** added the thermal baths and glass offices. Earlier versions developed the Lobby, Atrium, physics, photo mode and audio.

Still open from previous work are a separate second pool, full-screen path tracing, DLSS 5, hardware ray tracing validation on Vulkan and native RTX 4090 measurements. The localization and branding work makes no new performance claims.
