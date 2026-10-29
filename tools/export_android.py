"""Exports the Android build with the Gradle build template and AdMob.

    python tools/export_android.py <output.apk> [--ads development|test|production] [--x86] [--shrink] [--godot <exe>]

  --ads   temporarily sets "environment" in data/ads.json for this build only (it is restored afterwards)
  --x86   also include x86_64 (needed to run the build on the Android emulator)
  --consent-eea   (with --ads test) pretend to be in the EEA to try the consent form / Privacy settings button

Godot's headless Gradle export finishes the file but then keeps running until it is killed, so this script waits for
the "export DONE" line and the finished file, then stops Godot. Run `tools/install_android_template.py` once first.
"""
import argparse, json, os, re, shutil, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
GODOT = os.environ.get("GODOT", r"D:\Downloads\godot\Godot_v4.7.2-stable_win64_console.exe")


TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"


def production_problems(ads: dict) -> list:
    """A production build must use YOUR AdMob ids, never Google's public test ids."""
    problems = []
    unit = str(ads.get("admob", {}).get("production", {}).get("rewarded", ""))
    if not unit or "REPLACE" in unit or unit.startswith("ca-app-pub-3940256099942544"):
        problems.append('data/ads.json admob.production.rewarded is not set to your own rewarded ad unit id')
    banner = str(ads.get("admob", {}).get("production", {}).get("banner", ""))
    if ads.get("banner", {}).get("enabled") and (not banner or "REPLACE" in banner or banner.startswith("ca-app-pub-3940256099942544")):
        problems.append('data/ads.json admob.production.banner is not set to your own banner ad unit id (or turn "banner.enabled" off)')
    project = open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read()
    # Godot saves the setting under an [admob] section as general/android/app_id="..."
    match = (re.search(r'^\[admob\][^\[]*?^general/android/app_id\s*=\s*"([^"]*)"', project, flags=re.M | re.S)
             or re.search(r'^admob/general/android/app_id\s*=\s*"([^"]*)"', project, flags=re.M))
    app_id = match.group(1) if match else TEST_APP_ID
    if app_id == TEST_APP_ID or "3940256099942544" in app_id:
        problems.append('Project Settings > admob > general > android > app_id is still the Google test App ID')
    try:
        links = json.load(open(os.path.join(ROOT, "data", "links.json"), encoding="utf-8"))
    except (OSError, ValueError):
        links = {}
    policy = str(links.get("privacy_policy_url", "")).strip()
    if not re.match(r"^https://[^\s/]+\.[^\s/]+(/\S*)?$", policy) or re.search(r"replace|example|placeholder|todo", policy, flags=re.I):
        problems.append('data/links.json privacy_policy_url is not set to the real https address of your privacy policy (Google Play requires one, and the game links to it from Settings)')
    return problems


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("output")
    parser.add_argument("--ads", choices=["development", "test", "production"])
    parser.add_argument("--x86", action="store_true")
    parser.add_argument("--consent-eea", action="store_true", help="test builds only: pretend the device is in the EEA (shows the consent form and Privacy settings)")
    parser.add_argument("--aab", action="store_true", help="build a signed Google Play bundle (.aab) with your upload key (see tools/create_release_key.py); needs --ads")
    parser.add_argument("--shrink", action="store_true", help="EXPERIMENTAL: shrink the Java/Kotlin code with R8 (download about 4.6 MB smaller). Test it on real phones before publishing with it; see docs/production_readiness_report.md")
    parser.add_argument("--arm64-only", action="store_true", help="APK for friends: only arm64-v8a (almost every phone made since 2017); a much smaller file than the universal APK. Not for Play (it needs 32-bit for old phones)")
    parser.add_argument("--godot", default=GODOT)
    parser.add_argument("--timeout", type=int, default=1200)
    args = parser.parse_args()
    output = os.path.abspath(args.output)
    env = dict(os.environ)
    if args.aab:
        if not args.ads:
            sys.exit("--aab needs --ads test|production (the repo default is the mock 'development' ads).")
        if args.x86:
            sys.exit("--aab is for phones: x86_64 is only for the emulator.")
        if not output.endswith(".aab"):
            sys.exit("With --aab the output file must end in .aab")
        credentials_path = os.path.join(os.path.expandvars("%USERPROFILE%"), "snakeshift-release", "release_credentials.json")
        if not os.path.exists(credentials_path):
            sys.exit("No release key yet. Run: python tools/create_release_key.py")
        credentials = json.load(open(credentials_path, encoding="utf-8"))
        env["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"] = credentials["keystore"]
        env["GODOT_ANDROID_KEYSTORE_RELEASE_USER"] = credentials["alias"]
        env["GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"] = credentials["password"]
    presets = os.path.join(ROOT, "export_presets.cfg")
    ads_path = os.path.join(ROOT, "data", "ads.json")
    backups = {}
    gradle_file = os.path.join(ROOT, "android", "build", "build.gradle")
    rules_file = os.path.join(ROOT, "android", "build", "proguard-rules.pro")
    for path in (presets, ads_path):
        backups[path] = open(path, "rb").read()
    if args.shrink:
        backups[gradle_file] = open(gradle_file, "rb").read()
        backups[rules_file] = open(rules_file, "rb").read() if os.path.exists(rules_file) else None
    try:
        text = backups[presets].decode("utf-8")
        text = re.sub(r"^gradle_build/use_gradle_build=.*$", "gradle_build/use_gradle_build=true", text, flags=re.M)
        if args.x86:
            text = re.sub(r"^architectures/x86_64=.*$", "architectures/x86_64=true", text, flags=re.M)
        if args.arm64_only:
            if args.aab:
                sys.exit("--arm64-only is for APKs shared with friends; a Play bundle keeps both ABIs.")
            text = re.sub(r"^architectures/armeabi-v7a=.*$", "architectures/armeabi-v7a=false", text, flags=re.M)
        if args.aab:
            # Godot reads the signing key from the environment when these preset fields are empty, so the password
            # never lands in export_presets.cfg (which is committed to git).
            text = re.sub(r"^gradle_build/export_format=.*$", "gradle_build/export_format=1", text, flags=re.M)
            for field in ("keystore/release", "keystore/release_user", "keystore/release_password"):
                text = re.sub(r"^%s=.*$" % re.escape(field), '%s=""' % field, text, flags=re.M)
        open(presets, "w", encoding="utf-8", newline="").write(text)
        if args.shrink:
            # the release block of buildTypes (signingConfigs has a release block too, so match the comment under it)
            marker = "        release {\n            // Signing and zip-aligning are skipped for prebuilt builds, but\n"
            gradle = backups[gradle_file].decode("utf-8")
            if gradle.count(marker) != 1:
                sys.exit("android/build/build.gradle: cannot find the buildTypes release block (Godot template changed?)")
            shrink_lines = ("            minifyEnabled true\n            shrinkResources true\n"
                            "            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'\n")
            first_line, rest = marker.split("\n", 1)
            gradle = gradle.replace(marker, first_line + "\n" + shrink_lines + rest, 1)
            open(gradle_file, "w", encoding="utf-8", newline="\n").write(gradle)
            shutil.copyfile(os.path.join(ROOT, "tools", "android_patches", "proguard-rules.pro"), rules_file)
        if args.ads == "production":
            problems = production_problems(json.loads(backups[ads_path].decode("utf-8")))
            if problems:
                print("REFUSING a production build:")
                for problem in problems:
                    print("  -", problem)
                return 2
        if args.ads:
            data = json.loads(backups[ads_path].decode("utf-8"))
            data["environment"] = args.ads
            if args.consent_eea and args.ads == "test":
                data["consent_debug_geography"] = "eea"
            open(ads_path, "w", encoding="utf-8", newline="\n").write(json.dumps(data, indent=2))
        if os.path.exists(output):
            os.remove(output)
        log_path = os.path.join(ROOT, "build", "export_android.log")
        os.makedirs(os.path.dirname(log_path), exist_ok=True)
        started = time.time()
        with open(log_path, "w", encoding="utf-8") as log:
            proc = subprocess.Popen([args.godot, "--headless", "--path", ROOT, "--export-release", "Android", output],
                                    stdout=log, stderr=subprocess.STDOUT, env=env)
            done = False
            while time.time() - started < args.timeout:
                time.sleep(3)
                text_log = open(log_path, encoding="utf-8", errors="replace").read()
                finished = os.path.exists(output) and os.path.getsize(output) > 1_000_000
                if "export" in text_log and "DONE" in text_log.split("Started Exporting")[-1] and finished:
                    done = True
                    break
                if proc.poll() is not None:
                    done = os.path.exists(output)
                    break
            subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)], capture_output=True)
        errors = [l for l in open(log_path, encoding="utf-8", errors="replace").read().splitlines() if "ERROR" in l or "error:" in l.lower()]
        for line in errors[:10]:
            print("  ", line[:200])
        if done:
            print("exported %s (%.1f MB) in %d s" % (output, os.path.getsize(output) / 1e6, time.time() - started))
            if args.aab and args.ads != "production":
                print("WARNING: this bundle uses the %s ads environment. It is only for checking the build, NOT for publishing." % args.ads)
            return 0
        print("EXPORT FAILED, see", log_path)
        return 1
    finally:
        for path, content in backups.items():
            if content is None:
                if os.path.exists(path):
                    os.remove(path)
            else:
                open(path, "wb").write(content)


if __name__ == "__main__":
    sys.exit(main())
