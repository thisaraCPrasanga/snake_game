# Snake Shift 1.0.1 release candidate 1

Bundle: `build/android/snakeshift_closed_test_v4_rc1.aab` (60.6 MB, not committed: `build/` is ignored).
SHA-256 `5087bd39760db6261fb86ac41c1e05bf1930c36ddbe7e58c459e6579f1dee39d`.

| | |
|---|---|
| Package | `com.snakeshift.game` (unchanged) |
| Version | versionCode **4**, versionName 1.0.1 (code 3 may have been used by an earlier upload; the owner chose 4) |
| SDK | minSdk 24, targetSdk 36 |
| Signing | upload key kept outside git; `jarsigner -verify`: jar verified; certificate SHA-256 `0E:18:00:C1:...:AF:64:6A` is identical to `snakeshift_closed_test_v2.aab` and `_v3_hud.aab` |
| Ads | **Google test ads, on purpose**: the app is in closed testing and the owner does not want real ads yet. The live ad units and AdMob app id are intentionally not configured (see below) |
| Map | Space Station stays disabled (`"playable": false` in `data/worlds.json`) |

## AdMob / consent check (live ads intentionally not enabled during closed testing)

* `data/ads.json` ships with `"environment": "development"`; `admob.production.rewarded` / `banner` are still `REPLACE_WITH_YOUR_...`.
* `admob/general/android/app_id` is not set in project settings (the exporter treats that as Google's test app id).
* `tools/export_android.py --ads production` refuses to build until all three are real (`production_problems()`); it reported exactly these three.
* Consent: the AdMob provider asks Google's User Messaging Platform for consent info first, shows the form when one is available, then starts the SDK; a Privacy options button appears in Settings where the region requires it; the privacy policy link is `https://snake-shift.pages.dev/`. Since 1.0.0 the ad code changed only by start-up trace marks.

Only when the owner decides to go live (not during closed testing): put the real ids in `data/ads.json` (production) and the app id in project settings, then `python tools/export_android.py <out>.aab --ads production --aab`.

## Tests on the committed tree

save, sim, daily_reward (120), coins (18), skills (107), startup (25), boss (39), ads, links, reset, input, touch, scroll, ui_stress, leak, audio, qa_stress and layout_audit (18 devices, 0 FAIL) all exit 0; toast_test (24) OK. Device checks on the Huawei AMN-LX2 are in `docs/startup_optimization_report.md`.
