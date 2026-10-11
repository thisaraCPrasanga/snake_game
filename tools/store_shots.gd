extends Node
## Google Play screenshots (windowed, real renderer): the real screens rendered offscreen at 1080 x 1920 (Play needs 9:16 to
## 16:9, so not a phone's native 1080 x 2400) with a phone-like status-bar inset and no ad banner. Nothing is edited or faked:
## the bot just plays a few seconds so the arena has a snake and orbs (the PC-only "Quit game" button is hidden).
##   STORE_DIR=store/screenshots godot --path . res://tools/store_shots.tscn --resolution 400x700

const SIZE := Vector2i(1080, 1920)
const CANVAS := Vector2i(720, 1280)

var _holder: SubViewport
var _main: Control
var _bot := Bot.new()
var _dir := "store/screenshots"


func _ready() -> void:
	if OS.get_environment("STORE_DIR") != "":
		_dir = OS.get_environment("STORE_DIR")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(_dir))
	Save.data = Save.defaults()
	Save.profile["level"] = 4
	Save.profile["xp"] = 60
	Save.profile["coins"] = 240
	Save.settings["control"] = 1
	Save.data["selected_mode"] = "classic"
	Save.data["selected_world"] = "neon_city"
	Save.data["unlocked"]["snakes"] = ["basic", "speed", "ghost", "fire", "time"]
	Save.data["equipped"]["snake"] = "fire"
	StreakManager.popup_shown = true
	SafeArea.test_insets = Vector4(0, 44.0, 0, 0)  # a status bar / camera strip, in canvas units
	Ads.test_banner_space = 0.0
	_holder = SubViewport.new()
	_holder.size = SIZE
	_holder.size_2d_override = CANVAS
	_holder.size_2d_override_stretch = true
	_holder.disable_3d = true
	_holder.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_holder)
	_main = load("res://scenes/main/main.tscn").instantiate()
	_holder.add_child(_main)
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _snap(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := _holder.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path := ProjectSettings.globalize_path("res://").path_join(_dir).path_join(file_name + ".png")
	image.save_png(path)
	print("STORE wrote %s (%dx%d)" % [file_name, image.get_width(), image.get_height()])


func _screen(id: StringName, file_name: String, pause := 1.8) -> void:
	_main.go(id, {})
	await _wait(pause)
	await _snap(file_name)


func _play(mode: String, world: String, seconds: float, file_name: String) -> void:
	Save.data["selected_world"] = world
	for attempt in 4:
		var previous: Node = _main._current
		_main.go(&"play", {"mode": mode})
		var game: Game = null
		while game == null or not is_instance_valid(game) or game.world == null or game == previous:
			await get_tree().process_frame
			game = _main._current as Game
		game.world.player.pending_growth = 9
		var elapsed := 0.0
		while elapsed < seconds and game.world.alive:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
			if game.state == Game.State.PAUSED:
				game._set_paused(false)  # an unfocused window pauses the game by itself
			if game.world.alive and game.state == Game.State.PLAYING:
				_bot.think(game.world)
		if game.world.alive and game.state == Game.State.PLAYING:
			await _snap(file_name)
			_main.go(&"menu", {})
			await _wait(1.0)
			return
		print("STORE the bot crashed in %s (attempt %d), trying again" % [mode, attempt + 1])
		_main.go(&"menu", {})
		await _wait(1.0)
	print("STORE FAILED to get a clean %s picture" % mode)


func _hide_quit_button(node: Node) -> void:
	if node is Button and (node as Button).text.to_lower().contains("quit"):
		(node as Button).visible = false
	for child in node.get_children():
		_hide_quit_button(child)


func _run() -> void:
	DS.TOUCH_MIN = DS.TOUCH_MIN_BASE
	await _wait(2.0)
	_hide_quit_button(_main)
	var mascots := get_tree().root.find_children("*", "Mascot", true, false)
	if not mascots.is_empty():
		(mascots[0] as Mascot).say("Hi! Ready to play?", 6.0)
	await _wait(0.8)
	await _snap("01_main_menu")
	await _play("classic", "neon_city", 9.0, "02_gameplay")
	await _play("boss_rush", "space_station", 8.0, "03_boss_battle")
	await _screen(&"modes", "04_play_styles")
	await _screen(&"snakes", "05_my_snakes")
	await _screen(&"missions", "06_little_goals")
	print("STORE DONE")
	get_tree().quit()
