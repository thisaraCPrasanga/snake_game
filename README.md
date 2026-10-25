# Snake Shift

A modern neon arcade evolution of classic Snake, built in **Godot 4.7 (GDScript, GL Compatibility renderer)**
for Windows and low/mid-range Android phones. Everything is drawn procedurally and all audio is
synthesised at startup, so the project contains **no copyrighted assets** and only ~0.5 MB of game data.

Open `project.godot` in Godot 4.7+ and press **F5**.

## Controls

| Action | PC | Android |
|---|---|---|
| Steer | Arrow keys / WASD | Swipe anywhere (chainable) and/or on-screen D-pad |
| Ability slot 1 / 2 | `Space` (or `1`/`J`) / `E` (or `2`/`K`) | Tap the slot buttons |
| Snake special | `Q` / `F` / `Shift` | Tap the round button |
| Pause | `Esc` / `P` | Pause button, Android Back, or leaving the app |
| Fullscreen | `F11` | n/a |

180-degree reversals are rejected and turns are buffered (up to 3), so fast U-turns feel responsive.

## How it plays

Collect energy orbs, grow, chain combos (x1.5 at 3, x1.75 at 6, x2 at 10, x3 at 20) and survive. Every 20-30 seconds
a **SHIFT** rewrites the arena:

| SHIFT | Effect |
|---|---|
| GRAVITY | Orbs fall toward a rotating pull; the snake is faster with it and slower against it |
| MOVING WALLS | Previewed during the warning, then sweep the arena |
| DARKNESS | Only a radius around your head is visible |
| TIME FREEZE | Enemies and hazards stop; touching frozen enemies shatters them for double reward |
| CHAOS | Faster everything, extra enemies, orbs worth double |
| ENERGY STORM | Orbs rain down, lightning strikes the arena |

Filling the **ENERGY** bar grants a random power-up. Two ability slots hold **DASH, SHIELD, GHOST, FREEZE, BOMB, TELEPORT**.
Enemies: **HUNTER** (chases), **VIRUS** (random walk, leaves toxin), **COLLECTOR** (steals orbs, harmless to touch),
**SHADOW SNAKE** (rival snake, longer snake wins head-to-head). Enemies that bump your body take damage, and your head can **bite** a Hunter or Shadow Snake anywhere except its head to destroy it (its head is deadly).
**THE GIANT** boss: grab gold charge orbs, ram it (or Dash/Bomb it). It drops mines, summons hunters and fires lasers across 3 phases.

**Continues:** when you crash, a RUN TERMINATED screen offers up to 3 continues per run. Either **watch a rewarded ad** (the "SAVE THE RUN" signal card previews the reward) or **pay coins** (50, then 100, then 200; see `Config.REVIVE_COSTS`). A continue brings the snake back at 70% length with a Shield and 3 seconds of invulnerability; score and orbs are kept. Coins, XP and mission progress are paid out only when the run finally ends. The timed Portal challenge cannot be continued.

## Rewarded ads

Every ad is optional, started by an explicit tap, previews its reward first, and a failed/cancelled ad never rewards or punishes the player. Rewards are granted exactly once, only on a completed ad, and the save is written immediately afterwards.

| Placement | Offered | Reward |
|---|---|---|
| `save_run` | Crash screen | Continue (70% length, Shield, 3s invulnerability); up to 3 per run, fresh 3 every run |
| `double_reward` | Result screen | x2 coins and XP of that run  |
| `shift_override` | Warning before an extreme SHIFT (CHAOS, DARKNESS) at difficulty 2+ | Cancels the SHIFT, +10% energy for 20s (1 per run) |
| `portal` | Result screen after a 20s+ run, every 3+ runs | 25-second PORTAL bonus dimension: coins and XP per energy orb |
| `dna_fragment` | Collection screen | +1 DNA fragment; 10 fragments unlock the secret HELIX skin (also earned from long runs and bosses) |
| `store_coins` | Store | +60 coins (60s cooldown) |

Architecture (`scripts/ads/`): the `Ads` autoload (`AdManager`) is the only thing game code talks to: `Ads.show(placement, parent, on_reward, on_done)`, `Ads.status(placement)`, `Ads.can_offer(placement)`. It enforces per-run / per-day limits, per-placement and global cooldowns, a session cap and "one ad at a time", and logs events through `Analytics` (counters in `Save.data["analytics"]`). It delegates to a `RewardedAdProvider`:

