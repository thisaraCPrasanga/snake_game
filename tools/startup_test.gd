extends Node
## Start-up behaviour: the menu comes up without loading the gameplay engine, every screen and a run still open through the
## lazy loading (even when Play is pressed at once), sounds and button textures arrive from the background threads, and a
## damaged texture cache is ignored. Uses the separate test save files (tools never touch the real save).
##   godot --headless --path . res://tools/startup_test.tscn
## NOTE: this file must not name gameplay classes (that would load them here); it uses paths and strings.

const GAMEPLAY_SCRIPTS := [
	"res://scripts/gameplay/game_world.gd", "res://scripts/gameplay/game.gd", "res://scripts/gameplay/arena_view.gd",
	"res://scripts/bosses/boss.gd", "res://scripts/enemies/enemy.gd", "res://scripts/powerups/ability_manager.gd",
	"res://scripts/shifts/shift_manager.gd", "res://scripts/ui/hud.gd", "res://scripts/ui/touch_controls.gd",
]
const SCREENS := {
	&"help": "HelpScreen", &"modes": "ModesScreen", &"snakes": "SnakesScreen", &"skills": "SkillsScreen",
	&"collection": "CollectionScreen", &"missions": "MissionsScreen", &"settings": "SettingsScreen", &"store": "StoreScreen",
}

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _loaded_script_count() -> int:
	var count := 0
	var stack: Array[String] = ["res://scripts"]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for sub in dir.get_directories():
			stack.append(dir_path + "/" + sub)
		for file in dir.get_files():
			if file.ends_with(".gd") and ResourceLoader.has_cached(dir_path + "/" + file):
				count += 1
	return count


func _ready() -> void:
	_check(Save.SAVE_PATH == "user://test_save.json", "tools use the test save path, not the real one")
	StreakManager.popup_shown = true
	var main: Control = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	_test_what_is_loaded()  # right now: Main._ready has built the menu, the background warm-up has not started yet
	await get_tree().create_timer(1.5).timeout
	await _test_background_work(main)
	await _test_screens(main)
	await _test_play_at_once()
	_test_damaged_cache()
	print("STARTUP RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _test_what_is_loaded() -> void:
	print("what the menu loads")
	var not_needed := 0
	for path: String in GAMEPLAY_SCRIPTS:
		if ResourceLoader.has_cached(path):
			not_needed += 1
			print("    loaded at start-up although the menu does not need it: ", path)
	_check(not_needed == 0, "none of the %d checked gameplay scripts is loaded when the menu is built" % GAMEPLAY_SCRIPTS.size())
	var count := _loaded_script_count()
	_check(count <= 75, "at most 75 scripts are loaded for the menu (%d now; it was 92 before the start-up work)" % count)


func _test_background_work(main: Control) -> void:
	print("background work")
	var waited := 0.0
	while not Audio.is_ready() and waited < 40.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	_check(Audio.is_ready(), "all sound effects and music tracks are made in the background (after %.1f s)" % waited)
	_check(Audio._sfx.size() == 23 and Audio._sfx.has(&"click") and Audio._sfx.has(&"go"), "all 23 sound effects arrived, including the UI click")
	var ready_keys := 0
	for key: Array in Skins.STARTUP_KEYS:
		var image_key := "%s|%d|%d" % [Color.html(str(key[0])).to_html(), int(key[1]), int(key[2])]
		if Skins._images.has(image_key):
			ready_keys += 1
	_check(ready_keys == Skins.STARTUP_KEYS.size(), "all %d startup button textures were rendered by the worker threads (%d)" % [Skins.STARTUP_KEYS.size(), ready_keys])
	var cached := 0
	for key: Array in Skins.STARTUP_KEYS:
		var image_key := "%s|%d|%d" % [Color.html(str(key[0])).to_html(), int(key[1]), int(key[2])]
		if FileAccess.file_exists(Skins._cache_path(image_key)):
			cached += 1
	_check(cached == Skins.STARTUP_KEYS.size(), "...and saved to the on-disk cache for the next start (%d files)" % cached)
	_check(ResourceLoader.has_cached(main.GAME_SCENE_PATH), "the gameplay scene was prepared in the background once the menu was up")


func _test_screens(main: Control) -> void:
	print("every screen opens")
	for id: StringName in SCREENS:
		main.go(id, {})
		await get_tree().create_timer(0.6).timeout
		var screen: Node = main._current
		var class_name_text: String = screen.get_script().get_global_name() if screen != null and screen.get_script() != null else "?"
		_check(class_name_text == SCREENS[id], "screen %s opens as %s (got %s)" % [id, SCREENS[id], class_name_text])
	main.go(&"menu", {})
	await get_tree().create_timer(0.6).timeout
	_check(main._current.get_script().get_global_name() == "MenuScreen", "back to the menu")
	main.go(&"play", {"mode": "survival"})
	await get_tree().create_timer(1.2).timeout
	var game: Node = main._current
	_check(game != null and game.get_script().get_global_name() == "Game" and game.world != null, "Play opens a run through the lazily loaded gameplay scene")
	for path: String in GAMEPLAY_SCRIPTS:
		if not ResourceLoader.has_cached(path):
			_check(false, "gameplay script not loaded after starting a run: " + path)
	main.go(&"menu", {})
	await get_tree().create_timer(0.6).timeout


## Play pressed in the very first moments: the background load may not have finished, and nobody may have asked for it yet.
func _test_play_at_once() -> void:
	print("Play pressed at once")
	var fresh: Control = load("res://scenes/main/main.tscn").instantiate()
	add_child(fresh)
	fresh.go(&"play", {"mode": "classic"})
	var waited := 0.0
	while (fresh._current == null or fresh._current.get_script().get_global_name() != "Game") and waited < 20.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	var ok: bool = fresh._current != null and fresh._current.get_script().get_global_name() == "Game"
	_check(ok, "a run starts even when Play is pressed in the first frame (%.1f s)" % waited)
	fresh.queue_free()
	await get_tree().process_frame


func _test_damaged_cache() -> void:
	print("texture cache")
	var color := Color.html("34b6ffff")
	var key := "%s|%d|%d" % [color.to_html(), 0, 33]
	var path := Skins._cache_path(key)
	var original := Skins._generate(color, 0, 33)
	var cached := Skins._load_cached(key, 0, 33)
	_check(cached != null and cached.get_data() == original.get_data(), "a picture loaded from the cache is identical to a freshly rendered one")
	# damaged file
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("this is not a png")
	file.close()
	_check(Skins._load_cached(key, 0, 33) == null, "a damaged cache file is ignored")
	# a picture of the wrong size (an older look of the skin)
	var small := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	small.save_png(path)
	_check(Skins._load_cached(key, 0, 33) == null, "a cached picture of the wrong size is ignored")
	# the real lookup repairs the cache
	Skins._images.erase(key)
	var repaired := Skins._image_for(color, 0, 33)
	_check(repaired != null and repaired.get_data() == original.get_data(), "after damage the picture is rendered again and is correct")
	var again := Skins._load_cached(key, 0, 33)
	_check(again != null and again.get_data() == original.get_data(), "...and the cache file is repaired for the next start")
	_check(Skins._load_cached("00000000|0|22", 0, 22) == null, "a picture that was never cached simply is not there")
