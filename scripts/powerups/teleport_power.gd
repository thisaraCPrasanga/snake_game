class_name TeleportPower
extends PowerUp


func can_activate(world: GameWorld) -> bool:
	return world.teleport_target(SkillMastery.teleport_distance(mastery)) != world.player.head


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.teleport_player(SkillMastery.teleport_distance(mastery))
	world.invuln = maxf(world.invuln, SkillMastery.teleport_grace(mastery))
	world.sfx_requested.emit(&"teleport")
	world.flash_requested.emit(color, 0.22)
