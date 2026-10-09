# SNAKE//SHIFT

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
| `save_run` | Crash screen | Continue (70% length, Shield, 3s invulnerability); up to 3 per run |
| `double_reward` | Result screen | x2 coins and XP of that run (3 per day) |
| `shift_override` | Warning before an extreme SHIFT (CHAOS, DARKNESS) at difficulty 2+ | Cancels the SHIFT, +10% energy for 20s (1 per run, 2 per day) |
| `portal` | Result screen after a 20s+ run, every 3+ runs | 25-second PORTAL bonus dimension: coins and XP per energy orb |
| `dna_fragment` | Collection screen | +1 DNA fragment; 10 fragments unlock the secret HELIX skin (also earned from long runs and bosses) |
| `store_coins` | Store | +60 coins (5 per day, 30s cooldown) |

Architecture (`scripts/ads/`): the `Ads` autoload (`AdManager`) is the only thing game code talks to: `Ads.show(placement, parent, on_reward, on_done)`, `Ads.status(placement)`, `Ads.can_offer(placement)`. It enforces per-run / per-day limits, per-placement and global cooldowns, a session cap and "one ad at a time", and logs events through `Analytics` (counters in `Save.data["analytics"]`). It delegates to a `RewardedAdProvider`:

* `DevelopmentAdProvider` (default): a clearly labelled **DEV ADS** overlay with a 5s countdown and buttons to complete, fail, or error, so every path is testable with no SDK. The Settings screen shows a DEVELOPER - ADS panel (ads available, slow loading, force next result, reset limits).
* `AdMobAdProvider`: stub for a real AdMob plugin. Install a Godot AdMob plugin, set the ad unit ids (test ids while developing) and implement `load_ad`/`show_ad` there.
* `NullAdProvider`: the fallback in "production" while no real provider is supported, so a fake ad can never ship (ad buttons then show "no ad available").

Limits, cooldowns and reward sizes live in `data/ads.json`. **Before publishing**, set `"environment": "production"` in that file, which switches off the development provider and the developer panel. `tools/ads_test.tscn` exercises every outcome and limit.

**Difficulty:** pick EASY, NORMAL or HARD on the MODES screen or in SETTINGS. EASY (the default for brand new players) has a slower snake, fewer enemies and hazards, smarter-but-gentler enemies and more time between SHIFTs, with rewards x0.8; HARD is faster with more enemies and earlier SHIFTs, rewards x1.25. After a very short run the result screen offers "TRY EASY". The Daily Challenge and the Portal bonus are always NORMAL. The numbers live in `Difficulty.PROFILES` (`scripts/gameplay/difficulty.gd`).

Modes: CLASSIC, SURVIVAL, INFINITE (endless, periodic bosses), BOSS RUSH (3 escalating bosses), DAILY CHALLENGE (date-seeded + a daily twist).
Snakes: BASIC, SPEED, GHOST (PHASE special), FIRE (burns hazards + BURST), TIME (CHRONO slow). Unlock with coins + level.
Worlds (pick one on the MODES screen, unlocked by player level): NEON CITY (roadblocks), DIGITAL FOREST (LV 3, growing vines),
SPACE STATION (LV 5, airlock doors that cycle open and shut), VIRUS WORLD (LV 8, toxic pools), AI CORE (LV 12, laser sweeps).
Each world has its own **arena shape and map** (`data/maps.json`, ASCII rows: `.` floor, `X` solid block, `#` outside): city blocks, an oval grove with trees, a ring station around two core modules, a round petri dish with blobs, and an octagonal circuit board with chips. Walls, enemies, hazards, spawns and the boss all respect the shape, and enemies path-find around obstacles. Each world also has its own theme, music, enemy mix, SHIFT weights and difficulty bonus. Daily Challenge always uses NEON CITY.

**New players** start on the plain **Square Arena** (an open 20x26 square with no obstacles) in **Classic** mode on **Easy**, with a looping demo before the countdown that shows how to steer (swipe, arrow buttons, or both, matching the Controls setting). That card shows for the first three runs. Existing saves keep the world, mode and difficulty they had. Each world has a `tier` in `data/worlds.json` that sets its difficulty bonus.

**Skill mastery:** every skill (DASH, SHIELD, GHOST, FREEZE, BOMB, TELEPORT, FLAME) levels up from 1 to 10 (NOVICE, BEGINNER, SKILLED, ADEPT, EXPERT, VETERAN, PRO, ELITE, CHAMPION, MASTER) with practice: each use is a point, and 5 / 14 / 28 / 48 / 75 / 110 / 155 / 210 / 280 points reach levels 2-10. Coins can speed it up (TRAIN, +4 points, cost rises with the level). The SKILLS screen shows each skill's progress and what the next level does. Every level makes every skill a little stronger: DASH and GHOST and FREEZE last longer (DASH is also faster, GHOST gives more safe time after, FREEZE slows enemies more), BOMB and FLAME get a bigger blast and refund energy, TELEPORT jumps further and lands safer, SHIELD gives a longer safe window and blocks two hits from level 5 and three at MASTER. The Daily Challenge and the Portal ignore mastery so they stay fair. All numbers are in `SkillMastery` (`scripts/progression/skill_mastery.gd`); practice is awarded when a run ends and shown as a SKILL UP strip on the results screen.

**Daily streak:** claim a reward once per day; on consecutive days it grows over a 7-day cycle (20, 30, 40, 60, 80, 100, 200 coins, then the cycle repeats and the streak keeps counting). Miss a day and it restarts at day 1. The calendar popup opens once per session from the menu when a reward is waiting, and from the Store's DAILY REWARD card (`StreakManager`, `DailyRewardPanel`). **Level-up:** reaching a new level (after a run or from claiming a mission) plays a celebration with the bonus coins and anything newly unlocked (`LevelUpPanel`, `Progression.unlocks_between`).

**Store:** free coins from the daily streak reward and rewarded ads (see Rewarded ads). There are no real-money purchases.
Cosmetics: 6 skins, 5 trails, 5 arena themes. Daily + regular missions with claimable rewards.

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
godot --path . res://tools/leak_test.tscn                   # play/quit loop, object count must stay flat
SHOT_DIR=out godot --path . res://tools/shot_screens.tscn --resolution 540x960   # screenshot of every screen
```

### Device compatibility testing

Real phones differ in screen shape, GPU, Android version and CPU. The tools below cover what can be tested without owning every phone:

```
tools/android_matrix.sh  <adb-serial> <out-dir> [apk]   # 14 screen sizes/densities (480x800 ... tablets), random-touch stress, crash logs
tools/android_devtest.sh <adb-serial> <out-dir>          # plays a run, 1500 random events, Home/resume, log scan for crashes/script errors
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
godot --headless --path . --export-release "Windows Desktop" build/windows/SNAKE-SHIFT.exe
godot --headless --path . --export-release "Android"         build/android/SNAKE-SHIFT-release.apk
```

The Android release preset is signed with Godot's **debug keystore** so it installs for testing. Before publishing, create your own
keystore and update `keystore/release*` in the Android preset (and use a Gradle build to produce an `.aab` for Google Play).
Stock Godot engine libraries make the APK ~50 MB with armeabi-v7a + arm64; disabling `armeabi-v7a` roughly halves it.

## Save data

`user://snakeshift_save.json` (Windows: `%APPDATA%\Godot\app_userdata\SNAKE--SHIFT\`). Written atomically with a `.bak` backup;
corrupt or missing files fall back to the backup, then to defaults. Values are type-checked and clamped on load.
