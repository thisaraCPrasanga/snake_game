# Snake Shift 1.0.1 - start-up optimisation report

Device: HUAWEI AMN-LX2 (Android 9, MT6761, ~1.8 GB RAM, 32-bit ARM). Godot 4.7.2, GL Compatibility.
Measured with `STARTUP <ms>` marks (`scripts/core/startup_trace.gd`, silent in production builds) and `adb logcat -v epoch`
(device clock). "Cold start" = `am start` of the launcher intent after `force-stop`, until the menu is on screen and answers taps.

## Root cause

Not the engine, not ads, not consent, not the save. The time was main-thread work in our own scripts, done before the first menu frame:

| Phase (cold start, before) | Time |
|---|---|
| Android process start to engine start (pre-script) | ~0.95 s |
| Autoloads: Save, Ads, AdMob plugin, consent (main thread) | ~30 ms |
| Main scene + gameplay scripts / scene preloaded by `Main` | ~3.5 s |
| 23 sound effects synthesised in `Audio._ready` | ~2.9 s |
| 18 menu button textures drawn pixel by pixel in GDScript (`Skins.box`, ~125 ms each on this phone) | ~2.2-2.6 s |
| Menu construction waiting on those textures | ~2.3 s |

The AdMob SDK callbacks and a caught `PacProcessor` exception (Android 9) show up late in the log only because the main thread was busy; they are harmless.

## What changed

1. **Sounds** (`audio_manager.gd`): synthesis moved to a `WorkerThreadPool` task started in `_init`; UI sounds are made first and handed to the main thread under a mutex. `play()` is silent for a sound that is not ready yet. `Audio.is_ready()` added. Tasks are waited for in `_exit_tree`.
2. **Button textures** (`skins.gd`): the 18 textures the menu needs (`STARTUP_KEYS`) are rendered by 3 worker threads from `Save._init`, and cached as PNG in `user://skin_cache_v1` (validated by size/format; damaged files are ignored and repaired; bump `Skins.CACHE_VERSION` if skin drawing changes). The remaining ~135 skins are rendered quietly after the menu is visible.
3. **Lazy loading** (`main.gd`): the gameplay scene is no longer `preload`ed; a dedicated `Thread` loads it once the menu is interactive (a Play press waits only for what is left, and loads it directly if nobody asked yet). The 8 non-menu screens are loaded from `SCREEN_SCRIPTS` on first use.
4. **Dependency trimming** (`difficulty.gd`): `update(world: Object, ...)` no longer names `GameWorld`, so the menu path loads 59 scripts instead of 92.
5. **Instrumentation** only: `startup_trace.gd` and marks in `main.gd`, `save_manager.gd`, `audio_manager.gd`, `ad_manager.gd`, `admob_ad_provider.gd`, `menu_screen.gd`.

Not changed: save loading order (Save still initialises first and synchronously), ad consent/privacy flow, daily rewards, coins, skill inventory, HUD, boss tutorial, modes, Android back handling. Space Station stays disabled.

## Results on the phone (same Huawei, 5 runs unless noted)

Two clocks are used. "Trace" = launch command to the game's own "menu interactive" mark (logcat, device clock). "Probe" = launch
command to the menu being visible in a screenshot (adds roughly 0.5-1 s of screenshot overhead; works on any build, so it is the only
like-for-like comparison with the stable v3 HUD AAB, which has no marks).

| Cold start (data kept) | Individual runs (s) | Median (s) |
|---|---|---|
| Trace, before (v3 HUD code + marks) | 12.98, 11.99, 11.78, 11.46, 11.45 | **11.78** |
| Trace, final AAB | 5.50, 4.85, 4.85, 4.67, 4.71 | **4.85** |
| Trace, final AAB re-exported after the last exit-only fix (installed AAB) | 4.95, 4.37, 4.54, 4.56, 4.62 | **4.56** |
| Probe, stable v3 HUD AAB | 12.64, 13.39, 14.00, 12.80, 13.16 | **13.16** |
| Probe, final AAB | 5.46, 6.17, 5.49, 5.27, 5.37 | **5.46** |

Intermediate trace builds (median of 5): sounds+textures on workers 7.08 s, +game scene deferred 5.65 s, +lazy screens 5.10 s,
+Difficulty type change 4.62 s. Run-to-run noise on this phone is about +-0.5 s; right after installing a build the first starts are
slower (Android re-optimises the app), so measure after a pause.

| Other situations | stable v3 HUD AAB | final AAB |
|---|---|---|
| First start after clearing app data, probe, 3 runs | 21.20, 20.34, 19.93 (median 20.34 s) | 15.58, 13.32, 12.68 (median 13.32 s) |
| Warm start (Home, then launch), probe, 5 runs | 1.65, 1.76, 1.29, 1.28, 1.19 (median 1.29 s) | 2.20, 1.49, 1.23, 1.32, 1.25 (median 1.32 s) |
| Play pressed as soon as the menu shows, to the run on screen | 5.98, 5.32, 5.58 (median 5.58 s) | 6.22, 4.93, 4.70 (median 4.93 s); re-export: 6.81, 6.59 |
| "My snakes" tapped 1 s after the menu shows, to the screen on screen, 3 runs | 3.17, 1.73, 2.49 (median 2.49 s) | 2.90, 4.22, 3.05 (median 3.05 s) |
| Opening "My snakes" a second time | 1.07, 1.22, 0.89 | 1.22, 0.90, 0.88 |

