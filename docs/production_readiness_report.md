# Snake Shift: production readiness report

Date of testing: 2026-10-10 to 2026-10-11. Status words: **PASS**, **FAIL**, **BLOCKED** (could not run here), **NOT TESTED**,
**NOT APPLICABLE**. Nothing is marked PASS without an executed test. Emulator results are not hardware results and do not show
that any particular phone (Xiaomi, Samsung, ...) works.

Test environment used for everything marked "emulator": Android Emulator, Pixel 7 profile, Android 14 (API 34), x86_64,
host GPU, 1080x2400 @ 420 dpi, 4 GB RAM. PC: Windows 11, Intel UHD Graphics, Godot 4.7.2. The Samsung SM-M145F (Android 15,
arm64, Adreno 610) was **not connected** during this round: every phone measurement below is from the earlier round and is
labelled as such.

## 1. Project summary

* Godot 4.7.2, GL Compatibility renderer, 720 x 1280 base canvas, portrait, `canvas_items` + `expand`.
* One Snake game: 6 play styles (Classic, Survival, Endless, Boss battle, Daily adventure, Bonus world), 7 worlds, 5 snakes,
  7 power-ups, 6 SHIFT events, 21 missions, daily gift, coin shop. 128 game scripts, 2 scenes, 24 tool scripts.
