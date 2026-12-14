# Uninsurable on Unreal Engine 5.9

## Build and verification on macOS

Use the repository root, Python 3.11 or newer, Godot 4.7.2 with its release export templates, Unreal Engine 5.9, Xcode and the Metal toolchain. Pass the engine's `Engine` directory as `UE_ENGINE`. No machine-specific paths are stored in the checkout.

```sh
python3 Unreal/Tools/build_mac.py
python3 Unreal/Tools/check_mac.py
```

The build produces two independently launchable local apps and archives under `builds/<version>/macOS`. Supply `--output <fresh-directory>` to repeat a build without replacing it. Pass the same directory as the sole positional argument to the verification script. The Mac packages use local signatures and the Unreal Development configuration. This process does not publish anything.

The verifier uses the packaged binaries with isolated test profiles. It runs the Godot map suite, selected simulation fixtures, a scripted room tour and a staged support failure. Screenshots and logs go under `captures/dual-<version>`. Review lighting, debris and the frozen photo manually. A nonempty image check cannot judge image quality.

## Editing the project

Run `python3 Unreal/Tools/stage.py` after shared source changes. The script starts from the same file allowlist as the standalone Godot exporter. It adapts only a temporary copy, then installs a signed simulation executable, its pack and the original font under `Unreal/Content/Simulation`. `python3 Unreal/Tools/check_session.py` exercises the staged executable directly.

Build the editor module before generating the surface library. The dual build already performs both steps. For a material change alone, use the commandlet described at the top of `Tools/materials.py`. The commandlet owns `Content/Surfaces`. Neither generated directory is tracked.

Open `Uninsurable.uproject` and use Play. The default Unreal entry world is intentionally empty until the session starts. The seven maps use the original procedural layout definitions. They do not have individual hand-edited Unreal levels.

## Ownership and limitations

- The bundled simulation owns the game clock, Jolt collision and fracture state, AI, animation, progression, settings, localization and audio. It runs without a display and uses a separate profile. No Godot editor or separately installed player is needed by either app.
- A local, one-session loopback connection carries input and scene changes. The client sends a per-launch nonce, then length-prefixed frames. An acknowledgement permits the next frame. New rooms reset geometry identifiers. Individual placements, instance slots and skin palettes update independently. There is no video transport.
- Unreal owns the viewport, camera, mesh components, materials, lights, rendering, UI drawing and photo output. The photo renderer uses the engine's path-tracing viewport when available. It requires the development build's cooked view modes. Validate the packaged result again before changing build configuration.
- Runtime meshes lack baked distance fields. Simulated shader particles and water do not reproduce every source-shader effect. Rendering and scene transfer can each become expensive. Full native gameplay, independently authored Unreal levels and a Chaos physics conversion are outside this hybrid implementation.