So from launching the app to being in a run (cold start, Play pressed at once): about 13.2 + 5.6 = 18.8 s before, 5.5 + 5-7 = about 10.5-12.5 s after. Play pressed at once is roughly as fast as before, not faster: the game scene is still loading while it is pressed.
The menu build itself went from ~2.3 s to ~45 ms; about 1 s of the start is engine boot that we do not control.

Remaining slow part of a first launch after clearing data: the engine itself needs ~6 s before the first script runs (Android
code cache and Godot first-run work, outside the game's scripts); the stable build pays the same.

## Problems found by the on-device checks (and fixed)

* **First open of a screen took ~9-13 s** in an intermediate build, and **starting a run took 7.5 s**. Cause (traced with marks in `Main._show`): the
  screens and the game scene were prepared with `ResourceLoader.load_threaded_request`. Those loads queue in the same worker pool
  as the long sound / texture jobs, so the main thread waited for them (script load 8.9 s, build only 62 ms). Fix: screens load when
  first opened (~0.8 s), and the game scene loads on a `Thread` of its own after the menu appears (a Play press 8 s after the menu
  fetches it in 4 ms). Desktop tests could not show this: the PC has many idle cores.
* The first Play after clearing data opens "How to play" (existing first-run behaviour, not changed).

## Tests (PC, Godot 4.7.2)

Full suite re-run after the last loading change: save, sim, daily_reward, coins, skills, **startup (25 checks)**, boss, ads, links, reset,
input, touch, scroll, ui_stress, leak, audio, qa_stress (full run) all exit 0; **layout_audit 18 devices, 0 FAIL**; **toast_test (new) 24 checks OK**.
After that run one more change was made (`SaveManager._exit_tree` collects the texture workers, which removes an engine
"Pages in use ... WorkerThreadPool::Group" message at exit in tools that never create Main): sim_test, save_test and startup_test were
re-run (exit 0, message gone); the other tools were not re-run after that one-line exit change.

Found on the way and fixed/explained:
- `layout_audit` settings failures were **not** caused by this work (same on the pre-startup sources): the PC-only keyboard hint label did not wrap and widened the settings column by 2 px. It now wraps.
- `qa_stress` "resuming afterwards counts down again" failed once in an earlier full-suite run and passes alone and in the later full suite: treated as load-related flakiness, not reproduced.
- A headless exit-139 crash was traced to a lambda connected to `RenderingServer.frame_post_draw`; now a method disconnected in `_exit_tree`.
- Unrelated fix requested by the user in the same session: the ad notice ("Advertisement starting...", "No ad is ready yet...") was centred on the left screen edge, half off screen; `Toast` now centres with explicit offsets.

## Trade-offs

- A first launch with no texture cache (fresh install) renders the 18 menu textures on worker threads and is slower than later launches (13.3 s vs 5.5 s median in the probe, still faster than the stable build's 20.3 s); later starts read PNGs from the cache.
- Sounds are silent until synthesised (about menu time); on the slowest start the first tap sound can be missing.
- The first open of a secondary screen loads its script (about 0.8 s on that phone, 2.9-4.2 s in the probe when tapped right after the menu appears while background work is still running); the second open takes about 0.9 s. On the stable build the first open was 1.7-3.2 s, so right after the menu appears this part is a little slower, in exchange for a menu that is ~7.7 s earlier.
- The cache costs a few MB in app data and is rebuilt automatically if damaged or if `Skins.CACHE_VERSION` changes.
- The worker pool is busy with sound/texture jobs for ~10 s after start on this 4-core phone; anything that needs the pool in that time must not be waited for on the main thread (see "Problems found").

## Checks on the device (final AAB `snakeshift_closed_test_v3_startup.aab`)

- 5 cold starts, 3 fresh-data starts, 5 warm starts, Play pressed at once x3, first/second screen open x3: no crash, no blank screen; menu, My snakes, How to play, Settings and a run all render (screenshots checked).
- Monkey, 4000 random events at 150 ms, with system keys: no FATAL EXCEPTION / SIGSEGV / ANR, app still running. The only log noise is the known harmless Android 9 `PacProcessor` / `OnChecksumsReadyListener` class-resolution messages from the AdMob SDK.
- AdMob initialises and loads banner and rewarded ads on the phone after the menu (consent info updated, SDK initialised, rewarded ad loaded, banner loaded); no change to the consent flow.
- Version code 3, version name 1.0.1, package com.snakeshift.game, signed (jarsigner: jar verified), test-ads environment (not for publishing). `snakeshift_closed_test_v3_hud.aab` and `..._STABLE_backup.aab` still have identical hashes (untouched). The trace-only test AAB was deleted. Nothing was uploaded to Google Play.
- Side effect: to measure first launches the app data on the Huawei test phone was cleared, so its save is back to level 1 / 0 coins (test phone only).

## Not verified on the device

- Daily reward, coins, skill inventory, boss tutorial, ad-doubling flow, Back button inside runs and the portal flow were verified by the automated PC tests (daily_reward 120, coins 18, skills 107, boss 39, qa_stress, input, touch), not by playing them on the Huawei in this round.
- The new notice-centring fix (toast) is covered by `tools/toast_test.tscn` on the PC; it was not triggered on the phone.
- Other phones: only the Huawei AMN-LX2 was measured. Faster phones will gain less in absolute terms.
