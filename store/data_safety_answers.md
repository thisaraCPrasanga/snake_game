# Play Console answers (draft)

Fill these in at Play Console > App content. They are based on what the game and its ads SDK do today
(checked: no game networking, permissions INTERNET / ACCESS_NETWORK_STATE / VIBRATE / AD_ID, Google AdMob only).
**Re-check them against Google's current "AdMob data disclosure" guide before you submit**, because the SDK's data use can change.

## Data safety form

| Question | Answer |
|---|---|
| Does the app collect or share any required user data types? | Yes (collected by the Google AdMob SDK) |
| Is all collected data encrypted in transit? | Yes |
| Can users request that their data be deleted? | The game stores nothing on a server. Choose "No, data can't be deleted" only if Play insists; otherwise explain: local data is removed on uninstall, ads data is controlled in the user's Google settings |
| Privacy policy URL | `https://<your-github-username>.github.io/snake_game/privacy.html` (after enabling GitHub Pages) |

Data types to declare (all collected AND shared with Google AdMob; not required/optional is "required" because ads load automatically):

| Type | Purpose |
|---|---|
| Device or other IDs (Advertising ID) | Advertising or marketing, Fraud prevention |
| Approximate location (from IP) | Advertising or marketing |
| App interactions | Advertising or marketing, Analytics |
| Diagnostics (crash logs, performance) | Analytics |

Do NOT declare: name, email, precise location, contacts, photos, audio, financial info, health. The game collects none of them.

## Other App content forms

| Form | Recommended answer |
|---|---|
| Ads | Yes, the app contains ads |
| App access | All functionality available without login |
| Target audience | 13+ or 18+ (not "children"), so the stricter Families policy does not apply |
| Content rating (IARC) | Violence: cartoon/mild only (enemies are shattered, no blood). No gambling, no user-generated content, no chat, no real-money purchases |
| News app / COVID / government | No |
| Advertising ID declaration | Yes, the app uses the advertising ID (for advertising) |
| Financial features | None |
| Foreground service permission | The `FOREGROUND_SERVICE` permission comes from Google's ads SDK (its WorkManager library). The game declares no foreground service type and starts no foreground service, so no special declaration should be needed. If Play Console asks anyway, answer that the app does not use foreground services. Do not strip the permission: the SDK's background tasks may need it |

## Done in the game

- **Privacy settings button** (Settings > MORE): appears automatically for players in regions that need it (EEA/UK) and reopens Google's consent choices. Tested in a build that pretends to be in the EEA (`python tools/export_android.py out.apk --ads test --consent-eea`).

## Still to do before release

- Set your own AdMob App ID and ad units, and `"environment": "production"` (the build tool refuses until then). Leave `consent_debug_geography` empty in `data/ads.json` (it is ignored outside the test environment anyway).
