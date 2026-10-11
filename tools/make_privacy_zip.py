"""Packs privacy-site/ into build/snake-shift-privacy-site.zip for Cloudflare Pages Direct Upload (README.md is left out).

    python tools/make_privacy_zip.py
"""
import os
import zipfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SITE = os.path.join(ROOT, "privacy-site")
OUT = os.path.join(ROOT, "build", "snake-shift-privacy-site.zip")
FILES = ["index.html", "style.css", "favicon.svg", "_headers"]

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    for name in FILES:
        z.write(os.path.join(SITE, name), name)
print("wrote", os.path.normpath(OUT), "(%d bytes)" % os.path.getsize(OUT))
for info in zipfile.ZipFile(OUT).infolist():
    print("  %-14s %6d bytes" % (info.filename, info.file_size))
