class_name GameWorld
extends RefCounted
## The complete simulation of one run. Contains no nodes: the Game node drives and renders it.

signal sfx_requested(sfx: StringName)
signal burst_requested(cell: Vector2, color: Color, amount: int, speed: float)
signal popup_requested(cell: Vector2, text: String, color: Color)
signal shake_requested(strength: float)
signal flash_requested(color: Color, alpha: float)
signal orb_collected(orb: Orb, points: int)
signal combo_changed(count: int, multiplier: float)
signal combo_lost
signal powerup_collected(id: StringName)
signal ability_used(id: StringName)
signal shield_absorbed
signal player_died(cause: String)
signal player_cut(lost: int)
signal enemy_killed(enemy: Enemy)
signal boss_started(boss: Boss)
signal boss_hit(boss: Boss)
signal boss_phase_changed(boss: Boss)
signal boss_defeated(boss: Boss)
signal victory
signal timed_out
signal life_lost(cause: String, lives_left: int)
signal respawned

const EARLY_TURN_PROGRESS := 0.55
const K_HAZARD := 1
const K_WALL := 2
const K_ENEMY := 3
const K_BOSS := 4
const K_PBODY := 5
const K_PHEAD := 6
const K_VOID := 7

var rng := RandomNumberGenerator.new()
var mode: Dictionary = {}
var world_def: Dictionary = {}
var map: ArenaMap
var snake_def: Dictionary = {}
var daily_modifier: Dictionary = {}

var player := SnakeBody.new()
var alive := true
var lives := 3
var max_lives := 3
var down := false
var revives_used := 0
var override_bonus_time := 0.0
var respawn_timer := 0.0
var time := 0.0
var score := 0
var energy := 0.0
var combo := 0
var combo_timer := 0.0
var charges := 0
var invuln := 0.0
var step_timer := 0.0
var _early_progress := -1.0
var stats := RunStats.new()

var orbs: Array[Orb] = []
var hazards: Array[Hazard] = []
var enemies: Array[Enemy] = []
var walls: Array[WallBar] = []
var boss: Boss = null

var difficulty := Difficulty.new()
var abilities := AbilityManager.new()
var powerups := PowerUpManager.new()
var shifts := ShiftManager.new()
var enemy_mgr := EnemyManager.new()
var boss_mgr := BossManager.new()

# Per-frame modifiers, rebuilt every update from shifts and abilities.
var speed_mult := 1.0
var enemy_time_scale := 1.0
var env_time_scale := 1.0
var enemy_activity := 1.0
var orb_value_mult := 1.0
var orb_rate_mult := 1.0
var enemy_cap_extra := 0
var vision_radius := 0.0
var gravity_dir := Vector2i.ZERO
var ghost := false
var ramming := false
var shield_up := false

var hazards_enabled := false
var occ := PackedInt32Array()
var occ_dirty := true

var _daily_orb_mult := 1.0
var _daily_speed := 1.0
var _orb_timer := 0.0
var _hazard_timer := 14.0
var _time_score := 0.0
var _burn := false


func setup(mode_def: Dictionary, snake_id: String, rng_seed: int = -1, world_id: String = "neon_city") -> void:
	mode = mode_def
	world_def = GameData.by_id("worlds", world_id)
	snake_def = GameData.by_id("snakes", snake_id)
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	stats.mode_id = str(mode["id"])
	SkillMastery.enabled = not (stats.mode_id in ["daily", "portal"])
	map = ArenaMap.load_map(str(world_def.get("map", "neon_city")))
	occ = map.base_occ.duplicate()
	_burn = str(snake_def.get("passive", "")) == "burn"

	var forced: Array = []
	if mode.has("modifiers"):
		var list: Array = mode["modifiers"]
		daily_modifier = list[rng.randi() % list.size()]
		forced = daily_modifier.get("force_shifts", [])
		_daily_orb_mult = float(daily_modifier.get("orb_value_mult", 1.0))
		_daily_speed = float(daily_modifier.get("speed_bonus", 1.0))
		enemy_mgr.cap_bonus = int(daily_modifier.get("enemy_cap_bonus", 0))

	difficulty.configure(mode, _world_index(world_id), Difficulty.tier_for_mode(mode))
	stats.tier = difficulty.tier
	abilities.setup(self, snake_def)
	powerups.setup(self, bool(mode["powerups"]))
	shifts.setup(self, bool(mode["shifts"]), forced)
	enemy_mgr.setup(self, bool(mode["enemies"]))
	boss_mgr.setup(self, mode)
	hazards_enabled = bool(mode["hazards"])
	max_lives = int(mode.get("lives", 3))
	lives = max_lives
	player.reset(map.start_head, map.start_dir, Config.START_LENGTH)
	stats.max_length = Config.START_LENGTH
	spawn_orb(&"normal", map.start_head + map.start_dir * 4)
	_compute_modifiers()


