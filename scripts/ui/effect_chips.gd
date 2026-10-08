class_name EffectChips
extends Control
## Small row showing active power-ups and their remaining time.

var world: GameWorld
var _font: Font = DS.display_font()


func _init() -> void:
	custom_minimum_size = Vector2(0, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if world != null:
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var x := 0.0
	if world.override_bonus_time > 0.0:
		var rect := Rect2(x, 2, 128, 30)
		draw_rect(rect, Color(DS.SUCCESS, 0.14))
		draw_rect(rect, Color(DS.SUCCESS, 0.8), false, 2.0)
		UIIcons.draw(self, &"bolt", rect.position + Vector2(16, 15), 20.0, DS.SUCCESS)
		draw_rect(Rect2(rect.position + Vector2(32, 20), Vector2(90.0 * clampf(world.override_bonus_time / float(AdConfig.reward("shift_override_bonus_seconds", 20.0)), 0.0, 1.0), 5)), DS.SUCCESS)
		draw_string(_font, rect.position + Vector2(32, 15), "+10% ENERGY", HORIZONTAL_ALIGNMENT_LEFT, 92, 12, Config.TEXT)
		x += rect.size.x + 8.0
	for power in world.abilities.active:
		if power.duration <= 0.0:
			continue
		var rect := Rect2(x, 2, 100, 30)
		draw_rect(rect, Color(power.color, 0.14))
		draw_rect(rect, Color(power.color, 0.8), false, 2.0)
		Icons.draw_powerup(self, power.id, rect.position + Vector2(16, 15), 20.0, power.color)
		var fraction := clampf(power.remaining / maxf(0.01, power.duration), 0.0, 1.0)
		draw_rect(Rect2(rect.position + Vector2(32, 20), Vector2(62.0 * fraction, 5)), power.color)
		draw_string(_font, rect.position + Vector2(32, 15), power.display_name, HORIZONTAL_ALIGNMENT_LEFT, 64, 12, Config.TEXT)
		x += rect.size.x + 8.0
