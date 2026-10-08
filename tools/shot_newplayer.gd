extends Node
## What a brand new player sees: SHOT_DIR=<dir> godot --path . res://tools/shot_newplayer.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	Save.data = Save.defaults()
	Save.settings["control"] = 2  # phone default
	Difficulty.current_tier()
	StreakManager.popup_shown = true
	Game.preview_mobile_hint = true
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/new_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _tour() -> void:
	await get_tree().create_timer(1.4).timeout
	await _shot("menu")
	_main.go(&"modes", {})
	await get_tree().create_timer(1.5).timeout
	await _shot("modes")
	_main.go(&"play", {"mode": str(Save.data["selected_mode"])})
	await get_tree().create_timer(1.6).timeout
	await _shot("hint")
	await get_tree().create_timer(3.4).timeout
	await _shot("arena")
	get_tree().quit()
