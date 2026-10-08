#!/bin/bash
# Plays the game on one emulator/device, then stress-tests it and checks the logs for crashes.
#   tools/android_devtest.sh <adb-serial> <output-dir>      (the APK must already be installed)
# Needs an emulator started with a real GPU (-gpu host); the software GPU cannot run Godot 4 (see README).
# Always launches with the same MAIN/LAUNCHER intent that a launcher icon uses: starting the app one way and
# re-launching it another way makes Godot 4.7 create a second engine instance in the process and crash.
S="$1"; OUT="$2"; mkdir -p "$OUT"
A="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"; PKG=com.snakeshift.game
a() { "$A" -s "$S" "$@"; }
alive() { [ -n "$(a shell pidof $PKG | tr -d '\r')" ] && echo yes || echo NO; }
read W H <<< "$(a shell wm size | tr -d '\r' | grep -oE '[0-9]+x[0-9]+' | tail -1 | tr 'x' ' ')"
a shell am force-stop $PKG; a logcat -c
a shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -f 0x10200000 -n $PKG/com.godot.game.GodotAppLauncher >/dev/null 2>&1; sleep 20
a exec-out screencap -p > "$OUT/menu.png"; echo "menu alive: $(alive)  screen ${W}x${H}"
a shell input tap $((W/2)) $((H*45/100)); sleep 6
CX=$((W/2)); LX=$((W*35/100)); RX=$((W*65/100)); TY=$((H*40/100)); BY=$((H*60/100))
for i in 1 2 3 4 5 6; do
  a shell input swipe $CX $BY $CX $TY 80; sleep 0.5; a shell input swipe $CX $TY $RX $TY 80; sleep 0.5
  a shell input swipe $RX $TY $RX $BY 80; sleep 0.5; a shell input swipe $RX $BY $LX $BY 80; sleep 0.5
done
a exec-out screencap -p > "$OUT/play.png"; echo "playing alive: $(alive)"
timeout 200 "$A" -s "$S" shell monkey -p $PKG --throttle 40 --pct-syskeys 0 --pct-appswitch 0 --pct-nav 0 --pct-majornav 0 -s 5 1500 2>&1 | tail -1
echo "after monkey alive: $(alive)"
a shell input keyevent KEYCODE_HOME; sleep 3; a shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -f 0x10200000 -n $PKG/com.godot.game.GodotAppLauncher >/dev/null 2>&1; sleep 5; echo "after home+resume alive: $(alive)"
a exec-out screencap -p > "$OUT/resume.png"
echo "--- problems:"
a logcat -d | grep -E "FATAL EXCEPTION|SIGSEGV|SIGABRT|ANR in|Fatal signal|SCRIPT ERROR|USER ERROR|createContext|E godot" | grep -v "DEVELOPMENT ad provider\|push_warning\|cached shader\|shader_gles3.cpp:615" | head -8 | cut -c1-220
a shell dumpsys meminfo $PKG | grep -E "TOTAL PSS" | head -1
