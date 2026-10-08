class_name AbilityManager
extends RefCounted
## Owns the player's ability slots, the active effects and the snake's special ability.

signal slots_changed

var world: GameWorld
var slots: Array[StringName] = []
var active: Array[PowerUp] = []
var special: Dictionary = {}
var special_cooldown := 0.0


func setup(game_world: GameWorld, snake_def: Dictionary) -> void:
	world = game_world
	slots.clear()
	for i in Config.SLOT_COUNT:
		slots.append(&"")
	var special_def: Variant = snake_def.get("special")
	special = special_def if special_def is Dictionary else {}
	special_cooldown = 5.0 if not special.is_empty() else 0.0


func has_free_slot() -> bool:
	return slots.has(&"")


func grant(id: StringName) -> bool:
	var index := slots.find(&"")
	if index == -1:
		return false
	slots[index] = id
	slots_changed.emit()
	return true


func use_slot(index: int) -> bool:
	if index < 0 or index >= slots.size() or slots[index] == &"":
		return false
	var power := PowerUpRegistry.create(slots[index])
	if power == null or not _activate(power):
		return false
	slots[index] = &""
	slots_changed.emit()
	return true


func use_first_slot() -> bool:
	for i in slots.size():
		if slots[i] != &"":
			return use_slot(i)
	return false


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
