"""Prepare the portable Unreal build inputs on any host with Godot and its templates."""
from pathlib import Path
import json
import os
import sys
import tempfile
import zipfile

import build_desktop as desktop
import check_session
import stage

ROOT = desktop.ROOT


def sources():
    # Keep local captures, project intermediates and the installed engine out.
    paths = [*desktop.documents(), "Build-Unreal.cmd", "Unreal/DEVELOPMENT.md",
             "Unreal/Uninsurable.uproject", "i18n/game.csv", "Unreal/Tools/build_desktop.py",
             "Unreal/Tools/materials.py", "Unreal/Tools/check_session.py", "Unreal/Tools/check_desktop.py"]
    for folder, suffixes in [("Unreal/Source", {".cpp", ".h", ".cs", ".mm"}),
                             ("Unreal/Config", {".ini", ".plist"}), ("art", {".jpg", ".png"})]:
        for path in sorted((ROOT / folder).rglob("*")):
            if path.suffix in suffixes and not path.name.startswith("."):
                paths.append(path.relative_to(ROOT).as_posix())
    return paths


def prepare(folder):
    targets = {target: folder / target for target in desktop.TARGETS}
    stage.stage_targets(targets)
    hashes = {}
    for target, path in targets.items():
        pack = path / "Simulation.pck"
        stage.export.godot(ROOT, "--main-pack", pack, "--script", ROOT / "tests/ue_geometry.gd",
                           "--fixed-fps", "90", "--quit-after", "2650", "--", "--smoke", "--menu",
                           require="UE GEOMETRY OK")
        check_session.check(path, command=[stage.export.GODOT, "--main-pack", pack])
        hashes[target] = {name: desktop.digest(path / name) for name in
                          (desktop.simulation(target), "Simulation.pck", "UninsurableUI.otf")}
    manifest = {"version": desktop.version(), "targets": hashes}
    (folder / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    desktop.verify_inputs(folder, targets)
    return manifest


def make_kit(folder, output):
    manifest = prepare(folder)
    name = f"Uninsurable-{desktop.version()}-Unreal-BuildKit-Windows-Linux-x64.zip"
    final = output / name
    if final.exists():
        raise FileExistsError(f"Choose another output directory to keep {final}")
    with zipfile.ZipFile(folder / name, "x", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        for path in sources():
            src = ROOT / path
            if src.is_symlink() or not src.resolve().is_relative_to(ROOT):
                raise ValueError(f"Cannot package {src}")
            z.write(src, path)
        z.write(folder / "manifest.json", "Unreal/DesktopInputs/manifest.json")
        for target, files in manifest["targets"].items():
            for item in files:
                z.write(folder / target / item, f"Unreal/DesktopInputs/{target}/{item}")
    with zipfile.ZipFile(folder / name) as z:
        if z.testzip() or len(set(z.namelist())) != len(z.infolist()):
            raise ValueError("Invalid build kit")
        for path in sources():
            if z.read(path) != (ROOT / path).read_bytes():
                raise ValueError(f"Stale kit file {path}")
    os.replace(folder / name, final)
    (output / (name + ".sha256")).write_text(f"{desktop.digest(final)}  {name}\n", encoding="ascii")
    print("Verified build inputs", final)


if __name__ == "__main__":
    output = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / "builds" / desktop.version() / "DesktopKit"
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output, prefix="inputs-") as tmp:
        make_kit(Path(tmp), output)
