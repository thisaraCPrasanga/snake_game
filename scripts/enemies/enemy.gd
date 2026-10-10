class_name Enemy
extends RefCounted
## Base class for every enemy. An enemy is a small grid snake with its own movement timer.

enum Contact { KILLS_PLAYER, ENEMY_DIES, PASS }

var def: Dictionary = {}
var id: StringName = &""
var body := SnakeBody.new()
var hp := 1
var max_hp := 1
var color := Color.WHITE
var period := 0.4
var spawn_delay := 1.0
var spawn_cell := Vector2i.ZERO
var flash := 0.0
var alive := true
var reward_score := 50
var reward_coins := 1
var drops := 0
## When true, the player's head destroys this enemy by touching any segment except the head.
var bitable := false
## Whether path-finding may route through the player's cells (Hunters chase through them).
var allow_player_cells := false
var _timer := 0.0

var head: Vector2i:
	get: return body.cells[0]


func init_at(cell: Vector2i, definition: Dictionary, world: GameWorld) -> void:
	def = definition
	id = StringName(def["id"])
	color = GameData.color_of(def, "color")
	max_hp = int(def["hp"])
	hp = max_hp
	period = float(def["period"]) * world.difficulty.enemy_period_mult()
	reward_score = int(def["score"])
	reward_coins = int(def["coins"])
	drops = int(def["drops"])
	spawn_cell = cell
	body.reset(cell, Vector2i.RIGHT, 1)
	body.pending_growth = int(def["length"]) - 1
	_timer = period * world.rng.randf_range(0.3, 1.0)


func is_active() -> bool:
	return spawn_delay <= 0.0


func step_t() -> float:
	return clampf(1.0 - _timer / period, 0.0, 1.0)


func update(world: GameWorld, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	if spawn_delay > 0.0:
		spawn_delay -= dt
		if spawn_delay <= 0.0:
			if world.occ_at(spawn_cell) != 0:
				spawn_delay = 0.4
			else:
				world.occ_dirty = true
		return
	_timer -= dt * world.enemy_time_scale * world.enemy_activity
	var guard := 0
	while _timer <= 0.0 and guard < 2:
		_timer += period
		guard += 1
		think(world)
		if not alive:
			return


## Decide and perform one move. Override in subclasses.
func think(_world: GameWorld) -> void:
	pass


func contact_result(world: GameWorld, cell: Vector2i) -> Contact:
	if world.ghost:
		return Contact.PASS
	if world.ramming or world.enemy_time_scale <= 0.01:
		return Contact.ENEMY_DIES
	if bitable and body.length > 1 and cell != head:
		return Contact.ENEMY_DIES
	return Contact.KILLS_PLAYER


## Returns true when the enemy died from this damage.
func take_damage(amount: int) -> bool:
	hp -= amount
	flash = 0.25
	return hp <= 0


func stamp(occ: PackedInt32Array, code: int) -> void:
	for cell in body.cells:
		occ[Config.cell_index(cell)] = code


func covers(cell: Vector2i) -> bool:
	return body.cells.has(cell)


## Candidate directions for greedy movement, never reversing unless trapped.
func open_directions(world: GameWorld, allow_player: bool) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var reverse := -body.last_move
	for dir in Config.DIRS:
		if dir == reverse and body.length > 1:
			continue
		if world.enemy_can_enter(head + dir, allow_player):
			result.append(dir)
	if result.is_empty() and world.enemy_can_enter(head + reverse, allow_player):
		result.append(reverse)
	return result


func pick_toward(world: GameWorld, options: Array[Vector2i], target: Vector2i, smartness: float) -> Vector2i:
	if world.rng.randf() > smartness:
		return options[world.rng.randi() % options.size()]
	if world.map.has_obstacles and world.is_floor(target):
		var step := world.path_direction(head, target, allow_player_cells)
		if step != Vector2i.ZERO and options.has(step):
			return step
	var best := options[0]
	var best_distance := 1 << 30
	for dir in options:
		var distance := Config.manhattan(head + dir, target)
		if distance < best_distance:
			best_distance = distance
			best = dir
	return best


func draw(canvas: CanvasItem, world: GameWorld, time: float) -> void:
	if spawn_delay > 0.0:
		_draw_spawn(canvas, time)
		return
	var tint := color
	if world.enemy_time_scale <= 0.01:
		tint = tint.lerp(Config.ICE, 0.65)
	if flash > 0.0:
		tint = tint.lerp(Color.WHITE, 0.8)
	if Gfx.candy:
		Gfx.outline_pass(canvas, func() -> void: _draw_body(canvas, Color(0.03, 0.1, 0.18, 0.85), time))
	_draw_body(canvas, tint, time)


func _draw_spawn(canvas: CanvasItem, time: float) -> void:
	var pos := Config.cell_center(Vector2(spawn_cell))
	var pulse := 0.5 + 0.5 * sin(time * 14.0)
	Gfx.ring(canvas, pos, 10.0 + pulse * 8.0 + spawn_delay * 6.0, Color(color, 0.35 + pulse * 0.5), 2.5)
	canvas.draw_circle(pos, 4.0, Color(color, 0.7))


func _draw_body(canvas: CanvasItem, tint: Color, _time: float) -> void:
	var points := Gfx.body_points(body, step_t())
	Gfx.polyline(canvas, points, tint, 18.0)
	Gfx.glow_circle(canvas, points[0], 11.0, tint)