## Breaks reference cycles so the world can be freed.
func dispose() -> void:
	abilities.world = null
	powerups.world = null
	shifts.world = null
	shifts.current = null
	enemy_mgr.world = null
	boss_mgr.world = null


# --- Frame update ------------------------------------------------------------

func update(dt: float) -> void:
	if not alive:
		return
	if down:
		respawn_timer -= dt
		if respawn_timer <= 0.0:
			_respawn()
		return
	time += dt
	stats.time = time
	override_bonus_time = maxf(0.0, override_bonus_time - dt)
	var limit := float(mode.get("time_limit", 0.0))
	if limit > 0.0 and time >= limit:
		time = limit
		alive = false
		stats.score = score
		timed_out.emit()
		return
	invuln = maxf(0.0, invuln - dt)
	difficulty.update(self, dt)
	shifts.update(dt)
	abilities.update(dt)
	_compute_modifiers()
	powerups.update(dt)
	boss_mgr.update(dt)
	enemy_mgr.update(dt)
	if boss != null:
		boss.update(self, dt)
	_update_hazards(dt)
	_update_walls(dt)
	_update_hazard_spawner(dt)
	_update_orbs(dt)
	_update_combo(dt)
	_update_time_score(dt)
	if not alive:
		return

	step_timer += dt
	var tick := current_tick()
	var guard := 0
	while step_timer >= tick and alive and guard < 4:
		step_timer -= tick
		guard += 1
		_step_player(_early_progress if _early_progress >= 0.0 else 1.0)
		_early_progress = -1.0
		tick = current_tick()
	if guard >= 4:
		step_timer = 0.0


func current_tick() -> float:
	var base := difficulty.tick_time() * float(snake_def.get("tick_mult", 1.0)) * float(mode.get("tick_mult", 1.0))
	return maxf(0.05, base / maxf(0.2, speed_mult * _daily_speed))


func step_progress() -> float:
	return clampf(step_timer / current_tick(), 0.0, 1.0)


func _compute_modifiers() -> void:
	speed_mult = 1.0
	enemy_time_scale = 1.0
	env_time_scale = 1.0
	enemy_activity = 1.0
	orb_value_mult = _daily_orb_mult
	orb_rate_mult = 1.0
	enemy_cap_extra = 0
	vision_radius = 0.0
	gravity_dir = Vector2i.ZERO
	ghost = false
	ramming = false
	shield_up = false
	shifts.apply_modifiers()
	abilities.apply_modifiers()
	if gravity_dir != Vector2i.ZERO:
		if player.direction == gravity_dir:
			speed_mult *= 1.25
		elif player.direction == -gravity_dir:
			speed_mult *= 0.8


# --- Input -------------------------------------------------------------------

## Queues a turn. If the current step is already past half-way the next step is taken at
## once, which halves worst-case input latency (important for touch screens).
func turn(dir: Vector2i) -> bool:
	if not alive or down or not player.queue_direction(dir):
		return false
	var progress := step_progress()
	if progress >= EARLY_TURN_PROGRESS and _early_progress < 0.0:
		_early_progress = progress
		step_timer = current_tick()
	return true


func use_ability(slot: int) -> bool:
	return alive and not down and abilities.use_slot(slot)


## Uses one of the skill `id` from the inventory (a tap on its tile).
func use_skill(id: StringName) -> bool:
	return alive and not down and abilities.use(id)


func use_special() -> bool:
	return alive and not down and abilities.use_special()


# --- Occupancy grid ----------------------------------------------------------

func ensure_occ() -> void:
	if not occ_dirty:
		return
	occ = map.base_occ.duplicate()
	for i in hazards.size():
		if hazards[i].is_lethal():
			occ[Config.cell_index(hazards[i].cell)] = K_HAZARD | (i << 4)
	for i in walls.size():
		if walls[i].is_lethal():
			for cell in walls[i].cells:
				occ[Config.cell_index(cell)] = K_WALL | (i << 4)
	for i in enemies.size():
		if enemies[i].is_active():
			enemies[i].stamp(occ, K_ENEMY | (i << 4))
	if boss != null and boss.is_active():
		boss.stamp(occ, K_BOSS)
	for i in player.cells.size():
		occ[Config.cell_index(player.cells[i])] = (K_PHEAD if i == 0 else K_PBODY) | (i << 4)
	occ_dirty = false


func occ_at(cell: Vector2i) -> int:
	ensure_occ()
	return occ[Config.cell_index(cell)]


func cell_is_free(cell: Vector2i) -> bool:
	if not Config.in_bounds(cell) or occ_at(cell) != 0:
		return false
	for orb in orbs:
		if orb.cell == cell:
			return false
	for item in powerups.items:
		if item.cell == cell:
			return false
	for enemy in enemies:
		if enemy.spawn_delay > 0.0 and enemy.spawn_cell == cell:
			return false
	for hazard in hazards:
		if hazard.cell == cell:
			return false
	return true


