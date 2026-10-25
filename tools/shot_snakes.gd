extends Node
## One screenshot of the snake screen per snake (locked state for a new player): SHOT_DIR=<dir> SHOT_LEVEL=1 SHOT_COINS=0
##   godot --path . res://tools/shot_snakes.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	Save.profile["coins"] = int(OS.get_environment("SHOT_COINS")) if OS.get_environment("SHOT_COINS") != "" else 0
	Save.profile["level"] = int(OS.get_environment("SHOT_LEVEL")) if OS.get_environment("SHOT_LEVEL") != "" else 1
	StreakManager.popup_shown = true
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _tour() -> void:
	await get_tree().create_timer(1.0).timeout
	_main.go(&"snakes", {})
	await get_tree().create_timer(1.2).timeout
	var count := GameData.table("snakes").size()
	for i in count:
		var screen: SnakesScreen = _main._current
		screen._index = i
		screen._refresh()
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/snake_%s_%d.png" % [OS.get_environment("SHOT_DIR"), OS.get_environment("SHOT_LABEL"), i])
	get_tree().quit()
