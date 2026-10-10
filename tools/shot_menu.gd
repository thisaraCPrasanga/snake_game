extends Node
## The main menu in the state of the design reference: SHOT_DIR=<dir> godot --path . res://tools/shot_menu.tscn --resolution 540x1200

func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 3
	Save.profile["xp"] = 129
	Save.profile["coins"] = 171
	Save.data["selected_mode"] = "boss_rush"
	Save.data["selected_world"] = "square_arena"
	Save.settings["difficulty"] = 2
	StreakManager.popup_shown = OS.get_environment("POPUP") == ""
	var main: Control = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(2.6 if OS.get_environment("POPUP") != "" else 1.8).timeout
	if OS.get_environment("SCREEN") != "":
		main.go(StringName(OS.get_environment("SCREEN")), {})
		await get_tree().create_timer(1.5).timeout
	if OS.get_environment("GREET") != "":
		var mascots := get_tree().root.find_children("*", "Mascot", true, false)
		if not mascots.is_empty():
			(mascots[0] as Mascot).say(OS.get_environment("GREET_TEXT") if OS.get_environment("GREET_TEXT") != "" else "Hi! Tap me!", 5.0)
		await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [OS.get_environment("SHOT_DIR"), OS.get_environment("SHOT_LABEL")])
	get_tree().quit()