func random_free_cell(min_distance: int) -> Vector2i:
	var head := player.head
	for attempt in 40:
		var cell := Vector2i(rng.randi_range(0, Config.COLS - 1), rng.randi_range(0, Config.ROWS - 1))
		if Config.manhattan(cell, head) >= min_distance and cell_is_free(cell):
			return cell
	return Vector2i(-1, -1)


func is_floor(cell: Vector2i) -> bool:
	return map.is_floor(cell)


## Shortest-path first step from `from` towards `target` around obstacles, or ZERO if unreachable.
func path_direction(from: Vector2i, target: Vector2i, allow_player: bool) -> Vector2i:
	ensure_occ()
	var total := Config.COLS * Config.ROWS
	var dist := PackedInt32Array()
	dist.resize(total)
	dist.fill(-1)
	var queue := PackedInt32Array()
	var from_index := Config.cell_index(from)
	var target_index := Config.cell_index(target)
	dist[target_index] = 0
	queue.append(target_index)
	var read := 0
	while read < queue.size():
		var current := queue[read]
		read += 1
		if current == from_index:
			break
		var cell := Vector2i(current % Config.COLS, current / Config.COLS)
		for dir in Config.DIRS:
			var next := cell + dir
			if not Config.in_bounds(next):
				continue
			var next_index := Config.cell_index(next)
			if dist[next_index] != -1:
				continue
			if next_index != from_index and not enemy_can_enter(next, allow_player):
				continue
			dist[next_index] = dist[current] + 1
			queue.append(next_index)
	if dist[from_index] < 0:
		return Vector2i.ZERO
	var best_dir := Vector2i.ZERO
	var best := dist[from_index]
	for dir in Config.DIRS:
		var next := from + dir
		if Config.in_bounds(next):
			var d := dist[Config.cell_index(next)]
			if d >= 0 and d < best:
				best = d
				best_dir = dir
	return best_dir


func boss_active_blocking() -> bool:
	return boss != null


# --- Player step -------------------------------------------------------------

func _step_player(visual_t: float = 1.0) -> void:
	player.consume_queue()
	ensure_occ()
	var target := player.next_head()

	if not Config.in_bounds(target):
		if ghost:
			target = Config.wrap_cell(target)
		else:
			if not player_hit(&"wall"):
				return
			target = _bounce_target(target)
	else:
		var code := occ[Config.cell_index(target)]
		var kind := code & 15
		var index := code >> 4
		match kind:
			K_HAZARD:
				if not ghost and not _hit_hazard(hazards[index]):
					return
			K_WALL:
				if not ghost and not player_hit(&"wall"):
					return
			K_VOID:
				if not ghost:
					if not player_hit(&"wall"):
						return
					target = _bounce_target(target)
			K_ENEMY:
				if not _player_touch_enemy(enemies[index], target):
					return
			K_BOSS:
				if not _player_touch_enemy(boss, target):
					return
			K_PBODY:
				var is_tail := index == player.length - 1 and not player.is_growing()
				if not ghost and not is_tail and not player_hit(&"self"):
					return

	player.move_to(target, visual_t)
	occ_dirty = true
	stats.max_length = maxi(stats.max_length, player.length)
	_collect_at(target)


## After a shield absorbs a wall hit: turn towards free floor instead of walking into the wall.
func _bounce_target(blocked: Vector2i) -> Vector2i:
	var head := player.head
	var side := Vector2i(-player.direction.y, player.direction.x)
	for dir: Vector2i in [side, -side]:
		var cell := head + dir
		if is_floor(cell) and (occ[Config.cell_index(cell)] & 15) in [0, K_PBODY]:
			player.direction = dir
			player.clear_queue()
			return cell
	return blocked if Config.in_bounds(blocked) else Config.wrap_cell(blocked)


func _hit_hazard(hazard: Hazard) -> bool:
	if hazard.is_breakable() and (ramming or _burn):
		_destroy_hazard(hazard)
		return true
	var survived := player_hit(&"hazard")
	if survived and hazard.is_breakable():
		_destroy_hazard(hazard)
	return survived


func player_hit(cause: StringName) -> bool:
	if not alive or down:
		return false
	if invuln > 0.0:
		return true
	if abilities.consume_shield():
		invuln = SkillMastery.shield_grace(SkillMastery.level(&"shield"))
		shield_absorbed.emit()
		sfx_requested.emit(&"shield_break")
		shake_requested.emit(9.0)
		flash_requested.emit(Config.CYAN, 0.35)
		burst_requested.emit(Vector2(player.head), Config.CYAN, 22, 220.0)
		return true
	if lives > 1:
		_lose_life(cause)
		return false
	lives = 0
	alive = false
	stats.score = score
	player_died.emit(String(cause))
	sfx_requested.emit(&"collision")
	shake_requested.emit(18.0)
	flash_requested.emit(Config.RED, 0.45)
	return false


