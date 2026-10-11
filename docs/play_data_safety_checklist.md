# Snake Shift: Google Play privacy and Data safety checklist

Prepared 2026-10-11 from the project's real behaviour and Google's published SDK disclosures. It is a working checklist, **not legal
advice and not a promise that Google will approve the app**. Answers in Play Console are your responsibility: read each question
in the console, compare with this list, and keep the answers consistent with the published policy (`privacy-site/index.html`).

## 1. Facts about the game (verified in this project)

| Fact | Evidence |
|---|---|
| Game servers, accounts, sign-in, own analytics | none: no network code in the game scripts (only the system browser/Play opening links) |
| Permissions declared | INTERNET, ACCESS_NETWORK_STATE, VIBRATE, AD_ID (+ `com.google.android.gms.permission.AD_ID`), plus WAKE_LOCK, FOREGROUND_SERVICE, READ_BASIC_PHONE_STATE added by the ad libraries (merged manifest) |
| No camera, microphone, contacts, photos, files, location permissions | merged manifest |
| Android auto-backup | off (`allowBackup=false`) |
| Local data | coins, level/XP, unlocks, selections, mission progress, best scores, daily streak and last-played date, settings, cached banner size: private app storage only, no names, emails or advertising ID in it |
| Ads | Google AdMob: banner on the main menu only, optional rewarded ads (revive, bonus coins); Google Mobile Ads **Next-Gen** SDK (Poing plugin) + User Messaging Platform 4.0.0 |
| Consent | UMP consent form in regions where required (EEA/UK); "Privacy settings" button in Settings when required |
| In-app purchases | none |
| Target audience | 13 and over (your decision, 2026-10-11) |

## 2. What the ad SDK collects (from Google, not from our code)

Google's page for the Google Mobile Ads SDK (legacy and Next-Gen versions agree): **IP address** (approximate location),
**user product interactions** (launches, taps, video views), **diagnostic information** (launch time, hang rate, energy use),
**device and account identifiers** (Android advertising ID, app set ID). Purposes: advertising, analytics, fraud prevention.
Encrypted in transit (TLS). Ad ID collection is optional (the manifest decides). Source:
<https://developers.google.com/admob/android/privacy/play-data-disclosure>. The page says optional features can add data, and it
does not cover the consent SDK: check Google's consent (UMP) documentation too. **Re-read Google's page on the day you fill in
the form: it changes with SDK versions.**

## 3. Data safety form: suggested answers (verify each against the live form)

| Question / section | Suggested answer | Why |
|---|---|---|
| Does the app collect or share any of the required user data types? | **Yes** | the ad SDK collects data, even though we receive none |
| Is all data encrypted in transit? | **Yes** | Google states TLS for the ad SDK; the game sends nothing else |
| Do you provide a way to request data deletion? | answer per the live form wording; there are no accounts, data is on the device; the policy says how to erase/uninstall and gives the email | no server-side user data of ours |
| Location > Approximate location | collected: Yes, shared: Yes; purposes: Advertising or marketing, Analytics, Fraud prevention; not optional | IP address |
| App activity > App interactions | collected: Yes, shared: Yes; same purposes | user product interactions |
| App info and performance > Diagnostics | collected: Yes, shared: Yes; purposes: Analytics, Fraud prevention (add Advertising if the form lists it for the SDK) | diagnostic information |
| Device or other IDs | collected: Yes, shared: Yes; purposes: Advertising or marketing, Analytics, Fraud prevention | advertising ID, app set ID |
| Personal info (name, email, address, ...), financial, health, messages, photos/videos, audio, files, contacts, calendar | **No** | not collected |
| Purchases history | **No** | no purchases |
| Web browsing, search history | **No** | not collected |

Other App content pages:

| Page | Suggested answer |
|---|---|
| Privacy policy | the exact `https://` address of the deployed `privacy-site` |
| Ads | **Yes, the app contains ads** |
| Advertising ID | **Yes**, the app uses it; purposes: advertising or marketing, analytics, fraud prevention (matches the AD_ID permission) |
| App access | all functionality available without login |
| Target audience and content | age groups **13 and over** only; see the decision below |
| Content rating | answer the questionnaire honestly (cartoon snake game, no violence beyond arcade collisions, no user-generated content, no location sharing); ads present |
| Government / financial / health / news apps | No |

## 4. Decisions only you can make

1. **Does Snake Shift appeal to children?** You chose 13+, but the game has a cute cartoon style. Play's review looks at the
   store listing, graphics and content, not only your answer. If Google decides it appeals to children, the Families policy
   applies (certified ad SDKs, no advertising ID). Keep the store graphics and description aimed at teens/adults to stay consistent.
2. **AdMob account settings** (not in the app): consider the maximum ad content rating and any child/under-age treatment settings
   in AdMob that fit a 13+ audience.
3. **Support email.** `support.tsrappsdigit@gmail.com` is public (policy, Play listing). It must be monitored.
4. **Retention wording.** The policy says support emails are kept only as long as needed to help. Confirm that is what you will do.
5. **"What's new" notes.** The policy says important changes may also be mentioned there. Remove the sentence if you will not.
6. **Developer address.** Play Console may require and show a developer address; it is not in the policy.
7. **Legal review.** The policy describes real behaviour in plain words and makes **no GDPR, CCPA or other legal-compliance
   claims**. If you want that, get professional advice.

## 5. What cannot be verified from the source code

* Exactly what Google and its advertising partners collect now and how long they keep it (Google's pages are the authority).
* Whether the UMP consent form appears for a real user in a given country (tested with Google's EEA simulation only).
* What Play Console will accept or ask: the form changes; Google may ask for more.
* Anything in your AdMob and Play Console accounts.
* How the site renders on a real Android phone's browser (checked in desktop Edge at phone widths only).

## 6. Keep these in sync

Change one: change the others. If you add analytics, crash reporting, in-app purchases, a different ad service, login or a
server: update `privacy-site/index.html` (and its date and version), the Data safety form, and this checklist **before** the release.

## 7. Before you submit

- [ ] Policy deployed; opens without login on a phone; address copied exactly.
- [ ] `data/links.json` holds that address; `links_test` passes; Settings shows "Privacy policy" in a test build and it opens the page.
- [ ] Privacy policy URL, Data safety, Ads, Advertising ID, Target audience, Content rating all filled in and consistent with section 3.
- [ ] Production AdMob ids set (the export guard refuses production builds until the ids and the policy address are set).
