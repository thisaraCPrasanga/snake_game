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


## Every balance number lives in data/bosses.json. The fallbacks below are the values the game shipped with in 1.0.0.
func tune(key: String, fallback: Variant) -> Variant:
	return def.get(key, fallback)


## Entry `index` (clamped) of a per-phase list from bosses.json.
func tune_phase(key: String, fallback: Array, index: int) -> float:
	var list: Array = def.get(key, fallback)
	return float(list[clampi(index, 0, list.size() - 1)])


func init_boss(cell: Vector2i, definition: Dictionary, world: GameWorld, level: int) -> void:
	def = definition
	id = StringName(def["id"])
	display_name = str(def["name"])
	color = GameData.color_of(def, "color")
	boss_level = level
	# Health: base HP, +hp_growth per extra boss in a Boss battle, scaled by the chosen game level (EASY is gentler).
	var tier_scale := tune_phase("hp_by_tier", [1.0, 1.0, 1.0], world.difficulty.tier) if world != null else 1.0
	max_hp = maxi(3, int(round(int(def["hp"]) * (1.0 + float(tune("hp_growth", 0.45)) * (level - 1)) * tier_scale)))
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
	var chase := tune_phase("chase", [0.4, 0.58, 0.76], phase)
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
	var raw := PackedVector2Array()
	for i in body.cells.size():
		raw.append((body.visual_pos(i, t) + Vector2.ONE) * Config.CELL)
	if raw.size() == 1:
		raw.append(raw[0] + Vector2(0.1, 0.0))
	var points: PackedVector2Array = raw
	if raw.size() > 2:
		points = Gfx.smooth_path(raw, PackedColorArray(), 3)[0]
	var rage := 0.5 + 0.5 * sin(time * (6.0 + phase * 4.0))
	var body_color := tint.lerp(Config.RED, rage * 0.2 * phase)
	Gfx.snake_figure(canvas, points, body_color, 46.0, Vector2(body.last_move), time, true, true)
	for i in range(2, raw.size(), 2):
		canvas.draw_circle(raw[i] + Vector2(-3.0, -4.0), 6.5, Color(tint.lightened(0.5), 0.8))
