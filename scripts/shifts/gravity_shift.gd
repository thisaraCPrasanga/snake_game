class_name GravityShift
extends Shift
## Orbs fall toward a pull direction; the snake is faster with the pull and slower against it.

const FALL_INTERVAL := 0.3
const TURN_INTERVAL := 6.0

var gravity_dir := Vector2i.DOWN
var _fall_timer := 0.0
var _turn_timer := TURN_INTERVAL


func shift_id() -> StringName:
	return &"gravity"


func on_start(world: GameWorld) -> void:
	super.on_start(world)
	gravity_dir = Config.DIRS[world.rng.randi() % 4]
	_turn_timer = TURN_INTERVAL
	_fall_timer = 0.0


func on_update(world: GameWorld, dt: float) -> void:
	_turn_timer -= dt
	if _turn_timer <= 0.0 and duration - elapsed > 3.0:
		_turn_timer = TURN_INTERVAL
		var options: Array[Vector2i] = []
		for dir in Config.DIRS:
			if dir != gravity_dir:
				options.append(dir)
		gravity_dir = options[world.rng.randi() % options.size()]
		world.sfx_requested.emit(&"shift_warning")
	_fall_timer -= dt * world.env_time_scale
	if _fall_timer <= 0.0:
		_fall_timer = FALL_INTERVAL
		world.drift_pickups(gravity_dir)


func apply_modifiers(world: GameWorld) -> void:
	world.gravity_dir = gravity_dir


func on_end(world: GameWorld) -> void:
	world.gravity_dir = Vector2i.ZERO


func draw_effect(canvas: CanvasItem, _world: GameWorld, time: float) -> void:
	var a := intensity()
	var g := Vector2(gravity_dir)
	var size := Config.ARENA_SIZE
	var lane_axis := Vector2(absf(g.y), absf(g.x))
	var flow_axis := g.abs()
	for i in 16:
		var lane := fposmod(i * 0.618034, 1.0)
		var progress := fposmod(time * 0.45 + i * 0.173, 1.0)
		if g.x + g.y < 0.0:
			progress = 1.0 - progress
		var pos := lane_axis * lane * size + flow_axis * progress * size
		var side := g.orthogonal() * 9.0
		var tip := pos + g * 10.0
		canvas.draw_polyline(PackedVector2Array([tip - g * 12.0 + side, tip, tip - g * 12.0 - side]), Color(color, 0.4 * a), 3.0)
	var edge := Color(color, 0.22 * a)
	var thickness := 10.0
	if gravity_dir == Vector2i.DOWN:
		canvas.draw_rect(Rect2(0, size.y - thickness, size.x, thickness), edge)
	elif gravity_dir == Vector2i.UP:
		canvas.draw_rect(Rect2(0, 0, size.x, thickness), edge)
	elif gravity_dir == Vector2i.LEFT:
		canvas.draw_rect(Rect2(0, 0, thickness, size.y), edge)
	else:
		canvas.draw_rect(Rect2(size.x - thickness, 0, thickness, size.y), edge)
