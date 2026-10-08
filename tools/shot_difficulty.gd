extends Node
## SHOT_DIR=<dir> godot --path . res://tools/shot_difficulty.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	Save.settings["difficulty"] = 1
	Save.profile["coins"] = 300
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/diff_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _tour() -> void:
	await get_tree().create_timer(1.2).timeout
	await _shot("menu")
	_main.go(&"modes", {})
	await get_tree().create_timer(1.6).timeout
	await _shot("modes")
	_main.go(&"settings", {})
	await get_tree().create_timer(1.6).timeout
	await _shot("settings")
	var scrolls: Array = []
	_find(_main, ScrollContainer, scrolls)
	scrolls[0].scroll_vertical = 560
	await get_tree().create_timer(0.35).timeout
	await _shot("controls_a")
	await get_tree().create_timer(0.55).timeout
	await _shot("controls_b")
	scrolls[0].scroll_vertical = 100000
	await get_tree().create_timer(0.5).timeout
	await _shot("settings2")
	# a very short run on NORMAL -> "TOO FAST?" strip
	_main.go(&"play", {"mode": "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await get_tree().create_timer(3.4).timeout
	game.world.revives_used = 3
	game.world.invuln = 0.0
	game.world.abilities.clear_active()
	game.world.player_hit(&"test")
	await get_tree().create_timer(5.0).timeout
	await _shot("result")
	get_tree().quit()


func _find(node: Node, type: Variant, found: Array) -> void:
	if is_instance_of(node, type):
		found.append(node)
	for child in node.get_children():
		_find(child, type, found)
