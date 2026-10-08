class_name BombPower
extends PowerUp


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.explode(world.player.head, SkillMastery.blast_radius(id, mastery), true)
	world.add_energy(SkillMastery.energy_refund(id, mastery))
	world.sfx_requested.emit(&"bomb")
	world.shake_requested.emit(14.0)
	world.flash_requested.emit(Config.ORANGE, 0.3)