* Autoloads: `Save`, `Audio`, `Ads`. Ads: Poing Studios AdMob plugin 5.1.0 (banner + rewarded + UMP consent).
* Android: package `com.snakeshift.game` (unchanged), version 1.0.0 / code 1, minSdk 24, targetSdk 36, arm64-v8a + armeabi-v7a.
* The game is now named **Snake Shift** (was SNAKE//SHIFT), see section 27.

## 2. Git state

Branch `main`, HEAD `1ac2d7d` (the responsive-layout commit), one commit ahead of `origin/main` (not pushed). **Nothing was
committed or pushed in this round** (as instructed). Uncommitted work: the rename, new splash, export filter, `PerfStats` and
logging, new tests/tools/docs (list with `git status`).

## 3. Configuration findings

| Item | Finding |
|---|---|
| Ads environment in repo | `development` (mock ads). Test/production are chosen only at export time, restored afterwards. |
| Production guard | `export_android.py --ads production --aab` REFUSES (no real App ID / unit ids). PASS (works as designed). |
| Signing | Upload key outside the repo; credentials passed by environment variables, never printed. Bundle signature verified with `jarsigner -verify`. |
| Permissions (merged manifest) | VIBRATE, INTERNET, ACCESS_NETWORK_STATE, AD_ID (+ `com.google.android.gms.permission.AD_ID`), WAKE_LOCK, FOREGROUND_SERVICE, READ_BASIC_PHONE_STATE. The last three come from the ad SDK, not from the game. |
| Activity | portrait, `resizeableActivity=true` (release overlay), singleInstancePerTask, edge-to-edge (`EdgeToEdge.enable`), immersive. |
| Release shrinking | none by default (no R8). Opt-in `--shrink` added, see section 12. |
| `GodotApp.java` patch | restarts the process if the app is paused before the engine starts (engine black-screen bug). Seen working in the "background" soak. |
| Wasted export content | launcher-icon source PNGs were packaged although unused at runtime: now excluded (about 0.2 MB). |

## 4. Gameplay tests

| Test | Result | Environment / evidence |
|---|---|---|
| Movement, turning, collision, growth, scoring, speed, difficulty | PASS | `sim_test` headless bot over all modes |
| Food/obstacle spawning, maps, worlds, SHIFT events, power-ups, abilities | PASS | `sim_test` (each world, shift, power-up) |
| Boss mechanics | PASS | `sim_test`, `perf_bench` boss scenario (15 s, no stall in the clean run) |
| Missions, rewards, unlocks, streak/daily gift | PASS | `sim_test`, `reset_test`, emulator: daily reward claimed, coins and streak persisted |
| Revive and rewarded ad | PASS | emulator, R8 build: crash, "Watch ad", test ad plays, "Reward granted", revive applied |
| Pause / resume, restart, game over | PASS | `qa_stress`, `perf_bench` pause/resume scenario |
| Rapid input, multi-finger, turn buffer | PASS | `input_test`, `touch_test` |
| Maximum snake length, nearly full board | PASS (partial) | `perf_bench` long snake (+90 segments) and `qa_stress`; a true 100% full board was not forced |
| Exploits / duplicate rewards | PASS (automated) | `ads_test` (reward once per offer, State.AD guard), `qa_stress` double revive |
| Real-hand play on a phone | NOT TESTED this round (phone not connected) | |

## 5. Cross-device test matrix

| Device | Type | Status | What was run |
|---|---|---|---|
| Pixel 7 profile, API 34, x86_64 | emulator | PASS | everything marked "emulator" in this report |
| Emulator sizes 480x800 ... 1768x2208 | emulator | PASS (earlier round) | launch + stress at 14 sizes |
| Samsung SM-M145F, Android 15, Adreno 610 | physical | BLOCKED this round (earlier round: 46-59 fps, banner run, no crash) | not connected |
| Xiaomi / Redmi / POCO (MIUI / HyperOS) | physical | NOT TESTED (no device) | checklist in `docs/device_test_checklist.md` |
| OPPO / Vivo / Realme / Motorola / Pixel / tablets / foldables | physical | NOT TESTED | same checklist |
| Chipsets: MediaTek/Mali, Exynos, other Adreno | physical | NOT TESTED | same checklist |

## 6. Xiaomi / Redmi / POCO compatibility

**NOT TESTED. No Xiaomi hardware or Xiaomi logs were available, so nothing is claimed.** The earlier "closes after 7 seconds"
bug of another game was used as a reason to look hard at the first 60 seconds:

* In this game the heavy start-up work happens between 3 s and 7 s on the emulator: memory goes from about 160 MB to about 240 MB
  (file-backed engine code mapped from the APK 51 -> 85 MB, native heap 89 -> 109 MB, other 6 -> 30 MB), the AdMob SDK
  initialises (about 5.5 s), the banner is requested, and the rewarded ad starts loading. After 15 s the numbers stay flat.
* 65 cold launches on the emulator (online, offline, slow network, backgrounded during start, straight into play, plus the R8
  variant) all stayed alive for their whole hold time with no crash, ANR or native fault.
* What cannot be excluded without a Xiaomi phone: aggressive background-process limits, OEM WebView/ad SDK differences, GPU driver
  problems with the GL ES 3.0 context, and MIUI/HyperOS "autostart"/battery restrictions. Run the delayed-close procedure
  (section 2 of the checklist) on a Xiaomi/Redmi/POCO phone before calling the release safe. **A reproducible crash there is a
  public-release blocker.**

## 7. Delayed startup crash tests (emulator)

`tools/android_startup_soak.sh` (new): cold start, check at 3/7/15/30/60 s (alive, memory), scan the log for `FATAL EXCEPTION`,
`SIGSEGV`, `Fatal signal`, `ANR in`, `SCRIPT ERROR`.

| Condition | Launches x hold | Alive | Result |
|---|---|---|---|
| A. Online, test ads | 20 x 60 s | 20/20 | PASS |
| B. Offline (airplane mode) | 10 x 60 s | 10/10 | PASS |
| C. Slow network (GSM speed, 150 ms) | 5 x 60 s | 5/5 | PASS |
| D. Ad-disabled diagnostic (mock ads) | not run as a separate build | n/a | NOT TESTED (the mock ad provider is covered by the headless `ads_test`) |
| E. Straight into play (tap Play at 15 s) | 10 x 30 s | 10/10 | PASS |
| F. Left on the main menu | included in A and B | | PASS |
| G. Home 1 s after launch, return 3 s later | 10 x 30 s | 10/10 | PASS: the old process "dies" at the relaunch, by design: the `GodotApp` patch restarts the app in a fresh process; the new process reaches the menu |
| R8 build, online | 10 x 60 s | 10/10 | PASS |

Memory at the checkpoints (online run): 3 s 90-168 MB, 7 s 187-240 MB, 15 s 237-252 MB, 30 s and 60 s 237-242 MB. Process exit
reasons: only `FORCE STOP` from the script itself. Intervals 1-5 min and 5-15 min: covered by the 15-minute memory soak
(section 14), not per launch.

Not possible on the emulator: native tombstones from real GPU drivers, vendor OS kill policies.

## 8. Rendering compatibility

* GL Compatibility on OpenGL ES 3.0 (the phone reports ES 3.2). Emulator: host GPU through the emulator's OpenGL ES translator, works; software GL
  does not work (Godot 4.7 shader limit), documented in the README.
* Log notes seen on every start: `Failed to load cached shader, recompiling` (first run only) and `2D MSAA is not yet supported for
  GLES3`. The second one means the `msaa_2d = 4x` settings in the baked arena/backdrop viewports and the "quality" option are
  **currently a no-op in this renderer** (no cost, no gain). Left untouched: removing them changes nothing visible. The earlier
  45 -> 54 fps improvement came from baking the arena art into a texture, not from MSAA.
* No renderer change was made or recommended: no evidence of a compatibility problem.
* Physical GPU driver behaviour (Mali, PowerVR, older Adreno, MIUI GL stacks): NOT TESTED.

## 9. Performance baseline

**Tool (new):** `tools/perf_bench.tscn` (windowed), `PerfStats` (frame-time percentiles, game-logic ms, draw calls, objects, static memory,
hitch frames with the save/ad event just before them), and the in-game `PERF` log line in test builds (every 5 s, now with
p50/p95/p99/max). Run: `godot --path . res://tools/perf_bench.tscn --resolution 540x1200`.

PC (Intel UHD, vsync 60 Hz, the one clean run; `perf_bench` run 1):

| Scenario | fps | p50 | p95 | p99 | max (ms) | game logic ms/frame | draw calls | objects |
|---|---|---|---|---|---|---|---|---|
| menu idle | 60.0 | 16.7 | 16.7 | 16.7 | 16.7 | 0.00 | 249 | 2257 |
| survival, normal | 59.9 | 16.7 | 16.7 | 16.7 | 33.3 | 0.09 | 211 | 2269 |
| survival, fast | 59.9 | 16.7 | 16.7 | 18.1 | 25.0 | 0.10 | 214 | 2276 |
| boss battle | 59.9 | 16.7 | 16.7 | 16.7 | 26.5 | 0.11 | 241 | 2293 |
| long snake (+90) | 59.9 | 16.7 | 16.7 | 16.7 | 27.1 | 0.10 | 214 | 2287 |
| power-ups active | 59.9 | 16.7 | 16.7 | 17.4 | 27.7 | 0.09 | 213 | 2298 |
| pause / resume | 60.0 | 16.7 | 16.7 | 16.7 | 16.7 | 0.02 | 229 | 2317 |
| screen transitions | 59.8 | 16.7 | 16.7 | 18.1 | 29.1 | 0.03 | 213 | 2316 |

Caveat: three later runs of the same benchmark on the same PC were unstable (27-37 fps, frames of 120-146 ms), **including the
idle menu with no game logic at all**. The cause is the PC's GPU/power state (the Godot editor and an emulator share this GPU),
not the game, so only the clean run is used as the baseline and the PC cannot be used to judge small optimizations.

Phone (earlier round, Samsung SM-M145F, test build, banner visible, 45 s of rapid swipes): 46-59 fps per 5 s sample, worst frame
24-145 ms, native heap about 134 MB. Percentiles were not available in that round. BLOCKED this round (phone not connected).

## 10. Performance fixes and measurements

* **No performance change was made** because no reproducible cost was found that could be fixed with evidence.
* Game logic costs 0.09-0.24 ms per frame (under 1.5% of the 16.7 ms budget): scripts are not the bottleneck.
* The only hitch seen in the clean PC run was one frame of 130-140 ms when a play session starts for the first time (state READY,
  no save or ad event nearby): scene creation and arena baking. It is hidden by the screen fade.
* The phone's 90-145 ms stalls (earlier round) are **not explained**. Candidates, none confirmed: first-use shader compilation on
  the Adreno driver (the log shows the shader cache missing on first runs), GPU driver pauses, ad SDK work. The next phone run
  will print `PERF HITCH` lines naming the save/ad event close to each stall; if the stalls repeat with `events=none` and only in
  the first minutes, shader pre-warming is the first thing to try.
* The 4x MSAA setting is a no-op on GLES3 (section 8), so no change to image quality is expected from removing it.

## 11. File-size breakdown (signed test AAB, 60.57 MB; `tools` script `aab_breakdown`)

| Component | Compressed | Raw |
|---|---|---|
| `libgodot_android.so` armeabi-v7a | 25.51 MB | 74.94 MB |
| `libgodot_android.so` arm64-v8a | 24.02 MB | 71.11 MB |
| Dex (Java: ad SDK, androidx, Godot glue) | 7.54 MB | 19.43 MB |
| Android resources (542 files) | 0.71 MB | 0.96 MB |
| Game scripts (compiled) | 0.47 MB | 0.47 MB |
| Imported assets (`.godot`) | 0.62 MB | 0.67 MB |
| AdMob addon files | 0.22 MB | 0.24 MB |
| `libc++_shared.so` (two ABIs) | 0.85 MB | 2.33 MB |
| Everything else (icons, fonts, data, metadata) | about 0.5 MB | |

**82% of the bundle is the stock Godot engine library, twice (both ABIs); the game's own art, fonts and data are about 1.5 MB.**
Audio is generated by code (no audio files). A device downloads one ABI only, so the download is much smaller than the AAB.

## 12. File-size optimizations

| Change | Effect | Risk | Status |
|---|---|---|---|
| Exclude unused launcher-icon source PNGs from the Android export (`icon_1024/256/192`, `adaptive_*`) | AAB -216 KB, download -214 KB (-0.6%) | none (checked: launcher icon and label intact) | APPLIED |
| R8 shrinking of the Java code (`--shrink`, keep rules in `tools/android_patches/proguard-rules.pro`) | AAB -2.47 MB (60.57 -> 58.09 MB), **download -4.63 MB (-13.6%)**, installed -12.7 MB (-13.7%), dex 7.5 -> 2.9 MB | can break reflection/JNI at runtime; passed all emulator tests (below) but is unproven on real phones | OPT-IN, off by default |
| Drop armeabi-v7a (32-bit) | AAB -25.5 MB, **download unchanged for 64-bit phones** | cuts off 32-bit-only phones and 32-bit Android Go builds | NOT RECOMMENDED |
| Custom Godot export template (strip 3D, Vulkan, unused modules) | would shrink the engine library, the only large item | needs a source build of Godot 4.7.2 for both ABIs and a new compatibility test round | NOT DONE (needs approval); gain not measured |
| Texture/audio/font changes | game assets total about 1.5 MB | | NOT WORTH IT |

R8 evidence (x86_64 emulator build with the same Gradle setting): 10/10 cold launches alive, 14/14 lifecycle steps pass, AdMob
initialises, banner and rewarded ad load, **rewarded ad shown to the end ("Reward granted") and the revive applied**, UMP consent
form shown (EEA simulation), "Do not consent" then continues with ads loading. The R8 bundle also contains the obfuscation mapping
so Play Console can de-obfuscate crash traces. Recommendation: use `--shrink` for the **first closed-testing build** to collect
real-device evidence (especially Xiaomi); fall back to the plain build if any crash mentions a missing class/method.

## 13. AAB and delivered-APK comparison (Samsung SM-M145F device spec, `bundletool get-size`)

| Build | AAB bytes | Estimated Play download | Installed APK bytes (arm64 splits) |
|---|---|---|---|
| Baseline (before this round) | 60,781,727 | 34,371,908 | 92,925,507 |
| + icon filter | 60,565,166 | 34,157,351 | 92,925,507 (no change in base split) |
| + icon filter + `--shrink` | 58,093,988 | 29,522,645 | 80,233,871 |

Universal APK size: NOT MEASURED (not produced by this pipeline). Installed footprint on the phone (dex2oat output, data): NOT MEASURED.
Do not confuse the AAB (what is uploaded) with the download (what a player gets).

## 14. Memory

* Emulator, 15 minutes of random input in play (`memsoak`): PSS 284 -> plateau about 300 MB, native heap 143 -> plateau 154 MB (flat
  from minute 8), Java heap 7-16 MB, Android Views 20-37 (ad views created and removed, not growing). No unbounded growth in 15 min.
  PASS. 30-minute run: NOT TESTED.
* PSS split at 12 s: native heap 109 MB, Java 10 MB, "other" 11 MB; the rest is file-backed engine code mapped from the APK (reclaimable).
* `leak_test` (headless): PASS. Repeated menu/play transitions, 100 cycles: `perf_bench` does 6 cycles, `qa_stress` more; objects grow
  2257 -> 2317 over the whole benchmark (menu nodes and pooled items, not linear in time).
* Repeated ad load/hide: covered by the offline/online and resize tests (banner re-requests); no growth seen. Memory-pressure
  simulation: `am send-trim-memory RUNNING_CRITICAL/COMPLETE` survived (section 20).

## 15. Battery and thermal

NOT TESTED: the emulator has no battery or thermal model and the phone was not connected. Procedure in the checklist (section 7).
Code review: the game caps frames at 60 (`run/max_fps=60`); paused play stops game logic (`PerfStats` shows 0.02 ms/frame while paused).

## 16. Low-end device testing

NOT TESTED on real low-end hardware (no 2 GB phone). Emulator at 480x800 @240 dpi and 540x960 ran and stayed alive in the earlier
round; layouts audited at 320 dp width. 32-bit (armeabi-v7a) is kept so 32-bit-only phones are supported (not run on one).

## 17. AdMob banner validation (emulator, test ads)

Position at the bottom, no overlap with controls, no double reservation, failure with reserved empty space, recovery after the
connection returns (about 30 s), hidden on How-to-play, live resize re-request (168 -> 112 -> 168 px): PASS (see
`responsive_report.md` H.3 and the screenshots taken again in this round). Banner and UMP under R8: PASS.

**Policy risk, resolved by a later change (2026-10-11): AdMob's placement guidance names a game screen with continuous interaction
as a problem spot for ads near controls.** The gameplay banner was removed at your request: the banner now shows on the main menu
only (`BannerAdController.BANNER_SCREENS`), the game screen, pause, revive and result pop-ups have no banner and reserve no space,
and rewarded ads stay. The text above describes the earlier behaviour that was tested. Re-checked on the emulator with the real
SDK: banner `shown` on the menu, `hidden` when a run starts, no ad on the game screen; `ads_test` and `layout_audit` updated.

## 18. Rewarded ad validation

| Test | Result |
|---|---|
| Load, show, complete, close, reward once, revive applied | PASS (emulator, test ad) |
| Failure/offline, retry back-off (5 s, 10 s, 20 s ...) | PASS (emulator offline run, logs `will retry in ...`) |
| Duplicate callbacks, repeated taps, cancellation, State.AD guard, stuck-ad release | PASS (headless `ads_test`, `qa_stress`) |
| Background during an ad, then return | NOT TESTED on device (ad dialog was closed normally) |
| Timeout handling ("no end-of-ad callback, releasing the game") | code present, PASS in `ads_test` |
| Production ids | BLOCKED (not set) |

## 19. Save-data validation

New `tools/save_test.tscn`: 18 checks, all PASS: round trip, corrupt main file (backup used), killed between backup and rename (temp
file recovered), half-written temp file (good save kept), all files unreadable (default profile, `.corrupt` copy kept), empty file,
JSON array, older partial save, negative/out-of-range values repaired, missing equipped item, unwritable storage (previous save
intact), 50 saves in a row.

| Test | Result |
|---|---|
| App update over an existing install, same package (emulator): coins 50 and daily streak day 2 kept across `adb install -r` | PASS |
| Rename: Windows save copied from the old `SNAKE--SHIFT` folder to `Snake Shift` (copy only, old folder untouched) | PASS (real save, byte-identical) |
| Android save location independent of the game name | PASS (survived the rename update on the emulator) |
| Device reboot, disk full, real interrupted write on a phone | NOT TESTED |

## 20. Android lifecycle tests (emulator, `tools/android_lifecycle_test.sh`, new)

All PASS (alive, screen has content, no crash lines), both for the plain build and the R8 build: cold start, Home and back, app
switch (Settings), screen off/on, notification shade, incoming call (emulator GSM), `trim-memory` CRITICAL and COMPLETE,
background process killed then restored, landscape rotation request (the game stays portrait), "Don't keep activities", window
resize 720x1280 and 1080x1920 and back. Back on the main menu ends the game by design (this was the 540x960 "termination" of the
earlier round). Audio focus changes, real phone calls, Bluetooth: NOT TESTED.

## 21. Offline and network tests

Airplane mode, slow network (GSM speed), connection loss during ad loading, recovery: PASS on the emulator (10 + 5 launches,
banner and rewarded retries, game playable). Wi-Fi/mobile switching, intermittent connectivity on a phone: NOT TESTED. Gameplay never
waits for an ad request (ad calls are asynchronous).

## 22. Privacy and security

* Permissions: see section 3. `FOREGROUND_SERVICE` and `READ_BASIC_PHONE_STATE` are added by the ad SDK libraries; check Play
  Console's declarations if it asks.
* Signing: upload key kept outside git (`%USERPROFILE%\snakeshift-release`), `*.jks`/`*.keystore` ignored, no secret in the diff
  (staged-diff scan in the previous round; this round's diff contains no keys). Export logs were checked for credential words.
* Logging: `print()` lines exist in release builds (ad state, save copy). They contain no personal data. Test-only log helpers are
  skipped when the ad environment is production (`PERF`, `SAFE`).
* Ads/consent: UMP consent works (EEA simulation: form shown, "Do not consent" continues, ads load); the Privacy settings entry
  is shown only when required. No child-directed setting is configured. **The game has a cute cartoon style: choose the Play
  "target audience" deliberately.** If children under 13 are included, Google Families policy applies and the AdMob/AD_ID setup
  must be changed (child-directed treatment, no AD_ID); this is not configured today.
* External links: privacy policy and Play listing links only.
* Data Safety answers (to prepare): ad ID / advertising data collected by AdMob, no account, no location, no other data from the
  game. `docs/privacy.html` exists and now says "Snake Shift"; it still needs a public URL and a contact e-mail.

## 23. Google Play compliance checklist

Verified online on 2026-10-11 (official Play/Android developer pages):

| Item | Status |
|---|---|
| Target API: new apps and updates must target Android 16 (API 36) since 2026-08-31 | PASS (target 36) |
| AAB format | PASS (signed bundle built) |
| 64-bit | PASS (arm64-v8a included) |
| 16 KB native library alignment | PASS (`zipalign -c -P 16` verified on the APK of the same template) |
| Package name stable for updates | PASS (`com.snakeshift.game` unchanged) |
| Version code | version code 1: must be raised for every upload |
| Release signing / Play App Signing | upload key exists; enrol in Play App Signing in Play Console: NOT DONE |
| New personal developer accounts: closed test with at least 12 testers for 14 days before production access | applies if the account is a personal one: plan for it |
| Production AdMob App ID and ad units | BLOCKED (export guard refuses) |
| Privacy policy URL, Data Safety, content rating, ads declaration, target audience | NOT DONE (Play Console) |
| Store listing and graphics | text drafted (`store/store_listing.md`, renamed); screenshots/feature graphic NOT DONE |
| Android 15/16 behaviour, large screens | layout audited by simulation; real tablets/foldables NOT TESTED |
| Third-party licences | AdMob SDK, Godot (MIT), Quicksand font (OFL): attribution text NOT CHECKED |

## 24. Automated regression results

Run on 2026-10-11 after all source changes (rename, save migration, `PerfStats`, export filter). Every command exited 0 and printed its result line:

| Test | Result | Evidence |
|---|---|---|
| `check` (project loads, no script errors) | PASS | no output |
| `sim_test` | PASS | `SIM RESULT: OK` |
| `ads_test` | PASS | `ADS RESULT: OK` |
| `scroll_test` | PASS | `SCROLL RESULT: OK` |
| `ui_stress` | PASS | exit 0, `STRESS DONE` (prints an "ObjectDB instances leaked at exit" warning from the test harness at shutdown) |
| `leak_test` | PASS | `LEAK RESULT: OK` |
| `reset_test` | PASS | `RESET RESULT: OK` |
| `audio_test` | PASS | exit 0, `AUDIO OK` |
| `touch_test` | PASS | `TOUCH RESULT: OK` |
| `input_test` | PASS | `INPUT RESULT: OK` |
| `layout_audit` (18 simulated devices) | PASS | `LAYOUT RESULT: OK`, 0 FAIL, 0 warnings |
| `qa_stress` | PASS | `QA RESULT: OK` |
| `save_test` (new) | PASS | `SAVE RESULT: OK`, 18 checks |
| `contrast_check` | PASS | `CONTRAST RESULT: OK`, 582 texts, 0 hard to read |

The same suite (without `save_test`) also passed right after the rename and before the later changes.

## 25. Emulator results

Sections 7, 14, 17-21 and 27. Everything above marked "emulator".

## 26. Physical-device results

**None in this round: the Samsung phone was not connected.** Earlier round (not repeated): 46-59 fps, 134 MB native heap, banner and
play session without crash, update install over the old build blocked by signing key difference. All other physical-device rows:
NOT TESTED, with an executable procedure in `docs/device_test_checklist.md`.

## 27. Bugs found and fixed; the rename

| # | Finding | Class | Status |
|---|---|---|---|
| 1 | Windows save folder is named after the game, so renaming would have orphaned the real save | P0 (data loss) | FIXED: copy-only migration on first start (tested on the real save, identical copy, old folder kept) |
| 2 | Boot splash (launch screen) was an image with the old name | P3 | FIXED: new splash drawn by `tools/make_splash.py`, transparent so it works on Android 12+ round masks; `boot_splash/bg_color` set to the sky blue |
| 3 | Old name in the logo, Settings ("Rate ...", "made with love"), export preset, store listing, privacy page, README | P3 | FIXED |
| 4 | Menu mascot's sprout overlaps the "i" of the new "Shift" logo (cosmetic) | P3 | OPEN (previously overlapped "SHIFT" too) |
| 5 | Benchmark script-time monitor included the vsync wait | tooling | FIXED (direct timing) |
| 6 | My own edit broke the indentation of one ad log line during this round (found by the project load check) | tooling | FIXED before any build |
| 7 | AdMob policy risk of the gameplay banner | P1 (policy) | FIXED later (banner removed from play, section 17) |
| 8 | Phone frame hitches of 90-145 ms | P2 | OPEN: root cause not found without the phone (section 10) |

Rename details: the official name is exactly **Snake Shift**. Changed: Android app label and `package/name`, product name and file
description (Windows), `config/name`, the main menu logo (now "Snake" / "Shift" in the same sticker style), Settings strings, the
splash, store listing, privacy page, README, report titles. **Unchanged:** package name / application id, signing keys, saved
data, gameplay, ads. Historical prompt files (`instruction1.md`, `instruction2.md`, `ui improve.md`, `ads information.md`,
`full testing promt.md`) were left as written. Verified: `aapt2 dump badging` shows `application-label:'Snake Shift'`; the renamed
build was installed over the previous build on the emulator (same package, first-install time unchanged) and the menu showed the new
logo with the save intact; launcher icon intact. The launcher label on a real phone's home screen: NOT TESTED (physical).

## 28. Unresolved issues

Section 27 rows 4 and 8; all NOT TESTED rows; touch-latency measurement; 30-minute and 60-minute soaks; thermal/battery.

## 29. Release blockers

For **closed testing**: none found in the evidence, apart from the Play Console steps (privacy policy URL, Data Safety, content rating,
target audience, closed-test setup, 12 testers for 14 days on a personal account).

For **public release**:
1. Real AdMob App ID and ad unit ids, `environment` = production, build with the guard.
2. Test on Xiaomi / Redmi / POCO hardware (delayed-close procedure) and at least one more brand; no reproducible crash allowed.
3. Decide the target audience (section 22). (The gameplay-banner question is closed: no banner during play.)
4. Real-phone check of the release bundle from Play (the signed bundle could not be installed over the older debug-signed app on the phone).
5. Resolve or explain the phone frame hitches with the new `PERF HITCH` instrumentation.
6. Data Safety, privacy policy hosting, contact e-mail, store graphics.

## 30. Final release recommendation

**B. Ready for closed testing**, with test ads, on the evidence above (no crash in 65 emulator cold launches under 6 conditions,
15-minute memory plateau, 14/14 lifecycle steps, save integrity 18/18, full regression passing). **Not ready for production
review (C) or public release (D)** until the blockers in section 29 are closed, because Xiaomi/other physical hardware, battery,
thermal, real-phone performance and production ads have not been exercised.

Suggested closed-testing build: `python tools/export_android.py out.aab --ads test --aab --shrink` (smaller download, 29.5 MB on the
reference phone) with a plain build ready as the fallback; then replace `test` by production ids for the production build.

## Before / after (phase 21)

| Metric | Before | After | Change |
|---|---|---|---|
| AAB size | 60,781,727 B | 60,565,166 B (plain), 58,093,988 B (`--shrink`) | -0.4% / -4.4% |
| Estimated Play download (Samsung spec) | 34,371,908 B | 34,157,351 B / 29,522,645 B | -0.6% / -14.1% |
| Installed APK bytes (arm64) | 92,925,507 B | 92,925,507 B / 80,233,871 B | 0% / -13.7% |
| Cold start (activity displayed / menu ready, emulator, single samples) | +787 ms / about 5.5 s | +1118 ms / about 5.5 s (no change within noise) | not significant |
| Average FPS (PC clean run) | 59.9-60.0 | no performance change was made | n/a |
| P95 / P99 / worst frame (PC clean run) | 16.7 / 16.7-18.1 / 25-33 ms | unchanged | n/a |
| Native memory | 134 MB (phone, earlier); emulator plateau 154 MB | unchanged (no code change affecting it) | n/a |
| Peak memory (emulator, 15 min random play) | PSS about 306 MB | same build | n/a |
| Draw calls per frame (PC) | 211-249 | unchanged | n/a |
| Battery / thermal | NOT MEASURED | NOT MEASURED | n/a |
| Startup crash count (emulator) | 0 of 65 launches | 0 of 65 launches | n/a |

## Update 2026-10-11: privacy policy website and in-game link

* New static policy site `privacy-site/` (Cloudflare Pages Direct Upload, ZIP at `build/snake-shift-privacy-site.zip`), contact
  `support.tsrappsdigit@gmail.com`, audience 13+. Checked: structure, links (5 Google links answer 200), no scripts or external
  requests, contrast, no horizontal scroll at 320/360/390/768/1280 px in Edge. Not checked: a real Android phone's browser.
  The policy is **not deployed**: it needs your Cloudflare account (see `privacy-site/README.md`).
* The game has a hidden Settings row "Privacy policy" that stays hidden until `data/links.json` holds a real https address;
  `links_test` passes (20 checks) and the production export guard refuses a build while it is empty. On the emulator, with a
  temporary real address, the row appeared and OPEN started Android's browser (`VIEW` intent); the repository value is empty again.
* Section 22 and 23 items "Privacy policy URL" and "support e-mail" are therefore: written, not yet published. Data safety
  answers: `docs/play_data_safety_checklist.md`.
* Full regression after this change: 14 checks, all exit 0 (the 13 listed in section 24 plus `links_test`).

### Policy published, closed-test bundle v2 (2026-10-11)

The policy is live at `https://snake-shift.pages.dev/` (HTTP 200, HTTPS, identical to `privacy-site/index.html`, no cookies, no scripts,
security headers applied). `data/links.json` now holds that address, so the Settings row "Privacy policy" is enabled. Verified on the
emulator: the row opens Android's browser (`VIEW` intent for `https://snake-shift.pages.dev/`) and Chrome shows the page at phone width.
Bundle: `build/android/snakeshift_closed_test_v2.aab` (60.6 MB, version code 2, test ads, plain code, signed with the same upload key as
version 1; package unchanged). Regression: 14 of 14 pass. The production guard still refuses until the real AdMob ids are set.
