class_name TeleportPower
extends PowerUp

const DISTANCE := 6


func can_activate(world: GameWorld) -> bool:
	return world.teleport_target(DISTANCE) != world.player.head


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.teleport_player(DISTANCE)
	world.sfx_requested.emit(&"teleport")
	world.flash_requested.emit(color, 0.22)
