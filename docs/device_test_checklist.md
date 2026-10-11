# Snake Shift: physical device test checklist

For phones that were not available during the automated testing (Xiaomi / Redmi / POCO, OPPO, Vivo, Realme, Motorola,
Pixel, tablets, foldables). Fill one copy per device. Every row ends as PASS, FAIL, BLOCKED or NOT TESTED, with the evidence
(file name or log line). Do not mark PASS from memory.

## 0. Device record

| Field | Value |
|---|---|
| Manufacturer / model | |
| Android version, security patch | |
| MIUI / HyperOS / One UI / ColorOS version | |
| Chipset, GPU (`adb shell getprop ro.hardware`, `dumpsys SurfaceFlinger \| grep GLES`) | |
| RAM (`adb shell cat /proc/meminfo \| head -1`) | |
| Screen size, density (`adb shell wm size`, `wm density`) | |
| Navigation mode (gesture / three buttons) | |
| Game build (version name/code, ads environment: test / production) | |
| Battery saver on/off, "Don't keep activities" on/off | |

## 1. Prepare (Xiaomi / Redmi / POCO especially)

1. Install the build under test: `adb install -r <apk>` (or the Play internal/closed-testing link).
2. Settings > Apps > Snake Shift > Battery saver: set **No restrictions** for one run, **Battery saver (default)** for another.
3. Same page: **Autostart** off and on (both runs). On MIUI, also test with "Turn on MIUI optimization" in Developer options on and off.
4. Keep the phone connected over USB with debugging allowed; clear the log before each run: `adb logcat -c`.

## 2. Delayed-close test (the "closes after about 7 seconds" bug class)

Run `tools/android_startup_soak.sh <serial> out 20 online` (HOLD=60 default) from a PC with bash and adb. It cold-starts the game
20 times, keeps each run 60 s and records liveness and memory at 3/7/15/30/60 s plus any crash lines. Then repeat with
`offline`, `background` and `game` as the 4th argument. Never run it against a phone whose save you need: it only force-stops
and relaunches the game (the save is not touched), but monkey input is not used by this script.

| Test | Expected | Result | Evidence |
|---|---|---|---|
| 20 cold launches, online, 60 s each | all alive, no `FATAL EXCEPTION`, no `Fatal signal` | | `out/logcat_online_*.txt` |
| 20 cold launches, airplane mode | all alive, menu works, banner space reserved but empty | | |
| 20 launches, Home 1 s after launch, return 3 s later | all alive, no black screen | | |
| 20 launches straight into play | all alive | | |
| Slow network (throttle Wi-Fi or use a weak mobile signal) | all alive, no freezing | | |
| If one run dies: `adb shell dumpsys activity exit-info com.snakeshift.game` and `adb bugreport out/bugreport.zip` | exit reason recorded (CRASH / ANR / LOW_MEMORY / USER_REQUESTED) | | |

## 3. Graphics and performance

1. Play 5 minutes in Survival at the highest speed with the banner visible, USB connected.
2. `adb logcat -d | grep PERF` prints, every 5 seconds: `PERF fps=.. p50=.. p95=.. p99=.. max=.. script_ms=.. draws=.. objects=..`
   and `PERF HITCH` lines (frames over 50 ms with the save/ad event just before them). Test builds only.
3. Record fps, p95, p99, max for the worst 5 s sample and the number of HITCH lines. Check for black/garbled areas, missing
   arena art, wrong colours (screenshot: `adb exec-out screencap -p > shot.png`).

| Check | Result | Evidence |
|---|---|---|
| Arena, snake, orbs and logo drawn correctly (no black squares, no flicker) | | |
| fps >= 55 on average, p99 below 33 ms | | |
| No `E godot` / `GL_` errors in `adb logcat -d \| grep -E "godot\|GLES\|Adreno\|Mali\|PowerVR"` | | |

## 4. Gameplay and UI

Complete one run in each mode (Classic, Survival, Endless, Boss battle, Daily adventure, Bonus world): movement, turning,
swipe controls and arrow keys, eating, abilities, pause/resume, crash, revive, result screen, restart.

| Check | Result |
|---|---|
| Arrow keys and swipes respond at once; rapid taps are not lost | |
| Nothing is hidden by the status bar, the camera cut-out, the navigation bar or the banner | |
| Three-button navigation: first tap after swiping the bar into view | |
| Back on the menu closes the game; Back in play pauses; Back in a pop-up closes it | |
| Settings: sound, music, vibration, quality, control style work and are remembered after a restart | |

## 5. Ads (test ads only, never click live ads)

| Check | Result |
|---|---|
| Banner loads on the main menu and stays at the bottom; it is hidden as soon as a run starts and during pause, revive and result; it returns on the menu | |
| Airplane mode: no banner, game fully playable, banner appears after the connection returns | |
| Rewarded ad (revive): plays, closing early gives no reward, finishing gives exactly one revive | |
| Home/lock during the ad, then return: the game recovers, no double reward | |
| Consent form (UMP) appears for an EEA test device and the game still starts afterwards | |

## 6. Lifecycle

Home and return, recent apps and return, screen off/on, notification shade, incoming call (during play), phone locked for
10 minutes, rotate the phone (the game must stay portrait on phones), split-screen (tablet), "Don't keep activities" on.

| Check | Result |
|---|---|
| Progress (coins, high score, unlocks) is still there after each | |
| No crash or ANR (`adb logcat -d \| grep -E "FATAL\|ANR in"`) | |

## 7. Long sessions, battery, heat

| Check | Result | Evidence |
|---|---|---|
| 15 minutes of play: fps stays stable, no growth in `adb shell dumpsys meminfo com.snakeshift.game \| grep TOTAL` (sample every 5 min) | | |
| 30 minutes of play: same | | |
| Battery drop for 30 minutes at the same brightness (`adb shell dumpsys battery`) | | |
| Phone temperature after 15/30 min (`adb shell dumpsys battery \| grep temperature`, tenths of a degree) | | |
| Battery saver on: game still runs, frame rate noted | | |

## 8. Save safety

| Check | Result |
|---|---|
| Install the new build over an older one (`adb install -r`): coins and unlocks unchanged | |
| Force-stop in the middle of play: next start loads the last save | |
| Reboot the phone, start the game: save intact | |

## 9. Report back

Send: the filled table, `out/` (soak logs), `adb logcat -d > full_log.txt` of any failure and the `bugreport.zip`.
