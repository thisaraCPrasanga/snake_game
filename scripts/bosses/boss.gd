class_name Boss
extends Enemy
## Base class for bosses: a fat snake made of 2x2 blocks with HP and phases.
## Subclasses override `on_phase_changed` and `run_attacks`.

const SIZE := 2

var boss_level := 1
var phase := 0
var phases: Array = []
var periods: Array = []
var defeated := false
var display_name := ""
var hit_grace := 0.0


func init_boss(cell: Vector2i, definition: Dictionary, _world: GameWorld, level: int) -> void:
	def = definition
	id = StringName(def["id"])
	display_name = str(def["name"])
	color = GameData.color_of(def, "color")
	boss_level = level
	max_hp = int(round(int(def["hp"]) * (1.0 + 0.45 * (level - 1))))
	hp = max_hp
	phases = def["phases"]
	periods = def["period"]
	period = _period_for_phase(0)
	reward_score = int(def["score"]) * level
	reward_coins = int(def["coins"]) + 30 * (level - 1)
	spawn_cell = cell
	spawn_delay = 2.2
	body.reset(cell, Vector2i.RIGHT, 1)
	body.pending_growth = int(def["length"]) - 1
	_timer = period


func hp_fraction() -> float:
	return float(hp) / float(max_hp)


func update(world: GameWorld, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	hit_grace = maxf(0.0, hit_grace - dt)
	if spawn_delay > 0.0:
		spawn_delay -= dt
		return
	var scaled := dt * world.enemy_time_scale * world.enemy_activity
	_timer -= scaled
	var guard := 0
	while _timer <= 0.0 and guard < 2:
		_timer += period
		guard += 1
		think(world)
	run_attacks(world, scaled)


func think(world: GameWorld) -> void:
	var options: Array[Vector2i] = []
	var reverse := -body.last_move
	for dir in Config.DIRS:
		var next := head + dir
		if dir == reverse or next.x < 0 or next.y < 0 or next.x > Config.COLS - SIZE or next.y > Config.ROWS - SIZE:
			continue
		if not world.map.is_area_floor(next, SIZE):
			continue
		options.append(dir)
	if options.is_empty():
		var back := head + reverse
		if world.map.is_area_floor(back, SIZE):
			options.append(reverse)
		else:
			return
	var chase := 0.4 + 0.18 * phase
	var dir: Vector2i
	if world.rng.randf() < chase:
		dir = pick_toward(world, options, world.player.head - Vector2i.ONE, 1.0)
	elif options.has(body.last_move) and world.rng.randf() < 0.75:
		dir = body.last_move
	else:
		dir = options[world.rng.randi() % options.size()]
	body.direction = dir
	world.boss_step(self, head + dir)


## Returns true if the boss just died.
func take_hit(amount: int) -> bool:
	hp = maxi(0, hp - amount)
	flash = 0.3
	hit_grace = 0.6
	if hp <= 0:
		defeated = true
		return true
	var ratio := hp_fraction()
	var new_phase := 0
	for threshold: float in phases:
		if ratio <= threshold:
			new_phase += 1
	if new_phase > phase:
		phase = new_phase
		period = _period_for_phase(phase)
	return false


func contact_result(world: GameWorld, _cell: Vector2i) -> Contact:
	if world.ghost:
		return Contact.PASS
	if world.charges > 0 or world.ramming:
		return Contact.ENEMY_DIES
	return Contact.KILLS_PLAYER


func stamp(occ: PackedInt32Array, code: int) -> void:
	for cell in body.cells:
		for dx in SIZE:
			for dy in SIZE:
				occ[Config.cell_index(cell + Vector2i(dx, dy))] = code


func covers(cell: Vector2i) -> bool:
	for origin in body.cells:
		if cell.x >= origin.x and cell.x < origin.x + SIZE and cell.y >= origin.y and cell.y < origin.y + SIZE:
			return true
	return false


func run_attacks(_world: GameWorld, _dt: float) -> void:
	pass


func _period_for_phase(index: int) -> float:
	return float(periods[mini(index, periods.size() - 1)]) * (1.0 - 0.07 * (boss_level - 1))


func _draw_spawn(canvas: CanvasItem, time: float) -> void:
	var pos := (Vector2(spawn_cell) + Vector2.ONE) * Config.CELL
	var pulse := 0.5 + 0.5 * sin(time * 12.0)
	for i in 3:
		Gfx.ring(canvas, pos, 30.0 + i * 16.0 + pulse * 10.0 + spawn_delay * 12.0, Color(color, 0.6 - i * 0.15), 3.0)


func _draw_body(canvas: CanvasItem, tint: Color, time: float) -> void:
	var t := step_t()
	var points := PackedVector2Array()
	for i in body.cells.size():
		points.append((body.visual_pos(i, t) + Vector2.ONE) * Config.CELL)
	if points.size() == 1:
		points.append(points[0] + Vector2(0.1, 0.0))
	var rage := 0.5 + 0.5 * sin(time * (6.0 + phase * 4.0))
	if Gfx.glow_enabled:
		canvas.draw_polyline(points, Color(tint, 0.14), 76.0)
	canvas.draw_polyline(points, tint.darkened(0.55), 58.0, Gfx.antialias)
	canvas.draw_polyline(points, tint.lerp(Config.RED, rage * 0.35 * phase), 32.0, Gfx.antialias)
	for i in range(points.size() - 1, -1, -1):
		var p := points[i]
		canvas.draw_circle(p, 29.0, tint.darkened(0.55))
		if i % 2 == 0:
			canvas.draw_circle(p, 8.0, Color(tint.lightened(0.5), 0.9))
	var center := points[0]
	var forward := Vector2(body.last_move)
	var side := forward.orthogonal()
	Gfx.glow_circle(canvas, center, 33.0, tint, 0.3)
	for eye_side: float in [-1.0, 1.0]:
		var eye := center + forward * 10.0 + side * 15.0 * eye_side
		canvas.draw_circle(eye, 8.0, Color.WHITE)
		canvas.draw_circle(eye + forward * 2.5, 4.0, Config.RED)
