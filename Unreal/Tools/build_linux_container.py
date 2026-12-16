"""Run the Linux x64 build or just its simulation test from a verified desktop kit."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

from build_desktop import ROOT, digest, verify_inputs, version

ENGINE_IMAGE = "ghcr.io/epicgames/unreal-engine:dev-slim-5.9"
TEST_IMAGE = "python:3.13-slim-bookworm"
BUILD = """
# Compile in a writable directory owned by the image's unprivileged user.
cp -R /project /tmp/game
cd /tmp/game
engine="${UNREAL_ENGINE_ROOT:-/home/ue4/UnrealEngine}/Engine"
for py in "$engine"/Binaries/ThirdParty/Python3/*/Linux/bin/python3 python3.13 python3.12 python3.11 python3; do
    if "$py" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
        "$py" -X utf8 Unreal/Tools/build_desktop.py --engine "$engine" --targets Linux
        cp builds/*/Desktop/*.zip builds/*/Desktop/*-SHA256SUMS.txt /output/
        exit 0
    fi
done
echo 'The image needs Python 3.11 or later.' >&2
exit 1
"""
TEST = """
mkdir -p "$HOME"
cd Unreal/Tools
exec python3 -c 'from pathlib import Path; import check_session; check_session.check(Path("../DesktopInputs/Linux").resolve())'
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--kit", type=Path, default=ROOT / "builds" / version() / "DesktopKit" /
                        f"Uninsurable-{version()}-Unreal-BuildKit-Windows-Linux-x64.zip")
    parser.add_argument("--simulation-only", action="store_true", help="Run the helper under emulation without an engine")
    args = parser.parse_args()
    kit = args.kit.resolve()
    checksum = kit.with_suffix(".zip.sha256").read_text().split()[0]
    if digest(kit) != checksum:
        parser.error("Build kit checksum mismatch")
    image = TEST_IMAGE if args.simulation_only else os.environ.get("UE_LINUX_IMAGE", ENGINE_IMAGE)
    if subprocess.run(["docker", "image", "inspect", image], stdout=subprocess.DEVNULL,
                      stderr=subprocess.DEVNULL).returncode:
        subprocess.run(["docker", "pull", "--platform", "linux/amd64", image], check=True)
    with tempfile.TemporaryDirectory(prefix="ue-linux-", dir=kit.parent) as tmp:
        work = Path(tmp) / "inputs"
        with zipfile.ZipFile(kit) as z:
            z.extractall(work)
        inputs = work / "Unreal/DesktopInputs"
        verify_inputs(inputs, ["Linux"])
        (inputs / "Linux/Simulation").chmod(0o755)
        # Expose only disposable build inputs. Unreal's container runs as ue4.
        work.chmod(0o755)
        run = ["docker", "run", "--rm", "--platform", "linux/amd64", "--network=none",
               "-v", f"{work}:/project:ro", "--workdir", "/project", "--entrypoint", "/bin/bash"]
        if args.simulation_only:
            run += ["--user", "1000:1000", "-e", "HOME=/tmp/user"]
        else:
            source = Path(tmp) / "output"
            source.mkdir()
            # The parent directory is private on the host. Only this empty
            # output mount needs to be writable by the container's uid.
            source.chmod(0o777)
            run += ["-v", f"{source}:/output"]
        subprocess.run([*run, image, "-euc", TEST if args.simulation_only else BUILD], check=True)
        if args.simulation_only:
            print("Linux x64 simulation verified. The renderer was not built.")
            return
        dest = ROOT / "builds" / version() / "Desktop"
        package = source / f"Uninsurable-{version()}-Unreal-Linux-x64.zip"
        sums = source / "Unreal-Linux-x64-SHA256SUMS.txt"
        if package.is_symlink() or sums.is_symlink():
            raise ValueError("Unexpected symlink in the Linux build output")
        if sums.read_text().split() != [digest(package), package.name]:
            raise ValueError("Linux archive checksum mismatch")
        if (dest / package.name).exists() or (dest / sums.name).exists():
            dest.mkdir(parents=True, exist_ok=True)
            dest = Path(tempfile.mkdtemp(prefix="linux-", dir=dest))
        dest.mkdir(exist_ok=True, parents=True)
        for file in (package, sums):
            shutil.move(file, dest / file.name)
        print("Verified", dest / package.name)


if __name__ == "__main__":
    main()
