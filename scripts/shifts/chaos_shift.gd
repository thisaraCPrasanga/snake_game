class_name ChaosShift
extends Shift
## Everything speeds up, extra enemies appear and orbs are worth double.


func shift_id() -> StringName:
	return &"chaos"


func on_start(world: GameWorld) -> void:
	super.on_start(world)
	world.shake_requested.emit(10.0)
	world.flash_requested.emit(color, 0.3)
	if world.enemy_mgr.enabled:
		for i in 2:
			world.enemy_mgr.spawn_random()


func apply_modifiers(world: GameWorld) -> void:
	world.speed_mult *= 1.18
	world.enemy_activity *= 1.6
	world.orb_value_mult *= 2.0
	world.enemy_cap_extra += 2


func draw_effect(canvas: CanvasItem, _world: GameWorld, time: float) -> void:
	var a := intensity()
	var size := Config.ARENA_SIZE
	var step := int(time * 10.0)
	for i in 5:
		var r1 := _hash(step * 7 + i)
		var r2 := _hash(step * 13 + i * 3)
		var tint := color if i % 2 == 0 else Config.CYAN
		canvas.draw_rect(Rect2(0, r1 * size.y, size.x, 3.0 + r2 * 18.0), Color(tint, 0.1 * a))
	var flicker := 0.5 + 0.5 * sin(time * 25.0)
	var edge := Color(color, 0.25 * a * flicker)
	canvas.draw_rect(Rect2(0, 0, size.x, 5), edge)
	canvas.draw_rect(Rect2(0, size.y - 5, size.x, 5), edge)


func _hash(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)
