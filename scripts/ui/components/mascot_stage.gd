class_name MascotStage
extends Control
## The mascot standing on a soft round "stage": layered pastel discs, a floor shadow and a few twinkling stars.

var mascot: Mascot
var _time := 0.0


func _init(stage_height: float = 220.0) -> void:
	custom_minimum_size = Vector2(0, stage_height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mascot = Mascot.new(Vector2(320, 200))
	mascot.set_anchors_preset(Control.PRESET_CENTER)
	mascot.offset_left = -160
	mascot.offset_right = 160
	mascot.offset_top = -100
	mascot.offset_bottom = 100
	add_child(mascot)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	var breathe := 1.0 + 0.015 * sin(_time * 1.6)
	# layered discs behind the mascot
	draw_circle(center, 132.0 * breathe, Color(DS.PRIMARY, 0.07))
	draw_circle(center, 104.0 * breathe, Color(DS.PRIMARY, 0.09))
	draw_circle(center, 76.0 * breathe, Color(DS.ACCENT, 0.07))
	# the floor the mascot stands on
	draw_set_transform(center + Vector2(0, 92), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 150.0, Color(DS.INK, 0.35))
	draw_circle(Vector2.ZERO, 112.0, Color(DS.SURFACE, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# a few twinkling stars and bubbles around
	var spots := [Vector2(-190, -70), Vector2(200, -40), Vector2(-150, 70), Vector2(170, 80), Vector2(-60, -118), Vector2(90, -112)]
	var colors: Array[Color] = [DS.GOLD, DS.ACCENT, DS.PRIMARY]
	for i in spots.size():
		var pulse := 0.5 + 0.5 * sin(_time * 1.8 + i * 1.3)
		var at: Vector2 = center + spots[i] + Vector2(0, sin(_time * 0.9 + i) * 5.0)
		if i % 2 == 0:
			Gfx.star(self, at, 8.0 + 6.0 * pulse, 3.0, 4, _time * 0.4 + i, Color(colors[i % 3], 0.55 + 0.35 * pulse))
		else:
			draw_circle(at, 5.0 + 3.0 * pulse, Color(colors[i % 3], 0.35 + 0.25 * pulse))
