"""Smoke-test an extracted Windows or Linux Unreal package on its target GPU."""
import argparse
import os
from pathlib import Path
import platform
import re
import shutil
import struct
import subprocess
import tempfile

import build_desktop as desktop
import check_session


def check_log(label, text):
    if "session finished" not in text or re.search(
        r"SCRIPT ERROR|Fatal error|: Error:|Invalid scene command|Failed to compile Material|Missing /Game/Surfaces", text
    ):
        raise ValueError(f"Unreal {label} failed")
    if label == "pointer":
        if "Uninsurable Slate pointer passed" not in text:
            raise ValueError("Missing Slate menu clicks or resume after capture")
        if "Uninsurable local look passed" not in text:
            raise ValueError("The viewport did not turn independently and reconcile with the simulation")
    elif label == "tour":
        for state in ("menu", "live", "pause"):
            if set(re.findall(r"Uninsurable \d+ map (\d) " + state, text)) != set("0123456"):
                raise ValueError(f"Incomplete room tour in {state}")
    elif label == "damage":
        if not re.search(r"moved [1-9]\d{2,}", text) or "map 0 photo" not in text:
            raise ValueError("Missing structural motion or photo transition")
        if "path tracing supported 1" in text and re.findall("Uninsurable photo paths ([01])", text) != ["1", "0"]:
            raise ValueError("Path tracing toggle failed")
    elif label == "lift":
        phases = re.findall(r"Lift fixture (\d+) (\w+) (\w*) open ([\d.]+) won (\w+) charge 3", text)
        expected = [("54", "live", "ACT_LIFT"), ("400", "live", ""), ("558", "live", ""),
                    ("648", "live", "ACT_CLOSE"), ("700", "live", ""), ("756", "live", ""),
                    ("810", "live", ""), ("980", "live", ""), ("1033", "over", "")]
        opening = [float(row[3]) for row in phases]
        if ("Lift dent true" not in text or [row[:3] for row in phases] != expected
                or [row[4] for row in phases] != ["false"] * 8 + ["true"]
                or opening[:4] != [0, 0, 1, 1] or not 0 < opening[4] < 1
                or opening[5:7] != [1, 1] or not 0 < opening[7] < 1 or opening[8] != 0):
            raise ValueError(f"Incomplete elevator sequence: {phases}")
    elif label == "column":
        if not re.search(r"Uninsurable spray parity [1-9]\d+ max", text):
            raise ValueError("Missing comparison of native spray and reference transforms")
        phases = re.findall(r"Column fixture (\d+) bends (\d+) deposits (\d+)", text)
        if ([frame for frame, _, _ in phases] != ["143", "310"]
                or any(int(bends) < 150 or int(chips) < 1000 for _, bends, chips in phases)
                or int(phases[-1][2]) <= int(phases[0][2])):
            raise ValueError("Incomplete column fixture")
        displacement = re.search(r"Column displacement ([0-9.]+)", text)
        if not displacement or not .1 < float(displacement[1]) < .15:
            raise ValueError("Missing or unexpected column displacement")


def simulation_log(host):
    # Unreal's -abslog does not include output from the separate Godot process.
    if host == "Windows":
        data = Path(os.environ["APPDATA"])
    else:
        data = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    return data / "Uninsurable UE/logs/godot.log"


def save_frames(profile, dest, label, text):
    if label == "pointer":
        frames = ["settings"]
    elif label == "lift":
        frames = ["lift-call", "lift-dent", "lift-print", "lift-open", "lift-inside", "lift-close",
                  "lift-blocked", "lift-retry", "lift-resume", "lift-end"]
    elif label == "tour":
        frames = [f"{state}-{i}" for i in range(7) for state in ("map", "game")]
    elif label == "damage":
        frames = ["menu", "live", "fracture", "photo"]
        if "path tracing supported 1" in text:
            frames.append("paths")
    else:
        frames = ["pillar", "chips", "steel"]
    for frame in frames:
        picture, = profile.rglob(f"Review-{frame}.png")
        with picture.open("rb") as stream:
            header = stream.read(24)
        if (picture.stat().st_size < 100000 or not header.startswith(b"\x89PNG\r\n\x1a\n")
                or struct.unpack_from(">II", header, 16) != (2560 if label == "pointer" else 1280, 720)):
            raise ValueError(f"Blank or unexpected resolution in {picture}")
        shutil.copyfile(picture, dest / picture.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path, help="Directory containing the extracted launcher")
    args = parser.parse_args()
    host = platform.system()
    if host not in desktop.TARGETS:
        parser.error("Use a Windows or Linux build on the corresponding host")
    game = args.game.resolve()
    if (game / "VERSION").read_text().strip() != desktop.version():
        raise ValueError("Package and test versions differ")
    _, exe = desktop.launchers(host)
    desktop.check_binary(game / exe, host)
    desktop.check_binary(game / desktop.SIM / desktop.simulation(host), host)
    check_session.check(game / desktop.SIM)
    dest = desktop.ROOT / "captures" / ("Unreal-" + host + "-" + desktop.version())
    dest.mkdir(parents=True, exist_ok=True)
    sim = simulation_log(host)
    for label, flags in [("tour", ["-UninsurableTour"]), ("damage", ["-UninsurableTest", "-UninsurablePath"]),
                         ("column", ["-UninsurableColumn", "-UninsurableCheckSprays"]), ("pointer", ["-UninsurablePointer"]),
                         ("lift", ["-UninsurableLift"])]:
        path = dest / (label + ".log")
        previous = sim.stat().st_mtime_ns if sim.is_file() else None
        path.unlink(missing_ok=True)
        with tempfile.TemporaryDirectory(dir=dest) as profile:
            width = 2560 if label == "pointer" else 1280
            subprocess.run([game / exe, "-Unattended", "-NoSound", "-NoSplash", "-Windowed",
                            f"-ResX={width}", "-ResY=720", "-NoScreenMessages", "-RenderOffscreen",
                            f"-UserDir={profile}", f"-abslog={path}", *flags],
                           cwd=game, check=True, timeout=900)
            if not sim.is_file() or sim.stat().st_mtime_ns == previous:
                raise ValueError(f"Missing fresh simulation log for {label}")
            sidecar = dest / (label + "-simulation.log")
            shutil.copyfile(sim, sidecar)
            text = path.read_text(encoding="utf-8", errors="replace")
            check_log(label, text + "\n" + sidecar.read_text(encoding="utf-8", errors="replace"))
            save_frames(Path(profile), dest, label, text)
        print("Verified", label, path)


if __name__ == "__main__":
    main()
