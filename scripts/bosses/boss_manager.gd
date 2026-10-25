class_name BossManager
extends RefCounted
## Decides when bosses appear (per game mode) and keeps charge orbs available during a fight.

var world: GameWorld
var kind := "none"
var total := 0
var spawned := 0
var defeated := 0
var _next_time := 0.0
var _interval := 150.0
var _rest := 3.0
var _charge_timer := 1.0


func setup(game_world: GameWorld, mode: Dictionary) -> void:
	world = game_world
	kind = str(mode.get("boss", "none"))
	_interval = float(mode.get("boss_interval", 150.0))
	_next_time = _interval
	total = int(mode.get("boss_count", 0))


func update(dt: float) -> void:
	if not world.alive:
		return
	if world.boss != null:
		_update_charge_orbs(dt)
		return
	match kind:
		"periodic":
			if world.time >= _next_time:
				spawn_boss()
		"rush":
			if spawned < total:
				_rest -= dt
				if _rest <= 0.0:
					spawn_boss()


func spawn_boss() -> void:
	var cell := _far_cell()
	var boss := GiantBoss.new()
	boss.init_boss(cell, GameData.by_id("bosses", "giant"), world, spawned + 1)
	spawned += 1
	world.begin_boss_fight(boss)
	_charge_timer = float(boss.tune("charge_first", 2.5))


func on_defeated() -> void:
	defeated += 1
	_next_time = world.time + _interval
	_rest = 5.0


func is_finished() -> bool:
	return kind == "rush" and defeated >= total


func _update_charge_orbs(dt: float) -> void:
	var boss := world.boss
	if boss.spawn_delay > 0.0:
		return
	var present := 0
	for orb in world.orbs:
		if orb.kind == &"charge":
			present += 1
	var wanted := 1 if world.charges > 0 else (2 if boss.phase > 0 else 1)
	if present < wanted and world.charges < Config.MAX_CHARGES:
		_charge_timer -= dt
		if _charge_timer <= 0.0:
			_charge_timer = float(boss.tune("charge_every", 2.0))
			world.spawn_orb(&"charge")


## The open 2x2 spot farthest from the player.
func _far_cell() -> Vector2i:
	var best := world.map.start_head
	var best_distance := -1
	for y in range(0, Config.ROWS - 1):
		for x in range(0, Config.COLS - 1):
			var cell := Vector2i(x, y)
			if not world.map.is_area_floor(cell, 2):
				continue
			var distance := Config.manhattan(cell, world.player.head)
			if distance > best_distance:
				best_distance = distance
				best = cell
	return best
