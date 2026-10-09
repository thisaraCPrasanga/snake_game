"""Creates the key that signs the Google Play upload (an "upload key"), OUTSIDE the git repository.

    python tools/create_release_key.py

It makes two files in %USERPROFILE%\\snakeshift-release\\ :
  snakeshift-upload.jks        the key itself
  release_credentials.json     its alias and passwords (random), read by tools/export_android.py --aab

BACK BOTH FILES UP (a USB stick or a password manager). Never commit or share them.
With Play App Signing (the default for new apps) Google keeps the real app-signing key, so a lost upload key can be
replaced through Play support, but that takes days. It refuses to overwrite an existing key.
"""
import json, os, secrets, string, subprocess, sys

RELEASE_DIR = os.path.join(os.path.expandvars("%USERPROFILE%"), "snakeshift-release")
KEYSTORE = os.path.join(RELEASE_DIR, "snakeshift-upload.jks")
CREDENTIALS = os.path.join(RELEASE_DIR, "release_credentials.json")
ALIAS = "snakeshift-upload"


def find_keytool() -> str:
    candidates = []
    java_home = os.environ.get("JAVA_HOME")
    if java_home:
        candidates.append(os.path.join(java_home, "bin", "keytool.exe"))
    for root in (r"C:\Program Files\Java", r"C:\Program Files\Eclipse Adoptium", r"C:\Program Files\Microsoft"):
        if os.path.isdir(root):
            for name in sorted(os.listdir(root), reverse=True):
                candidates.append(os.path.join(root, name, "bin", "keytool.exe"))
    for path in candidates:
        if os.path.exists(path):
            return path
    sys.exit("keytool not found. Set JAVA_HOME to your JDK 17 folder and try again.")


def main() -> int:
    if os.path.exists(KEYSTORE) or os.path.exists(CREDENTIALS):
        print("A release key already exists in", RELEASE_DIR, "- not touching it.")
        return 1
    os.makedirs(RELEASE_DIR, exist_ok=True)
    alphabet = string.ascii_letters + string.digits
    password = "".join(secrets.choice(alphabet) for _ in range(28))
    command = [find_keytool(), "-genkeypair", "-v", "-keystore", KEYSTORE, "-alias", ALIAS, "-keyalg", "RSA",
               "-keysize", "2048", "-validity", "10000", "-storepass", password, "-keypass", password,
               "-dname", "CN=SNAKE SHIFT Upload Key, O=SNAKE SHIFT"]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode != 0 or not os.path.exists(KEYSTORE):
        print("keytool failed:", result.stderr.replace(password, "***")[:400])
        return 1
    with open(CREDENTIALS, "w", encoding="utf-8") as f:
        json.dump({"keystore": KEYSTORE, "alias": ALIAS, "password": password}, f, indent=2)
    print("Created", KEYSTORE)
    print("Created", CREDENTIALS)
    print("NOW BACK UP THE WHOLE FOLDER:", RELEASE_DIR)
    return 0


if __name__ == "__main__":
    sys.exit(main())
