"""Test the delivered Mac binaries with isolated profiles, no window and no audio."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import os
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import time
import zipfile


ROOT = Path(__file__).resolve().parents[2]
VERSION = (ROOT / "VERSION").read_text().strip()
BASE = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "builds" / VERSION / "macOS"
LOGS = ROOT / "captures" / ("dual-" + VERSION)


def verify():
    hashes = (BASE / "SHA256SUMS.txt").read_text().splitlines()
    if len(hashes) != 2:
        raise ValueError("Expected checksums of both archives")
    for line in hashes:
        expected, filename = line.split()
        with (BASE / filename).open("rb") as source:
            if hashlib.file_digest(source, "sha256").hexdigest() != expected:
                raise ValueError(filename)
    for variant in ["Godot", "Unreal"]:
        app = BASE / variant / "Uninsurable.app"
        subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
        archive = BASE / f"Uninsurable-{VERSION}-{variant}-macOS.zip"
        with zipfile.ZipFile(archive) as z:
            for file in ("VERSION", "CREDITS.md", "BUILDS.md", "README.md", "i18n/OFL.txt",
                         "docs/impact.gif", "docs/floor-plan.svg"):
                if z.read(f"{variant}/{file}") != (ROOT / file).read_bytes():
                    raise ValueError(f"{variant} has an outdated {file}")
            info = plistlib.loads(z.read(f"{variant}/Uninsurable.app/Contents/Info.plist"))
            if info["CFBundleShortVersionString"] != VERSION:
                raise ValueError(f"{variant} has an outdated version")


def test_godot():
    app = BASE / "Godot/Uninsurable.app"
    with (LOGS / "godot.log").open("w") as out:
        subprocess.run(["sh", "tests/check-batch.sh", "Mac"], cwd=ROOT, check=True,
                       env=dict(os.environ, UNINSURABLE_APP=str(app.resolve())), stdout=out,
                       stderr=subprocess.STDOUT, timeout=900)
    runs = re.findall(r"RESULT (\d+) checks, 0 failures", (LOGS / "godot.log").read_text())
    if len(runs) < 42:
        raise ValueError("Incomplete Mac smoke suite")
    print("Godot", len(runs), "runs,", sum(map(int, runs)), "checks")


def test_simulation():
    sim = BASE / "Unreal/Uninsurable.app/Contents/UE/Uninsurable/Content/Simulation/Simulation"
    checks = 0
    for args in ["--core", "--chaos", "--atrium --fixtures", "--spa --thermal", "--office --studio-tour",
                 "--eden --winter", "--archive --district", "--neon --district"]:
        result = subprocess.run([sim, "--headless", "--fixed-fps", "90", "--quit-after", "2650",
                                 "--", "--smoke", *args.split()], stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, timeout=120)
        (LOGS / ("simulation" + args.replace(" ", "") + ".log")).write_text(result.stdout)
        count = re.search(r"RESULT (\d+) checks, 0 failures", result.stdout)
        if result.returncode or not count or re.search("ERROR:|WARNING:|FAIL", result.stdout):
            raise ValueError(f"Packaged simulation failed {args}")
        checks += int(count[1])
    print("Unreal simulation", checks, "checks")


def render():
    app = BASE / "Unreal/Uninsurable.app"
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    bundle = info["CFBundleIdentifier"]
    # Direct execution bypasses Launch Services. Apply the same app-local
    # allocator selection as a Finder launch, without changing the host.
    if info.get("LSEnvironment", {}).get("UE4_FORCE_MALLOC_ANSI") != "1":
        raise ValueError("Missing Mac allocator setting")
    environment = dict(os.environ, UE4_FORCE_MALLOC_ANSI="1")
    root = Path.home() / "Library/Containers" / bundle / "Data"
    source = root / "Library/Application Support/Epic/Uninsurable/Saved/Screenshots/Mac"
    for label, flags in [("tour", ["-UninsurableTour"]), ("damage", ["-UninsurableTest", "-UninsurablePath"]),
                         ("wardrobe", ["-UninsurableWardrobe"]),
                         ("column", ["-UninsurableColumn", "-LogCmds=LogStreaming Verbose"]),
                         ("standard", ["-UninsurableFraming"]), ("wide", ["-UninsurableFraming"])]:
        width = 2560 if label == "wide" else 1280
        path = LOGS / (label + ".log")
        start = time.time()
        with path.open("w") as out:
            subprocess.run([app / "Contents/MacOS/Uninsurable", "-Unattended", "-NoSound", "-NoSplash",
                            "-Windowed", f"-ResX={width}", "-ResY=720", "-NoScreenMessages", "-stdout",
                            "-FullStdOutLogOutput", "-RenderOffscreen", *flags],
                           stdout=out, stderr=subprocess.STDOUT, check=True, timeout=600, env=environment)
        log = path.read_text(errors="replace")
        if "LogInit: Allocator: ANSI" not in log:
            raise ValueError(f"Unreal did not select the Mac allocator in {path}")
        if "Uninsurable Mac memory startup completed before game thread" not in log:
            raise ValueError(f"Unreal missed the early Mac memory tracker shutdown in {path}")
        if "session finished" not in log or re.search(
            "SCRIPT ERROR|Fatal error|: Error:|resources still in use at exit|Invalid scene|Failed to compile Material|Missing /Game/Surfaces", log
        ):
            raise ValueError(f"Check Unreal session in {path}")
        if label == "tour":
            for state in ("menu", "live", "pause"):
                if set(re.findall(r"Uninsurable \d+ map (\d) " + state, log)) != set("0123456"):
                    raise ValueError(f"Missing room in {state}")
            ids = [f"{state}-{i}" for i in range(7) for state in ("map", "game")]
        elif label in ("standard", "wide"):
            expected = {"frame-single": 72, "frame-open": 72, "frame-near": 51, "frame-photo": 52,
                        "frame-side": 42, "frame-face": 32, "frame-pair": 72}
            if re.findall(r"Wardrobe portrait (\w+)", log) != ["side", "face"]:
                raise ValueError(f"Missing avatar inspection in {path}")
            ids = list(expected)
            frames = re.findall(r"Uninsurable framing ([\w-]+) (\d+x\d+) source ([\d.]+) world ([\d.]+) first ([\d.]+)", log)
            if [x[0] for x in frames] != ids or "map 0 photo" not in log:
                raise ValueError(f"Incomplete camera sequence in {path}")
            for name, size, *angles in frames:
                if size != f"{width}x720" or any(abs(float(a) - expected[name]) > .05 for a in angles):
                    raise ValueError(f"Incorrect projection in {path} for {name}: {size}, {angles}")
        elif label == "wardrobe":
            ids = [f"pose-{i}" for i in range(15)] + ["pose-open", "pose-quick"]
            poses = re.findall(r"Wardrobe pose (\w+)", log)
            if poses != "0 open 0 2 3 4 1 8 7 9 6 5 10 12 13 14 15 quick".split():
                raise ValueError(f"Unexpected first-person sequence in {path}: {poses}")
        elif label == "column":
            ids = ["pillar", "chips", "steel"]
            # On Metal a new hit shader can stall the entire first break.
            # Check resource ordering, independent of GPU speed or the driver cache.
            early, marker, late = log.partition("Uninsurable column 84 ")
            if not marker:
                raise ValueError(f"No intact column interval in {path}")
            for family in ("PaintedMetal", "Gravel", "Dust"):
                resource = f"GameThread: LoadCompleted: /Game/Surfaces/M_{family} "
                if resource not in early or resource in late:
                    raise ValueError(f"Check preload of {family} in {path}")
            phases = re.findall(r"Column fixture (\d+) bends (\d+) deposits (\d+)", log)
            displacement = re.search(r"Column displacement ([0-9.]+)", log)
            if not displacement or not .1 < float(displacement[1]) < .15:
                raise ValueError(f"Unbounded or missing deformation in {path}")
            if ([frame for frame, _, _ in phases] != ["143", "310"]
                    or any(int(bends) < 150 or int(chips) < 1000 for _, bends, chips in phases)
                    or int(phases[-1][2]) <= int(phases[0][2])):
                raise ValueError(f"Incomplete pillar stress scenario: {phases}")
        else:
            ids = ["menu", "fracture", "live", "photo"]
            if not re.search(r"moved [1-9]\d{2,}", log) or "map 0 photo" not in log:
                raise ValueError("No substantial structural motion or photo transition")
            if "path tracing supported 1" in log:
                if re.findall("Uninsurable photo paths ([01])", log) != ["1", "0"]:
                    raise ValueError("Path tracing unavailable in the cooked viewport")
                ids.append("paths")
        for stem in ids:
            picture = source / f"Review-{stem}.png"
            if picture.stat().st_mtime < start or picture.stat().st_size < 100000:
                raise ValueError(f"Stale or blank frame {picture}")
            with picture.open("rb") as png:
                png.seek(16)
                if struct.unpack(">II", png.read(8)) != (width, 720):
                    raise ValueError(f"Unexpected output size in {picture}")
            output = LOGS / label if label in ("standard", "wide") else LOGS
            output.mkdir(exist_ok=True)
            shutil.copyfile(picture, output / picture.name)
        print("Unreal", label, len(ids), "fresh frames")


if __name__ == "__main__":
    LOGS.mkdir(parents=True, exist_ok=True)
    verify()
    with ThreadPoolExecutor(max_workers=3) as pool:
        for task in [pool.submit(f) for f in (test_godot, test_simulation, render)]:
            task.result()
    print("Verified", BASE)
