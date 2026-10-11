# Snake Shift: responsive layout and Android compatibility report

Godot 4.7.2 (GL Compatibility), portrait only, `canvas_items` + `expand`, base 720 x 1280. One game (Snake) with several
modes and worlds, not several separate mini-games: every screen of the app was audited.

## A. Problems found

| # | Problem | Evidence |
|---|---|---|
| 1 | Touch targets far too small: Back 37 dp, menu gear 38 dp, pause 37 dp, coin "+" 21 dp, many in-card buttons 33-40 dp | `layout_audit`: 71 failures on one device |
| 2 | Result screen buttons ("Play again", "Home") sat inside the banner's strip (accidental ad taps) | `layout_audit`, every banner case |
| 3 | The board could overlap the controls (and the power-up row) on short screens | 360x640 screenshot, before |
| 4 | System insets were read once at start-up: HUD, controls and pop-ups never re-laid out on resize/density/inset changes | code review + live `wm size` test |
| 5 | Pop-ups (pause, revive, result, daily gift, erase) ignored the status bar, cut-out and banner | code review + audit |
| 6 | Ability buttons could sit inside Android's side back-gesture strip on narrow screens | `layout_audit` |
| 7 | Arrow keys' hit boxes overlapped visually near the corners | geometry check |
| 8 | The anchored adaptive banner was never re-requested when the window width changed | live `wm size` test (banner too wide) |
| 9 | Phone-landscape and split-screen layouts: not applicable (phones are locked to portrait, the activity is not resizeable) but large screens (>= 600 dp) may rotate/resize on Android 16 | manifest + code review |

The game does not use a native Android layout around the Godot view; the banner is a native view drawn over it, so the
viewport is not shrunk by the ad (no double reservation).

## B. Changes implemented

* `scripts/core/safe_area.gd`: insets in canvas units, minimum bottom strip, overlay fitting, test hooks, canvas-size helper.
* `scripts/core/main.gd`: watches window + insets (every 0.5 s), tells screens/HUD/controls/overlays to re-lay out; updates the touch size.
* `scripts/ui/design/ds.gd`: `TOUCH_MIN` = 48 dp (at least 96 units), recomputed from the real window and density.
* `scripts/ui/ui_kit.gd`, `screen_base.gd`, `menu_screen.gd`, `hud.gd`, `segmented.gd`, `toggle_switch.gd`: every button/switch/tab at least 48 dp; the coin pill is one big tap target; Back button 120 x 96.
* `scripts/gameplay/game.gd`: board scaled (60%..100%) to fit above the controls; layout recalculated on inset changes.
* `scripts/ui/touch_controls.gd`: sizes follow the screen density; ability buttons kept out of the 24 dp edge strips; controls start right under the board.
* Pop-ups `pause_menu`, `revive_panel`, `result_panel`, `daily_reward_panel`, `level_up_panel`, `reset_confirm_panel`: fitted to the safe area and above the banner (`SafeArea.fit_overlay`).
* `scripts/ads/banner_ad_controller.gd`: banner space always reserved (remembered height), banner re-requested when the window size changes; `ad_manager.gd` test hook.
* New tools: `tools/layout_audit.gd` (18 devices), `tools/input_test.gd`, `tools/android_perf.sh`; `tools/shot_arena.gd` got inset/banner simulation.

## C. Device test matrix