* `DevelopmentAdProvider` (environment `development`, the default): a clearly labelled **DEV ADS** overlay with a 5s countdown and buttons to complete, fail, or error, so every path is testable with no SDK. The Settings screen shows a DEVELOPER - ADS panel (ads available, slow loading, force next result, reset limits).
* `AdMobAdProvider` (environments `test` and `production`, Android only): real Google rewarded ads through the Poing Studios AdMob plugin (`addons/admob`). It asks for consent (UMP), initialises the SDK, preloads one ad, retries with back-off when offline, and grants the reward only after the SDK's "user earned reward" callback.
* `NullAdProvider`: the fallback when no real provider is supported (for example `production` on desktop), so a fake ad can never ship (ad buttons then show "no ad available").

### Ad environments (`"environment"` in `data/ads.json`)

| Environment | Ads shown | Use for |
|---|---|---|
| `development` | Mock DEV ADS overlay | Daily work, tests, desktop |
| `test` | Google's public **test** ads (unit ids under `admob.test`) | Verifying the real SDK on a device, safe: no real money, no policy risk |
| `production` | Your own ads (`admob.production.rewarded`) | The Play Store build only |

Build an Android APK with a given environment (the file in the repo is left untouched):

```
python tools/install_android_template.py                              # once per Godot version (Gradle template, needed by AdMob)
python tools/export_android.py build/android/test.apk --ads test      # arm64 + armeabi-v7a, Google test ads
python tools/export_android.py build/android/test.apk --ads test --x86   # also runs on the Android emulator
python tools/export_android.py out.aab --ads test --aab --shrink   # EXPERIMENTAL: R8-shrunk Java code, about 4.6 MB smaller download; test on real phones first
```