func _player_touch_enemy(enemy: Enemy, cell: Vector2i) -> bool:
	if invuln > 0.0:
		return true
	match enemy.contact_result(self, cell):
		Enemy.Contact.PASS:
			return true
		Enemy.Contact.ENEMY_DIES:
			if enemy is Boss:
				_player_strikes_boss(cell)
			else:
				kill_enemy(enemy, &"head")
			return true
	return player_hit(&"enemy")


func _player_strikes_boss(cell: Vector2i) -> void:
	if boss == null or boss.hit_grace > 0.0:
		return
	if not ramming:
		charges = maxi(0, charges - 1)
	invuln = maxf(invuln, 0.5)
	damage_boss(1, Vector2(cell))


func _collect_at(cell: Vector2i) -> void:
	var orb := orb_at(cell)
	if orb != null:
		_collect_orb(orb)
	var item := powerups.take_at(cell)
	if item != null:
		_collect_powerup(item.id, cell)


func _collect_orb(orb: Orb) -> void:
	orbs.erase(orb)
	player.pending_growth += orb.growth
	if orb.kind == &"charge":
		charges = mini(Config.MAX_CHARGES, charges + 1)
		add_score(orb.value)
		popup_requested.emit(Vector2(orb.cell), "CHARGED", Color("#ffd75e"))
		burst_requested.emit(Vector2(orb.cell), Color("#ffd75e"), 16, 200.0)
		sfx_requested.emit(&"powerup")
		return
	combo = combo + 1 if combo_timer > 0.0 else 1
	combo_timer = Config.COMBO_WINDOW
	var multiplier := Config.combo_multiplier(combo)
	var points := int(round(orb.value * multiplier * orb_value_mult * float(snake_def.get("score_mult", 1.0))))
	add_score(points)
	stats.orbs += 1
	stats.max_combo = maxi(stats.max_combo, combo)
	add_energy(orb.energy)
	orb_collected.emit(orb, points)
	combo_changed.emit(combo, multiplier)
	burst_requested.emit(Vector2(orb.cell), orb.color(), 10, 150.0)
	popup_requested.emit(Vector2(orb.cell), "+%d" % points, orb.color())


func _collect_powerup(id: StringName, cell: Vector2i) -> void:
	if abilities.grant(id):
		powerup_collected.emit(id)
		popup_requested.emit(Vector2(cell), String(GameData.by_id("powerups", id).get("name", "")), GameData.color_of(GameData.by_id("powerups", id), "color"))
		sfx_requested.emit(&"powerup")
	else:
		# this skill's stack is full (9): say so, and turn the pick-up into energy instead of losing it quietly
		add_energy(35.0)
		popup_requested.emit(Vector2(cell), "%s x%d MAX" % [String(GameData.by_id("powerups", id).get("name", "")), Config.SKILL_STACK_MAX], Config.YELLOW)
		sfx_requested.emit(&"pickup")
	burst_requested.emit(Vector2(cell), Config.YELLOW, 14, 170.0)


func add_score(amount: int) -> void:
	score += amount
	stats.score = score


func add_energy(amount: float) -> void:
	if override_bonus_time > 0.0:
		amount *= 1.0 + float(AdConfig.reward("shift_override_energy_bonus", 0.1))
	energy += amount
	if energy < Config.ENERGY_MAX:
		return
	energy -= Config.ENERGY_MAX
	var gift := PowerUpRegistry.random_id(rng) if bool(mode["powerups"]) else &""
	if gift != &"" and abilities.can_hold(gift):
		var id := gift
		abilities.grant(id)
		powerup_collected.emit(id)
		popup_requested.emit(Vector2(player.head), "ENERGY: " + String(GameData.by_id("powerups", id).get("name", "")), Config.YELLOW)
		sfx_requested.emit(&"powerup")
	else:
		add_score(150)
		popup_requested.emit(Vector2(player.head), "OVERCHARGE +150", Config.YELLOW)
		sfx_requested.emit(&"combo")


# --- Continues (paid with coins or an ad) ---------------------------------------

func can_revive() -> bool:
	return not alive and not stats.victory and float(mode.get("time_limit", 0.0)) <= 0.0 and revives_used < Config.REVIVE_COSTS.size()


func revive_cost() -> int:
	return Config.REVIVE_COSTS[mini(revives_used, Config.REVIVE_COSTS.size() - 1)]


## Brings a crashed snake back: about 70% of its length, a Shield and a few seconds of invulnerability.
func revive() -> void:
	if not can_revive():
		return
	var target := maxi(Config.START_LENGTH, int(ceil(player.length * float(AdConfig.reward("save_run_length_fraction", 0.7)))))
	alive = true
	lives = 1
	revives_used += 1
	stats.revives += 1
	stats.deaths += 1
	combo = 0
	combo_timer = 0.0
	charges = 0
	abilities.clear_active()
	_respawn(target)
	abilities.grant_active(&"shield")
	invuln = maxf(invuln, float(AdConfig.reward("save_run_invulnerable_seconds", 3.0)))


