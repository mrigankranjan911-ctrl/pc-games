#!/usr/bin/env bash
# Tests one game, then builds its Windows and Mac zips into build/.
# Usage: tools/build.sh <game-folder>     (GODOT = path to the Godot program)
set -euo pipefail
cd "$(dirname "$0")/.."
game=${1%/}
godot=${GODOT:-godot}
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$game/project.godot")
[ -n "$version" ] || { echo "$game/project.godot has no config/version"; exit 1; }
name="$game-v$version"
out="$PWD/build"
logs="$out/logs"
rm -rf "$out/$name-windows" "$out/$name-windows.zip" "$out/$name-mac.zip"
mkdir -p "$out/$name-windows" "$logs"

# Godot can report a script error and still exit 0, so read its output too.
run() {
	local log="$logs/$game-$1.log" path=$2; shift 2
	if ! "$godot" --headless --path "$path" "$@" >"$log" 2>&1 || grep -qE '^(SCRIPT )?ERROR:|FAILED' "$log"; then
		cat "$log"; return 1
	fi
}

run import "$game" --import
# Exports share cache files inside a project, so each works on its own copy.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R "$game" "$work/windows"
cp -R "$game" "$work/macos"
pids=()
if [ -f "$game/tests/run_tests.gd" ]; then
	run tests "$game" -s res://tests/run_tests.gd & pids+=($!)
fi
run windows "$work/windows" --export-release Windows "$out/$name-windows/$game.exe" & pids+=($!)
run macos "$work/macos" --export-release macOS "$out/$name-mac.zip" & pids+=($!)
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
[ "$failed" = 0 ] || exit 1

(cd "$out" && zip -qr "$name-windows.zip" "$name-windows")
rm -r "$out/$name-windows"
ls -l "$out"/"$name"-*.zip
