class_name FreezePower
extends PowerUp


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.sfx_requested.emit(&"freeze")
	world.flash_requested.emit(Config.ICE, 0.2)


func apply_modifiers(world: GameWorld) -> void:
	var scale_amount := maxf(0.1, 0.25 - SkillMastery.freeze_slow(mastery)) if strength >= 1.0 else strength
	world.enemy_time_scale = minf(world.enemy_time_scale, scale_amount)
	world.env_time_scale = minf(world.env_time_scale, scale_amount + 0.1)
