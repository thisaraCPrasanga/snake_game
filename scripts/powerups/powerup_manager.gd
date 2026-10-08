class_name PowerUpManager
extends RefCounted
## Spawns power-up pickups on the arena and resolves collection.

class Item extends RefCounted:
	var cell: Vector2i
	var id: StringName
	var ttl: float
	var age := 0.0

	func _init(at: Vector2i, power_id: StringName, lifetime: float) -> void:
		cell = at
		id = power_id
		ttl = lifetime

const FIRST_SPAWN := 12.0
const ITEM_LIFETIME := 16.0

var world: GameWorld
var items: Array[Item] = []
var enabled := true
var boosts: Dictionary = {}
var _timer := FIRST_SPAWN


func setup(game_world: GameWorld, is_enabled: bool) -> void:
	world = game_world
	enabled = is_enabled


func update(dt: float) -> void:
	for i in range(items.size() - 1, -1, -1):
		items[i].age += dt
		items[i].ttl -= dt
		if items[i].ttl <= 0.0:
			items.remove_at(i)
	if not enabled:
		return
	_timer -= dt
	if _timer <= 0.0:
		_timer = world.rng.randf_range(13.0, 20.0)
		var limit := 2 if world.orb_rate_mult > 1.5 else 1
		if items.size() < limit:
			_spawn()


func spawn_at(cell: Vector2i, id: StringName) -> void:
	items.append(Item.new(cell, id, ITEM_LIFETIME))


func take_at(cell: Vector2i) -> Item:
	for i in items.size():
		if items[i].cell == cell:
			return items.pop_at(i)
	return null


func clear() -> void:
	items.clear()


func _spawn() -> void:
	var cell := world.random_free_cell(5)
	if cell.x < 0:
		return
	spawn_at(cell, PowerUpRegistry.random_id(world.rng, boosts))
