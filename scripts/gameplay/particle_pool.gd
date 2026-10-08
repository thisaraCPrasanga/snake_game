class_name ParticlePool
extends RefCounted
## Fixed-size particle pool drawn directly onto a CanvasItem. No node churn.

var capacity: int
var count := 0
var _pos: PackedVector2Array
var _vel: PackedVector2Array
var _life: PackedFloat32Array
var _max_life: PackedFloat32Array
var _size: PackedFloat32Array
var _color: PackedColorArray
var _drag: PackedFloat32Array
var _cursor := 0


func _init(max_particles: int = 300) -> void:
	capacity = max_particles
	_pos.resize(capacity)
	_vel.resize(capacity)
	_life.resize(capacity)
	_max_life.resize(capacity)
	_size.resize(capacity)
	_color.resize(capacity)
	_drag.resize(capacity)


func emit(pos: Vector2, vel: Vector2, life: float, size: float, color: Color, drag: float = 2.0) -> void:
	var i := _cursor
	_cursor = (_cursor + 1) % capacity
	_pos[i] = pos
	_vel[i] = vel
	_life[i] = life
	_max_life[i] = life
	_size[i] = size
	_color[i] = color
	_drag[i] = drag


func burst(pos: Vector2, color: Color, amount: int, speed: float, life: float = 0.6, size: float = 4.0) -> void:
	for i in amount:
		var angle := randf() * TAU
		var velocity := Vector2.from_angle(angle) * speed * randf_range(0.35, 1.0)
		emit(pos, velocity, life * randf_range(0.6, 1.0), size * randf_range(0.6, 1.2), color)


func update(dt: float) -> void:
	count = 0
	for i in capacity:
		if _life[i] <= 0.0:
			continue
		_life[i] -= dt
		if _life[i] <= 0.0:
			continue
		_pos[i] += _vel[i] * dt
		_vel[i] *= maxf(0.0, 1.0 - _drag[i] * dt)
		count += 1


func draw(canvas: CanvasItem) -> void:
	for i in capacity:
		var life := _life[i]
		if life <= 0.0:
			continue
		var t := life / _max_life[i]
		var color := _color[i]
		color.a *= t
		var size := _size[i] * (0.4 + 0.6 * t)
		canvas.draw_rect(Rect2(_pos[i] - Vector2(size, size) * 0.5, Vector2(size, size)), color)


func clear() -> void:
	_life.fill(0.0)
	count = 0
