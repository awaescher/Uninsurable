# Uninsurable

## Local development

- Keep finished changes in focused, local commits. Check the index, untracked files and history before handoff. Do not push or publish unless separately requested.
- Keep the standalone Godot path usable. Build the two Mac variants with `python3 Unreal/Tools/build_mac.py`. Set `UE_ENGINE` to the installed 5.9 Engine directory. Stage from the shared source tree and keep generated Unreal assets out of Git.
- Run `python3 Unreal/Tools/check_mac.py` for Unreal changes. Test the real packaged application, room changes, the destruction fixture, input and photo mode. Record separate results for shared simulation and rendering. Treat the ten locale catalogs, art sources, actor poses and damage state as shared data.

## Every playable build

- Group related changes. Deliver the next version with a short German headline and a direct launch link. In the German handoff, use **Neu** for actual changes, **Ausprobieren** for concrete actions, places and expected results, and **Rückblick** for verification, gaps and open items.
- Review every request since the last build individually. Read the last eight user messages where available, flag missing context, carry forward older unresolved items and give precedence to the latest feedback. State how each change was tested. Disclose partial work, skipped items, technical limits and untested platforms.
- Record a short headline, tests and open issues with each version in BUILDS.md. Keep the release documentation in English. Package the build log, README, referenced media, credits and applicable license notices. Omit the player manual. Keep the README focused on the game with one download link.
- For visible changes, capture the game in Godot and say when footage or screenshots are staged. Check all maps, package contents and version metadata. Preserve the previous playable build. Reconcile concurrent project work and source snapshots before packaging.
- Audit CREDITS.md against actual assets. Record each new, changed or replaced contribution with original source, URL, author, license, local files and modifications. Respect individual licenses and attribution requirements. Check the packed credits and license notices.
- Keep all player-facing text in i18n/game.csv and use stable IDs for persistent data. Support system-language detection, English fallback and a saved manual override. Cover every language, placeholder and glyph in tests/start.gd. Refresh the font subset as needed using tools/subset_font.py and the upstream source documented in CREDITS.md. Check non-Latin scripts and long menu labels in Godot.
- Check staged files, messages and history with the hooks and ci/check-secrets.sh. Keep signing keys, credentials, private references, local captures and output folders out of Git.

## Shared map requirements

- All reachable parts are destructible, including cladding, structural cores, floors, ceilings, lights, furniture and the goal area. React to direct damage and lost supports. Openings must agree with collision geometry.
- Light or thin layers such as glass, fabric, paper, plants and thin wood pass game projectiles onward. Each layer has its own damage and effects. Preserve strength across any number of light layers. Keep normal range and solid barriers effective. Test mixed layers with a solid end stop for both sides in regular and slow motion. Treat movement collision separately.
- Retain damage and debris at the chosen detail level. Large pieces obstruct movement and low debris can be crossed. Keep failures local until load-bearing parts give way. Losing the elevator and falling through the floor remain possible defeats.
- Give every location a distinct palette, materials and at least one unique interaction. Test the falling ring in Atrium, crumbling natural stone and reactive water in Therma, breaking glass and office equipment in Folio, and roof leaks and puddles in Eden. Verify the glass bridge, stepped paths, galleries and rain height after timber failure with `--smoke --winter --eden`. Test toppling shelves in Archive and support-dependent lighting, mirror ball and displays in Neon. For water, test impacts, explosions and falling debris separately. Broken lamps must stop lighting the scene.
- Cover the menu, cycling maps both ways, modes, start and goal locations, enemy paths, slow motion, photo mode, restart, saved settings and the default Lobby and single Argos start. Add new maps to the test matrix and capture set.
- In Therma, check depth, all eight stairs, damage and lighting with `--smoke --spa --thermal`. Inspect Archive floors, beams and undersides in grazing light.

## Performance comparisons

- Keep resolution, quality, camera path and debris counts consistent across the intact room, destruction and aftermath. Report frame times and draw calls separately, including the slowest interval and platform. Alternate the order of the versions.
- Compare identical frozen geometry for draw list changes, including shadow casters, moving and broken parts. Local reference scripts include `captures/093/vergleich.gd` and `captures/095/vergleich.gd`. Check dense dust near depth edges and simplified shadows with original geometry visible to both cameras.
- For fracture changes, compare collision triangles against visible surfaces and prior results with `captures/094/parity.gd` and `captures/095/parity.gd`. Check grouping in motion and at rest. For changes to performance reporting, compare Windows logs at equal resolution and include a negative test with mismatched resolutions.