`layout_audit` = simulated device (SubViewport with the project's stretch rules, simulated insets and banner, real scenes).
It checks, on every screen and pop-up: controls fully on screen, inside the safe area, not under the banner, no overlap, touch
size, text not cut off; and in the game: board inside the free area, never over the controls or HUD, pause reachable.
Screens: menu, how to play, modes, snakes, skills, missions, collection, store, settings, daily gift, erase confirm, game
(swipe / arrows / both), pause, revive, result.

| Device (dp) | Insets | Ad | `layout_audit` |
|---|---|---|---|
| 360x640 small | gesture | banner | PASS |
| 360x640 small | 3-button bar | banner | PASS |
| 360x640 small | gesture | none | PASS |
| 360x720 compact | 3-button | banner | PASS |
| 360x800 | gesture | banner | PASS |
| 393x873 | 3-button | banner | PASS |
| 412x915 | gesture | adaptive banner | PASS |
| 360x780 tall | 3-button | banner | PASS |
| 1080x2400 (20:9), punch-hole | gesture | banner | PASS |
| 390x844 (19.5:9), notch | 3-button | banner | PASS |
| 1080x2520 (21:9) | gesture | banner | PASS |
| foldable inner 1768x2208 | bars | banner | PASS |
| tablet 800x1280 | status bar | banner | PASS |
| large tablet 1200x1920 | status bar | banner | PASS |
| tablet landscape 1280x800 | status bar | banner | PASS |
| large tablet landscape 1920x1200 | status bar | banner | PASS |
| low density 320 dp wide | status bar | none | PASS |
| high density 360x800 @4x | bars | banner | PASS |

Real Android (x86_64 emulator, Pixel 7 profile, API 34, host GPU) and the Samsung SM-M145F (Android 15, 1080x2400,
gesture navigation, arm64):

| Test | Result |
|---|---|
| Emulator, 14 screen sizes/densities 480x800 ... 1768x2208, random-touch stress (150 events each) | PASS: app alive after launch at all 14; at 540x960 the process ended during one stress run: explained, it is the game quitting on an Android Back gesture, not a crash (section H.2) |
| Emulator, gesture navigation, menu + banner | PASS (insets reported: top 136 px cut-out, bottom 0 because the game is immersive) |
| Emulator, three-button navigation, menu + banner | PASS (same insets: immersive mode hides the bar; the banner sits at the screen bottom) |
| Rotation request (landscape) while running | PASS: stays portrait (`mCurrentRotation` stays 0) |
| Home + resume, screen off/on, notification shade, incoming call, process killed and relaunched | PASS: no crash, layout intact, banner re-loads |
| Live window size + density change (`wm size`) on the menu | PASS: `SAFE` log shows the new insets and the screens re-lay out. The banner was sized for the old width: fixed by re-requesting it, now VERIFIED on the emulator (section H.3: 168 -> 112 -> 168 px as the size changed) |
| Samsung phone, banner + run + controls (earlier builds), frame rate | PASS: 58-60 fps with the banner visible (`tools/android_perf.sh`) |
| Samsung phone, final code (test-ads APK installed 2026-10-10 20:37, no source changes since) | frame-rate/memory measured (section H.5); the signed release bundle itself could NOT be installed on the phone (different signing key, see H.7) |
| Physical three-button navigation, foldable, split-screen, real camera cut-outs other than the emulator's punch-hole, incoming call during a run, low-end phone | NOT TESTED (no such hardware here) |
| Banner failure and recovery | PASS earlier on the emulator (airplane mode: layout identical, retries back off 30 s to 5 min, banner appears when the connection returns) |

Input (`tools/input_test.tscn`, 3 canvas sizes): taps on every key and near its corners, six rapid taps in order, two fingers at
once, sliding from one key to the next (one new direction), taps in the gap between keys, taps on the centre and outside,
ability buttons never trigger arrows, ability + steering at once, 60-tap bursts: all PASS. Turn buffer: 180-degree turns
refused, same turn twice ignored, at most 3 queued: PASS.

## D. Screenshots

Kept locally in `preview/` (not in git): before/after gameplay at 360x640 and 360x780, with the controls under the board
and the banner space reserved; the phone with the banner (`play_with_banner.png`), the arrow keys, greeting bubble.

## E. Performance

* Samsung SM-M145F (Adreno 610), banner visible, rapid swipe input: 58-60 fps in 7 of 8 five-second samples, one 82-123 ms
  stall in the other. Before the arena was painted once into a texture and given 4x multisampling it was 45-54 fps.
* Layout work: the inset watcher runs twice a second and only compares two numbers; layout runs only when something changes.
* Memory (earlier runs): 125-160 MB, flat over repeated runs (`leak_test` passes).
* Not profiled: a low-end (2 GB RAM) phone, GPU frame time per scene, texture memory.

## F. Remaining risks (need real hardware or a working emulator)

1. Physical three-button navigation: the game is immersive, so the bar is hidden until a swipe; check the first tap after revealing it.
2. The live-resize banner fix (re-request on window change) is verified on the emulator only (H.3), not on a physical phone.
3. Foldables / Android 16 large screens: orientation and resize restrictions are ignored for apps targeting API 36 on >= 600 dp
   screens. Landscape and window resizing are covered by the simulated tablet cases only.
4. Different cut-out shapes (waterdrop, curved edges): the game uses the system-reported safe area; only the emulator's
   punch-hole was seen on a real display stack.
5. The 540x960 emulator process ending is explained (H.2): the game quits when Back is used on the main menu, by design.
6. Banner taps: AdMob forbids ads that are easy to tap by accident. Controls keep 32 units (about 16 dp) above the banner;
   widen it if AdMob's policy centre warns.

## G. Final verification

All screens of the single game were audited (menu, how to play, play styles, snakes, skills, missions, collection, store,
settings, daily gift, erase confirm, gameplay in 3 control styles, pause, revive, result). All 18 simulated devices pass; the
regression suite (`check`, `sim_test`, `ads_test`, `scroll_test`, `ui_stress`, `leak_test`, `reset_test`, `audio_test`,
`touch_test`, `input_test`, `layout_audit`, `qa_stress`, `contrast_check`) was run again on 2026-10-10 and every test exited 0
(layout_audit: 18 cases, 0 FAIL, 0 warnings; contrast_check: 582 texts, 0 hard to read). Still to test on hardware: items listed
under F and H.

## H. Production-readiness verification (2026-10-10)

Emulator results are simulations: they do not prove that every physical Android device behaves the same.

### H.1 Diff review
`git diff` of the 22 modified files plus the new tools and report: no gameplay rules, scoring, spawn or speed logic changed; no temporary files
or debug code left (PERF/SAFE log lines are only printed on mobile builds whose ad environment is not production; test hooks
`SafeArea.test_insets` and `Ads.test_banner_space` are off by default); `data/ads.json` still `development`, `export_presets.cfg`
and `project.godot` unchanged. Visuals are unchanged apart from sizes/positions of controls and pop-up padding.

### H.2 The 540x960 process termination
Reproduced on the Pixel 7 emulator (x86_64, API 34, 540x960 @240 dpi) with the same monkey stress (400 events, seeds 7, 11, 23,
42, 99): the process was gone after 2 of 5 runs (seeds 7 and 11), the other 3 stayed alive. Evidence for those two:
* `dumpsys activity exit-info`: `reason=2 (SIGNALED) status=9`, pss 207-216 MB, rss 369-385 MB (far below the emulator's memory).
* logcat: no `FATAL EXCEPTION`, no `SIGSEGV`/`Fatal signal`, no tombstone, no ANR, no lmkd kill of the game. The last lines are
  `Godot: OnGodotTerminating`, `GodotActivity: Force quitting Godot instance`, `Process: Sending signal. PID: <own pid> SIG: 9`: the
  game ended itself in an orderly way. A back-gesture event (`ShellBackPreview`) is logged right before the first death.
* Cause: `screen_base.gd` quits the game (after saving) when Android sends Back on the main menu, which is the normal Android
  behaviour. Monkey's random swipes that start at the screen edge are Back gestures. Pressing `KEYCODE_BACK` once on the menu
  reproduces the identical log signature and exit reason at 540x960 and at 1080x2400, on a clean launch.
* Launching at 540x960 without monkey input: 3 of 3 launches alive after 15 s, banner loaded (84 px), insets correct.
Conclusion: not a crash, no memory problem, not size-specific. Whether the stress run kills the app is down to which random swipes
happen to start on the edge. One earlier attempt (Back test, first run) showed no process before the key press: it had been
launched immediately after the size change with no settle time; repeated runs with a settle delay launched every time.

### H.3 Native banner
Verified on the emulator (test banner, AdMob test ids):
| Case | Result |
|---|---|
| Position | native view at the very bottom of the screen; menu list and gameplay controls end above it, with a gap (screenshots) |
| Navigation bars | the game is immersive: the emulator reports bottom inset 0, so the banner touches the screen edge; the layout keeps a 20-unit minimum strip. NOT TESTED with a visible 3-button bar on a physical phone |
| Loaded | `Banner: loaded (168 px high)` / `shown`; height remembered for the next start |
| Failed (airplane mode) | `failed to load: ERR_INTERNET_DISCONNECTED`; layout identical, the space stays reserved and empty; recovered on its own about 30 s after the connection returned (`loaded`, `shown`) |
| Hidden | hidden on screens without a banner (How to play: no banner, content uses the space); hidden/shown again on entering gameplay |
| Resize | live `wm size`/`wm density`: `window changed, requesting a banner for the new size`, height 168 -> 112 -> 168 px, still at the bottom |
| Accidental clicks | gameplay controls end at least 32 units (about 16 dp) above the banner, pop-up buttons are fitted above it (`layout_audit`). On the emulator, random monkey taps did hit the test banner and open Chrome, which is why the stress runs are not a precise measure. A policy check by AdMob is still pending |
| Double reservation | none: the banner is a native overlay, the game reserves its height exactly once (audit and screenshots) |

### H.4 Android 15/16 edge-to-edge and large screens
* targetSdk 36, minSdk 24, compileSdk 36. `GodotApp` calls `EdgeToEdge.enable`, so the app draws behind the bars on all versions;
  `screen/immersive_mode=true` hides them. Safe-area insets are read from the window and re-applied when they change
  (`SafeArea`, 0.5 s watcher), so Android 15 forced edge-to-edge and Android 16 behave the same as the tested emulator (API 34
  with edge-to-edge) as far as the layout is concerned. Android 15 on the Samsung phone: previously worked (gesture navigation).
  Android 16 hardware/emulator: NOT TESTED.
* Release manifest: `screenOrientation=portrait`, `resizeableActivity=true`, `supportsPictureInPicture=true`,
  `launchMode=singleInstancePerTask`, `configChanges` includes screenSize/orientation/density/uiMode (the activity is not
  recreated on resize), `windowSoftInputMode=adjustResize`. (The source template says `resizeableActivity=false`; the release overlay
  manifest overrides it to `true`, confirmed in the built APK with `aapt2`.)
* On Android 16, for apps targeting 36, orientation and resizability restrictions are ignored on screens >= 600 dp: tablets and
  foldables may show the game landscape and in split screen. The layout handles those shapes in `layout_audit` (tablet and large
  tablet, portrait and landscape, foldable inner screen: PASS) but this was never run on a real tablet or foldable.
* Native libraries are 16 KB aligned (`zipalign -c -P 16` verification successful), required for Play on Android 15+.
* Back: handled by Godot (`quit_on_go_back=false`, screens handle Back); on the main menu Back exits the game.

### H.5 Performance
* Samsung SM-M145F (Android 15, arm64), banner visible, rapid swipes for ~45 s: 46-59 fps per 5 s sample (mostly 55-59),
  worst frame 24-145 ms: occasional hitches (frame time spikes of 90-145 ms seen in 5 of the 9 samples; the same stalls were seen on
  earlier builds, not investigated further). Native heap about 134 MB, process alive afterwards.
* Emulator (host GPU, not representative of real GPUs): about 32 fps in one sample with the banner; PSS 285 MB / RSS 477 MB.
* Touch latency: NOT MEASURED. Taps are handled in the next frame (one frame, 17-20 ms at 50-60 fps); no instrument was available
  to measure end-to-end latency.
* Low-memory/2 GB phones and smaller real phones: NOT TESTED; small sizes were only run on the emulator (480x800 to 540x960).

### H.6 Regression suite (all run again)
`check`, `sim_test`, `ads_test`, `scroll_test`, `ui_stress`, `leak_test`, `reset_test`, `audio_test`, `touch_test`, `input_test`,
`layout_audit` (18 cases, 0 FAIL), `qa_stress`, `contrast_check` (582 texts, 0 hard to read): all exit code 0.
(`ui_stress` prints an ObjectDB "instances leaked at exit" warning at shutdown of the test harness; `leak_test` passes.)

### H.7 Release build
* Production (`--ads production --aab`): REFUSED by the export guard, correctly: the AdMob App ID and the banner/rewarded unit ids are
  still Google's test ids.
* `python tools/export_android.py build/android/snakeshift_final_test.aab --ads test --aab`: signed with the upload key (credentials
  passed through environment variables, never printed, `jarsigner -verify`: jar verified), 60.8 MB. It uses TEST ads, so it is
  only suitable for closed testing checks, NOT for publishing.
* Installing the bundle on the phone with bundletool failed: `INSTALL_FAILED_UPDATE_INCOMPATIBLE` (the app on the phone is signed
  with another key). It was not uninstalled, to keep the phone's save data. The release bundle was therefore not run on the phone;
  the phone ran the test-ads APK built from the same sources.

### H.8 Release blockers
Must be fixed before a PUBLIC release:
1. Real AdMob App ID and banner/rewarded unit ids, `environment` set to `production` (the guard blocks the build until then).
2. Privacy policy URL, support e-mail and Data Safety form in Play Console (ads + consent).
3. Run the real release bundle from Play (closed testing) on at least one physical phone, with real production ids (never
   click your own ads) and check the ad policy: banner must not sit where a thumb lands by accident.
4. Test on real hardware not available here: three-button navigation, a small/low-memory phone, a tablet or foldable (Android 16
   landscape/split-screen), a phone with another cut-out shape.
5. Investigate the occasional 90-145 ms frame hitches on the Samsung phone.

## I. Update 2026-10-11: no banner during play

The banner now shows on the main menu only. The game screen and its pop-ups (pause, revive, result) have no banner and reserve no
space; the sections above that describe a gameplay banner describe the earlier behaviour. `layout_audit` (18 devices) and `ads_test`
were updated to the new rule and pass; on the emulator with the real SDK the banner is shown on the menu and hidden when a run starts.
