class_name BombPower
extends PowerUp

const RADIUS := 5


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.explode(world.player.head, RADIUS, true)
	world.sfx_requested.emit(&"bomb")
	world.shake_requested.emit(14.0)
	world.flash_requested.emit(Config.ORANGE, 0.3)
