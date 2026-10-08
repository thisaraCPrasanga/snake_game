class_name MovingWallsShift
extends Shift
## Neon walls sweep across the arena. They are previewed during the warning.

const BAR_COUNT := 3


func shift_id() -> StringName:
	return &"moving_walls"


func on_warning(world: GameWorld) -> void:
	var used_rows: Array[int] = []
	var used_cols: Array[int] = []
	var head := world.player.head
	var period := clampf(0.46 - world.difficulty.level * 0.015, 0.3, 0.46)
	for i in BAR_COUNT:
		var bar := WallBar.new()
		var length := world.rng.randi_range(4, 6)
		bar.cells.clear()
		if i % 2 == 0:
			var row := _pick_line(world, Config.ROWS, head.y, used_rows)
			var start := world.rng.randi_range(0, Config.COLS - length)
			for k in length:
				bar.cells.append(Vector2i(start + k, row))
			bar.direction = Vector2i.DOWN if world.rng.randf() < 0.5 else Vector2i.UP
		else:
			var col := _pick_line(world, Config.COLS, head.x, used_cols)
			var start := world.rng.randi_range(0, Config.ROWS - length)
			for k in length:
				bar.cells.append(Vector2i(col, start + k))
			bar.direction = Vector2i.RIGHT if world.rng.randf() < 0.5 else Vector2i.LEFT
		var all_floor := true
		for cell in bar.cells:
			if not world.is_floor(cell):
				all_floor = false
		if not all_floor:
			continue
		bar.period = period
		bar.warn = warning_time + 0.2
		world.walls.append(bar)


func on_end(world: GameWorld) -> void:
	for bar in world.walls:
		bar.begin_fade()


func draw_effect(canvas: CanvasItem, _world: GameWorld, time: float) -> void:
	var a := intensity()
	var size := Config.ARENA_SIZE
	var pulse := 0.5 + 0.5 * sin(time * 6.0)
	canvas.draw_rect(Rect2(0, 0, size.x, 6), Color(color, 0.25 * a * pulse))
	canvas.draw_rect(Rect2(0, size.y - 6, size.x, 6), Color(color, 0.25 * a * pulse))


func _pick_line(world: GameWorld, count: int, avoid: int, used: Array[int]) -> int:
	for attempt in 30:
		var line := world.rng.randi_range(1, count - 2)
		if absi(line - avoid) >= 4 and not used.has(line):
			used.append(line)
			return line
	var fallback := world.rng.randi_range(1, count - 2)
	used.append(fallback)
	return fallback
