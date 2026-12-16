#!/bin/sh
set -eu
previous=$(git describe --tags --abbrev=0 --match 'v[0-9]*' --exclude "v$1" HEAD 2>/dev/null || true)
range=HEAD
if [ -n "$previous" ]; then range="$previous..HEAD"; fi
printf 'Uninsurable %s · Godot for Windows, macOS and Linux\n\n' "$1"
git log --no-merges --reverse --format='* %s' "$range"
