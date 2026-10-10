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
	mascot.pivot_offset = Vector2(160, 100)
	mascot.scale = Vector2(1.22, 1.22)
	add_child(mascot)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	# soft sun glow behind the mascot
	for ring in 5:
		draw_circle(center + Vector2(0, -10), 210.0 - ring * 34.0, Color(1, 1, 1, 0.045))
	# a round grassy mound the mascot sits on, with a shadow under it
	var mound := center + Vector2(0, 92)
	draw_set_transform(mound + Vector2(0, 10), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, 168.0, Color(0.1, 0.35, 0.15, 0.28))
	draw_set_transform(mound, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 158.0, Color("#3fae35"))
	draw_circle(Vector2(0, -6), 150.0, Color("#6fdc4c"))
	draw_circle(Vector2(0, -12), 138.0, Color("#86e85f"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# twinkling sparkles around
	var spots := [Vector2(-170, -96), Vector2(172, -50), Vector2(-130, 40), Vector2(150, 70), Vector2(-40, -138), Vector2(104, -118)]
	for i in spots.size():
		var pulse := 0.5 + 0.5 * sin(_time * 1.8 + i * 1.3)
		var at: Vector2 = center + spots[i] + Vector2(0, sin(_time * 0.9 + i) * 5.0)
		Gfx.star(self, at, 9.0 + 6.0 * pulse, 2.6, 4, _time * 0.3 + i, Color(1, 1, 1, 0.55 + 0.4 * pulse))
