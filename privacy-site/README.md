# Snake Shift privacy policy website

A small static website (HTML + CSS only, no scripts, no tracking, no cookies, no external requests) for hosting the Snake Shift
privacy policy on **Cloudflare Pages** for free, on a free `pages.dev` address. You do not need a domain name and you do not
need GitHub.

## What is in this folder

| File | What it is |
|---|---|
| `index.html` | the privacy policy page |
| `style.css` | the look of the page |
| `favicon.svg` | the small icon in the browser tab |
| `_headers` | security settings that Cloudflare Pages reads (no cookies, no scripts, no tracking) |
| `README.md` | these instructions. **Do not upload this file** (the ZIP below does not contain it) |

Upload-ready ZIP: `build/snake-shift-privacy-site.zip` in the game project (the `build` folder is not in Git). It contains only
the four website files.

## Publish it for free (about 5 minutes)

You need to do this yourself, because it uses your own Cloudflare account.

1. Go to <https://dash.cloudflare.com/sign-up> and create a free Cloudflare account. Confirm your email.
2. After you log in, open **Workers & Pages** in the left menu.
3. Press **Create**, open the **Pages** tab, and choose **Upload your static files** (this is "Direct Upload").
   The wording can change a little over time; you are looking for the option that uploads files instead of connecting Git.
4. Enter a **project name**. Preferred: `snake-shift`. The name becomes your address: `https://snake-shift.pages.dev`.
   If the name is taken, Cloudflare tells you; try `snake-shift-privacy` or `tsr-snake-shift`.
5. Upload **`build/snake-shift-privacy-site.zip`** (drag it in), or drag the four files themselves. If you drag the whole
   `privacy-site` folder, delete `README.md` from it first.
6. Press **Deploy site**. After a few seconds Cloudflare shows your address (for example `https://snake-shift.pages.dev`).
7. Open the address on your computer and on your phone, in a private/incognito window. It must open **without any login** and
   show the Snake Shift Privacy Policy. Check the email link and the Google links at the bottom of section 6.
8. Copy the **exact address** from the browser bar (it must start with `https://`).

Note: a Direct Upload project cannot be switched to Git later. To change the page, open the project, choose
**Create new deployment**, and upload a new ZIP.

## Use the address in Google Play Console

1. Play Console, your app, **Monitor and improve** (or **Policy and programs**), then **App content**, then **Privacy policy**:
   paste the exact address and save.
2. In **App content**, finish **Data safety**, **Ads** (yes, the app contains ads), **Target audience** (13 and over) and
   **Content rating**. See `docs/play_data_safety_checklist.md` for what to answer and what to double-check.
3. The address must stay online for as long as the app is on Google Play.

## Use the address inside the game

1. Open `data/links.json` in the game project and put the exact address between the quotes:

   ```json
   {
     "privacy_policy_url": "https://snake-shift.pages.dev"
   }
   ```

   Until this is set, the "Privacy policy" row in Settings stays hidden on purpose. A production build also refuses to be
   made while it is empty.
2. Run the checks: `godot --headless --path . res://tools/links_test.tscn` (should print `LINKS RESULT: OK`).
3. Raise `version/code` in `export_presets.cfg` (every Play upload needs a higher number), then export the bundle with
   `python tools/export_android.py build/android/snakeshift_closed_test.aab --ads test --aab`.
4. Install a test build on a phone and check: **Settings, then Privacy policy, then OPEN** opens the page in the phone's browser.

## Changing the policy later

Edit `index.html` (update the effective date and version in the header and in section 16), re-run
`python tools/check_privacy_site.py` if you have it, make a new ZIP and upload it as a new deployment. If the game starts
using something new (analytics, crash reporting, purchases, a different ad service), update the policy **and** the Data
safety form first.

## Checks that were run on this site

Valid structure, one `h1`, no skipped heading levels, every in-page link works, no scripts, forms or external files, all Google
links answer, text contrast above 4.5:1 everywhere, no horizontal scrolling at 320, 360, 390, 768 and 1280 px wide, body text
17-18 px. A real Android phone's browser was not used.
