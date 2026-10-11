#!/bin/bash
# Repeated cold-launch stability test. Starts the game N times, checks it at 3/7/15/30/60 s (alive, memory) and scans the
# log for crashes. Never touches a phone unless you pass its serial explicitly.
#   tools/android_startup_soak.sh <adb-serial> <output-dir> [launches=20] [condition=online]
# condition: online | offline | slow (emulator only) | background (Home 1 s after launch, return 3 s later) | game (taps Play)
# Env: HOLD (seconds to keep each launch alive, default 60).
SER="$1"; OUT="$2"; N="${3:-20}"; COND="${4:-online}"; HOLD="${HOLD:-60}"
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
PKG=com.snakeshift.game
mkdir -p "$OUT"
a() { "$ADB" -s "$SER" "$@"; }
launch() { a shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
pss() { a shell dumpsys meminfo "$PKG" 2>/dev/null | grep -m1 "TOTAL PSS" | awk '{print int($3/1024)}'; }
read W H <<< "$(a shell wm size | tr -d '\r' | grep -oE '[0-9]+x[0-9]+' | tail -1 | tr 'x' ' ')"
case "$COND" in
  offline) a shell cmd connectivity airplane-mode enable >/dev/null; sleep 3 ;;
  slow) a emu network speed gsm >/dev/null 2>&1; a emu network delay gsm >/dev/null 2>&1 ;;
esac
fail=0
for i in $(seq 1 "$N"); do
  a shell am force-stop "$PKG"; sleep 2; a logcat -c
  t0=$(date +%s.%N)
  launch
  if [ "$COND" = "background" ]; then sleep 1; a shell input keyevent KEYCODE_HOME; sleep 3; launch; fi
  line="run=$i"; alive_all=yes; last=0
  for t in 3 7 15 30 60; do
    [ "$t" -gt "$HOLD" ] && break
    sleep $((t - last)); last=$t
    if [ "$COND" = "game" ] && [ "$t" = 15 ]; then a shell input tap $((W/2)) $((H*52/100)); fi
    pid=$(a shell pidof "$PKG" | tr -d '\r')
    if [ -z "$pid" ]; then alive_all=no; line="$line t${t}s=DEAD"; break; fi
    line="$line t${t}s=$(pss)MB"
  done
  a logcat -d > "$OUT/logcat_${COND}_$i.txt"
  a shell dumpsys activity exit-info "$PKG" 2>/dev/null | grep -m2 -E "reason=" > "$OUT/exit_${COND}_$i.txt"
  bad=$(grep -E "FATAL EXCEPTION|SIGSEGV|SIGABRT|Fatal signal|ANR in|am_crash|am_anr|SCRIPT ERROR|USER ERROR|Process .*$PKG.* has died" "$OUT/logcat_${COND}_$i.txt" | grep -v "DEVELOPMENT ad" | head -n 2 | cut -c1-140 | tr '\n' '|')
  [ "$alive_all" = no ] && fail=$((fail+1))
  echo "$line alive=$alive_all problems=[$bad]"
done
case "$COND" in
  offline) a shell cmd connectivity airplane-mode disable >/dev/null ;;
  slow) a emu network speed full >/dev/null 2>&1; a emu network delay none >/dev/null 2>&1 ;;
esac
echo "SOAK $COND: $N launches, $fail not alive"
