class_name LivesIndicator
extends Control
## Row of hearts. A lost heart shakes and fades; the last heart pulses.

const HEART := Color("#ff6f91")

var lives := 3
var max_lives := 3
var _lost_shake := 0.0
var _time := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(96, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_lives(current: int, maximum: int) -> void:
	if current < lives:
		_lost_shake = 0.6
	if current != lives or maximum != max_lives:
		lives = current
		max_lives = maximum
		custom_minimum_size.x = maximum * 32.0
		queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_lost_shake = maxf(0.0, _lost_shake - delta)
	if _lost_shake > 0.0 or lives == 1:
		queue_redraw()


func _draw() -> void:
	for i in max_lives:
		var center := Vector2(size.x - (max_lives - i - 0.5) * 32.0, size.y * 0.5)
		if i < lives:
			var pulse := 1.0 + (0.14 * sin(_time * 9.0) if lives == 1 else 0.0)
			UIIcons.draw(self, &"heart", center, 26.0 * pulse, HEART)
			draw_circle(center + Vector2(-5, -5), 2.2, Color(1, 1, 1, 0.55))
		elif i == lives and _lost_shake > 0.0:
			var fade := _lost_shake / 0.6
			UIIcons.draw(self, &"heart", center + Vector2(sin(_time * 60.0) * 4.0 * fade, (1.0 - fade) * 10.0), 26.0 * (0.6 + 0.4 * fade), Color(HEART, fade))
		else:
			UIIcons.draw(self, &"heart", center, 22.0, Color(DS.MUTED, 0.3))
