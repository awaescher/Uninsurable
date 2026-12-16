"""Smoke-test an extracted Windows or Linux Unreal package on its target GPU."""
import argparse
from pathlib import Path
import platform
import re
import subprocess
import tempfile

import build_desktop as desktop
import check_session


def check_log(label, text):
    if "session finished" not in text or re.search(
        r"SCRIPT ERROR|Fatal error|: Error:|Failed to compile Material|Missing /Game/Surfaces", text
    ):
        raise ValueError(f"Unreal {label} failed")
    if label == "tour":
        for state in ("menu", "live", "pause"):
            if set(re.findall(r"Uninsurable \d+ map (\d) " + state, text)) != set("0123456"):
                raise ValueError(f"Incomplete room tour in {state}")
    elif label == "damage":
        if not re.search(r"moved [1-9]\d{2,}", text) or "map 0 photo" not in text:
            raise ValueError("Missing structural motion or photo transition")
        if "path tracing supported 1" in text and re.findall("Uninsurable photo paths ([01])", text) != ["1", "0"]:
            raise ValueError("Path tracing toggle failed")
    elif label == "column":
        if re.findall(r"Column fixture (\d+) bends \d+ deposits \d+", text) != ["143", "310"]:
            raise ValueError("Incomplete column fixture")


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
    for label, flags in [("tour", ["-UninsurableTour"]), ("damage", ["-UninsurableTest", "-UninsurablePath"]),
                         ("column", ["-UninsurableColumn"])]:
        path = dest / (label + ".log")
        with tempfile.TemporaryDirectory(dir=dest) as profile:
            subprocess.run([game / exe, "-Unattended", "-NoSound", "-NoSplash", "-Windowed",
                            "-ResX=1280", "-ResY=720", "-NoScreenMessages", "-RenderOffscreen",
                            f"-UserDir={profile}", f"-abslog={path}", *flags],
                           cwd=game, check=True, timeout=900)
        check_log(label, path.read_text(encoding="utf-8", errors="replace"))
        print("Verified", label, path)


if __name__ == "__main__":
    main()
