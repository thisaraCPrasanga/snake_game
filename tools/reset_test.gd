extends Node
## The "erase everything" popup must need a full 3 second HOLD: taps, short holds and cancelling never erase.

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	await get_tree().process_frame
	var erased := {"count": 0}
	var panel := ResetConfirmPanel.open(host, func() -> void: erased["count"] += 1)
	await get_tree().process_frame

	panel._on_down()
	panel._process(0.1)
	panel._on_up()
	_check(erased["count"] == 0, "a quick tap does not erase")

	panel._on_down()
	panel._process(1.0)
	panel._process(1.0)
	panel._on_up()
	_check(erased["count"] == 0, "releasing after 2 seconds does not erase")
	for i in 20:
		panel._process(0.1)
	_check(is_instance_valid(panel) and panel._held < 0.5, "the hold bar drains after letting go")

	panel._on_down()
	panel._process(1.0)
	panel._process(1.0)
	_check(erased["count"] == 0, "still nothing at 2 seconds of holding")
	panel._process(1.1)
	_check(erased["count"] == 1, "erases after holding 3 seconds, exactly once")

	var cancelled := {"closed": false}
	var second := ResetConfirmPanel.open(host, func() -> void: erased["count"] += 1)
	second.closed.connect(func() -> void: cancelled["closed"] = true)
	await get_tree().process_frame
	second._close()
	_check(cancelled["closed"] and erased["count"] == 1, "KEEP MY PROGRESS closes without erasing")

	# The data being erased is copied aside first.
	Save.profile["coins"] = 123
	Save.save_game()
	Save.reset_all()
	_check(FileAccess.file_exists(Save.SAVE_PATH + ".before_reset") and int(Save.profile["coins"]) == 0, "reset keeps a copy of the old save and empties the profile")
	print("RESET RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
