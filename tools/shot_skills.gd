extends Node
## Skills screen and menu: SHOT_DIR=<dir> godot --path . res://tools/shot_skills.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	Save.profile["coins"] = 400
	Save.profile["runs"] = 20
	Save.data["skills"] = {"points": {"dash": 30, "shield": 280, "ghost": 9, "freeze": 60, "bomb": 3, "teleport": 155}}
	StreakManager.popup_shown = true
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/skills_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _find(node: Node, type: Variant, found: Array) -> void:
	if is_instance_of(node, type):
		found.append(node)
	for child in node.get_children():
		_find(child, type, found)


func _tour() -> void:
	await get_tree().create_timer(1.4).timeout
	await _shot("menu")
	_main.go(&"skills", {})
	await get_tree().create_timer(1.6).timeout
	await _shot("top")
	var scrolls: Array = []
	_find(_main, ScrollContainer, scrolls)
	scrolls[0].scroll_vertical = 100000
	await get_tree().create_timer(0.5).timeout
	await _shot("bottom")
	get_tree().quit()