The AdMob **App** id is a separate setting: Project Settings > admob > general > android > app_id (Google's test App ID by default).
`export_android.py --ads production` refuses to build while the App ID or the rewarded ad unit is still a Google test/placeholder value:
create the app in the AdMob console, put its App ID in Project Settings and its rewarded unit id in `data/ads.json` first.

### Main-menu banner

One adaptive banner (Google's AdView through the same plugin) sits at the bottom of the **main menu only** (`scripts/ads/banner_ad_controller.gd`, `BANNER_SCREENS`). There is **no banner during a run** (game screen, pause, revive and result pop-ups): AdMob warns against banners next to controls that are used all the time. Rewarded ads (revive, bonus coins, ...) are the monetization during play. It exists only on Android in the `test` / `production` environments; in `development` and on a PC there is no banner and no fake one. Its ad unit ids are separate from the rewarded ones (`admob.test.banner`, `admob.production.banner`), and `"banner": {"enabled": ...}` in `data/ads.json` switches it off.

* It is created once and then hidden/shown, never rebuilt on each menu visit. It is hidden while a run, another screen, a rewarded ad or the background is on screen, and comes back on the menu.
* The menu ALWAYS reserves the banner's height at the bottom, even while it loads or if it fails (no internet), so the menu looks the same every time. The height is remembered between runs (`user://banner_height.cfg`) so even the first frame is right. Screens without a banner (every other screen, including the game screen) reserve nothing.
* A failed load (offline, no fill) is retried with back-off (30 s, 60 s, ... up to 5 min), never in a loop. A banner never grants anything.

Limits, cooldowns and reward sizes also live in `data/ads.json`. `tools/ads_test.tscn` exercises every outcome and limit.

## UI design system

Everything visual comes from `scripts/ui/design/`:

* `DS` - a deliberately small palette: deep violet surfaces in clear lightness layers (darkest background, then sunken `INSET` wells for sliders and selectors, lighter `SURFACE` cards, lightest raised `SURFACE_HI` tiles) plus three accents (aqua `PRIMARY`, pink `ACCENT`, gold `GOLD`) and a coral `DANGER` used only for destructive actions; the older role names (`SUCCESS`, `SECONDARY`, `WARNING`...) are aliases of those. Also radii, button/icon sizes, font sizes, spacing and animation timings. Everything is set in **Quicksand** (SIL Open Font License, `assets/fonts/`): Bold for titles and numbers, SemiBold for body text, via `FontVariation` on the variable font.
* `Skins` - procedurally generated flat "sticker" 9-slice skins: solid rounded shapes with a darker lip underneath and a soft drop shadow, used for buttons (dark ink text on bright faces, white text on the quiet `MUTED` secondary buttons), cards (the selected card gets an aqua outline) and pills. No gloss and no glow. Tiny textures, cached, pre-generated on a worker thread. `Backdrop.calm` draws the matching soft gradient with pastel blobs, bubbles and stars behind every screen.
* `UIIcons` - vector icons drawn with canvas primitives. `UIFx` - pop-in, stagger, count-up and pulse animations.
* `scripts/ui/components/` - `ToggleSwitch`, `NeonSlider`, `Segmented`, `MenuTile`, `Chip`, `StatRow`, `LevelBadge`, `PageDots`, `ShiftPill`, `ShiftBanner`, `EdgeGlow`, `BurstFx`, and the interactive `Mascot` (blinks, follows your finger, reacts to taps). Buttons squash and spring, spray little stars and play a bubbly pop; the logo ripples when tapped; preview snakes wiggle when booped. Screens are built from these plus `UIKit`.

## Project structure

```
data/            JSON tables: modes, worlds, shifts, powerups, enemies, bosses, snakes, skins, trails, themes, missions, lang/
scenes/          main/main.tscn, gameplay/game.tscn (screens are built in code)
shaders/         darkness.gdshader (only shader in the game)
scripts/
  core/          Config, GameData, Save (autoload), Audio (autoload), Synth, Main, SafeArea, Localization, DisplaySettings
  gameplay/      GameWorld (the whole simulation, node-free), Game (driver + pause/game over), ArenaView (renderer),
                 Difficulty, Orb, Hazard, WallBar, ParticlePool, Gfx, Icons, RunStats
  player/        SnakeBody (shared by player/enemies), InputController, InputSetup
  powerups/      PowerUp base + 7 powers, PowerUpRegistry, AbilityManager, PowerUpManager
  shifts/        Shift base + 6 shifts, ShiftManager
  enemies/       Enemy base + Hunter/Virus/Collector/ShadowSnake, EnemyManager
  bosses/        Boss base, GiantBoss, BossManager
  progression/   Progression (XP/coins), MissionManager
  ui/            UIKit, HUD, TouchControls, EffectChips, NeonBar, Backdrop, SnakePreview, TitleArt, screens/
tools/           Dev-only: sim_test (headless bot stress test), ads_test, scroll_test, leak_test, ui_stress, audio_test, shot_screens (a screenshot of every screen), check.sh, android_*.sh (excluded from exports)
```

### Extending

* **New SHIFT**: add an entry to `data/shifts.json`, subclass `Shift`, override `shift_id()` + hooks, register it in `ShiftManager.setup`.
* **New power-up**: add to `data/powerups.json`, subclass `PowerUp`, add one line to `PowerUpRegistry.create`, add an icon case in `Icons`.
* **New enemy**: add to `data/enemies.json`, subclass `Enemy` (override `think`, optionally `contact_result`/`_draw_body`), add a line in `EnemyManager.spawn`.
* **New boss**: add to `data/bosses.json`, subclass `Boss` (override `run_attacks`), spawn it from `BossManager`.
* **New map**: add rows to `data/maps.json` (20 x 26, the start run `(10,13)` heading right needs 4 floor cells behind and 4 ahead; the test suite validates connectivity), then point a world's `"map"` at it.
* **New world**: add an entry to `data/worlds.json` (theme, music key, enemies, shift weights, unlock `level`, `hazard` id). A new hazard id needs one `_spawn_*` method in `GameWorld._update_hazard_spawner`.
* **New mission / snake / skin / trail / theme / mode**: add a row to the matching JSON file.
* **New language**: drop `data/lang/<code>.json` (key -> text) and add the code to `Localization.LANGUAGES`. UI strings are their own keys.

## Testing

```
tools/check.sh                                              # re-register classes + load project, prints only errors
godot --headless --path . res://tools/sim_test.tscn         # bot plays all modes/snakes, every shift/power-up, boss rush, save + missions
godot --headless --path . res://tools/ads_test.tscn         # every rewarded-ad path, limits, cooldowns, rewards
godot --headless --path . res://tools/scroll_test.tscn       # simulated finger gestures: scroll from toggles/sliders/buttons, taps still work
godot --path . res://tools/qa_stress.tscn --resolution 540x960   # hostile-player QA: rapid navigation, 20 restarts, pause/back spam, double revive, Back during an ad, button spam, window resizing
godot --headless --path . res://tools/audio_test.tscn       # procedural audio generation
godot --headless --path . res://tools/reset_test.tscn       # the hold-to-erase popup
godot --headless --path . res://tools/save_test.tscn        # corrupt/partial/interrupted save files, backup recovery, bad values
godot --headless --path . res://tools/links_test.tscn       # privacy policy link: only real https addresses, row hidden until configured
godot --headless --path . res://tools/daily_reward_test.tscn   # daily reward: claim, double-tap, restart, midnight/month/year/leap day, missed days, clock changes, damaged saves, failed save, popup + menu card state
godot --headless --path . res://tools/skills_test.tscn      # skill inventory: stacking (Dash x2), 7 kinds, using/consuming, full stacks (max 9), reset, and the skill bar on screen (scrolling, every tile reachable)
godot --headless --path . res://tools/startup_test.tscn     # start-up: gameplay engine not loaded for the menu, every screen/Play opens through lazy loading, sounds + textures from worker threads, damaged texture cache
godot --headless --path . res://tools/boss_test.tscn        # boss: tuning values, combat rules, first-fight guide (opens once, pauses, Android Back), HUD hint
SHOT_DIR=out SHOT_SHEET=danger godot --path . res://tools/shot_legend.tscn --resolution 540x1200   # every hazard/enemy/pick-up in one frozen arena (danger | helpful | boss; SHOT_WORLD=<world>, SHOT_LABEL=<name>)
SHOT_DIR=out SHOT_LABEL=x godot --path . res://tools/shot_snakes.tscn --resolution 540x960   # the snake screen for every snake (SHOT_LEVEL, SHOT_COINS change the locked state)
python tools/check_privacy_site.py                          # privacy-site/: structure, links, no scripts/external files, contrast
godot --path . res://tools/perf_bench.tscn --resolution 540x1200   # frame-time benchmark: p50/p95/p99/max, game-logic ms, draw calls per scenario
godot --path . res://tools/leak_test.tscn                   # play/quit loop, object count must stay flat
SHOT_DIR=out godot --path . res://tools/shot_screens.tscn --resolution 540x960   # screenshot of every screen
```

### Privacy policy website and link

The policy is a small static site in `privacy-site/` (HTML + CSS, no scripts, no tracking) for free hosting on Cloudflare Pages: see `privacy-site/README.md` for the deployment steps and `docs/play_data_safety_checklist.md` for the Play Console answers. `python tools/make_privacy_zip.py` writes the upload ZIP to `build/snake-shift-privacy-site.zip`.

Settings shows a **Privacy policy** row (it opens the address in the phone's browser) only when `data/links.json` has a real `https://` address in `privacy_policy_url`. It now holds the live policy address, `https://snake-shift.pages.dev/`. If it is ever emptied or invalid the row simply disappears (no guessed address ships), and `export_android.py --ads production` refuses to build while it is empty.

### Responsive layout (phones, tablets, system bars, banner)

How the game fits any Android screen:

* **Stretch:** the project uses `canvas_items` + `expand` with a 720 x 1280 base, portrait only (`display/window/handheld/orientation`). The canvas is always at least 720 wide; taller phones simply get more height. One canvas unit is about 0.5 dp on a 360 dp wide phone, so **48 dp = 96 units** (`DS.TOUCH_MIN`, recomputed from the real window and density by `DS.update_touch_min`, so a thumb always gets about 48 dp).
* **System insets:** `SafeArea` (`scripts/core/safe_area.gd`) reads the window's real safe area (status bar, display cut-out, navigation bar), converts it to canvas units and keeps at least `MIN_BOTTOM` at the bottom for the gesture strip. Nothing hard-codes a bar height. `Main` watches the window and the insets twice a second and tells screens, the HUD, the controls and the pop-ups (groups `safe_area` / `safe_overlay`) to lay out again, so rotation, split screen, a changing density or navigation mode never leave a stale layout.
* **Immersive mode:** the game hides the system bars (`screen/immersive_mode`), so with gesture *and* three-button navigation the bars only appear when the player swipes from the edge; the layout still keeps clear of the bottom strip and of the side back-gesture strips (24 dp).
* **Banner:** only the main menu shows a banner and reserves its height at the bottom (real size from the ad SDK, remembered between runs). The game screen has no banner and no reserved space. If the window size changes the banner is requested again for the new width. The banner is a native view drawn on top of the Godot view, so the space is reserved once (the Godot viewport is not shrunk by the ad SDK).
* **Gameplay screen:** HUD on top, then the board, then the controls (no banner). The board keeps its grid and rules; when the screen is short it is drawn smaller (never below 60%) so it never overlaps the controls. The controls hug the board border.
* **Controls:** on-screen arrows are four rounded keys centred under the board; ability buttons sit on both sides, outside the edge-gesture strips. Touch areas match what is drawn. Turns follow the buffer rules (no 180-degree turn, at most 3 queued).

Automated checks (run them after any UI change):

```
godot --headless --path . res://tools/layout_audit.tscn          # 18 simulated devices x every screen: clipping, overlap, safe area, banner, touch size, text
AUDIT_CASES=1,9 godot --headless --path . res://tools/layout_audit.tscn   # only some devices (numbers in the table at the top of the file)
godot --headless --path . res://tools/input_test.tscn            # rapid taps, several fingers, slides between keys, gaps, skill-bar taps and scrolling (never steer), swipes elsewhere still steer, turn buffer
godot --headless --path . res://tools/touch_test.tscn            # arrow key hit areas and centring
godot --path . res://tools/contrast_check.tscn --resolution 540x1200   # text colour contrast on every screen
tools/android_perf.sh <adb-serial>                               # frame rate on a real phone (test builds print PERF lines)
```

`layout_audit` checks geometry only: it simulates insets and the banner but cannot prove how a particular phone's bars or the real ad SDK behave. Check those on real devices (see the report in `docs/responsive_report.md`).

### Device compatibility testing

Real phones differ in screen shape, GPU, Android version and CPU. The tools below cover what can be tested without owning every phone:

```
tools/android_matrix.sh  <adb-serial> <out-dir> [apk]   # 14 screen sizes/densities (480x800 ... tablets), random-touch stress, crash logs
tools/android_devtest.sh <adb-serial> <out-dir>          # plays a run, 1500 random events, Home/resume, log scan for crashes/script errors
tools/android_startup_soak.sh <serial> <out-dir> [launches] [online|offline|slow|background|game]   # repeated cold starts, checks at 3/7/15/30/60 s
tools/android_lifecycle_test.sh <emulator-serial> <out-dir>   # Home, app switch, screen off, call, trim memory, kill+restore, rotation, resize
```

Use an emulator started with a real GPU (`emulator -avd <name> -gpu host`, plus `-feature GLESDynamicVersion` for API 24-28 images, which are otherwise capped at OpenGL ES 2.0). The ARM-only release APK cannot run on x86 emulators, so export a temporary x86_64 build (set `architectures/x86_64=true` in the Android preset, export, then restore it).

Results (last run): Android 7.0 (API 24, the minimum), 9, 14 and 16 all play, survive thousands of random inputs and recover from Home/resume, screen off/on and the system killing the app; 14 screen sizes from 480x800 to 1768x2208 lay out correctly; memory stays around 125-160 MB with no growth; arm64 libraries are 16 KB page aligned (needed by Android 15+).

Known limits (engine-level, not game bugs):
* Godot 4 needs OpenGL ES 3.0. A phone with only OpenGL ES 2.0 cannot run any Godot 4 game (a blank project fails the same way).
* GPUs that report fewer than ~261 fragment uniform vectors (for example the emulator's software SwiftShader renderer) fail to link Godot's own 2D shader and draw nothing; a blank Godot project fails identically. Mainstream phone GPUs report far more.
* Starting the app with one launch intent and then re-launching it with a differently shaped intent (for example `adb shell am start -n ...` followed by a launcher-style intent) makes Godot 4.7 create a second engine instance in the same process and crash. Normal use (the launcher icon, the Play Store "Open" button) uses one intent shape and is not affected.

## Building

Presets live in `export_presets.cfg` (Windows Desktop, Android). Templates for 4.7.2 are required.

```
godot --headless --path . --export-release "Windows Desktop" build/windows/Snake-Shift.exe
godot --headless --path . --export-release "Android"         build/android/Snake-Shift-release.apk
```

The Android release preset is signed with Godot's **debug keystore** so it installs for testing. Before publishing, create your own
keystore and update `keystore/release*` in the Android preset (and use a Gradle build to produce an `.aab` for Google Play).
Stock Godot engine libraries make the APK ~50 MB with armeabi-v7a + arm64; disabling `armeabi-v7a` roughly halves it.

### Google Play bundle (.aab) and signing

Google Play wants an Android App Bundle signed with your own **upload key**:

```
python tools/create_release_key.py        # once: creates %USERPROFILE%\snakeshift-release\ (key + passwords). BACK IT UP, never commit it.
python tools/export_android.py build/android/snakeshift.aab --ads production --aab
```

* The key and its passwords live outside the repository; `export_android.py --aab` hands them to Godot through environment
  variables, so no password is written into `export_presets.cfg`.
* `--ads production` is refused until your own AdMob App ID, rewarded unit and banner unit are set (see Ad environments).
  `--ads test --aab` builds a bundle only to check the pipeline; it prints a warning and must not be published.
* Raise `version/code` in the Android export preset for every upload (Play rejects a repeated number).
* Size: the test bundle is about 61 MB, and Google's `bundletool get-size` reports about **34 MB** downloaded on an arm64 phone.
  The plugin's samples, sample music/fonts and iOS/C# files are excluded from the Android export (`exclude_filter`).

### Start-up speed (read this before touching `main.gd`, the autoloads or the menu)

On a slow phone (Huawei AMN-LX2, MediaTek MT6761, 1.8 GB) the game used to need about 11.8 s from launch to a usable menu; it now needs
about 4.6 s (measurements in `docs/startup_optimization_report.md`). What made the difference, and the rules that keep it that way:

* **Measure with the marks.** `StartupTrace.mark("...")` prints `STARTUP <ms> <what>` in test builds (silent in production; the
  clock starts when the engine starts). `adb logcat -v epoch -s godot | grep STARTUP` shows every phase of a cold start.
* **Nothing heavy on the main thread before the menu.** Sound effects and music are synthesised on worker threads started from
  `Audio._init()` (`play()` stays silent for a sound that is not ready yet); the menu's button textures are rendered by worker
  threads started from `Save._init()` (`Skins.prewarm()`, list in `Skins.STARTUP_KEYS`) and cached on disk
  (`user://skin_cache_v1`). **If you change how a skin is drawn, bump `Skins.CACHE_VERSION` and its folder name.** If the menu
  asks for a new skin, add it to `STARTUP_KEYS` (otherwise it is simply rendered on demand, about 125 ms on that phone).
* **The gameplay engine is not loaded for the menu.** `Main` does not `preload` the game scene and does not name `Game` or the
  other screens. The game scene loads on a `Thread` of its own once the menu is visible (`Main._warm_up_in_background`) and is
  fetched when Play is pressed; the other screens load when first opened (about 0.8 s the first time on that phone). **Do not
  use `ResourceLoader.load_threaded_request` for this:** it queues behind the long sound/texture jobs in the shared worker pool
  and a screen then took 9 s to open and the game scene 7 s. A single type annotation on a menu-path script (`Difficulty.update(world: GameWorld)` was one) pulls
  `GameWorld` and about 30 gameplay scripts into start-up: keep gameplay class names out of scripts the menu uses.
  `tools/startup_test.tscn` fails if that happens again.
* **Never leave background work running at quit** (`Skins.finish()`, `Audio._exit_tree`, `Main._exit_tree` wait for it), and do not
  connect lambdas to engine singleton signals that may never fire (a one-shot `RenderingServer.frame_post_draw` lambda crashed
  the headless tools on exit).

### Known Godot start-up bug (worked around)

If the player presses Home while the engine is still starting and then returns, Godot 4.7.2 leaves a dead rendering surface (black screen, touches still make sounds). It also happens in a plain project without ads. `tools/android_patches/GodotApp.java` (copied over the Gradle template by `tools/install_android_template.py`) restarts the app in a fresh process in exactly that situation. Check it with `tools/android_early_pause_test.sh <adb-serial>`.

## Save data

`user://snakeshift_save.json` (Windows: `%APPDATA%\Godot\app_userdata\Snake Shift\`; the first start copies an older save from `...\SNAKE--SHIFT\`). Written atomically with a `.bak` backup;
corrupt or missing files fall back to the backup, then to defaults. Values are type-checked and clamped on load.
