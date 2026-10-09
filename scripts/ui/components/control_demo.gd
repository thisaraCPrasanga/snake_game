class_name ControlDemo
extends Control
## Tiny looping animation that shows how a steering style works: a finger swiping, arrow buttons being tapped, or both.

enum Kind { SWIPE, BUTTONS, BOTH }

const CYCLE := 2.0

var kind := Kind.SWIPE
var color := DS.SECONDARY
## Only the chosen style animates, the others rest on a still frame.
var active := false:
	set(v):
		active = v
		queue_redraw()

var _time := 0.0


func _init(control_kind: Kind = Kind.SWIPE, accent: Color = DS.SECONDARY) -> void:
	kind = control_kind
	color = accent
	custom_minimum_size = Vector2(0, 84)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _process(delta: float) -> void:
	if active and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var tint := color if active else Color(color, 0.5)
	var c := size * 0.5
	var unit := minf(size.x, size.y)
	match kind:
		Kind.SWIPE:
			_draw_swipe(c, unit * 1.0, tint)
		Kind.BUTTONS:
			_draw_dpad(c, unit * 0.42, tint)
		Kind.BOTH:
			_draw_swipe(c + Vector2(-size.x * 0.17, 0), unit * 0.7, tint)
			_draw_dpad(c + Vector2(size.x * 0.2, 0), unit * 0.3, tint)


## A finger drags up and then right, leaving a fading trail and an arrow, like a real turn.
func _draw_swipe(center: Vector2, extent: float, tint: Color) -> void:
	var a := center + Vector2(-0.30, 0.34) * extent
	var b := center + Vector2(-0.30, -0.30) * extent
	var d := center + Vector2(0.34, -0.30) * extent
	draw_polyline(PackedVector2Array([a, b, d]), Color(tint, 0.22), maxf(2.0, extent * 0.05), true)
	var t := 0.62
	if active:
		t = clampf(fposmod(_time, CYCLE) / (CYCLE * 0.75), 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
	var leg1 := (b - a).length()
	var leg2 := (d - b).length()
	var travelled := t * (leg1 + leg2)
	var tip := _point_on(a, b, d, travelled)
	# trail
	var trail := PackedVector2Array()
	for i in 9:
		trail.append(_point_on(a, b, d, maxf(0.0, travelled - i * extent * 0.05)))
	for i in range(trail.size() - 1):
		var fade := 1.0 - float(i) / trail.size()
		draw_line(trail[i], trail[i + 1], Color(tint, 0.75 * fade), maxf(3.0, extent * 0.10 * fade), true)
	# fingertip with a soft touch ring
	var radius := extent * 0.13
	draw_circle(tip, radius * 1.7, Color(tint, 0.18))
	draw_circle(tip, radius, Color(tint.lerp(Color.WHITE, 0.55), 0.95))
	draw_arc(tip, radius * 1.45, 0.0, TAU, 20, Color(tint, 0.8), maxf(1.5, extent * 0.025), true)
	# arrow head where the swipe ends
	if t > 0.97 or not active:
		var head := PackedVector2Array([d + Vector2(0.10, 0) * extent, d + Vector2(-0.04, -0.09) * extent, d + Vector2(-0.04, 0.09) * extent])
		draw_colored_polygon(head, Color(tint, 0.9))


func _point_on(a: Vector2, b: Vector2, d: Vector2, distance: float) -> Vector2:
	var leg1 := (b - a).length()
	if distance <= leg1:
		return a.lerp(b, distance / maxf(0.001, leg1))
	return b.lerp(d, clampf((distance - leg1) / maxf(0.001, (d - b).length()), 0.0, 1.0))


## Same look as the in-game D-pad: a ring with four arrows; the one being "tapped" lights up in turn.
func _draw_dpad(center: Vector2, radius: float, tint: Color) -> void:
	draw_circle(center, radius, Color(0.04, 0.05, 0.14, 0.55))
	draw_arc(center, radius, 0.0, TAU, 40, Color(tint, 0.6), maxf(2.0, radius * 0.06), true)
	var lit := int(_time * 1.6) % 4 if active else -1
	var dirs: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for i in 4:
		var d := dirs[i]
		var tip := center + d * radius * 0.82
		var base := center + d * radius * 0.30
		var side := d.orthogonal() * radius * 0.30
		var on := i == lit
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(Color.WHITE if on else tint, 0.95 if on else 0.7))
