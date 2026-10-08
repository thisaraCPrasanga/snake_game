class_name EnergyStormShift
extends Shift
## Orbs rain down quickly, but lightning strikes the arena.

var _strike_timer := 1.0


func shift_id() -> StringName:
	return &"energy_storm"


func on_start(world: GameWorld) -> void:
	super.on_start(world)
	_strike_timer = 1.2
	world.flash_requested.emit(color, 0.25)


func on_update(world: GameWorld, dt: float) -> void:
	_strike_timer -= dt * world.env_time_scale
	if _strike_timer > 0.0 or duration - elapsed < 1.0:
		return
	_strike_timer = clampf(1.15 - world.difficulty.level * 0.04, 0.6, 1.15)
	var cell := world.random_free_cell(3)
	if cell.x >= 0:
		world.add_hazard(cell, Hazard.Kind.STORM, 0.9, 0.35)


func apply_modifiers(world: GameWorld) -> void:
	world.orb_rate_mult *= 4.0


func draw_effect(canvas: CanvasItem, _world: GameWorld, time: float) -> void:
	var a := intensity()
	var size := Config.ARENA_SIZE
	var flicker := 0.5 + 0.5 * sin(time * 17.0) * sin(time * 5.3)
	canvas.draw_rect(Rect2(0, 0, size.x, size.y), Color(color, 0.035 * a * flicker))
	for i in 14:
		var lane := fposmod(i * 0.618034, 1.0)
		var progress := fposmod(time * 0.9 + i * 0.137, 1.0)
		var pos := Vector2(lane * size.x, progress * size.y)
		canvas.draw_line(pos, pos + Vector2(-5, 18), Color(color, 0.4 * a), 2.0)
