extends Node
## The on-screen D-pad: taps on each arrow give that direction, and the D-pad stays centred and clear of the buttons.

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	for size in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1500)]:
		var host := Control.new()
		host.size = size
		add_child(host)
		var controls := TouchControls.new()
		host.add_child(controls)
		controls.show_dpad = true
		controls.size = size
		controls._layout()
		await get_tree().process_frame
		var c: Vector2 = controls._dpad_center
		_check(absf(c.x - size.x * 0.5) < 1.0, "%s: D-pad is centred (x=%d)" % [size, int(c.x)])
		_check(c.y + TouchControls.dpad_radius() <= size.y, "%s: D-pad fits on the screen" % size)
		controls.place_below(size.y - 600.0)
		c = controls._dpad_center
		_check(c.y - TouchControls.dpad_radius() >= size.y - 600.0, "%s: D-pad starts below the arena it hugs" % size)
		_check(c.y - TouchControls.dpad_radius() - (size.y - 600.0) < 90.0, "%s: D-pad is very close to the arena border (%d px)" % [size, int(c.y - TouchControls.dpad_radius() - (size.y - 600.0))])
		var reach := TouchControls.dpad_radius() * 0.7
		for pair: Array in [[Vector2(0, -reach), Vector2i.UP], [Vector2(0, reach), Vector2i.DOWN], [Vector2(-reach, 0), Vector2i.LEFT], [Vector2(reach, 0), Vector2i.RIGHT]]:
			var hit: Dictionary = controls.hit_test(c + pair[0])
			_check(hit.get("type", "") == "dpad" and hit.get("dir", Vector2i.ZERO) == pair[1], "%s: tap %s gives %s" % [size, pair[0], pair[1]])
		for i in 2:
			var slot_center: Vector2 = controls._slot_centers[i]
			_check(absf(slot_center.x - c.x) > TouchControls.dpad_radius() + 40.0, "%s: ability button %d does not overlap the D-pad" % [size, i])
		host.queue_free()
	print("TOUCH RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
