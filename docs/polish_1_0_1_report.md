# Snake Shift 1.0.1 (version code 3): closed-test feedback round

Branch `polish-v1.0.1`. Nothing is committed. Build: `build/android/snakeshift_closed_test_v3.aab`
(`export_android.py ... --ads test --aab`: Google **test** ads, signed with the upload key, **not for publishing**).

## What changed

| Area | Change |
|---|---|
| Space Station | `"playable": false` in `data/worlds.json`. Hidden from the picker, blocked in `Game.start()`, menu, save load and unlock announcements (`GameData.world_is_open`). Scene data, music and hazard code are kept. The crash itself is **not fixed**. |
| Obstacles | Shared "danger vs helpful" visual language in `gfx.gd`: dangerous things are red/orange/purple, spiky or striped, dark-red outlined, with skulls, warning triangles and angry eyebrows. Pick-ups are round, soft, smiling, with a pale halo and sparkle. Map obstacles get red/white "caution tape" frames and stop marks (the blue gems looked like pick-ups). The virus enemy is now spiky (it used to be a smiling star like the rare orb). |
| Coin counter | HUD capsule: saved balance plus "+N earned this run". `Progression.coins_for()` is the single coin formula (HUD preview == what the run pays). |
| Daily reward | Root cause below. Logic hardened, popup and menu card fixed, 120 tests. |
| Snake screen | Names always dark brown on cream (7.75:1, was 1.02-1.38:1), colour swatch, gold lock badge, unlock cost shown under the preview, readable locked/chosen buttons, outlined stars. |
| Boss | Easier numbers (below), all tunables in `data/bosses.json`, segmented health bar, live "what next" hint, first-fight picture guide, pause-menu "How to beat the big snake", Help step 6. |
| Polish | Dress-up "Using this" and lock icons readable, "AI Core" chip label, "1 little goal gift is ready" grammar. |

## Daily reward: root cause

The design is a calendar-day streak (7-day cycle: 20, 30, 40, 60, 80, 100, 200). It was **not** a claim-logic bug:

1. The main-menu card opened the popup without a callback and nothing refreshed afterwards. After claiming, the menu still said
   "Your daily gift! Tap to get 20 coins" (pulsing) and the old coin total, so it looked broken. The Coin shop polled and was fine.
2. `save_game()` returned nothing, so a failed write still showed "claimed" and the coins vanished on restart.
3. A garbage claim date logged an engine error; a far-future date (clock once wrong) locked the reward out until that date.

Fixes: menu rebuilds after the popup closes and when a new day starts (resume / 30 s check); `save_game()` returns success and the claim
rolls back on failure with a "could not be saved" message; strict date parsing; a claim date more than 2 days ahead is not trusted (streak
restarts instead of a lock-out). That last rule is a deliberate change from 1.0.0 (the old rule blocked any set-back); `sim_test` was updated.
Rapid taps were already safe in logic; the panel now also ignores taps for 0.7 s after a claim so the reward is seen.

**Offline limit:** the only clock is the phone's. Changing the device date can earn rewards faster (a test documents that a hand-advanced
clock collects the full 530-coin cycle at once). It cannot be prevented without a server.

## Boss tuning (1.0.0 -> 1.0.1)

| Value | Before | After |
|---|---|---|
| Health, boss 1 / 2 / 3 (NORMAL) | 10 / 15 / 19 (44 hits) | 8 / 10 / 13 (31 hits) |
| Health on EASY (new players) | same | 6 / 8 / 10 (x0.75) |
| Step time, phase 1 / 2 / 3 | 0.36 / 0.28 / 0.20 s | 0.40 / 0.32 / 0.24 s |
| Chase chance per phase | 0.40 / 0.58 / 0.76 | 0.35 / 0.47 / 0.59 |
| Mines: every / count / warning | 7, 5, 3.5 s / 3+phase+boss# / 1.2 s | 8, 6.5, 5 s / 2+phase+boss# / 1.6 s |
| Hunters: every / max | 13, 9 s / 4 | 16, 12 s / 3 |
| Lasers: every / warning | 7 s / 1.5 s | 9 s / 1.9 s |
| Gold dots: first / refill | 2.5 / 2.0 s | 1.5 / 1.5 s |

