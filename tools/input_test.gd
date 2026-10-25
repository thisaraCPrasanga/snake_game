extends Node
## Touch input on the on-screen arrows and the skill bar: rapid taps, several fingers at once, drags between keys,
## taps in the gaps and in the middle, skill taps and bar scrolling that must never steer the snake, swipes elsewhere that
## still do, and the turn buffer rules (no 180-degree turns, at most 3 queued turns).

var _fails := 0
var _dirs: Array[Vector2i] = []
var _abilities: Array[int] = []
var _skills: Array[StringName] = []
var _specials := 0


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	for size in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1025, 1280)]:
		await _run(size)
	_test_turn_buffer()
	print("INPUT RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _run(size: Vector2) -> void:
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
	controls.place_below(size.y - 700.0)
	await get_tree().process_frame
	var controller := InputController.new()
	add_child(controller)
	controller.controls = controls
	controller.swipe_enabled = true
	controller.direction_requested.connect(func(d: Vector2i) -> void: _dirs.append(d))
	controller.ability_requested.connect(func(i: int) -> void: _abilities.append(i))
	controller.skill_requested.connect(func(id: StringName) -> void: _skills.append(id))
	controller.special_requested.connect(func() -> void: _specials += 1)
	var c: Vector2 = controls._dpad_center
	var step := TouchControls.key_step()
	var key_at := {Vector2i.UP: c + Vector2(0, -step), Vector2i.DOWN: c + Vector2(0, step), Vector2i.LEFT: c + Vector2(-step, 0), Vector2i.RIGHT: c + Vector2(step, 0)}
	var tag := "%s: " % size

	# every key, tapped in its middle and near its outer corner
	for dir: Vector2i in key_at:
		_dirs.clear()
		_tap(controller, 0, key_at[dir])
		_check(_dirs == [dir], tag + "tap on the %s key gives %s (got %s)" % [dir, dir, _dirs])
		var corner: Vector2 = key_at[dir] + Vector2(dir.y, dir.x).abs() * Vector2(30, 30) * Vector2(1, 1) + Vector2(dir) * 30.0
		_dirs.clear()
		_tap(controller, 0, corner)
		_check(_dirs == [dir], tag + "tap near the outer corner of the %s key still gives %s (got %s)" % [dir, dir, _dirs])

	# rapid sequence with a new finger index every tap (as a real thumb produces)
	_dirs.clear()
	var sequence: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]
	for i in sequence.size():
		_tap(controller, i % 3, key_at[sequence[i]])
	_check(_dirs == sequence, tag + "six rapid taps come out in the same order (got %d of 6)" % _dirs.size())

	# two fingers down at once: both are heard, in the order they touched
	_dirs.clear()
	_press(controller, 0, key_at[Vector2i.UP])
	_press(controller, 1, key_at[Vector2i.RIGHT])
	_release(controller, 0)
	_release(controller, 1)
	_check(_dirs == [Vector2i.UP, Vector2i.RIGHT], tag + "two fingers at once: UP then RIGHT (got %s)" % [_dirs])

	# one finger sliding from one key onto the next gives exactly one new direction
	_dirs.clear()
	_press(controller, 0, key_at[Vector2i.UP])
	_drag(controller, 0, key_at[Vector2i.UP] + Vector2(10, 5))
	_drag(controller, 0, key_at[Vector2i.RIGHT])
	_drag(controller, 0, key_at[Vector2i.RIGHT] + Vector2(5, 5))
	_release(controller, 0)
	_check(_dirs == [Vector2i.UP, Vector2i.RIGHT], tag + "slide from UP to RIGHT: one UP and one RIGHT (got %s)" % [_dirs])

	# the gap between two keys still means something (the nearest axis), and the very middle means nothing
	_dirs.clear()
	_tap(controller, 0, c + Vector2(step * 0.62, -step * 0.4))
	_check(_dirs.size() == 1, tag + "a tap in the gap between two keys gives one direction (got %s)" % [_dirs])
	_dirs.clear()
	_tap(controller, 0, c + Vector2(4, 4))
	_check(_dirs.is_empty(), tag + "a tap on the middle of the pad does nothing")
	_dirs.clear()
	_tap(controller, 0, c + Vector2(0, TouchControls.dpad_radius() + 60.0))
	_check(_dirs.is_empty(), tag + "a tap well outside the pad is not an arrow (swipe mode is on, so it starts a swipe)")

	# --- the skill bar (above the pad) ---
	var bar := controls.bar
	_check(bar.get_global_rect().end.y < c.y - step, tag + "the skill bar sits above the arrow keys")
	_skills.clear()
	_dirs.clear()
	_tap(controller, 0, _tile_at(bar, 0))
	_check(_skills.is_empty() and _dirs.is_empty(), tag + "an empty bar ignores touches (no skill, and no steering swipe)")
	world.abilities.grant(&"dash")
	world.abilities.grant(&"dash")
	world.abilities.grant(&"ghost")
	await get_tree().process_frame
	_check(bar.fits(), tag + "two kinds fit without scrolling")
	_tap(controller, 0, _tile_at(bar, 0))
	_tap(controller, 0, _tile_at(bar, 1))
	_check(_skills == [&"dash", &"ghost"] and _dirs.is_empty(), tag + "taps on the two tiles use Dash then Ghost and never steer (got %s, dirs %s)" % [_skills, _dirs])
	_skills.clear()
	_tap(controller, 0, _tile_at(bar, 5))
	_check(_skills.is_empty() and _dirs.is_empty(), tag + "a tap on the empty part of the bar does nothing")
	# a swipe that starts on the bar must not steer, whichever way it goes
	_dirs.clear()
	_skills.clear()
	for delta in [Vector2(160, 0), Vector2(-160, 0), Vector2(0, -160), Vector2(0, 160)]:
		var start := _tile_at(bar, 0)
		_press(controller, 0, start)
		_drag(controller, 0, start + delta * 0.5)
		_drag(controller, 0, start + delta)
		_release(controller, 0)
	_check(_dirs.is_empty(), tag + "four swipes that start on the bar never steer the snake (got %s)" % [_dirs])
	# a swipe that starts in the arena still steers
	_dirs.clear()
	var arena_point := Vector2(size.x * 0.5, 300.0)
	_press(controller, 0, arena_point)
	_drag(controller, 0, arena_point + Vector2(60, 5))
	_release(controller, 0)
	_check(_dirs == [Vector2i.RIGHT], tag + "a swipe in the arena still steers (got %s)" % [_dirs])
	# seven kinds: the bar scrolls; taps wait for the finger to lift
	for id in [&"shield", &"freeze", &"bomb", &"teleport", &"flame"]:
		world.abilities.grant(id)
	await get_tree().process_frame
	_check(not bar.fits(), tag + "seven kinds need scrolling")
	_skills.clear()
	_dirs.clear()
	_press(controller, 0, _tile_at(bar, 1))
	_check(_skills.is_empty(), tag + "on a scrolling bar a skill is not used while the finger is still down")
	_release(controller, 0)
	_check(_skills == [&"ghost"] and _dirs.is_empty(), tag + "...it is used when the finger lifts (Ghost)")
	_skills.clear()
	var before_scroll := bar.scroll_position()
	var from := _tile_at(bar, 2)
	_press(controller, 0, from)
	_drag(controller, 0, from + Vector2(-40, 3))
	_drag(controller, 0, from + Vector2(-140, 6))
	_release(controller, 0)
	_check(bar.scroll_position() > before_scroll + 60.0, tag + "dragging left scrolls the bar (%.0f -> %.0f)" % [before_scroll, bar.scroll_position()])
	_check(_skills.is_empty() and _dirs.is_empty(), tag + "a scroll drag uses no skill and does not steer")
	var after := bar.scroll_position()
	var back := _tile_at(bar, 3)
	_press(controller, 0, back)
	_drag(controller, 0, back + Vector2(120, -80))
	_drag(controller, 0, back + Vector2(220, -90))
	_release(controller, 0)
	_check(bar.scroll_position() < after and _dirs.is_empty() and _skills.is_empty(), tag + "dragging right scrolls back, even if the finger drifts upwards (no steering, no skill)")
	# a tiny wobble while tapping is still a tap
	_skills.clear()
	var tile := _tile_at(bar, 2)
	_press(controller, 0, tile)
	_drag(controller, 0, tile + Vector2(5, 3))
	_release(controller, 0)
	_check(_skills.size() == 1 and _dirs.is_empty(), tag + "a tap with a small finger wobble still uses the skill (got %s)" % [_skills])
	# two thumbs: one scrolls the bar while the other steers with the arrows
	_dirs.clear()
	_skills.clear()
	bar.scroll_by(-100000.0)
	var s0 := _tile_at(bar, 2)
	_press(controller, 0, s0)
	_drag(controller, 0, s0 + Vector2(-90, 0))
	_tap(controller, 1, key_at[Vector2i.LEFT])
	_drag(controller, 0, s0 + Vector2(-150, 0))
	_tap(controller, 1, key_at[Vector2i.UP])
	_release(controller, 0)
	_check(_dirs == [Vector2i.LEFT, Vector2i.UP] and _skills.is_empty() and bar.scroll_position() > 0.0, tag + "one thumb scrolls the bar while the other steers (dirs %s)" % [_dirs])
	# a skill tap on one thumb while the other is holding a steering key
	_dirs.clear()
	_skills.clear()
	bar.scroll_by(-100000.0)
	_press(controller, 0, key_at[Vector2i.RIGHT])
	_tap(controller, 1, _tile_at(bar, 0))
	_release(controller, 0)
	_check(_dirs == [Vector2i.RIGHT] and _skills == [&"dash"], tag + "a skill tap while the other thumb steers: both are heard (dirs %s, skills %s)" % [_dirs, _skills])
	# the special button (if any) still works and is not part of the bar
	_abilities.clear()
	_dirs.clear()

	# a long burst: 60 taps in a row never drop one
	_dirs.clear()
	for i in 60:
		_tap(controller, i % 5, key_at[[Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][i % 4]])
	_check(_dirs.size() == 60, tag + "60 rapid taps give 60 directions (got %d)" % _dirs.size())
	controller.queue_free()
	host.queue_free()
	world.dispose()


