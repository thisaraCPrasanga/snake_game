class_name FlamePower
extends PowerUp
## Fire snake special: burns hazards around the head.

const RADIUS := 4


func activate(world: GameWorld) -> void:
	super.activate(world)
	world.explode(world.player.head, RADIUS, false)
	world.sfx_requested.emit(&"bomb")
	world.shake_requested.emit(8.0)
	world.flash_requested.emit(color, 0.22)
