"""Export from a clean resource tree. Never package editor state or local captures."""
import argparse
import hashlib
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile

from version import build_version

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT", "godot")
PLATFORMS = {
    "Mac": ("macOS-universal", "Uninsurable.zip"),
    "Linux": ("Linux-x64", "Uninsurable.x86_64"),
    "Windows": ("Windows-x64", "Uninsurable.exe"),
    "Linux ARM": ("Linux-arm64", "Uninsurable.arm64"),
    "Windows ARM": ("Windows-arm64", "Uninsurable.exe"),
}
DOCUMENTS = ["README.md", "CREDITS.md", "BUILDS.md", "docs/floor-plan.svg", "i18n/OFL.txt",
             "docs/licenses/Godot-LICENSE.txt", "docs/licenses/Godot-COPYRIGHT.txt"]


def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def godot(folder, *args, require=""):
    result = subprocess.run([GODOT, "--headless", "--path", folder, *args],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode or require not in result.stdout or "ERROR:" in result.stdout:
        print(result.stdout[-3500:])
        raise RuntimeError(f"Godot failed at {args[0]}")
    if require:
        print(next(line for line in result.stdout.splitlines() if require in line))


def copy_resources(project, version):
    project.mkdir()
    for folder in ("art", "scenes", "shaders", "src", "i18n"):
        for path in (ROOT / folder).rglob("*"):
            if not path.is_file() or path.name.startswith(".") or path.suffix == ".translation":
                continue
            if path.is_symlink() or (path.suffix not in {
                ".tres", ".tscn", ".gd", ".uid", ".gdshader", ".gdshaderinc",
                ".import", ".otf", ".jpg", ".png", ".glb", ".wav", ".ogg", ".svg"
            } and path not in (ROOT / "i18n/game.csv", ROOT / "i18n/OFL.txt")):
                raise ValueError(f"Review resource before export: {path.name}")
            dest = project / path.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
    shutil.copyfile("CREDITS.md", project / "CREDITS.md")
    for filename, count in (("project.godot", 1), ("export_presets.cfg", 2)):
        text = Path(filename).read_text()
        text, changes = re.subn(r'^(config/version|application/(?:short_)?version)="[^"]*"$',
                                lambda m: f'{m[1]}="{version}"', text, flags=re.M)
        if changes != count:
            raise ValueError(f"Missing version in {filename}")
        (project / filename).write_text(text)


def prepare(project, version):
    copy_resources(project, version)
    godot(project, "--import")
    godot(project, "--script", ROOT / "tests/start.gd", "--fixed-fps", "90", "--quit-after", "180", "--",
          "--smoke", "--menu", require="STARTUP OK")


def export(project, stage, preset, version):
    platform, filename = PLATFORMS[preset]
    folder = stage / platform
    folder.mkdir()
    print("Exporting", platform, version)
    target = folder / filename
    godot(project, "--export-release", preset, target)
    if preset == "Mac":
        # A ZIP works with the Linux CI host as well as macOS.
        with zipfile.ZipFile(target) as src:
            for info in src.infolist():
                path = Path(src.extract(info, folder))
                if not info.is_dir() and info.external_attr >> 16 & 0o111:
                    path.chmod(0o755)
        target.unlink()
        app = folder / "Uninsurable.app"
        info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
        if info["CFBundleShortVersionString"] != version or info["CFBundleIdentifier"] != "com.awaescher.uninsurable":
            raise ValueError("Unexpected app metadata")
        exe = app / "Contents/MacOS" / info["CFBundleExecutable"]
        exe.chmod(0o755)
        if sys.platform == "darwin":
            subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
    elif preset.startswith("Linux"):
        target.chmod(0o755)
    elif preset.startswith("Windows"):
        shutil.copyfile("ci/Ultra-Benchmark.cmd", folder / "Ultra-Benchmark.cmd")
    pack, = folder.rglob("*.pck")
    godot(project, "--main-pack", pack, "--script", ROOT / "tests/verify.gd", "--",
          sha(Path("CREDITS.md")), version, require="credits_equal=true")
    if preset == "Linux" and sys.platform == "linux":
        test = subprocess.run([target, "--headless", "--fixed-fps", "90", "--quit-after", "510",
                               "--", "--smoke"], check=True, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, text=True)
        if "checks, 0 failures" not in test.stdout or "ERROR:" in test.stdout:
            print(test.stdout[-2000:])
            raise RuntimeError("Linux smoke test did not pass")
    return folder


def package(folder, dest, version):
    media = re.findall(r"!\[[^\]]*\]\((docs/[\w.-]+)\)", Path("README.md").read_text(encoding="utf-8"))
    contents = DOCUMENTS + media
    for name in contents:
        out = folder / name
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(name, out)
    (folder / "VERSION").write_text(version + "\n")
    output = dest / f"Uninsurable-{version}-Godot-{folder.name}.zip"
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        for path in sorted(folder.rglob("*")):
            if path.is_file():
                z.write(path, path.relative_to(folder))
    with zipfile.ZipFile(output) as z:
        if z.testzip() or not set(contents).issubset(z.namelist()):
            raise ValueError(f"Incomplete archive {output}")
        for item in z.infolist():
            if item.filename.endswith((".x86_64", ".arm64")) or "/MacOS/" in item.filename:
                if not item.external_attr >> 16 & stat.S_IXUSR:
                    raise ValueError(f"Missing executable bit in {output}")
    print("Verified", output.name)
    return output


def main():
    os.chdir(ROOT)
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", help="Build this release version without touching the source tree")
    args = parser.parse_args()
    version = build_version(tag="v" + args.version) if args.version else build_version()
    builds = ROOT / "builds"
    builds.mkdir(exist_ok=True)
    dest = ROOT / "dist" / version
    dest.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="export-", dir=builds) as temp:
        stage = Path(temp)
        project = stage / "project"
        prepare(project, version)
        files = []
        for preset in PLATFORMS:
            folder = export(project, stage, preset, version)
            files.append(package(folder, dest, version))
        (dest / "Godot-SHA256SUMS.txt").write_text("".join(f"{sha(f)}  {f.name}\n" for f in files))
    print("Build verified:", dest)


if __name__ == "__main__":
    main()