# --- Lives -------------------------------------------------------------------

func _lose_life(cause: StringName) -> void:
	lives -= 1
	stats.deaths += 1
	down = true
	respawn_timer = 1.5
	combo = 0
	combo_timer = 0.0
	charges = 0
	abilities.clear_active()
	life_lost.emit(String(cause), lives)
	sfx_requested.emit(&"collision")
	shake_requested.emit(14.0)
	flash_requested.emit(Config.RED, 0.4)


## Puts the snake back (shorter, away from danger) with a short grace period.
func _respawn(target_length: int = -1) -> void:
	down = false
	var length := target_length if target_length > 0 else clampi(int(ceil(player.length * 0.6)), Config.START_LENGTH, 12)
	var spot := _find_respawn(mini(length, Config.START_LENGTH + 2))
	var head_cell: Vector2i = spot[0]
	var dir: Vector2i = spot[1]
	for hazard in hazards.duplicate():
		if Config.manhattan(hazard.cell, head_cell) <= 3:
			hazards.erase(hazard)
	player.set_body(_build_respawn_path(head_cell, dir, length), dir)
	stats.max_length = maxi(stats.max_length, player.length)
	occ_dirty = true
	step_timer = 0.0
	_early_progress = -1.0
	invuln = 2.5
	respawned.emit()
	burst_requested.emit(Vector2(head_cell), Config.CYAN, 26, 280.0)
	popup_requested.emit(Vector2(head_cell), "AGAIN!", Config.YELLOW)
	sfx_requested.emit(&"powerup")


