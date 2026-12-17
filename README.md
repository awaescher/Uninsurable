# Uninsurable

[![Download Uninsurable for Windows, macOS and Linux](https://img.shields.io/badge/Download-Windows%20%C2%B7%20macOS%20%C2%B7%20Linux-7ce4c9?style=for-the-badge&labelColor=102320)](https://github.com/awaescher/Uninsurable/releases/latest)

The elevator is right there. The floor between you and it is negotiable.

![The lobby comes apart in a shower of sparks, stone and falling ceiling panels](docs/impact.gif)

**Uninsurable** is a single-player first-person action game about getting out of seven very expensive buildings. Call the elevator, survive the wait and step inside. Close the doors to escape. A last-second visitor or a flying chunk of concrete can send them sliding open again.

## The room remembers

| Going in | Going down |
| :---: | :---: |
| ![A clear path through the marble lobby](docs/lobby.jpg) | ![The same lobby with exposed column cores, missing ceiling lights and a debris trail across the broken floor](docs/going-down.jpg) |

The columns are still standing. Look up to see where half the floor came from.

* **Escape** rewards speed and style. Slide across the marble, run along a wall and dive through the dust in slow motion. Catch a volley in midair and send it back.
* **Sandbox** gives you an empty room, unlimited slow motion and a reset button. Freeze the scene and fly a camera between the fragments.
* **Horde** cuts the lights. Bring a flashlight and see how many waves you can survive.

## Seven rooms worth wrecking

| | |
| :--- | :--- |
| ![The brass light sculpture hitting the reflective atrium floor](docs/atrium.jpg) | ![A glass office partition breaking into irregular shards](docs/glass.jpg) |
| **Aurelia · Atrium** — Follow the enormous brass rings from the ceiling all the way to the floor. | **Folio · Offices** — Glass partitions fracture around the damage. Paper and upholstery take to the air. |
| ![Turquoise pool lighting on the vaulted stone ceiling](docs/therma.jpg) | ![Palms and two levels of balconies beneath a greenhouse roof](docs/eden.jpg) |
| **Therma · Baths** — Underwater lights paint the vaults. Fallen stone sends waves across the pool. | **Eden · Conservatory** — Cross the glass bridge above the palms. Break the roof and the rain comes in. |
| ![Warm amber light on the galleries and bookshelves in the archive](docs/archive.jpg) | ![Laser light reflecting across the empty club dance floor](docs/neon.jpg) |
| **Archive · Library** — Three floors of oak, brass and bookshelves that can topple like dominoes. | **Neon · Club** — Watch the light show reflect across the dance floor. See what still works when the rig comes down. |

The GIF and screenshots are staged in Godot and resized for this page.

**For adults.** Contains graphic violence, blood and flashing lights.

## Run from source

Use the standard **Godot 4.7.2** editor with **Forward+** and **Jolt Physics**. The project includes the game assets. Open `project.godot` in the editor or run these commands from the repository root.

```sh
godot --headless --path . --import
godot --path .
```

## Languages

The game follows the system language. Select a language in the menu or press **L** to override it.

English · Deutsch · Français · Español · Italiano · Português (Brasil) · Русский · 简体中文 · 日本語 · 한국어

## Development

Edit [the translation table](https://github.com/awaescher/Uninsurable/blob/main/i18n/game.csv) to change game text. Keep the keys and formatting placeholders intact. The startup test checks every translation and the menu language switch.

Use matching Godot export templates and Python 3.11 or newer. Install [Gitleaks](https://github.com/gitleaks/gitleaks) and enable the local checks before committing.

```sh
git config core.hooksPath .githooks
sh ci/check-secrets.sh history
godot --headless --path . --script tests/start.gd --fixed-fps 90 --quit-after 180 -- --smoke --menu
sh tests/check-batch.sh Source
./export.sh
```

## Credits

Built with [Godot](https://godotengine.org/). Surfaces include material scans from ambientCG and Poly Haven. See [credits and licenses](CREDITS.md) for individual artists, voice recordings, sounds, source links and modifications. The game includes a subset of Noto Sans CJK under the [SIL Open Font License](i18n/OFL.txt).
