"""Installs Godot's Android Gradle build template into res://android/build (what Project > Install Android Build
Template does). It is needed once per Godot version, and again after the engine is updated.
The folder is large (~200 MB) and generated, so it is not committed to git.

    python tools/install_android_template.py
"""
import os, shutil, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TEMPLATES = os.path.expandvars(r"%APPDATA%\Godot\export_templates\4.7.2.stable")

build = os.path.join(ROOT, "android", "build")
if os.path.exists(build):
    shutil.rmtree(build)
os.makedirs(build)
zipfile.ZipFile(os.path.join(TEMPLATES, "android_source.zip")).extractall(build)
open(os.path.join(ROOT, "android", ".build_version"), "w", newline="\n").write(open(os.path.join(TEMPLATES, "version.txt")).read().strip())
open(os.path.join(build, ".gdignore"), "w").close()
# Our fix for the "black screen after Home during start-up" engine bug (see tools/android_patches/GodotApp.java).
# It is a copy of the 4.7.2 template file with a few added lines, so only apply it to that version.
patch = os.path.join(ROOT, "tools", "android_patches", "GodotApp.java")
target = os.path.join(build, "src", "main", "java", "com", "godot", "game", "GodotApp.java")
version = open(os.path.join(TEMPLATES, "version.txt")).read().strip()
if version.startswith("4.7.2") and os.path.exists(patch):
    shutil.copyfile(patch, target)
    print("Applied tools/android_patches/GodotApp.java")
else:
    print("WARNING: Godot %s is not 4.7.2: re-apply the early-pause restart from tools/android_patches/GodotApp.java by hand." % version)
print("Android build template installed in", build)
