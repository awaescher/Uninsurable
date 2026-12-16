"""Build the Unreal desktop packages natively or cross-compile Linux on Windows."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import zipfile

import check_session

ROOT = Path(__file__).resolve().parents[2]
UE = ROOT / "Unreal"
PROJECT = UE / "Uninsurable.uproject"
INPUTS = UE / "DesktopInputs"
TARGETS = {"Windows": "Win64", "Linux": "Linux"}
SIM = Path("Uninsurable/Content/Simulation")


def digest(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def documents():
    media = re.findall(r"!\[[^\]]*\]\((docs/[\w.-]+)\)", (ROOT / "README.md").read_text(encoding="utf-8"))
    return ["VERSION", "CREDITS.md", "BUILDS.md", "README.md", "docs/floor-plan.svg", "i18n/OFL.txt",
            "docs/licenses/Godot-LICENSE.txt", "docs/licenses/Godot-COPYRIGHT.txt", *media]


def simulation(target):
    return "Simulation.exe" if target == "Windows" else "Simulation"


def launchers(target):
    folder = Path("Uninsurable/Binaries") / TARGETS[target]
    if target == "Windows":
        return Path("Uninsurable.exe"), folder / "Uninsurable.exe"
    return Path("Uninsurable.sh"), folder / "Uninsurable"


def check_binary(path, target):
    """Check the application itself too. A launcher alone is insufficient."""
    with path.open("rb") as stream:
        header = stream.read(64)
        if target == "Windows" and header.startswith(b"MZ") and len(header) == 64:
            stream.seek(struct.unpack_from("<I", header, 60)[0])
            if stream.read(6) == b"PE\x00\x00\x64\x86":
                return
        if target == "Linux" and header.startswith(b"\x7fELF\x02\x01") and header[18:20] == b"\x3e\x00":
            return
    raise ValueError(f"Expected {target} x64 executable at {path}")


def version():
    value = (ROOT / "VERSION").read_text().strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+", value):
        raise ValueError("Invalid VERSION")
    if f"ProjectVersion={value}" not in (UE / "Config/DefaultGame.ini").read_text().splitlines():
        raise ValueError("ProjectVersion must match VERSION")
    return value


def install_input(source, dest, target):
    """The staged folder is NonUFS. Never let a previous target leak into it."""
    required = {simulation(target), "Simulation.pck", "UninsurableUI.otf"}
    check_binary(source / simulation(target), target)
    dest.mkdir(parents=True, exist_ok=True)
    for name in required:
        shutil.copyfile(source / name, dest / name)
    other = dest / ("Simulation" if target == "Windows" else "Simulation.exe")
    other.unlink(missing_ok=True)
    if target == "Linux":
        (dest / "Simulation").chmod(0o755)
    if {p.name for p in dest.iterdir() if p.name != ".DS_Store"} != required:
        raise ValueError(f"Unexpected files in {dest}. Inspect the simulation directory.")


def validate_game(game, target, source):
    launcher, exe = launchers(target)
    check_binary(game / exe, target)
    if target == "Windows":
        check_binary(game / launcher, target)
    elif not (game / launcher).read_bytes().startswith(b"#!"):
        raise ValueError("Missing Linux launcher")
    if not any((game / "Uninsurable/Content/Paks").glob("*.pak")):
        raise ValueError("Missing cooked Unreal content")
    folder = game / SIM
    names = {simulation(target), "Simulation.pck", "UninsurableUI.otf"}
    if {p.name for p in folder.iterdir() if p.name != ".DS_Store"} != names:
        raise ValueError("Missing or mixed simulation files")
    for name in names:
        if digest(folder / name) != digest(source / name):
            raise ValueError(f"Stale {target} simulation asset {name}")


def package(game, target, source, output):
    validate_game(game, target, source)
    current = version()
    archive = output / f"Uninsurable-{current}-Unreal-{target}-x64.zip"
    executable = {*launchers(target), SIM / simulation(target)}
    with zipfile.ZipFile(archive, "x", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        for path in sorted(game.rglob("*")):
            if not path.is_file() or path.name.startswith(".") or path.suffix.lower() in (".pdb", ".debug", ".sym"):
                continue
            relative = path.relative_to(game)
            if not path.resolve().is_relative_to(game.resolve()):
                raise ValueError(f"File outside the archive root: {relative}")
            entry = zipfile.ZipInfo.from_file(path, relative.as_posix())
            entry.compress_type = zipfile.ZIP_DEFLATED
            # A Windows host supplies no POSIX mode for Linux executables.
            if target == "Linux":
                entry.create_system = 3
                run = relative in executable or path.suffix == ".sh" or bool(path.stat().st_mode & 0o111)
                entry.external_attr = (stat.S_IFREG | (0o755 if run else 0o644)) << 16
            with path.open("rb") as src, z.open(entry, "w") as dst:
                shutil.copyfileobj(src, dst, 1024 * 1024)
        for name in documents():
            z.write(ROOT / name, name)
    with zipfile.ZipFile(archive) as z:
        if z.testzip() or len(set(z.namelist())) != len(z.infolist()):
            raise ValueError(f"Damaged or duplicate archive entry in {archive.name}")
        for name in documents():
            if z.read(name) != (ROOT / name).read_bytes():
                raise ValueError(f"Stale document {name}")
        for path in executable:
            entry = z.getinfo(path.as_posix())
            if target == "Linux" and not entry.external_attr >> 16 & stat.S_IXUSR:
                raise ValueError(f"Missing execute permission for {path}")
    return archive


def toolchain(engine, host):
    meta = json.loads((engine / "Build/Build.version").read_text(encoding="utf-8-sig"))
    if (meta["MajorVersion"], meta["MinorVersion"]) != (5, 9):
        raise ValueError("Uninsurable requires Unreal Engine 5.9")
    batch = engine / "Build/BatchFiles"
    if host == "Windows":
        build, uat = batch / "Build.bat", batch / "RunUAT.bat"
        editor = engine / "Binaries/Win64/UnrealEditor-Cmd.exe"
    else:
        build, uat = batch / "Linux/Build.sh", batch / "RunUAT.sh"
        editor = engine / "Binaries/Linux/UnrealEditor"
    for path in (build, uat, editor):
        if not path.is_file():
            raise FileNotFoundError(path)
    return build, uat, editor


def run(*args):
    print("Running", *args, flush=True)
    subprocess.run(args, cwd=ROOT, check=True)


def archive_root(archive, target):
    # UAT skips the platform subdirectory when any ancestor already starts
    # with the platform name, including our Windows-*/Linux-* scratch folders.
    launcher, _ = launchers(target)
    roots = [p for p in (archive, *archive.iterdir()) if p.is_dir() and (p / launcher).is_file()]
    if len(roots) != 1:
        raise ValueError(f"Expected exactly one {target} game in {archive}")
    return roots[0]


def build_game(uat, target, work, source, host):
    dest = UE / "Content/Simulation"
    install_input(source, dest, target)
    archive = work / "archive"
    run(uat, "BuildCookRun", f"-project={PROJECT}", "-noP4", "-unattended", "-utf8output",
        f"-platform={TARGETS[target]}", "-clientconfig=Development", "-build", "-cook",
        "-map=/Engine/Maps/Entry", "-stage", "-pak", "-package", "-archive", "-nodebuginfo",
        f"-archivedirectory={archive}", f"-stagingdirectory={work / 'staging'}",
        *(["-prereqs"] if target == "Windows" else []))
    game = archive_root(archive, target)
    archive = package(game, target, source, work)
    if host == target:
        check_session.check(game / SIM)
    return archive


def verify_inputs(folder, targets):
    meta = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    if meta["version"] != version():
        raise ValueError("The simulation and game versions differ")
    for target in targets:
        check_binary(folder / target / simulation(target), target)
        for name in (simulation(target), "Simulation.pck", "UninsurableUI.otf"):
            if digest(folder / target / name) != meta["targets"][target][name]:
                raise ValueError(f"Corrupt {target} input {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=os.environ.get("UE_ENGINE"))
    parser.add_argument("--output", type=Path)
    parser.add_argument("--targets", choices=list(TARGETS), nargs="+")
    args = parser.parse_args()
    host = platform.system()
    if host not in TARGETS or platform.machine().lower() not in ("x86_64", "amd64"):
        parser.error("Use an x64 Windows or Linux build host. On macOS run make_desktop_kit.py.")
    targets = args.targets or (list(TARGETS) if host == "Windows" else ["Linux"])
    if host == "Linux" and "Windows" in targets:
        parser.error("Building Win64 requires Windows")
    if not args.engine:
        parser.error("Set UE_ENGINE to the Unreal 5.9 Engine directory or pass --engine")
    build, uat, editor = toolchain(args.engine.resolve(), host)
    output = (args.output or ROOT / "builds" / version() / "Desktop").resolve()
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output, prefix="prep-") as tmp:
        if INPUTS.is_dir():
            verify_inputs(INPUTS, targets)
            inputs = INPUTS
        else:
            import stage
            inputs = Path(tmp)
            stage.stage_targets({target: inputs / target for target in targets})
        run(build, "UninsurableEditor", TARGETS[host], "Development",
            f"-Project={PROJECT}", "-WaitMutex", "-NoHotReloadFromIDE")
        run(editor, PROJECT, "-run=pythonscript", f"-script={UE / 'Tools/materials.py'}",
            "-NullRHI", "-unattended", "-nop4", "-nosound")
        for target in targets:
            with tempfile.TemporaryDirectory(dir=output, prefix=target+"-") as scratch:
                archive = build_game(uat, target, Path(scratch), inputs / target, host)
                final = output / archive.name
                if final.exists() and digest(final) != digest(archive):
                    raise FileExistsError(f"Keeping {final}. Select a fresh --output directory.")
                checksum = digest(archive)
                os.replace(archive, final)
                (output / f"Unreal-{target}-x64-SHA256SUMS.txt").write_text(
                    f"{checksum}  {final.name}\n", encoding="ascii", newline="\n")
                print("Verified package", final, flush=True)


if __name__ == "__main__":
    main()
