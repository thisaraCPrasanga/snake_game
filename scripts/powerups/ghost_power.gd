class_name GhostPower
extends PowerUp


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.sfx_requested.emit(&"ghost")


func apply_modifiers(world: GameWorld) -> void:
	world.ghost = true


func deactivate(world: GameWorld) -> void:
	# Leaving the ghost state inside a wall or body would be unfair; grant a short grace window.
	world.invuln = maxf(world.invuln, SkillMastery.ghost_grace(mastery))
