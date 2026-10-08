class_name EnemyManager
extends RefCounted
## Spawns enemies according to difficulty and updates them.

const START_TIME := 28.0

var world: GameWorld
var enabled := false
var cap_bonus := 0
var _spawn_timer := 6.0


func setup(game_world: GameWorld, is_enabled: bool) -> void:
	world = game_world
	enabled = is_enabled


func update(dt: float) -> void:
	for enemy in world.enemies.duplicate():
		if enemy.alive:
			enemy.update(world, dt)
	if not enabled or world.boss_active_blocking() or world.time < START_TIME or not world.alive:
		return
	_spawn_timer -= dt * world.enemy_activity
	if _spawn_timer <= 0.0:
		_spawn_timer = world.difficulty.enemy_spawn_interval() * world.rng.randf_range(0.8, 1.2)
		if world.enemies.size() < world.difficulty.enemy_cap() + cap_bonus + world.enemy_cap_extra:
			spawn_random()


func spawn_random() -> Enemy:
	var id := _pick_id()
	if id == &"":
		return null
	return spawn(id, world.random_free_cell(8))


func spawn(id: StringName, cell: Vector2i) -> Enemy:
	if cell.x < 0:
		return null
	var enemy: Enemy
	match id:
		&"hunter": enemy = Hunter.new()
		&"virus": enemy = Virus.new()
		&"collector": enemy = Collector.new()
		&"shadow": enemy = ShadowSnake.new()
		_:
			push_error("Unknown enemy '%s'" % id)
			return null
	enemy.init_at(cell, GameData.by_id("enemies", id), world)
	world.enemies.append(enemy)
	return enemy


func _pick_id() -> StringName:
	var allowed: Array = world.world_def.get("enemies", [])
	var total := 0.0
	var entries: Array = []
	for def: Dictionary in GameData.table("enemies"):
		if not (def["id"] in allowed) or float(def["min_diff"]) > world.difficulty.level:
			continue
		var weight := float(def["weight"])
		total += weight
		entries.append([StringName(def["id"]), weight])
	if entries.is_empty():
		return &""
	var roll := world.rng.randf() * total
	for entry: Array in entries:
		roll -= float(entry[1])
		if roll <= 0.0:
			return entry[0]
	return entries[0][0]
