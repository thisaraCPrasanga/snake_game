#!/bin/sh
# Usage: tools/ui.sh <scene-name> [resolution]   (screenshots go to $SHOT_DIR)
GODOT="${GODOT:-/d/Downloads/godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --path . res://tools/$1.tscn --resolution ${2:-540x960} 2>&1 | grep -v "OpenGL\|Godot Engine\|^\s*$"
