class_name AbilityManager
extends RefCounted
## Owns the player's ability slots, the active effects and the snake's special ability.

signal slots_changed

var world: GameWorld
## The skill inventory: every kind the player owns appears ONCE (in the order it was first collected) with a count, so
## two Dashes are "Dash x2" and any number of different skills fit. The screen shows it in a scrolling bar, but the bar's
## size never limits what can be held.
var stack_ids: Array[StringName] = []
var counts: Dictionary = {}
var active: Array[PowerUp] = []
var special: Dictionary = {}
var special_cooldown := 0.0


func setup(game_world: GameWorld, snake_def: Dictionary) -> void:
	world = game_world
	reset_inventory()
	var special_def: Variant = snake_def.get("special")
	special = special_def if special_def is Dictionary else {}
	special_cooldown = 5.0 if not special.is_empty() else 0.0


## Empties the inventory (a new run starts empty).
func reset_inventory() -> void:
	stack_ids.clear()
	counts.clear()
	slots_changed.emit()


func count_of(id: StringName) -> int:
	return int(counts.get(id, 0))


func has_skill(id: StringName) -> bool:
	return count_of(id) > 0


## Number of different skills held (the number of tiles in the bar).
func kinds() -> int:
	return stack_ids.size()


## Every skill held, with how many: [{"id": &"dash", "count": 2}, ...] in collection order.
func stacks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in stack_ids:
		result.append({"id": id, "count": count_of(id)})
	return result


## Total number of skills held, counting every copy.
func total() -> int:
	var sum := 0
	for id in stack_ids:
		sum += count_of(id)
	return sum


func can_hold(id: StringName) -> bool:
	return id != &"" and count_of(id) < Config.SKILL_STACK_MAX


## Adds one `id` to its stack. False only when that stack is already full (the caller says so on screen).
func grant(id: StringName) -> bool:
	if not can_hold(id):
		return false
	if not counts.has(id):
		stack_ids.append(id)
	counts[id] = count_of(id) + 1
	slots_changed.emit()
	return true


## Uses one `id`: it is only taken from the stack when the power really started (a Teleport with nowhere to go keeps it).
func use(id: StringName) -> bool:
	if not has_skill(id):
		return false
	var power := PowerUpRegistry.create(id)
	if power == null or not _activate(power):
		return false
	_take_one(id)
	return true


## Uses the skill in the n-th tile (keyboard shortcuts and tools).
func use_slot(index: int) -> bool:
	if index < 0 or index >= stack_ids.size():
		return false
	return use(stack_ids[index])


func use_first_slot() -> bool:
	return use_slot(0)


func _take_one(id: StringName) -> void:
	var left := count_of(id) - 1
	if left <= 0:
		counts.erase(id)
		stack_ids.erase(id)
	else:
		counts[id] = left
	slots_changed.emit()


func use_special() -> bool:
	if special.is_empty() or special_cooldown > 0.0:
		return false
	var power := PowerUpRegistry.create(StringName(special["powerup"]), float(special.get("duration", 0.0)))
	if power == null:
		return false
	power.strength = float(special.get("strength", 1.0))
	if not _activate(power):
		return false
	special_cooldown = float(special.get("cooldown", 20.0))
	return true


func special_fraction() -> float:
	if special.is_empty():
		return 0.0
	return 1.0 - clampf(special_cooldown / float(special.get("cooldown", 20.0)), 0.0, 1.0)


func update(dt: float) -> void:
	special_cooldown = maxf(0.0, special_cooldown - dt)
	for i in range(active.size() - 1, -1, -1):
		var power := active[i]
		power.update(world, dt)
		if power.remaining <= 0.0:
			power.deactivate(world)
			active.remove_at(i)
			slots_changed.emit()


func apply_modifiers() -> void:
	for power in active:
		power.apply_modifiers(world)


func active_power(id: StringName) -> PowerUp:
	for power in active:
		if power.id == id:
			return power
	return null


## Starts a power-up right now without using a slot (revive shield, rewards).
func grant_active(id: StringName) -> void:
	var power := PowerUpRegistry.create(id)
	if power == null:
		return
	var existing := active_power(id)
	if existing != null:
		existing.remaining = maxf(existing.remaining, power.duration)
		return
	power.activate(world)
	if not power.is_instant():
		active.append(power)
	slots_changed.emit()


## Ends every running effect (used when a life is lost).
func clear_active() -> void:
	for power in active:
		power.deactivate(world)
	active.clear()
	slots_changed.emit()


func consume_shield() -> bool:
	var shield := active_power(&"shield") as ShieldPower
	if shield == null or shield.remaining <= 0.0:
		return false
	shield.consume()
	return true


func _activate(power: PowerUp) -> bool:
	if not power.can_activate(world):
		return false
	var existing := active_power(power.id)
	if existing != null and power.id != &"shield":
		existing.remaining = maxf(existing.remaining, power.duration)
	else:
		power.activate(world)
		if not power.is_instant():
			active.append(power)
	world.stats.powerups_used += 1
	world.stats.skill_uses[power.id] = int(world.stats.skill_uses.get(power.id, 0)) + 1
	world.ability_used.emit(power.id)
	slots_changed.emit()
	return true
