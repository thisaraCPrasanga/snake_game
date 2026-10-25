extends Node
## The floating notice ("No ad is ready yet...", "Advertisement starting...") sits fully on screen, centred, on several
## screen widths and with short and long texts.
##   godot --path . res://tools/toast_test.tscn   (needs a window: layout is only computed for visible controls)

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	for width in [540.0, 720.0, 1080.0]:
		for text in ["Ad", "Advertisement starting...", "No ad is ready yet. Try again in a moment.", "No ad is available right now. Please try again a little later, thank you for waiting."]:
			await _try(width, text)
	print("TOAST RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _try(width: float, text: String) -> void:
	var holder := Control.new()
	holder.size = Vector2(width, 1280)
	add_child(holder)
	Toast.show_on(holder, text, DS.WARNING)
	for _i in 4:
		await get_tree().process_frame
	var toast: Toast = null
	for child in holder.get_children():
		if child is Toast:
			toast = child
	if toast == null:
		_check(false, "toast exists (%d px, '%s')" % [width, text.left(20)])
		holder.queue_free()
		return
	var rect := toast.get_rect()
	var label := "%d px wide, '%s': x %.0f..%.0f" % [width, text.left(20), rect.position.x, rect.end.x]
	_check(rect.position.x >= 0.0 and rect.end.x <= width, "fully on screen (%s)" % label)
	_check(absf((rect.position.x + rect.end.x) * 0.5 - width * 0.5) <= 1.5, "centred (%s)" % label)
	holder.queue_free()
	await get_tree().process_frame
