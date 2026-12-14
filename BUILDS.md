# Uninsurable · Build log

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
