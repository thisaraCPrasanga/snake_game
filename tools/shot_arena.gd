extends Node
## A gameplay screenshot after a few seconds of the bot playing: SHOT_DIR=<dir> SHOT_MODE=survival godot --path . res://tools/shot_arena.tscn --resolution 540x1200

var _main: Control
var _bot := Bot.new()


func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 12
	if OS.get_environment("SHOT_COINS") != "":
		Save.profile["coins"] = int(OS.get_environment("SHOT_COINS"))
	if OS.get_environment("SHOT_CONTROL") != "":
		Save.settings["control"] = int(OS.get_environment("SHOT_CONTROL"))
	if OS.get_environment("SHOT_INSETS") != "":
		var parts := OS.get_environment("SHOT_INSETS").split(",")
		SafeArea.test_insets = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	if OS.get_environment("SHOT_BANNER") != "":
		Ads.test_banner_space = float(OS.get_environment("SHOT_BANNER"))
	if OS.get_environment("SHOT_THEME") != "":
		Save.data["equipped"]["theme"] = OS.get_environment("SHOT_THEME")
	if OS.get_environment("SHOT_WORLD") != "":
		Save.data["selected_world"] = OS.get_environment("SHOT_WORLD")
	StreakManager.popup_shown = true
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var mode := OS.get_environment("SHOT_MODE") if OS.get_environment("SHOT_MODE") != "" else "survival"
	_main.go(&"play", {"mode": mode})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	var seconds := float(OS.get_environment("SHOT_SECONDS")) if OS.get_environment("SHOT_SECONDS") != "" else 14.0
	if OS.get_environment("SHOT_SKILLS") != "":
		for id in OS.get_environment("SHOT_SKILLS").split(","):
			game.world.abilities.grant(StringName(id))
	if OS.get_environment("SHOT_POWER") != "":
		game.world.abilities.grant(&"shield")
		game.world.abilities.grant(&"dash")
		game.world.abilities.use_slot(0)
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if game.state == Game.State.PAUSED:
			game._set_paused(false)  # an unfocused test window pauses the game by itself
		if game.world.alive and game.state == Game.State.PLAYING:
			game.world.invuln = maxf(game.world.invuln, 5.0)
			_bot.think(game.world)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/arena_%s.png" % [OS.get_environment("SHOT_DIR"), OS.get_environment("SHOT_LABEL")])
	get_tree().quit()
