class_name DisplaySettings
extends RefCounted
## Applies window-related settings (fullscreen on desktop).


## Smooth edges for everything drawn in 2D (the snake, dots, enemies, text outlines): multisampling, by picture quality.
## LOW has none (for weak phones), MEDIUM 2x, HIGH 4x.
static func apply_smoothing() -> void:
	var root := Engine.get_main_loop() as SceneTree
	if root == null:
		return
	var levels := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	root.root.msaa_2d = levels[clampi(int(Save.settings["quality"]), 0, 2)]


static func apply() -> void:
	apply_smoothing()
	if not OS.has_feature("pc"):
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(Save.settings["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func toggle_fullscreen() -> void:
	Save.settings["fullscreen"] = not bool(Save.settings["fullscreen"])
	Save.request_save()
	apply()