## Test results (final run, this machine, Godot 4.7.2)

| Tool | Result |
|---|---|
| daily_reward_test | OK, 120 checks |
| coins_test | OK, 18 checks |
| boss_test | OK, 39 checks |
| sim_test, save_test, ads_test, links_test, reset_test, input_test, touch_test, scroll_test, ui_stress, audio_test | OK |
| leak_test | OK (objects flat) |
| qa_stress (windowed) | OK |
| contrast_check (windowed) | OK |
| layout_audit (windowed) | **0 failures on all 18 simulated devices** after the HUD round. The 84 failures reported earlier were mostly an artifact of the audit itself (the game overwrote the simulated phone's touch size with the small test window's); the audit now re-applies the phone's numbers. |
| perf_bench | Frame times unchanged (p50/p95 16.7 ms, p99 <= 18.1). Draw calls +4% normal play (211 -> 220), +26% boss fight (236 -> 298). PC GPU, not a low-end phone. |

Run them with the commands in the README "Testing" section.

## Still needs a real device

Back button on a phone, app relaunch after a force-stop, banner and rewarded **test** ads, boss fight feel (difficulty is a judgement call),
low-end frame rate (draw calls rose a little), the Redmi Note 13 crash (unknown cause, Space Station is only hidden), and a claim at a real midnight.

## Round 2: gameplay HUD and skill inventory

Build: `build/android/snakeshift_closed_test_v3_hud.aab` (same version code 3 / name 1.0.1, test ads, signed, **not uploaded**).
If `snakeshift_closed_test_v3.aab` was already uploaded to Play, this build needs version code 4 (`version/code` in `export_presets.cfg`).

**The reported bugs.** `AbilityManager` had two fixed slots. Every pick-up took the first empty slot (two Dashes = two slots) and with both
full a third skill became "ABSORBED" energy: it was lost. The Power-bar reward had the same limit.

**New model.** The inventory holds every kind once, in collection order, with a count (`stack_ids` / `counts`), so there is no limit on the number
of kinds. One stack holds up to 9 (`Config.SKILL_STACK_MAX`); a 10th pick-up of the same skill still becomes energy but now says "<Skill> x9 MAX"
on screen, and a full Power bar pays 150 points when the gifted skill's stack is full. Using a skill takes exactly one, and only when the game
accepts it (a Shield while a shield is up is refused and kept). Timed, instant and consumable behaviour is unchanged. There is no "Magnet" skill
in this game; the seven that exist are Dash, Shield, Ghost, Freeze, Bomb, Teleport and Flame.

**Screen.** A scrolling skill bar replaces the two circles: tiles with icon, name and an `×2` badge, a quiet empty-state hint, pop/sparkle on
collect, a ring when used, edge arrows when it scrolls. It sits under the arena in both control modes, with the D-pad underneath it in manual
mode and the snake's special button at the bar's right end. A touch that starts on the bar is a tap or a scroll and never steers (when every
tile fits a tap acts at once; when the bar scrolls it acts when the finger lifts). The secondary HUD row (Power, combo, coins, length) uses the
same dark capsule for contrast. On a screen too short for the arena at its smallest size plus the controls, the controls shrink (never below
44 dp) instead of covering the arena. Manual mode costs arena size on 16:9 phones (about 0.72 to 0.78 of full size); 20:9 phones are unaffected.

**Tests.** `skills_test` 107 checks (model, world rules, bar, real game screen in both control modes), `input_test` 100+ checks (taps, scrolling,
swipes, two thumbs; a deliberate break of the bar routing produced 28 failures), `touch_test` 36, `layout_audit` 0 failures. Draw calls in play
fell from about 220 to 133; frame times unchanged.

**Needs a real phone:** feel of tapping versus scrolling on a touch screen, thumb reach, the Android back-gesture strip, banner ads, and low-end
frame rate.
