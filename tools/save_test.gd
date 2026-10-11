extends Node
## Save-file robustness: round trip, corrupt main file, interrupted writes, empty/truncated files, missing and
## out-of-range values, unwritable storage. Uses the separate test save files (tools never touch the real save).
##   godot --headless --path . res://tools/save_test.tscn

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _wipe() -> void:
	for p in [Save.SAVE_PATH, Save.BACKUP_PATH, Save.TEMP_PATH, Save.SAVE_PATH + ".corrupt"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _fresh() -> void:
	_wipe()
	Save.data = Save.defaults()


func _ready() -> void:
	_check(Save.SAVE_PATH == "user://test_save.json", "tools use the test save path, not the real one")

	# 1. round trip
	_fresh()
	Save.profile["coins"] = 777
	Save.data["high_scores"]["survival"] = 1234
	Save.save_game()
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 777 and Save.high_score("survival") == 1234, "save then load keeps coins and high score")

	# 2. corrupt main file: the previous save (backup) is used
	Save.profile["coins"] = 800
	Save.save_game()  # now SAVE = 800, BAK = 777
	_write(Save.SAVE_PATH, "{ this is not json")
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 777, "corrupt main file: loads the backup (coins %d)" % int(Save.profile["coins"]))

	# 3. killed after the temp file was written but before it replaced the main file
	_fresh()
	Save.profile["coins"] = 50
	Save.save_game()
	Save.profile["coins"] = 60
	_write(Save.TEMP_PATH, JSON.stringify(Save.data))
	DirAccess.remove_absolute(Save.SAVE_PATH)  # the step between "copy to backup" and "rename" of save_game()
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 60, "main file missing, complete temp file: the newest data is recovered")

	# 4. killed while the temp file was half written: the main file is untouched
	_fresh()
	Save.profile["coins"] = 40
	Save.save_game()
	_write(Save.TEMP_PATH, "{\"profile\": {\"coins\": 9")
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 40, "half-written temp file does not replace a good save")

	# 5. everything unreadable: new profile, the broken file is kept for support
	_fresh()
	_write(Save.SAVE_PATH, "garbage")
	_write(Save.BACKUP_PATH, "")
	Save.load_game()
	_check(int(Save.profile["coins"]) == int(Save.defaults()["profile"]["coins"]), "all files unreadable: starts with a default profile")
	_check(FileAccess.file_exists(Save.SAVE_PATH + ".corrupt"), "the unreadable file is kept as .corrupt")

	# 6. empty file and a JSON value that is not an object
	_fresh()
	_write(Save.SAVE_PATH, "")
	Save.load_game()
	_check(Save.data.has("profile"), "empty file: defaults")
	_write(Save.SAVE_PATH, "[1, 2, 3]")
	Save.load_game()
	_check(Save.data.has("profile") and Save.data["profile"] is Dictionary, "JSON array instead of object: defaults")

	# 7. older save with missing sections (backward compatibility): the rest stays valid
	_fresh()
	_write(Save.SAVE_PATH, JSON.stringify({"profile": {"coins": 123, "level": 5}}))
	Save.load_game()
	_check(int(Save.profile["coins"]) == 123 and int(Save.profile["level"]) == 5, "partial save: known values kept")
	_check(Save.data.has("missions") and Save.data.has("settings") and Save.data.has("unlocked"), "partial save: missing sections filled with defaults")

	# 8. values that cannot be real are repaired
	_fresh()
	_write(Save.SAVE_PATH, JSON.stringify({"profile": {"coins": -50, "level": -3, "xp": -1}, "settings": {"music": 9.0, "quality": 99, "control": -4}, "equipped": {"snake": "does_not_exist"}}))
	Save.load_game()
	_check(int(Save.profile["coins"]) >= 0 and int(Save.profile["level"]) >= 1 and int(Save.profile["xp"]) >= 0, "negative coins / level / xp are repaired")
	_check(float(Save.settings["music"]) <= 1.0 and int(Save.settings["quality"]) <= 2 and int(Save.settings["control"]) >= 0, "out-of-range settings are clamped")
	_check(Save.is_unlocked("snakes", Save.equipped("snake")), "an equipped item that does not exist falls back to an unlocked one")

	# 9. unwritable storage: the good save stays, the game does not crash
	_fresh()
	Save.profile["coins"] = 31
	Save.save_game()
	var real_temp := Save.TEMP_PATH
	Save.TEMP_PATH = "user://no_such_folder/test_save.tmp"
	Save.profile["coins"] = 32
	Save.save_game()
	Save.TEMP_PATH = real_temp
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 31, "unwritable storage: the previous save is still intact")

	# 10. many saves in a row never leave the main file missing
	_fresh()
	for i in 50:
		Save.profile["coins"] = i
		Save.save_game()
	_check(FileAccess.file_exists(Save.SAVE_PATH), "50 saves in a row: main file present")
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 49, "50 saves in a row: last value loaded")

	_wipe()
	print("SAVE RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
