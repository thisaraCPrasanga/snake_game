class_name BurstFx
extends Control
## One-shot sparkle burst of little stars and hearts. Frees itself.

const PASTELS: Array[Color] = [Color("#ff7ad9"), Color("#ffe27a"), Color("#55e6ff"), Color("#ffffff"), Color("#62ffa8")]

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _colors := PackedColorArray()
var _kinds := PackedInt32Array()
var _sizes := PackedFloat32Array()
var _age := 0.0
var _life := 0.9


## `color` tints about half of the particles, the rest use candy pastels.
static func play(parent: Control, local_center: Vector2, color: Color, amount: int = 40) -> void:
	var fx := BurstFx.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 20
	parent.add_child(fx)
	for i in amount:
		fx._positions.append(local_center)
		fx._velocities.append(Vector2.from_angle(randf() * TAU) * randf_range(120.0, 520.0))
		fx._colors.append(color.lerp(Color.WHITE, randf() * 0.5) if i % 2 == 0 else PASTELS[randi() % PASTELS.size()])
		fx._kinds.append(randi() % 3)
		fx._sizes.append(randf_range(7.0, 14.0))


func _process(delta: float) -> void:
	_age += delta
	for i in _positions.size():
		_positions[i] += _velocities[i] * delta
		_velocities[i] *= maxf(0.0, 1.0 - 2.4 * delta)
		_velocities[i].y += 260.0 * delta
	if _age >= _life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _age / _life
	for i in _positions.size():
		var color := _colors[i]
		color.a = fade
		var radius := _sizes[i] * (0.4 + fade * 0.6)
		if _kinds[i] == 0:
			_draw_heart(_positions[i], radius, color)
		else:
			Gfx.star(self, _positions[i], radius, radius * 0.38, 4, _age * 4.0 + i, color)


func _draw_heart(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center + Vector2(-radius * 0.45, -radius * 0.2), radius * 0.55, color)
	draw_circle(center + Vector2(radius * 0.45, -radius * 0.2), radius * 0.55, color)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-radius * 0.98, 0.0), center + Vector2(radius * 0.98, 0.0), center + Vector2(0, radius * 1.05)]), color)
