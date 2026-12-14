# Lunacy Lobby

The elevator is at the far end of the hall. You can see it from the entrance. Press the button, survive the wait and get inside. Try to leave enough floor to get there.

**Lunacy Lobby** is a single-player first-person action game built around slow motion and destructible interiors. Seven buildings, three ways to play and one very expensive security deposit.

[![Download the desktop game](https://img.shields.io/badge/Download-latest%20release-7ce4c9?style=for-the-badge&labelColor=102320)](https://github.com/awaescher/LunacyLobby/releases/latest)
[![Build](https://github.com/awaescher/LunacyLobby/actions/workflows/build.yml/badge.svg)](https://github.com/awaescher/LunacyLobby/actions/workflows/build.yml)
[![Spielanleitung](https://img.shields.io/badge/Spielanleitung-DE-ffb456?style=for-the-badge&labelColor=102320)](SPIELANLEITUNG.md)

![A ceiling panel falls as glass, sparks and office furniture fill the air in Folio](docs/folio.jpg)

*Folio, a fraction of a second after the office stopped being open plan.*

## The room remembers

Take a good look at the floor on your way in. In a few seconds the ceiling lights will be reflected in the marble, then in a cloud of stone dust, then in the narrow strip between two fallen columns.

| Going in | Going down | What stays |
| :---: | :---: | :---: |
| ![The lobby with a clear path to the elevator](docs/lobby.jpg) | ![Stone fragments burst through a cloud of dust](docs/collapse.jpg) | ![The dust clears to reveal a pile of broken pillars](docs/after.jpg) |

*Three frames from one run. The same corridor, the same camera, a very different way out.*

* **Damage goes somewhere.** Stone cladding comes off in chunks. Underneath, concrete crumbles away to expose steel. A collapsing support can take part of the ceiling with it. Large pieces can block your path, and the rubble under your feet builds up.
* **You have time to look.** Hold **V** and watch the dust roll past the glass. Hold **Y** to catch incoming projectiles in mid-air. Release to send them back. Press **P** to freeze the room and fly through it with a free camera.
* **The exit can break.** Call the elevator too early and you may have to defend it in the open. Wait too long and you might have to cross a hole where the floor used to be.

## Seven rooms worth wrecking

| | |
| :--- | :--- |
| ![The brass light sculpture hitting the reflective atrium floor](docs/atrium.jpg) | ![A glass office partition breaking into irregular shards](docs/glass.jpg) |
| **Aurelia · Atrium** — Follow the enormous brass rings from the ceiling all the way to the floor. | **Folio · Offices** — Glass partitions fracture around the damage. Paper and upholstery take to the air. |
| ![Turquoise pool lighting on the vaulted stone ceiling](docs/therma.jpg) | ![Palms and two levels of balconies beneath a greenhouse roof](docs/eden.jpg) |
| **Therma · Baths** — Underwater lights paint the vaults. Fallen stone sends waves across the pool. | **Eden · Conservatory** — Cross the glass bridge above the palms. Break the roof and the rain comes in. |
| ![Warm amber light on the galleries and bookshelves in the archive](docs/archive.jpg) | ![Laser light reflecting across the empty club dance floor](docs/neon.jpg) |
| **Archiv · Library** — Three floors of oak, brass and bookshelves that can topple like dominoes. | **Neon · Club** — Watch the light show reflect across the dance floor. See what still works when the rig comes down. |

The seventh room is the **Lobby** above. All screenshots are staged in-game captures from Godot, resized for this page.

## First run

[Download the ZIP for your machine](https://github.com/awaescher/LunacyLobby/releases/latest), extract the whole folder and keep the game data next to the executable.

| Platform | Package | Start |
| --- | --- | --- |
| Windows | Windows-x64 or Windows-arm64 | `LunacyLobby.exe` |
| macOS | macOS-universal · Apple silicon and Intel | `Lunacy Lobby.app` · ad-hoc signed, no notarization |
| Linux | Linux-x64 or Linux-arm64 | `./LunacyLobby.x86_64` or `./LunacyLobby.arm64` |

The menus are in **German**. Press **Enter** to start in the Lobby with a single Argos. The full inventory is available from the first second. Use **Tab** to change mode and the arrow keys to select **Schauplatz** (map), **Licht** (lighting) or **Schwierigkeit** (difficulty).

* **Ausbruch · Escape** — Reach the elevator, call it with **F** and hold out until the doors open.
* **Freispiel · Sandbox** — Start in an empty building with unlimited slow motion. **N** adds a wave. **Backspace** rebuilds the room.
* **Horde · Survival** — Emergency lighting, a flashlight and increasingly crowded waves of creatures.

**Content warning** — Intended for adults. Contains graphic violence, blood and flashing lights.

## Controls

| Action | Default |
| --- | --- |
| Move, look, sprint, jump | WASD, mouse, Shift, Space |
| Lean, slide, dive | Q / E, C, X or Alt |
| Primary action, aim, reload | Left click, right click, R |
| Switch items | 1–0 or mouse wheel. Press 1–4 again to toggle pairs |
| Slow motion, catch and release | Hold V, hold and release Y |
| Elevator, flashlight | F, T |
| Photo mode, save a photo | P, then Enter or F12 |
| Pause, FPS, fullscreen | Esc, F3, F11 |

For the full controls, graphics settings, map details and current limitations see the [German player guide](SPIELANLEITUNG.md). [Build history](BUILDS.md) · [Lobby floor plan](docs/Grundriss.svg)

## Run from source

Use the standard **Godot 4.7.2** editor with **Forward+** and **Jolt Physics**. The project includes the game assets. Open `project.godot` in the editor or run these commands from the repository root.

```sh
godot --headless --path . --import
godot --path .
```

## Test and build

Install the matching 4.7.2 export templates. Local packaging uses Python 3.11 or newer. The test scripts use a POSIX shell and run with an in-memory profile.

```sh
godot --headless --path . --script tests/start.gd --fixed-fps 90 --quit-after 180 -- --smoke --menu
sh tests/check-batch.sh Source
./export.sh                    # Windows, macOS, Linux and SHA256SUMS.txt under dist/<version>/
```

On Windows use `py -3 ci/export.py` with Godot on your PATH. Set `GODOT` to override the editor executable. The Windows ZIP includes `Ultra-Vergleich.cmd` for two repeatable 4K benchmark runs.

## Releases

[GitHub Actions](https://github.com/awaescher/LunacyLobby/actions/workflows/build.yml) checks the history, tests all seven maps and builds the five desktop ZIPs. Branches and pull requests get CI artifacts. A successful build on `main` also creates a version tag and a GitHub release with checksums and commit summaries since the previous tag. A manual `vX.Y.Z` tag builds that exact version.

Local builds use [VERSION](VERSION). CI adds the workflow run number minus [BUILD_BASE](BUILD_BASE) to the patch number. When starting a new series, set the base to the first run number for that series. A CI build stamps its isolated export copy and leaves the working tree alone.

Before contributing, install [Gitleaks](https://github.com/gitleaks/gitleaks) and enable the local checks. The hooks scan staged changes, commit messages and history before upload.

```sh
git config core.hooksPath .githooks
sh ci/secrets.sh history
```

## Credits

Built with [Godot](https://godotengine.org/). Surfaces include material scans from ambientCG and Poly Haven. See [credits and licenses](CREDITS.md) for individual artists, voice recordings, sounds, source links and modifications.
