class_name ShieldPower
extends PowerUp

## Hits left before the shield breaks (2 at MASTER level).
var charges := 1


func can_activate(world: GameWorld) -> bool:
	return not world.shield_up


func activate(world: GameWorld) -> void:
	super.activate(world)
	charges = SkillMastery.shield_charges(mastery)
	world.stats.shield_used = true
	world.sfx_requested.emit(&"powerup")


func apply_modifiers(world: GameWorld) -> void:
	world.shield_up = true


func consume() -> void:
	charges -= 1
	if charges <= 0:
		remaining = 0.0
