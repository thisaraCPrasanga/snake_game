#!/bin/sh
# Re-registers classes and loads the project headless; prints only errors.
GODOT="${GODOT:-/d/Downloads/godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . --quit-after 3 2>&1 | grep -v "^\s*$" | grep -v "Godot Engine"
