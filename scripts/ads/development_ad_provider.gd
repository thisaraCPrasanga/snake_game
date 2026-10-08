class_name DevelopmentAdProvider
extends RewardedAdProvider
## Test backend: simulates loading, starting, completing, failing and cancelling an ad so every
## reward flow can be exercised without a real ad network. Never used when environment == "production".

## Shared with AdManager.dev: {"available": bool, "load_delay": float, "next_result": String}
var settings: Dictionary
var _loaded := false
var _loading := false


func _init(dev_settings: Dictionary) -> void:
	provider_name = "development"
	settings = dev_settings


func is_supported() -> bool:
	return true


func is_loaded() -> bool:
	return _loaded and bool(settings.get("available", true))


func load_ad() -> void:
	if _loading:
		return
	_loaded = false
	_loading = true
	var delay := float(settings.get("load_delay", 0.0))
	if delay <= 0.0:
		_finish_load()
	else:
		Engine.get_main_loop().create_timer(delay).timeout.connect(_finish_load)


func _finish_load() -> void:
	_loading = false
	var ok := bool(settings.get("available", true))
	_loaded = ok
	load_finished.emit(ok, "" if ok else "no fill (simulated)")


func show_ad(parent: Control, placement: StringName) -> void:
	if not is_loaded():
		show_finished.emit(AdTypes.Result.NOT_AVAILABLE)
		return
	_loaded = false
	var overlay := DevAdOverlay.new()
	overlay.placement = placement
	overlay.forced_result = str(settings.get("next_result", ""))
	settings["next_result"] = ""
	overlay.started.connect(func() -> void: show_started.emit())
	overlay.finished.connect(func(result: AdTypes.Result) -> void:
		overlay.queue_free()
		show_finished.emit(result))
	parent.add_child(overlay)
