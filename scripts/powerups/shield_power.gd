class_name ShieldPower
extends PowerUp


func can_activate(world: GameWorld) -> bool:
	return not world.shield_up


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.stats.shield_used = true
	world.sfx_requested.emit(&"powerup")


func apply_modifiers(world: GameWorld) -> void:
	world.shield_up = true


func consume() -> void:
	remaining = 0.0
