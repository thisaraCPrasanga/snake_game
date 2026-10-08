class_name DarknessShift
extends Shift
## Only the area around the snake's head is visible (rendered by the darkness shader).

const VISION_CELLS := 5.6
const FADE := 0.9


func shift_id() -> StringName:
	return &"darkness"


func apply_modifiers(world: GameWorld) -> void:
	var fade := minf(elapsed / FADE, (duration - elapsed) / FADE)
	world.vision_radius = lerpf(40.0, VISION_CELLS, clampf(fade, 0.0, 1.0))
