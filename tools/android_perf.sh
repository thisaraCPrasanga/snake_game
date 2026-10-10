#!/bin/bash
# Frame-rate check on a connected phone: starts a run, steers in a rough square loop for ~40 s, prints the PERF lines.
#   tools/android_perf.sh <adb-serial>      (install a --ads test build first; the game prints PERF lines in test builds)
S="$1"; PKG=com.snakeshift.game
A="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"; a() { "$A" -s "$S" "$@"; }
read W H <<< "$(a shell wm size | tr -d '\r' | grep -oE '[0-9]+x[0-9]+' | tail -1 | tr 'x' ' ')"
a shell am force-stop $PKG; sleep 1; a logcat -c
a shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n $PKG/com.godot.game.GodotAppLauncher >/dev/null 2>&1; sleep 14
a shell input tap $((W/2)) $((H*50/100)); sleep 5
CX=$((W/2)); CY=$((H/2))
for round in 1 2 3 4 5 6 7 8; do
  a shell input swipe $((CX-200)) $CY $((CX+200)) $CY 60; sleep 1.4
  a shell input swipe $CX $((CY-200)) $CX $((CY+200)) 60; sleep 1.4
  a shell input swipe $((CX+200)) $CY $((CX-200)) $CY 60; sleep 1.4
  a shell input swipe $CX $((CY+200)) $CX $((CY-200)) 60; sleep 1.4
done
a logcat -d | grep "PERF" | sed 's/.*PERF/PERF/'
