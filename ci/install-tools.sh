#!/usr/bin/env bash
# Linux x64 runner. Check every download before unpacking it.
set -euo pipefail
bin="$RUNNER_TEMP/uninsurable-tools"
mkdir -p "$bin"
cd "$bin"
download() {
    curl -fsSL --retry 3 "$1" -o "$2"
    echo "$3  $2" | sha256sum --check -
}
if [[ "${1:-}" == "scan" ]]; then
    download "https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz" leaks.tar.gz 551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb
    tar -xzf leaks.tar.gz gitleaks
    echo "$bin" >>"$GITHUB_PATH"
    exit 0
fi
release=4.7.2-stable
base="https://github.com/godotengine/godot-builds/releases/download/$release/Godot_v$release"
download "${base}_linux.x86_64.zip" godot.zip cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4
download "${base}_export_templates.tpz" templates.tpz f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011
unzip -q godot.zip
mv "Godot_v${release}_linux.x86_64" godot
tpl="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$tpl"
unzip -qj templates.tpz 'templates/windows_release*.exe' 'templates/linux_release.*' 'templates/macos.zip' 'templates/version.txt' -d "$tpl"
./godot --version
