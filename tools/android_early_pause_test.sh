#!/bin/bash
# Regression test for the "black screen after pressing Home while the game is still loading" bug.
#   tools/android_early_pause_test.sh <adb-serial>      (the APK must already be installed)
# Starts the game, presses Home after 0.7-2.5 s, comes back through the recent-apps switch, and checks that the
# screen is not black. Prints "unique colours N": 1 means a completely black screen (bug), thousands means OK.
S="$1"; PKG=com.snakeshift.game
A="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
a() { "$A" -s "$S" "$@"; }
DIR="$(cygpath -m "${TMPDIR:-/tmp}" 2>/dev/null || echo "${TMPDIR:-/tmp}")"
for t in 0.7 1.0 1.4 2.5; do
  a shell am force-stop $PKG; sleep 1; a shell input keyevent KEYCODE_HOME; sleep 1
  a shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n $PKG/com.godot.game.GodotAppLauncher >/dev/null 2>&1
  sleep $t; a shell input keyevent KEYCODE_HOME; sleep 1.2
  a shell input keyevent KEYCODE_APP_SWITCH; sleep 0.3; a shell input keyevent KEYCODE_APP_SWITCH; sleep 10
  a exec-out screencap -p > "$DIR/early_pause_$t.png"
  python -W ignore -c "
from PIL import Image
im = Image.open(r'$DIR/early_pause_$t.png').convert('RGB').resize((54, 120))
n = len(set(im.getdata()))
print('Home after ${t}s: unique colours', n, 'OK' if n > 50 else 'BLACK SCREEN BUG')"
done
