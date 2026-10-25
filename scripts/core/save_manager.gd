extends Node
## Persistent profile, settings and progress. Written atomically with a backup.

signal changed

const VERSION := 1

var SAVE_PATH := "user://snakeshift_save.json"
var BACKUP_PATH := "user://snakeshift_save.bak"
var TEMP_PATH := "user://snakeshift_save.tmp"

var data: Dictionary = {}
var _dirty := false
var _save_delay := 0.0


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"settings": {
			"music": 0.7, "sfx": 0.9, "vibration": true, "quality": 2,
			"control": 2 if OS.has_feature("mobile") else 0, "difficulty": -1, "shake": true, "language": "en", "fullscreen": false,
		},
		"profile": {"coins": 0, "xp": 0, "level": 1, "runs": 0},
		"high_scores": {"classic": 0, "survival": 0, "infinite": 0, "boss_rush": 0, "daily": 0},
		"daily": {"date": "", "best": 0},
		"stats": {
			"score": 0, "orbs": 0, "kills": 0, "time": 0.0, "longest": 0,
			"combo": 0, "bosses": 0, "best_time": 0.0,
		},
		"unlocked": {
			"snakes": ["basic"], "skins": ["cyber"], "trails": ["none"], "themes": ["neon_city"],
		},
		"equipped": {"snake": "basic", "skin": "cyber", "trail": "none", "theme": "neon_city"},
		"selected_mode": "classic",
		"selected_world": "square_arena",
		"store": {"ad_date": "", "ads_today": 0, "next_ad_at": 0.0, "gift_date": ""},
		"streak": {"last_date": "", "count": 0, "best": 0},
		"skills": {"points": {}},
		"ads": {"date": "", "daily": {}},
		"dna": {"fragments": 0, "qualifying_runs": 0, "unlocked": false},
		"portal": {"runs_since": 99},
		"tips": {"boss": false},
		"analytics": {},
		"missions": {"progress": {}, "claimed": {}, "daily_date": "", "daily_ids": []},
	}


func _init() -> void:
	StartupTrace.mark("Save._init (first autoload script created)")
	# The first game script to exist: start rendering the menu's button textures on other cores right away.
	Skins.prewarm()


## Tools and tests that never create Main still started the texture workers: collect them (Main does the same).
func _exit_tree() -> void:
	Skins.finish()


func _ready() -> void:
	StartupTrace.mark("Save._ready begin (first game script running)")
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Dev tools (res://tools/...) must never touch the player's real save.
	for arg in OS.get_cmdline_args():
		if arg.begins_with("res://tools/"):
			SAVE_PATH = "user://test_save.json"
			BACKUP_PATH = "user://test_save.bak"
			TEMP_PATH = "user://test_save.tmp"
	_copy_legacy_desktop_save()
	load_game()
	StartupTrace.mark("Save._ready end (save loaded)")


func _process(delta: float) -> void:
	if _dirty:
		_save_delay -= delta
		if _save_delay <= 0.0:
			save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _dirty:
				save_game()


# --- Accessors -----------------------------------------------------------

var settings: Dictionary:
	get: return data["settings"]

var profile: Dictionary:
	get: return data["profile"]


func request_save() -> void:
	_dirty = true
	_save_delay = 0.4
	changed.emit()


func is_unlocked(category: String, id: String) -> bool:
	return id in data["unlocked"][category]


func unlock(category: String, id: String) -> void:
	if not is_unlocked(category, id):
		data["unlocked"][category].append(id)
		request_save()


func equipped(category: String) -> String:
	return str(data["equipped"][category])


func equip(category: String, id: String) -> void:
	data["equipped"][category] = id
	request_save()


func spend_coins(amount: int) -> bool:
	if int(profile["coins"]) < amount:
		return false
	profile["coins"] = int(profile["coins"]) - amount
	request_save()
	return true


func add_coins(amount: int) -> void:
	profile["coins"] = int(profile["coins"]) + amount
	request_save()


func high_score(mode_id: String) -> int:
	return int(data["high_scores"].get(mode_id, 0))


# --- Persistence -------------------------------------------------------------

## The game used to be named SNAKE//SHIFT, which put the Windows save in ...\Godot\app_userdata\SNAKE--SHIFT. After the
## rename to Snake Shift the folder name changes, so the first start copies the old files across. Copy only: the old
## folder is never changed or deleted, and nothing happens if a save already exists in the new folder. (Android keeps
## user:// in the app's own files folder, whatever the game is called, so it needs nothing.)
func _copy_legacy_desktop_save() -> void:
	if OS.get_name() != "Windows" or SAVE_PATH != "user://snakeshift_save.json":
		return
	for path in [SAVE_PATH, TEMP_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(path):
			return
	var old_dir := OS.get_data_dir().path_join("Godot/app_userdata/SNAKE--SHIFT")
	for file_name in ["snakeshift_save.json", "snakeshift_save.bak"]:
		var source := old_dir.path_join(file_name)
		if FileAccess.file_exists(source):
			DirAccess.copy_absolute(source, ProjectSettings.globalize_path("user://" + file_name))
			print("Save: copied %s from the old SNAKE--SHIFT folder" % file_name)


func load_game() -> void:
	data = defaults()
	for path in [SAVE_PATH, TEMP_PATH, BACKUP_PATH]:
		var loaded := _read_file(path)
		if not loaded.is_empty():
			data = _merge(defaults(), loaded)
			_sanitize(data)
			return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".corrupt")
		push_warning("Save: all save files unreadable, starting fresh (corrupt copy kept).")


## Writes the save atomically. Returns true only when the new file is in place; callers that hand out something
## the player must not lose (the daily reward) check it.
func save_game() -> bool:
	_dirty = false
	PerfStats.event("save")
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Save: cannot write %s" % TEMP_PATH)
		_retry_later()
		return false
	var written := file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not written:
		push_warning("Save: incomplete write to %s" % TEMP_PATH)
		_retry_later()
		return false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
		DirAccess.remove_absolute(SAVE_PATH)
	var renamed := DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH) == OK
	if not renamed:
		_retry_later()
	return renamed


