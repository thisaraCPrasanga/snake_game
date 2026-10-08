class_name DisplaySettings
extends RefCounted
## Applies window-related settings (fullscreen on desktop).


static func apply() -> void:
	if not OS.has_feature("pc"):
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(Save.settings["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func toggle_fullscreen() -> void:
	Save.settings["fullscreen"] = not bool(Save.settings["fullscreen"])
	Save.request_save()
	apply()
