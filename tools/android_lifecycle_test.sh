#!/bin/bash
# Android lifecycle checks on an EMULATOR (some steps use emulator-only commands): warm start, app switch, screen off/on,
# notification shade, incoming call, low-memory trim, process kill + restore, rotation request, "don't keep activities",
# window resize, Back on the menu. After every step: is the process alive, does the screen show content (PNG size, a black
# screen is tiny), and are there crash lines in the log. Display size/density and the global settings are restored at the end.
#   tools/android_lifecycle_test.sh <emulator-serial> <output-dir>      (the APK must be installed)
S="$1"; OUT="$2"; mkdir -p "$OUT"
A="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"; PKG=com.snakeshift.game
a() { "$A" -s "$S" "$@"; }
launch() { a shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
fails=0
step() {  # name, settle seconds
  sleep "${2:-3}"
  local pid; pid=$(a shell pidof $PKG | tr -d '\r')
  a exec-out screencap -p > "$OUT/$1.png"
  local bytes; bytes=$(stat -c %s "$OUT/$1.png" 2>/dev/null || wc -c < "$OUT/$1.png")
  local bad; bad=$(a logcat -d | grep -E "FATAL EXCEPTION|SIGSEGV|Fatal signal|ANR in|SCRIPT ERROR" | head -n 2 | cut -c1-130 | tr '\n' '|')
  local ok=PASS; { [ -z "$pid" ] || [ "$bytes" -lt 60000 ] || [ -n "$bad" ]; } && { ok=FAIL; fails=$((fails+1)); }
  echo "$ok $1: alive=${pid:+yes} screen_png=${bytes}B problems=[$bad]"
}
a shell am force-stop $PKG; a logcat -c; launch; step cold_start 16
a shell input keyevent KEYCODE_HOME; sleep 2; launch; step home_and_back 4
a shell am start -a android.settings.SETTINGS >/dev/null 2>&1; sleep 3; launch; step app_switch_settings 4
a shell input keyevent KEYCODE_SLEEP; sleep 4; a shell input keyevent KEYCODE_WAKEUP; a shell wm dismiss-keyguard >/dev/null 2>&1; step screen_off_on 4
a shell cmd statusbar expand-notifications; sleep 2; a shell cmd statusbar collapse; step notification_shade 3
a emu gsm call 5551234 >/dev/null 2>&1; sleep 4; a emu gsm cancel 5551234 >/dev/null 2>&1; step incoming_call 4
a shell am send-trim-memory $PKG RUNNING_CRITICAL >/dev/null 2>&1; step trim_memory_critical 3
a shell am send-trim-memory $PKG COMPLETE >/dev/null 2>&1; step trim_memory_complete 3
a shell input keyevent KEYCODE_HOME; sleep 2; a shell am kill $PKG; sleep 2; launch; step killed_in_background_then_restored 14
a shell settings put system accelerometer_rotation 0; a shell settings put system user_rotation 1; step rotation_landscape_request 4
a shell settings put system user_rotation 0; a shell settings put system accelerometer_rotation 1
a shell settings put global always_finish_activities 1; a shell input keyevent KEYCODE_HOME; sleep 2; launch; step dont_keep_activities 14
a shell settings put global always_finish_activities 0
a shell wm size 720x1280; a shell wm density 320; step resize_720x1280 14
a shell wm size 1080x1920; a shell wm density 420; step resize_1080x1920 14
a shell wm size reset; a shell wm density reset; step resize_back_to_default 14
a shell input keyevent KEYCODE_BACK; sleep 3
pid=$(a shell pidof $PKG | tr -d '\r'); echo "INFO back_on_menu: process ${pid:+still running}${pid:-ended (the game quits on Back from the main menu, by design)}"
echo "LIFECYCLE: $fails step(s) failed"
