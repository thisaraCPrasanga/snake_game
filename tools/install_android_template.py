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
print("Android build template installed in", build)
