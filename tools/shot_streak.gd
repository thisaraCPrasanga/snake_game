extends Node
## Daily reward popup and level-up celebration: SHOT_DIR=<dir> godot --path . res://tools/shot_streak.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	# Pretend the player claimed yesterday (day 2 of a streak), so today is day 3.
	var yesterday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	Save.data["streak"] = {"last_date": yesterday, "count": 2, "best": 2}
	Save.profile["coins"] = 120
	Save.profile["level"] = 3
	StreakManager.popup_shown = false
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/streak_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _find_panel(node: Node) -> DailyRewardPanel:
	if node is DailyRewardPanel:
		return node
	for child in node.get_children():
		var found := _find_panel(child)
		if found != null:
			return found
	return null


func _tour() -> void:
	await get_tree().create_timer(3.0).timeout
	await _shot("popup")
	var panel := _find_panel(_main)
	print("panel found: ", panel != null)
	if panel != null:
		panel._on_button()
	await get_tree().create_timer(1.0).timeout
	await _shot("claimed")
	await get_tree().create_timer(2.0).timeout
	if panel != null and is_instance_valid(panel):
		panel._on_button()
	await get_tree().create_timer(0.6).timeout
	_main.go(&"store", {})
	await get_tree().create_timer(1.6).timeout
	await _shot("store")
	_main.go(&"menu", {})
	await get_tree().create_timer(1.4).timeout
	await _shot("menu")
	LevelUpPanel.play(_main, 3, 4)
	await get_tree().create_timer(2.2).timeout
	await _shot("levelup")
	get_tree().quit()
