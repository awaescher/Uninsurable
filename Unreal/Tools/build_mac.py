"""Build the two local Mac apps concurrently and verify both before handoff."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

import stage
import export

ROOT = stage.ROOT
UE = stage.UE
TOOLS = UE / "Tools"
PROJECT = UE / "Uninsurable.uproject"


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def godot(work, version):
    project = work / "standalone"
    export.prepare(project, version)
    folder = export.export(project, work, "Mac", version)
    return folder / "Uninsurable.app"


def unreal(work, version, engine):
    for filename, key in [("DefaultGame.ini", "ProjectVersion"), ("DefaultEngine.ini", "VersionInfo")]:
        if f"{key}={version}" not in (UE / "Config" / filename).read_text().splitlines():
            raise ValueError(f"{filename} must match VERSION")
    batch = engine / "Build/BatchFiles"
    editor = engine / "Binaries/Mac/UnrealEditor.app/Contents/MacOS/UnrealEditor"
    run(sys.executable, TOOLS / "stage.py")
    run(sys.executable, TOOLS / "check_session.py")
    export.godot(ROOT, "--main-pack", UE / "Content/Simulation/Simulation.pck",
                 "--script", ROOT / "tests/ue_geometry.gd", "--fixed-fps", "90",
                 "--quit-after", "2650", "--", "--smoke", "--menu", require="UE GEOMETRY OK")
    run("bash", batch / "Mac/Build.sh", "UninsurableEditor", "Mac", "Development",
        f"-Project={PROJECT}", "-WaitMutex", "-NoHotReloadFromIDE")
    run(editor, PROJECT, "-run=pythonscript", f"-script={TOOLS / 'materials.py'}",
        "-NullRHI", "-unattended", "-nop4", "-nosound")
    run("bash", batch / "RunUAT.sh", "BuildCookRun", f"-project={PROJECT}", "-noP4",
        "-platform=Mac", "-clientconfig=Development", "-build", "-cook", "-map=/Engine/Maps/Entry",
        "-stage", "-pak", "-package", "-archive", f"-archivedirectory={work / 'archive'}",
        "-unattended", "-NoCodeSign", "-utf8output")
    app = work / "archive/Mac/Uninsurable.app"
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    if (info["CFBundleShortVersionString"] != version or
            info["CFBundleIdentifier"] != "com.awaescher.uninsurable.unreal"):
        raise ValueError("Check the Unreal app's Xcode metadata")
    if info.get("LSEnvironment", {}).get("UE4_FORCE_MALLOC_ANSI") != "1":
        raise ValueError("Check the Unreal Mac launch environment")
    assets = app / "Contents/UE/Uninsurable/Content/Simulation"
    for filename in ["Simulation", "Simulation.pck", "UninsurableUI.otf"]:
        if export.sha(assets / filename) != export.sha(UE / "Content/Simulation" / filename):
            raise ValueError(f"Stale staged resource {filename}")
    if not os.access(assets / "Simulation", os.X_OK):
        raise ValueError("Simulation is not executable")
    run("codesign", "--verify", "--deep", "--strict", app)
    return app


def package(apps, output, version):
    media = re.findall(r"!\[[^\]]*\]\((docs/[\w.-]+)\)", (ROOT / "README.md").read_text())
    output.mkdir(parents=True, exist_ok=True)
    for name, app in apps.items():
        dest = output / name
        dest.mkdir(exist_ok=True)
        for doc in export.DOCUMENTS + media:
            target = dest / doc
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / doc, target)
            if export.sha(target) != export.sha(ROOT / doc):
                raise ValueError(doc)
        (dest / "VERSION").write_text(version + "\n")
        app.rename(dest / app.name)
        run("codesign", "--verify", "--deep", "--strict", dest / app.name)
        zipfile = output / f"Uninsurable-{version}-{name}-macOS.zip"
        run("ditto", "-c", "-k", "--keepParent", dest, zipfile)
        run("unzip", "-tq", zipfile)
    (output / "SHA256SUMS.txt").write_text("".join(
        f"{export.sha(item)}  {item.name}\n" for item in sorted(output.glob("*.zip"))))


def main():
    os.chdir(ROOT)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=os.environ.get("UE_ENGINE"))
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if sys.platform != "darwin" or not args.engine:
        parser.error("Use macOS and specify the 5.9 Engine folder with --engine or UE_ENGINE")
    os.environ.update(LC_ALL="en_US.UTF-8", LANG="en_US.UTF-8")
    sdk = ["xcrun", "--sdk", "macosx"]
    os.environ["SDKROOT"] = subprocess.check_output(sdk + ["--show-sdk-path"], text=True).strip()
    metal = Path(subprocess.check_output(sdk + ["-f", "metal"], text=True).strip())
    os.environ["PATH"] = str(metal.parent) + os.pathsep + os.environ["PATH"]
    version = export.build_version()
    builds = ROOT / "builds"
    builds.mkdir(exist_ok=True)
    dest = args.output or builds / version / "macOS"
    if dest.exists():
        parser.error(f"{dest} already exists. Select a fresh --output directory.")
    with tempfile.TemporaryDirectory(prefix="dual-", dir=builds) as tmp:
        work = Path(tmp)
        with ThreadPoolExecutor(max_workers=2) as pool:
            jobs = {"Godot": pool.submit(godot, work, version),
                    "Unreal": pool.submit(unreal, work, version, args.engine.resolve())}
            apps = {name: job.result() for name, job in jobs.items()}
        package(apps, work / "macOS", version)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(work / "macOS", dest)
    print("Both Mac builds verified in", dest)


if __name__ == "__main__":
    main()