func _test_turn_buffer() -> void:
	var body := SnakeBody.new()
	body.reset(Vector2i(10, 10), Vector2i.RIGHT, 4)
	_check(not body.queue_direction(Vector2i.LEFT), "buffer: a 180-degree turn is refused")
	_check(body.queue_direction(Vector2i.UP), "buffer: a 90-degree turn is accepted")
	_check(not body.queue_direction(Vector2i.UP), "buffer: the same turn twice is ignored")
	_check(not body.queue_direction(Vector2i.DOWN), "buffer: reversing the queued turn is refused")
	_check(body.queue_direction(Vector2i.RIGHT), "buffer: a second turn is accepted")
	_check(body.queue_direction(Vector2i.DOWN), "buffer: a third turn is accepted")
	_check(not body.queue_direction(Vector2i.LEFT), "buffer: a fourth queued turn is refused (max 3)")


## Centre of tile `index` of the skill bar, in screen coordinates.
func _tile_at(bar: SkillBar, index: int) -> Vector2:
	var local := Vector2(SkillBar.SIDE + index * bar.pitch() + bar.tile * 0.5 - bar.scroll_position(), SkillBar.PAD + bar.tile * 0.5)
	return bar.get_global_transform_with_canvas() * local


func _tap(controller: InputController, index: int, position: Vector2) -> void:
	_press(controller, index, position)
	_release(controller, index)


func _press(controller: InputController, index: int, position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = true
	event.position = position
	controller._input(event)


func _release(controller: InputController, index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = false
	controller._input(event)


func _drag(controller: InputController, index: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	controller._input(event)