## A failed write is tried again in a few seconds instead of being forgotten.
func _retry_later() -> void:
	_dirty = true
	_save_delay = 5.0


func reset_all() -> void:
	# Keep one copy of what is being erased (for support and recovery); the normal backup is overwritten by the next save.
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, SAVE_PATH + ".before_reset")
	data = defaults()
	save_game()
	changed.emit()


func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


## Overlays loaded values on defaults, keeping only values of a compatible type.
func _merge(base: Dictionary, loaded: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	for key: String in base:
		if not loaded.has(key):
			continue
		var default_value: Variant = base[key]
		var loaded_value: Variant = loaded[key]
		if default_value is Dictionary:
			if loaded_value is Dictionary:
				result[key] = loaded_value.duplicate(true) if default_value.is_empty() else _merge(default_value, loaded_value)
		elif default_value is Array:
			if loaded_value is Array:
				result[key] = loaded_value.duplicate(true)
		elif default_value is bool:
			if loaded_value is bool:
				result[key] = loaded_value
		elif default_value is String:
			if loaded_value is String:
				result[key] = loaded_value
		elif default_value is int or default_value is float:
			if (loaded_value is float or loaded_value is int) and is_finite(float(loaded_value)):
				# (an if/else, because int and float cannot share one ternary expression)
				if default_value is int:
					result[key] = int(loaded_value)
				else:
					result[key] = float(loaded_value)
	return result


func _sanitize(d: Dictionary) -> void:
	for category: String in ["snakes", "skins", "trails", "themes"]:
		var table_name := category
		var valid: Array[String] = GameData.ids(table_name)
		var clean: Array = []
		for id in d["unlocked"][category]:
			if str(id) in valid and not (str(id) in clean):
				clean.append(str(id))
		var starter: String = str(defaults()["unlocked"][category][0])
		if not (starter in clean):
			clean.append(starter)
		d["unlocked"][category] = clean
	for pair: Array in [["snake", "snakes"], ["skin", "skins"], ["trail", "trails"], ["theme", "themes"]]:
		if not (str(d["equipped"][pair[0]]) in d["unlocked"][pair[1]]):
			d["equipped"][pair[0]] = d["unlocked"][pair[1]][0]
	# A saved world that was switched off (or no longer exists) falls back to a safe one.
	if not bool(GameData.by_id("worlds", d["selected_world"]).get("playable", false)):
		d["selected_world"] = "neon_city"
	d["profile"]["level"] = maxi(1, int(d["profile"]["level"]))
	d["profile"]["coins"] = maxi(0, int(d["profile"]["coins"]))
	d["profile"]["xp"] = maxi(0, int(d["profile"]["xp"]))
	d["settings"]["music"] = clampf(float(d["settings"]["music"]), 0.0, 1.0)
	d["settings"]["sfx"] = clampf(float(d["settings"]["sfx"]), 0.0, 1.0)
	d["settings"]["quality"] = clampi(int(d["settings"]["quality"]), 0, 2)
	d["settings"]["control"] = clampi(int(d["settings"]["control"]), 0, 2)
	d["settings"]["difficulty"] = clampi(int(d["settings"].get("difficulty", -1)), -1, 2)
	d["streak"]["count"] = maxi(0, int(d["streak"]["count"]))
	var clean_points := {}
	for skill_id: Variant in d["skills"]["points"]:
		if str(skill_id) in SkillMastery.SKILLS:
			clean_points[str(skill_id)] = maxi(0, int(d["skills"]["points"][skill_id]))
	d["skills"]["points"] = clean_points
	d["streak"]["best"] = maxi(int(d["streak"]["count"]), int(d["streak"]["best"]))
	d["streak"]["last_date"] = str(d["streak"]["last_date"])
