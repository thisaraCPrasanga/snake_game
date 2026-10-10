extends Node
## One screenshot of every screen: SHOT_DIR=<dir> godot --path . res://tools/shot_screens.tscn --resolution 540x960

var _main: Control
var _bot := Bot.new()


func _ready() -> void:
	Save.settings["difficulty"] = 1
	Save.profile["coins"] = 640
	Save.profile["level"] = 9
	Save.profile["runs"] = 12
	Ads.dev_reset_limits()
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/scr_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _screen(id: StringName, label: String, wait: float = 1.5) -> void:
	_main.go(id, {})
	await get_tree().create_timer(wait).timeout
	await _shot(label)


func _play(game: Game, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if game.world.alive and game.state == Game.State.PLAYING:
			game.world.invuln = maxf(game.world.invuln, 5.0)
			_bot.think(game.world)


func _tour() -> void:
	await get_tree().create_timer(1.2).timeout
	await _shot("menu")
	var menu_scroll := _main._current.content.get_parent().get_parent() as ScrollContainer
	menu_scroll.scroll_vertical = 10000
	await get_tree().create_timer(0.3).timeout
	await _shot("menu_more")
	await _screen(&"help", "help")
	await _screen(&"modes", "modes")
	var modes_scroll := _main._current.content.get_parent().get_parent() as ScrollContainer
	modes_scroll.scroll_vertical = 10000
	await get_tree().create_timer(0.3).timeout
	await _shot("modes_more")
	await _screen(&"snakes", "snakes")
	await _screen(&"skills", "skills")
	await _screen(&"missions", "missions")
	await _screen(&"collection", "collection")
	await _screen(&"store", "store")
	await _screen(&"settings", "settings")
	_main.go(&"play", {"mode": "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await _play(game, 5.0)
	await _shot("hud")
	game._set_paused(true)
	await get_tree().create_timer(0.6).timeout
	await _shot("pause")
	game._set_paused(false)
	await _play(game, 1.0)
	game.world.invuln = 0.0
	game.world.abilities.clear_active()
	game.world.player_hit(&"test")
	await get_tree().create_timer(3.5).timeout
	await _shot("revive")
	game.world.revives_used = 3
	game._decline_revive()
	await get_tree().create_timer(4.5).timeout
	await _shot("result")
	get_tree().quit()
