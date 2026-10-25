class_name GiantBoss
extends Boss
## THE GIANT: drops mines, summons hunters in phase 2 and fires lasers in phase 3.

var _mine_timer := 3.0
var _minion_timer := 6.0
var _laser_timer := 5.0


func take_hit(amount: int) -> bool:
	var before := phase
	var dead := super.take_hit(amount)
	if phase > before:
		_mine_timer = 1.0
		_minion_timer = 3.0
		_laser_timer = 3.5
	return dead


func run_attacks(world: GameWorld, dt: float) -> void:
	if defeated or not world.alive:
		return
	var mines := _interval("mine_interval")
	if mines > 0.0:
		_mine_timer -= dt
		if _mine_timer <= 0.0:
			_mine_timer = mines
			_drop_mines(world)
	var minions := _interval("minion_interval")
	if minions > 0.0:
		_minion_timer -= dt
		if _minion_timer <= 0.0:
			_minion_timer = minions
			_summon_hunters(world)
	var lasers := _interval("laser_interval")
	if lasers > 0.0:
		_laser_timer -= dt
		if _laser_timer <= 0.0:
			_laser_timer = lasers
			_fire_laser(world)


func _interval(key: String) -> float:
	var value := tune_phase(key, [0.0], phase)
	return value * (1.0 - 0.07 * (boss_level - 1)) if value > 0.0 else 0.0


func _drop_mines(world: GameWorld) -> void:
	var count := int(tune("mine_count", 3)) + phase + boss_level
	var warn := float(tune("mine_warn", 1.2))
	var dropped := 0
	for i in count:
		var angle := world.rng.randf() * TAU
		var distance := world.rng.randf_range(3.0, 7.0)
		var cell := head + Vector2i((Vector2.from_angle(angle) * distance).round())
		if Config.in_bounds(cell) and world.cell_is_free(cell) and Config.manhattan(cell, world.player.head) > 2:
			if world.add_hazard(cell, Hazard.Kind.MINE, warn, 7.0) != null:
				dropped += 1
	if dropped > 0:
		world.popup_requested.emit(Vector2(head) + Vector2.ONE, "MINES!", Config.ORANGE)


func _summon_hunters(world: GameWorld) -> void:
	var hunters := 0
	for enemy in world.enemies:
		if enemy is Hunter:
			hunters += 1
	var room := mini(2, int(tune("minion_max", 4)) - hunters)
	for i in room:
		world.enemy_mgr.spawn(&"hunter", world.random_free_cell(6))
	if room > 0:
		world.popup_requested.emit(Vector2(head) + Vector2.ONE, "HUNTERS!", Config.RED)


func _fire_laser(world: GameWorld) -> void:
	var player_head := world.player.head
	var horizontal := world.rng.randf() < 0.5
	var line := (player_head.y if horizontal else player_head.x) + world.rng.randi_range(-1, 1)
	var limit := Config.ROWS if horizontal else Config.COLS
	line = clampi(line, 0, limit - 1)
	var count := Config.COLS if horizontal else Config.ROWS
	for i in count:
		var cell := Vector2i(i, line) if horizontal else Vector2i(line, i)
		if not covers(cell):
			world.add_hazard(cell, Hazard.Kind.LASER, float(tune("laser_warn", 1.5)), 0.55)
	world.popup_requested.emit(Vector2(player_head), "LASER!", Config.RED)
	world.sfx_requested.emit(&"shift_warning")
