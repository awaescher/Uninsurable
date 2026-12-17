#!/bin/sh
set -eu
mkdir -p captures
platform=${1:-Source}
set -- "$platform" "${2:-.}"
project=${2:-.}
if test "$platform" = Source; then
    for fixture in columns supports rubble retention portraits seams gait treads awareness perception traversal abilities dive pins view_art cabin photo; do
        log="$PWD/captures/$platform-$fixture"
        more=""
        if test "$fixture" = supports; then more="--atrium"; fi
        if test "$fixture" = retention; then more="--eden"; fi
        limit=3100
        if test "$fixture" = retention; then limit=4200; fi
        if test "$fixture" = dive; then limit=14000; fi
        if test "$fixture" = pins; then limit=5000; fi
        if test "$fixture" = cabin; then limit=7000; fi
        if ! godot --headless --path "$project" --script "$PWD/tests/$fixture.gd" --fixed-fps 90 --quit-after "$limit" \
                --log-file "$log.log" -- --smoke --menu $more > "$log.txt" 2>&1 ||
           ! grep -q "^$(printf '%s' "$fixture" | tr '[:lower:]' '[:upper:]') OK" "$log.txt" ||
           grep -Eq 'ERROR|Error|FAIL|WARNING' "$log.txt"; then
            tail -40 "$log.txt"
            exit 1
        fi
        grep ' OK' "$log.txt"
    done
fi
for level in Lobby Atrium Spa Office Eden Archive Neon; do
    more=""
    if test "$level" = Atrium; then more="--atrium"; fi
    suite="fixtures feel smoke ground chaos encounter ability studio contact echo debris flight response arsenal core"
    if test "$level" = Spa; then more="--spa"; suite="bath thermal encounter"; fi
    if test "$level" = Office; then more="--office"; suite="folio encounter"; fi
    if test "$level" = Eden; then more="--eden"; suite="district encounter winter"; fi
    if test "$level" = Archive; then more="--archive"; suite="district encounter"; fi
    if test "$level" = Neon; then more="--neon"; suite="district encounter"; fi
    for test_kind in $suite; do
        case "$test_kind" in
            winter) frames=2500; extra="--winter" ;;
            district) frames=680; extra="--district" ;;
            folio) frames=510; extra="--studio-tour" ;;
            thermal) frames=1720; extra="--thermal" ;;
            bath) frames=690; extra="--bath" ;;
            fixtures) frames=425; extra="--fixtures" ;;
            feel) frames=600; extra="--feel" ;;
            core) frames=155; extra="--core" ;;
            arsenal) frames=850; extra="--arsenal" ;;
            response) frames=350; extra="--response" ;;
            flight) frames=520; extra="--flight" ;;
            debris) frames=520; extra="--debris" ;;
            echo) frames=520; extra="--echo" ;;
            contact) frames=520; extra="--contact" ;;
            studio) frames=720; extra="--studio" ;;
            ground) frames=520; extra="--ground" ;;
            ability) frames=1740; extra="--ability" ;;
            smoke) frames=630; extra="" ;;
            chaos) frames=2030; extra="--chaos" ;;
            encounter) frames=1260; extra="--encounter" ;;
        esac
        log="$PWD/captures/$1-$level-$test_kind"
        case "$1" in
            Mac) set -- "$1" "${UNINSURABLE_APP:-builds/Mac/Uninsurable.app}/Contents/MacOS/Uninsurable" ;;
            Linux|Windows) set -- "$1" godot --main-pack "builds/$1/Uninsurable.pck" ;;
            *) set -- "$1" godot --path "$project" ;;
        esac
        platform=$1
        shift
        if ! "$@" --headless --fixed-fps 90 --quit-after "$frames" --log-file "$log.log" -- --smoke $extra $more > "$log.txt" 2>&1; then
            grep -E 'ERROR|Error|FAIL|WARNING' "$log.txt" | head -10
            exit 1
        fi
        printf '%s %s %s ' "$platform" "$level" "$test_kind"
        grep -E 'RESULT [0-9]+ checks, 0 failures' "$log.txt"
        if grep -E 'ERROR|Error|FAIL|WARNING' "$log.txt" | head -4 | grep .; then exit 1; fi
        set -- "$platform"
    done
done
