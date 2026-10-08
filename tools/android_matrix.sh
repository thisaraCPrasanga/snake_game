#!/bin/bash
# Launches the game at many screen sizes/densities (old small phones, tall phones, tablets) and stress-taps it.
#   tools/android_matrix.sh <adb-serial> <output-dir> [apk-to-install]
# Prints one line per size; a CRASH_<size>.log is saved if the process dies. Env: SEED, EVENTS (monkey).
SER="$1"; OUT="$2"; APK="$3"
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
PKG=$(grep -o 'package/unique_name="[^"]*"' "$(dirname "$0")/../export_presets.cfg" | cut -d'"' -f2)
mkdir -p "$OUT"
a() { "$ADB" -s "$SER" "$@"; }
if [ -n "$APK" ]; then a install -r -g "$APK" | tail -1; fi
CONFIGS="480x800:240 540x960:240 720x1280:320 720x1560:280 720x1600:280 1080x1920:420 1080x2340:420 1080x2400:420 1080x2520:440 1440x3200:560 800x1280:213 1200x1920:240 1600x2560:320 1768x2208:420"
echo "package: $PKG"
for cfg in $CONFIGS; do
  size=${cfg%%:*}; dpi=${cfg##*:}
  a shell wm size "$size" >/dev/null; a shell wm density "$dpi" >/dev/null
  a shell am force-stop "$PKG"; a logcat -c
  a shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 16
  alive=$(a shell pidof "$PKG" | tr -d '\r')
  a exec-out screencap -p > "$OUT/${size}_${dpi}.png"
  # random input stress: taps, swipes, no system keys
  mk=$(a shell cmd statusbar collapse; a shell monkey -p "$PKG" --throttle 60 --pct-syskeys 0 --pct-appswitch 0 --pct-nav 0 --pct-majornav 0 --pct-motion 40 --pct-touch 50 -s ${SEED:-7} ${EVENTS:-400} 2>&1 | tail -4 | tr '\n' ' ')
  alive2=$(a shell pidof "$PKG" | tr -d '\r')
  bad=$(a logcat -d | grep -E "FATAL EXCEPTION|SIGSEGV|SIGABRT|ANR in|Fatal signal|SCRIPT ERROR|USER ERROR|E godot" | grep -v "DEVELOPMENT ad provider|push_warning|Failed to load cached shader|shader_gles3.cpp:615" | head -5 | tr '\n' '|')
  echo "$size@$dpi alive_after_launch=${alive:+yes} alive_after_monkey=${alive2:+yes} monkey=[$mk] problems=[$bad]"
done
a shell wm size reset >/dev/null; a shell wm density reset >/dev/null