## Head first: a straight start, then a winding tail through free floor so any length fits on any map.
func _build_respawn_path(head_cell: Vector2i, dir: Vector2i, length: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for i in mini(length, Config.START_LENGTH):
		path.append(head_cell - dir * i)
	var used := {}
	for cell in path:
		used[cell] = true
	var heading := -dir
	while path.size() < length:
		var tail: Vector2i = path[path.size() - 1]
		var best := Vector2i.ZERO
		var best_score := -1
		for candidate: Vector2i in [heading, Vector2i(-heading.y, heading.x), Vector2i(heading.y, -heading.x)]:
			var cell := tail + candidate
			if used.has(cell) or not _respawn_cell_ok(cell):
				continue
			var open := 0
			for step in Config.DIRS:
				var next := cell + step
				if not used.has(next) and _respawn_cell_ok(next):
					open += 1
			var rating := open * 2 + (3 if candidate == heading else 0)
			if rating > best_score:
				best_score = rating
				best = candidate
		if best == Vector2i.ZERO:
			break
		heading = best
		path.append(tail + best)
		used[tail + best] = true
	return path


func _respawn_cell_ok(cell: Vector2i) -> bool:
	if not is_floor(cell):
		return false
	var kind := occ[Config.cell_index(cell)] & 15
	return kind == 0 or kind == K_PBODY or kind == K_PHEAD


## Best of many random spots: room for the whole body, nothing in the way, far from enemies.
func _find_respawn(length: int) -> Array:
	ensure_occ()
	var best: Array = [map.start_head, map.start_dir]
	var best_score := -1.0
	var threats: Array[Vector2i] = []
	for enemy in enemies:
		threats.append(enemy.head)
	if boss != null:
		for origin in boss.body.cells:
			threats.append(origin)
	for hazard in hazards:
		if hazard.is_lethal():
			threats.append(hazard.cell)
	for attempt in 100:
		var head_cell := Vector2i(rng.randi_range(3, Config.COLS - 4), rng.randi_range(3, Config.ROWS - 4))
		var dir := Config.DIRS[rng.randi() % 4]
		var fits := true
		for i in range(-4, length):
			var cell := head_cell - dir * i
			if not Config.in_bounds(cell):
				fits = false
				break
			var kind := occ[Config.cell_index(cell)] & 15
			if kind != 0 and kind != K_PBODY and kind != K_PHEAD:
				fits = false
				break
		if not fits:
			continue
		var nearest := 14.0
		for threat in threats:
			nearest = minf(nearest, float(Config.manhattan(head_cell, threat)))
		var rating := nearest + rng.randf()
		if rating > best_score:
			best_score = rating
			best = [head_cell, dir]
	return best


# --- Orbs --------------------------------------------------------------------

func orb_at(cell: Vector2i) -> Orb:
	for orb in orbs:
		if orb.cell == cell:
			return orb
	return null


func spawn_orb(kind: StringName = &"", at: Vector2i = Vector2i(-1, -1)) -> Orb:
	var cell := at if at.x >= 0 else random_free_cell(3)
	if cell.x < 0 or not is_floor(cell):
		return null
	if kind == &"":
		kind = _random_orb_kind()
	var orb := Orb.new(cell, kind)
	if orb_rate_mult > 1.5 and orb.ttl < 0.0:
		orb.ttl = 8.0
	orbs.append(orb)
	return orb


func steal_orb(orb: Orb, by: Enemy) -> void:
	orbs.erase(orb)
	burst_requested.emit(Vector2(orb.cell), by.color, 8, 120.0)
	popup_requested.emit(Vector2(orb.cell), "STOLEN", by.color)


func drift_pickups(dir: Vector2i) -> void:
	ensure_occ()
	for orb in orbs:
		var next := orb.cell + dir
		if cell_is_free(next):
			orb.cell = next
	for item in powerups.items:
		var next := item.cell + dir
		if cell_is_free(next):
			item.cell = next


func _random_orb_kind() -> StringName:
	var roll := rng.randf()
	var is_classic := stats.mode_id == "classic"
	if roll < (0.0 if is_classic else 0.04):
		return &"rare"
	if roll < (0.10 if is_classic else 0.2):
		return &"big"
	return &"normal"


func _update_orbs(dt: float) -> void:
	for i in range(orbs.size() - 1, -1, -1):
		var orb := orbs[i]
		orb.age += dt
		if orb.ttl > 0.0:
			orb.ttl -= dt
			if orb.ttl <= 0.0:
				orbs.remove_at(i)
	var regular := 0
	for orb in orbs:
		if orb.kind != &"charge":
			regular += 1
	var wanted := mini(12, int(round(difficulty.orb_target() * orb_rate_mult)) + int(mode.get("orb_bonus", 0)))
	if regular < wanted:
		_orb_timer -= dt
		if _orb_timer <= 0.0:
			_orb_timer = 0.12 if orb_rate_mult > 1.5 else 0.25
			spawn_orb()
	else:
		_orb_timer = 0.25


func _update_combo(dt: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= dt
		if combo_timer <= 0.0:
			if combo >= 3:
				combo_lost.emit()
			combo = 0


func _update_time_score(dt: float) -> void:
	var rate := float(mode.get("time_score", 0))
	if rate > 0.0:
		_time_score += dt * rate
		if _time_score >= 1.0:
			var whole := int(_time_score)
			_time_score -= whole
			add_score(whole)


# --- Hazards -----------------------------------------------------------------

func add_hazard(cell: Vector2i, kind: Hazard.Kind, warn: float, life: float) -> Hazard:
	if not is_floor(cell):
		return null
	for hazard in hazards:
		if hazard.cell == cell:
			return null
	var hazard := Hazard.new(cell, kind, warn, life)
	hazards.append(hazard)
	occ_dirty = true
	return hazard


func _destroy_hazard(hazard: Hazard) -> void:
	hazards.erase(hazard)
	occ_dirty = true
	burst_requested.emit(Vector2(hazard.cell), hazard.color(), 8, 130.0)


func _update_hazards(dt: float) -> void:
	var scaled := dt * env_time_scale
	for i in range(hazards.size() - 1, -1, -1):
		var hazard := hazards[i]
		var was_lethal := hazard.is_lethal()
		hazard.update(scaled)
		if was_lethal != hazard.is_lethal():
			occ_dirty = true
			if hazard.is_lethal() and alive and not ghost and hazard.cell == player.head:
				_hit_hazard(hazard)
		if hazard.is_expired():
			hazards.remove_at(i)
			occ_dirty = true


func _update_walls(dt: float) -> void:
	for i in range(walls.size() - 1, -1, -1):
		walls[i].update(self, dt)
		if walls[i].is_dead():
			walls.remove_at(i)
	if not walls.is_empty():
		occ_dirty = true


func _update_hazard_spawner(dt: float) -> void:
	if not hazards_enabled or time < 45.0 or boss != null:
		return
	_hazard_timer -= dt * env_time_scale
	if _hazard_timer > 0.0:
		return
	_hazard_timer = difficulty.hazard_interval() * rng.randf_range(0.8, 1.2)
	match str(world_def.get("hazard", "barrier")):
		"vine": _spawn_vine()
		"airlock": _spawn_airlock()
		"toxin": _spawn_toxin_pool()
		"laser": _spawn_laser_line()
		_: _spawn_barrier()


func _count_hazards(kind: Hazard.Kind) -> int:
	var total := 0
	for hazard in hazards:
		if hazard.kind == kind:
			total += 1
	return total


func _spawn_line(kind: Hazard.Kind, length: int, warn: float, life: float, warn_step: float = 0.0) -> void:
	var start := random_free_cell(6)
	if start.x < 0:
		return
	var dir := Vector2i.RIGHT if rng.randf() < 0.5 else Vector2i.DOWN
	for i in length:
		var cell := start + dir * i
		if i == 0 or cell_is_free(cell):
			add_hazard(cell, kind, warn + warn_step * i, life)


## NEON CITY: short roadblocks.
func _spawn_barrier() -> void:
	if _count_hazards(Hazard.Kind.BARRIER) < difficulty.hazard_cap() * 2:
		_spawn_line(Hazard.Kind.BARRIER, rng.randi_range(2, 3), 1.2, rng.randf_range(14.0, 20.0))


## DIGITAL FOREST: vines grow cell by cell, so a line appears to creep across the grid.
func _spawn_vine() -> void:
	if _count_hazards(Hazard.Kind.BARRIER) < difficulty.hazard_cap() * 2 + 2:
		_spawn_line(Hazard.Kind.BARRIER, rng.randi_range(3, 5), 1.0, rng.randf_range(16.0, 22.0), 0.7)


## SPACE STATION: airlock doors that cycle open and shut.
func _spawn_airlock() -> void:
	if _count_hazards(Hazard.Kind.DOOR) < difficulty.hazard_cap() * 2 + 2:
		_spawn_line(Hazard.Kind.DOOR, 3, 1.4, rng.randf_range(18.0, 26.0))


## VIRUS WORLD: plus-shaped toxic pools.
func _spawn_toxin_pool() -> void:
	if _count_hazards(Hazard.Kind.TOXIN) >= difficulty.hazard_cap() * 3 + 3:
		return
	var center := random_free_cell(6)
	if center.x < 0:
		return
	var life := rng.randf_range(12.0, 16.0)
	add_hazard(center, Hazard.Kind.TOXIN, 1.1, life)
	for dir in Config.DIRS:
		if rng.randf() < 0.7 and cell_is_free(center + dir):
			add_hazard(center + dir, Hazard.Kind.TOXIN, 1.1, life)


## AI CORE: partial laser sweeps across a row or column.
func _spawn_laser_line() -> void:
	var horizontal := rng.randf() < 0.5
	var line := rng.randi_range(1, (Config.ROWS if horizontal else Config.COLS) - 2)
	var length := rng.randi_range(8, 14)
	var span := Config.COLS if horizontal else Config.ROWS
	var from := rng.randi_range(0, span - length)
	for i in length:
		var cell := Vector2i(from + i, line) if horizontal else Vector2i(line, from + i)
		if Config.manhattan(cell, player.head) > 2:
			add_hazard(cell, Hazard.Kind.LASER, 1.6, 0.6)
	sfx_requested.emit(&"shift_warning")


## Difficulty bonus of a world: its "tier" in worlds.json (the Square Arena is 0, like Neon City).
func _world_index(world_id: String) -> int:
	var def := GameData.by_id("worlds", world_id)
	if def.has("tier"):
		return int(def["tier"])
	return maxi(0, GameData.ids("worlds").find(world_id))


# --- Enemies -----------------------------------------------------------------

func enemy_can_enter(cell: Vector2i, allow_player: bool, ignore_hazards: bool = false) -> bool:
	if not Config.in_bounds(cell):
		return false
	match occ_at(cell) & 15:
		0:
			return true
		K_HAZARD:
			return ignore_hazards
		K_PHEAD, K_PBODY:
			return allow_player
	return false


## Performs the enemy's move including all collision consequences. Returns true if it moved.
func enemy_step(enemy: Enemy, target: Vector2i) -> bool:
	if not Config.in_bounds(target):
		return false
	var kind := occ_at(target) & 15
	match kind:
		K_HAZARD:
			if not (enemy is Virus):
				return false
		K_PHEAD:
			if ghost or invuln > 0.0:
				return false
			match enemy.contact_result(self, enemy.head):
				Enemy.Contact.ENEMY_DIES:
					kill_enemy(enemy, &"head")
				Enemy.Contact.KILLS_PLAYER:
					if player_hit(&"enemy"):
						kill_enemy(enemy, &"shield")
			return false
		K_PBODY:
			if not ghost:
				if enemy.take_damage(1):
					kill_enemy(enemy, &"body")
				return false
		K_WALL, K_ENEMY, K_BOSS, K_VOID:
			return false
	enemy.body.move_to(target)
	occ_dirty = true
	return true


func kill_enemy(enemy: Enemy, cause: StringName = &"") -> void:
	if not enemy.alive:
		return
	enemy.alive = false
	enemies.erase(enemy)
	occ_dirty = true
	var frozen_bonus := 2 if enemy_time_scale <= 0.01 else 1
	var points := enemy.reward_score * frozen_bonus
	if cause == &"crash":
		points = int(points * 0.5)
	else:
		stats.kills += 1
		stats.bonus_coins += enemy.reward_coins
	add_score(points)
	for i in mini(enemy.drops, enemy.body.length):
		var cell := enemy.body.cells[i]
		if Config.in_bounds(cell) and orb_at(cell) == null:
			spawn_orb(&"drop", cell)
	burst_requested.emit(Vector2(enemy.head), enemy.color, 18, 200.0)
	popup_requested.emit(Vector2(enemy.head), "+%d" % points, enemy.color)
	sfx_requested.emit(&"enemy_die")
	shake_requested.emit(4.0)
	enemy_killed.emit(enemy)


func explode(center: Vector2i, radius: int, hit_enemies: bool) -> void:
	burst_requested.emit(Vector2(center), Config.ORANGE, 34, 380.0)
	for hazard in hazards.duplicate():
		if _within(hazard.cell, center, radius):
			_destroy_hazard(hazard)
	if not hit_enemies:
		return
	for enemy in enemies.duplicate():
		for cell in enemy.body.cells:
			if _within(cell, center, radius):
				kill_enemy(enemy, &"bomb")
				break
	if boss != null and boss.is_active() and boss.hit_grace <= 0.0:
		for origin in boss.body.cells:
			if _within(origin, center, radius):
				damage_boss(1, Vector2(origin))
				break


func _within(cell: Vector2i, center: Vector2i, radius: int) -> bool:
	return maxi(absi(cell.x - center.x), absi(cell.y - center.y)) <= radius


# --- Bosses ------------------------------------------------------------------

func begin_boss_fight(new_boss: Boss) -> void:
	boss = new_boss
	for enemy in enemies:
		enemy.alive = false
		burst_requested.emit(Vector2(enemy.head), enemy.color, 8, 120.0)
	enemies.clear()
	hazards.clear()
	for bar in walls:
		bar.begin_fade()
	shifts.end_now()
	occ_dirty = true
	boss_started.emit(new_boss)
	sfx_requested.emit(&"boss")
	shake_requested.emit(14.0)
	flash_requested.emit(new_boss.color, 0.4)


func boss_step(b: Boss, target: Vector2i) -> void:
	b.body.move_to(target)
	occ_dirty = true
	if ghost or invuln > 0.0 or not alive:
		return
	for i in player.cells.size():
		if not b.covers(player.cells[i]):
			continue
		if i == 0:
			if charges > 0 or ramming:
				_player_strikes_boss(player.cells[0])
			else:
				player_hit(&"boss")
		elif i <= 2:
			player_hit(&"boss")
		else:
			var lost := player.length - i
			player.cut_to(i)
			occ_dirty = true
			invuln = 0.9
			player_cut.emit(lost)
			sfx_requested.emit(&"hit")
			shake_requested.emit(9.0)
			popup_requested.emit(Vector2(player.cells[i - 1]), "-%d" % lost, Config.RED)
			burst_requested.emit(Vector2(player.cells[i - 1]), Config.RED, 16, 200.0)
		return


func damage_boss(amount: int, cell: Vector2) -> void:
	if boss == null:
		return
	var phase_before := boss.phase
	var defeated := boss.take_hit(amount)
	add_score(200)
	boss_hit.emit(boss)
	burst_requested.emit(cell, boss.color, 24, 260.0)
	popup_requested.emit(cell, "HIT", Config.YELLOW)
	sfx_requested.emit(&"hit")
	shake_requested.emit(10.0)
	if boss.phase != phase_before:
		boss_phase_changed.emit(boss)
		flash_requested.emit(boss.color, 0.45)
		shake_requested.emit(16.0)
	if defeated:
		_finish_boss()


func _finish_boss() -> void:
	var defeated := boss
	add_score(defeated.reward_score)
	stats.bosses_defeated += 1
	stats.kills += 1
	stats.bonus_coins += defeated.reward_coins
	boss = null
	hazards.clear()
	occ_dirty = true
	for i in 10:
		spawn_orb(&"drop")
	boss_mgr.on_defeated()
	burst_requested.emit(Vector2(defeated.head) + Vector2.ONE, defeated.color, 60, 420.0)
	shake_requested.emit(22.0)
	flash_requested.emit(Color.WHITE, 0.6)
	sfx_requested.emit(&"victory")
	boss_defeated.emit(defeated)
	if boss_mgr.is_finished():
		alive = false
		stats.victory = true
		stats.score = score
		victory.emit()


# --- Abilities helpers -----------------------------------------------------------

## Furthest empty cell straight ahead within `distance`, or the head if none is useful.
func teleport_target(distance: int) -> Vector2i:
	ensure_occ()
	var head := player.head
	var best := head
	for step in range(1, distance + 1):
		var cell := head + player.direction * step
		if not Config.in_bounds(cell):
			break
		if occ[Config.cell_index(cell)] == 0 and step >= 2:
			best = cell
	return best


func teleport_player(distance: int) -> void:
	var target := teleport_target(distance)
	var start := player.head
	if target == start:
		return
	burst_requested.emit(Vector2(start), Config.MAGENTA, 18, 220.0)
	var steps := maxi(absi(target.x - start.x), absi(target.y - start.y))
	for i in steps:
		player.move_to(player.head + player.direction)
	occ_dirty = true
	invuln = maxf(invuln, 0.35)
	stats.max_length = maxi(stats.max_length, player.length)
	burst_requested.emit(Vector2(target), Config.MAGENTA, 18, 220.0)
	_collect_at(target)
