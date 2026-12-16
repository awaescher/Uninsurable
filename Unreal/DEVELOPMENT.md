# Uninsurable on Unreal Engine 5.9

## Unreal for Windows and Linux x64

The standalone Godot exports and Unreal packages have different launchers. An Unreal package includes a Windows or Linux Unreal executable, cooked content and the matching headless simulation. The Mac can prepare a **build kit** for another machine. The kit contains source, materials and both simulation runtimes. It is a build input and cannot launch the Unreal game by itself. Keep it separate from player downloads.

### Prepare on macOS

Use Python 3.11 or later, Godot 4.7.2 and the Godot Windows and Linux x64 release templates. Run `python3 Unreal/Tools/make_desktop_kit.py` from the checkout. The command imports the project once, exports both packs, checks the geometry and session protocol with the local Godot binary and writes the kit and a checksum to `builds/<version>/DesktopKit`. To preserve an existing kit, pass a fresh output directory as the first argument.

### Linux build from a Mac with Docker

From the checkout, run `python3 Unreal/Tools/build_linux_container.py --simulation-only` for the packaged Linux helper under x64 emulation. To attempt the full Linux build, follow [Epic's container access guide](https://dev.epicgames.com/documentation/en-us/unreal-engine/quick-start-guide-for-using-container-images-in-unreal-engine) and run `python3 Unreal/Tools/build_linux_container.py`. Docker needs access to a Linux x64 Unreal 5.9 development image. Override the default tag with `UE_LINUX_IMAGE` if your authorized installation uses a different tag. Use `--kit <path-to-zip>` for a non-default kit location. Keep the adjacent checksum file. Only a temporary extraction of the kit is mounted in the container. Cooking and compiling under emulation on Apple silicon can take substantial time and memory. This route still requires testing on a Linux GPU.

### Build both packages on a Windows machine

A temporary Windows x64 build host works. Use a short extraction path such as `C:\U`. The build needs Unreal Engine 5.9 with Linux target support, [Visual Studio C++ tools and the Windows SDK](https://dev.epicgames.com/documentation/en-us/unreal-engine/setting-up-visual-studio-development-environment-for-cplusplus-projects-in-unreal-engine) and the [matching Epic Linux cross-compilation SDK](https://dev.epicgames.com/documentation/en-us/unreal-engine/linux-development-requirements-for-unreal-engine). Check `Engine/Config/Linux/Linux_SDK.json` in the exact engine installation. Reopen the terminal after installing the SDK and check `LINUX_MULTIARCH_ROOT`. The kit needs no Godot installation. A source checkout without the kit also needs Godot and its export templates.

1. Extract the entire kit. Use the Epic default engine location or set `UE_ENGINE` to the directory containing `Build\Build.version`. The launcher looks for the Python bundled with the engine, then for Python 3.11 or later on PATH.
2. Run `Build-Unreal.cmd`. The editor builds the material library without a viewport. AutomationTool then cooks and archives the two Development targets in sequence. The Windows ZIP is retained if the Linux step fails.
3. Look under `builds/<version>/Desktop` for `Uninsurable-<version>-Unreal-Windows-x64.zip` and `Uninsurable-<version>-Unreal-Linux-x64.zip`, each with a matching checksum file. Retry one target with `Build-Unreal.cmd --targets Linux` or `Build-Unreal.cmd --targets Windows`. Pass `--output` with a fresh directory to keep multiple builds.

To build Linux natively on an x64 Linux host instead, install [Unreal Engine for Linux](https://dev.epicgames.com/documentation/en-us/unreal-engine/linux-development-quickstart-for-unreal-engine), set `UE_ENGINE` and run `python3 Unreal/Tools/build_desktop.py --targets Linux`. Use a separate extraction or checkout per build host. The generated editor assets and staging area belong to that host.

### Verify the game before publication

The build checks both launchers, the architecture of the native game and simulation, the Unreal pak, the staged data and font, the documents, ZIP integrity and Linux execute bits. It tests the simulation session when building the host platform. A cross-build still needs a Linux runtime test.

Extract the player ZIP on the corresponding x64 desktop. Launch `Uninsurable.exe` on Windows or `./Uninsurable.sh` on Linux. On Linux, use an extractor that preserves executable bits. If necessary, run `chmod +x Uninsurable.sh Uninsurable/Binaries/Linux/Uninsurable Uninsurable/Content/Simulation/Simulation` in the extracted folder. Keep the adjacent Engine and Uninsurable directories together.

On a target machine with a suitable graphics driver, run `python Unreal/Tools/check_desktop.py <extracted-game-folder>` from the kit or checkout. Use `python3` on Linux. This tests the packaged simulation, then runs the real renderer through all seven locations, structural motion, photo mode and the column fixture. Review the logs in `captures/Unreal-<platform>-<version>` and inspect rendering and input on each target before release. These scripts never publish builds.

## Build and verification on macOS

Use the repository root, Python 3.11 or newer, Godot 4.7.2 with its release export templates, Unreal Engine 5.9, Xcode and the Metal toolchain. Pass the engine's `Engine` directory as `UE_ENGINE`. No machine-specific paths are stored in the checkout.

```sh
python3 Unreal/Tools/build_mac.py
python3 Unreal/Tools/check_mac.py
```

The build produces two independently launchable local apps and archives under `builds/<version>/macOS`. Supply `--output <fresh-directory>` to repeat a build without replacing it. Pass the same directory as the sole positional argument to the verification script. The Mac packages use local signatures and the Unreal Development configuration. This process does not publish anything.

The verifier uses the packaged binaries with isolated test profiles. It runs the Godot map suite, selected simulation fixtures, a scripted room tour and a staged support failure. Screenshots and logs go under `captures/dual-<version>`. Review lighting, debris, the exposed steel and the frozen photo manually. A nonempty image check cannot judge image quality.

## Mac startup

The Unreal 5.9 Mac Development game uses the engine's ANSI allocator. The memory tracker's PopTag can race its shutdown during AppKit startup, even with ANSI. In the monolithic Development app, MacStartup.mm now finishes ordinary tracker shutdown on the main thread at the will-finish-launching notification. The game thread starts later. Explicit LLM and trace sessions keep the engine's normal startup path. The package checks require the early shutdown marker on all three launches. The Xcode template sets `UE4_FORCE_MALLOC_ANSI=1` for this bundle in Launch Services. The check script mirrors this for direct launches. If starting the game executable directly in a terminal, pass `-ansimalloc`. The editor and standalone Godot game keep their usual allocators.

## Comparing column damage

Launch the Development game or editor game with `-UninsurableColumn -Unattended -NoSound -Windowed -ResX=1280 -ResY=720 -NoScreenMessages -RenderOffscreen`. The fixture selects an isolated profile, places the camera next to the right row of Lobby columns and stages the same 160 bends on 20 sections. It saves `Review-pillar.png`, `Review-chips.png` and `Review-steel.png`. The last frame checks the maximum displacement from the unmodified rod. The packaged test also traces material loads. The metal, gravel and dust parents must be ready before the first fracture to avoid a late ray tracing pipeline change. A separate Godot test in `tests/columns.gd` checks end rings and template independence on walls and columns.

The fixture advances the simulation at a fixed timestep per acknowledged scene update. Viewport delta times in the log include repeated frames. Sample frames 65–84 for the intact room, 85–141 during damage and 265–306 after settling. Check that the viewport, quality and logged debris counts match before comparing two runs. Keep other GPU workloads idle and alternate run order. On Metal, a zero RHI counter is recorded as unavailable. The measurements describe a staged renderer workload, not ordinary play.

## Editing the project

Run `python3 Unreal/Tools/stage.py` after shared source changes. The script starts from the same file allowlist as the standalone Godot exporter. It adapts only a temporary copy, then installs a signed simulation executable, its pack and the original font under `Unreal/Content/Simulation`. `python3 Unreal/Tools/check_session.py` exercises the staged executable directly.

Build the editor module before generating the surface library. The dual build already performs both steps. For a material change alone, use the commandlet described at the top of `Tools/materials.py`. The commandlet owns `Content/Surfaces`. Neither generated directory is tracked.

Open `Uninsurable.uproject` and use Play. The default Unreal entry world is intentionally empty until the session starts. The seven maps use the original procedural layout definitions. They do not have individual hand-edited Unreal levels.

## Ownership and limitations

- The bundled simulation owns the game clock, Jolt collision and fracture state, AI, animation, progression, settings, localization and audio. It runs without a display and uses a separate profile. No Godot editor or separately installed player is needed by either app.
- A local, one-session loopback connection carries input and scene changes. The client sends a per-launch nonce, then length-prefixed frames. An acknowledgement permits the next frame. New rooms reset geometry identifiers. Individual placements, instance slots and skin palettes update independently. There is no video transport.
- Unreal owns the viewport, camera, mesh components, materials, lights, rendering, UI drawing and photo output. The photo renderer uses the engine's path-tracing viewport when available. It requires the development build's cooked view modes. Validate the packaged result again before changing build configuration.
- Runtime meshes lack baked distance fields. Simulated shader particles and water do not reproduce every source-shader effect. Rendering and scene transfer can each become expensive. Full native gameplay, independently authored Unreal levels and a Chaos physics conversion are outside this hybrid implementation.

### Separating rendering from simulation

Measure viewport FPS and newly applied world states per second separately. A falling column can leave the viewport drawing the same positions across several ticks. The simulation also performs multiple 90 Hz physics steps per scene update when it falls behind. Test with identical collapse times and fixed seeds, then repeat with the geometry writer disabled in a headless fixture to estimate the work remaining without scene transfer. Use the fixed column replay for comparisons that require identical debris counts.

Two paths now run between scene updates. Keep the executable and its simulation pack together because the frame protocol has changed.

- During live play Unreal applies unconfirmed mouse rotation to the camera, first-person components and eye lights. The staged camera step confirms input sequence numbers. Command 23 carries the last consumed sequence, pitch and sensitivity. Unreal discards those samples and reapplies the remaining rotation to the incoming pose. Translation, collision and aiming in the simulation stay authoritative. Use `-UninsurableRemoteLook` for comparison. The Windows pointer test holds four viewport ticks and checks convergence on resume.
- Command 24 sends stone spray sources with a shared noise table. Unreal builds the instance transforms and advances the short-lived effect between updates. The simulation still handles persistent debris and all contacts. Use `-UninsurableCpuSprays` for the previous path or `-UninsurableColumn -UninsurableCheckSprays` to compare both sets of transforms on the same tick. The comparison adds work and should be disabled for timings.

For further separation, move purely visual effects first. Keep support changes, broken surfaces, floor openings and persistent piles ordered by simulation tick. A dropped delta can leave obsolete collision or geometry on screen. Compare a native single-room prototype against recorded section IDs, poses, damage and contact outcomes before moving any physics ownership. A full Unreal port would also need native AI, progression, settings, audio and input handling. Keep the shared map definitions, art, pose data and translations usable by the standalone game throughout.

Run the headless comparison from the repository root with a matching Godot binary and the simulation pack from the Unreal build. Use a fresh test profile.

```sh
godot --headless --main-pack /path/to/Simulation.pck --script tests/ue_collapse.gd --fixed-fps 12 -- --smoke --menu native
```

Repeat with `off`, `cpu`, `cpu`, `off`, then `native`. Use `native` for compact emitters, `off` to skip scene export and `cpu` for per-particle transforms. Each LAB row records twelve iterations. The total and geometry counters use microseconds. Divide the total number of iterations by elapsed wall seconds to obtain throughput. Compare rows 6 through 11 and report the debris range. This test excludes Unreal, socket traffic and GPU work. Its artificial cadence and small variations in physics outcomes limit comparisons with live FPS.

### Lighting on large Windows displays

On supported DX12 hardware, High with automatic ray tracing selects MegaLights. Lumen reflections can reuse probe radiance. At 16,588,800 output pixels or more, High with automatic ray tracing uses output-sized TSR history and the same reflection sampling grid across internal resolutions. Explicitly enabling ray tracing retains the per-light path. Photo mode restores the existing high-detail settings.

Lumen Cache is an opt-in reflection mode. It uses surface cache lighting for ray hits. Procedural geometry can lack surface coverage, so inspect moving objects and newly exposed surfaces in reflections. The settings feedback reports the active path. Recheck a packaged run with hardware ray tracing disabled when changing the fallback.
