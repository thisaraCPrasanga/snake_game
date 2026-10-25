extends Node
## The on-screen D-pad: taps on each arrow give that direction, the D-pad stays centred, and the skill bar sits above it
## with a clear gap (so a thumb going for an arrow can not hit a skill).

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
		var world := GameWorld.new()
		world.setup(GameData.by_id("modes", "survival"), "basic", 1, "square_arena")
		var controls := TouchControls.new()
		host.add_child(controls)
		controls.show_dpad = true
		controls.size = size
		controls.world = world
		controls._layout()
		await get_tree().process_frame
		var c: Vector2 = controls._dpad_center
		_check(absf(c.x - size.x * 0.5) < 1.0, "%s: D-pad is centred (x=%d)" % [size, int(c.x)])
		_check(c.y + TouchControls.dpad_radius() <= size.y, "%s: D-pad fits on the screen" % size)
		controls.place_below(size.y - 600.0)
		c = controls._dpad_center
		_check(c.y - TouchControls.dpad_radius() >= size.y - 600.0, "%s: D-pad starts below the arena it hugs" % size)
		_check(controls.bar.position.y - (size.y - 600.0) < 90.0, "%s: the skill bar is very close to the arena border (%d px)" % [size, int(controls.bar.position.y - (size.y - 600.0))])
		var reach := TouchControls.dpad_radius() * 0.7
		for pair: Array in [[Vector2(0, -reach), Vector2i.UP], [Vector2(0, reach), Vector2i.DOWN], [Vector2(-reach, 0), Vector2i.LEFT], [Vector2(reach, 0), Vector2i.RIGHT]]:
			var hit: Dictionary = controls.hit_test(c + pair[0])
			_check(hit.get("type", "") == "dpad" and hit.get("dir", Vector2i.ZERO) == pair[1], "%s: tap %s gives %s" % [size, pair[0], pair[1]])
		var pad_top := c.y - TouchControls.dpad_radius()
		_check(controls.bar.position.y + controls.bar.size.y + TouchControls.BAR_GAP - 0.5 <= pad_top, "%s: the skill bar is above the D-pad with a gap of at least %d units" % [size, int(TouchControls.BAR_GAP)])
		var bar_centre: Vector2 = controls.bar.position + controls.bar.size * 0.5
		var bar_hit: Dictionary = controls.hit_test(controls.bar.get_global_transform_with_canvas() * (controls.bar.size * 0.5))
		_check(bar_hit.get("type", "") == "bar", "%s: a touch in the middle of the bar is a bar touch (centre %s)" % [size, bar_centre])
		_check(controls.bar.position.x >= 24.0 * DS.TOUCH_MIN / 48.0 and controls.bar.position.x + controls.bar.size.x <= size.x - 24.0 * DS.TOUCH_MIN / 48.0, "%s: the bar keeps out of the side back-gesture strips" % size)
		_check(controls.bar.size.y >= DS.TOUCH_MIN and controls.bar.tile >= DS.TOUCH_MIN - 0.5, "%s: bar and tiles are at least a full touch target (%d)" % [size, int(controls.bar.tile)])
		world.dispose()
		host.queue_free()
	print("TOUCH RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
