class_name DashPower
extends PowerUp


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.sfx_requested.emit(&"dash")
	world.flash_requested.emit(color, 0.18)


func apply_modifiers(world: GameWorld) -> void:
	world.speed_mult *= SkillMastery.dash_speed(mastery)
	world.ramming = true
