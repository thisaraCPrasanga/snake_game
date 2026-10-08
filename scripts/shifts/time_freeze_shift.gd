class_name TimeFreezeShift
extends Shift
## Enemies and environmental hazards stop. Frozen enemies shatter on touch for double reward.


func shift_id() -> StringName:
	return &"time_freeze"


func on_start(world: GameWorld) -> void:
	super.on_start(world)
	world.flash_requested.emit(color, 0.35)


func apply_modifiers(world: GameWorld) -> void:
	world.enemy_time_scale = 0.0
	world.env_time_scale = 0.0


func draw_effect(canvas: CanvasItem, _world: GameWorld, time: float) -> void:
	var a := intensity()
	var size := Config.ARENA_SIZE
	var frost := Color(color, 0.16 * a)
	var depth := 34.0
	canvas.draw_rect(Rect2(0, 0, size.x, depth), frost)
	canvas.draw_rect(Rect2(0, size.y - depth, size.x, depth), frost)
	canvas.draw_rect(Rect2(0, 0, depth, size.y), frost)
	canvas.draw_rect(Rect2(size.x - depth, 0, depth, size.y), frost)
	for i in 18:
		var lane := fposmod(i * 0.618034, 1.0)
		var progress := fposmod(time * 0.08 + i * 0.211, 1.0)
		var pos := Vector2(lane * size.x + sin(time + i) * 8.0, progress * size.y)
		canvas.draw_circle(pos, 2.0 + (i % 3), Color(1, 1, 1, 0.45 * a))
