class_name BossGuidePanel
extends Control
## "How to beat the big snake": four pictures with four short lines. Shown once before the first boss fight, and again
## from the pause menu while a boss is on screen. Every line is the real rule (see GameWorld._player_strikes_boss):
## a gold dot gives one charge, bumping the boss with a charge takes one hit point, no charge means you get hurt.

signal dismissed

var _color := Color("#ff7ad9")
var _max_hp := 8
var _card: PanelContainer
var _closing := false


static func open(parent: Control, boss_color: Color = Color("#ff7ad9"), max_hp: int = 8) -> BossGuidePanel:
	var panel := BossGuidePanel.new()
	panel.add_to_group("boss_guide")
	panel.z_index = 310
	panel._color = boss_color
	panel._max_hp = max_hp
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	panel._build()
	return panel


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = DS.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	SafeArea.fit_overlay(center)
	_card = UIKit.panel(DS.ACCENT, DS.PANEL, true)
	_card.custom_minimum_size = Vector2(minf(660.0, size.x - 32.0), 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	_card.add_child(box)

	var title := UIKit.title("BIG SNAKE TIME!", 50, DS.ACCENT)
	box.add_child(title)
	box.add_child(UIKit.label("Here is how to win:", DS.FONT_BODY, DS.TEXT))
	box.add_child(UIKit.spacer(2))
	box.add_child(_step("charge", "1. Eat a gold dot", "It charges you up."))
	box.add_child(_step("bump", "2. Bump the big snake", "Use your head. It only works when you are charged!"))
	box.add_child(_step("bar", "3. Empty its health bar", "Every bump takes away 1 bar."))
	box.add_child(_step("danger", "4. Dodge red things", "Mines and lasers hurt. Stay away!"))
	box.add_child(UIKit.spacer(4))
	var button := UIKit.primary_button("GOT IT!", DS.SUCCESS, &"check")
	button.pressed.connect(dismiss)
	box.add_child(button)
	UIFx.pop_in(_card, 0.9, DS.TIME_SLOW)
	Audio.play(&"powerup", 1.0, -8.0)
	button.grab_focus.call_deferred()


func _step(kind: String, heading: String, detail: String) -> Control:
	var inset := UIKit.inset(DS.RADIUS_MD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	inset.add_child(row)
	row.add_child(Picture.new(kind, _color, _max_hp))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var head := UIKit.label(heading, 28, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	texts.add_child(head)
	var body := UIKit.label(detail, 21, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(body)
	return inset


## Closes the guide (the button, the Android back button and the pause key all end up here).
func dismiss() -> void:
	if _closing:
		return
	_closing = true
	Audio.play(&"click")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.tween_callback(func() -> void:
		dismissed.emit()
		queue_free())


## One small animated picture, drawn with the same helpers as the arena so it looks exactly like the real thing.
class Picture extends Control:
	var kind := ""
	var color := Color.WHITE
	var hit_points := 8
	var _time := 0.0

	func _init(picture_kind: String, tint: Color, max_hp: int) -> void:
		kind = picture_kind
		color = tint
		hit_points = clampi(max_hp, 3, 12)
		custom_minimum_size = Vector2(150, 84)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		match kind:
			"charge":
				Gfx.charge_orb(self, c, 21.0 + sin(_time * 5.0) * 1.2, Color("#ffd75e"), _time, false)
			"bump":
				var player := PackedVector2Array([Vector2(12.0, c.y), Vector2(30.0, c.y)])
				Gfx.snake_figure(self, player, Color("#55e6ff"), 18.0, Vector2.RIGHT, _time)
				for i in 3:
					draw_circle(Vector2(30.0, c.y) + Vector2.from_angle(_time * 4.0 + i * TAU / 3.0) * 17.0, 3.2, Color("#ffd75e"))
				var boss := PackedVector2Array([Vector2(90.0, c.y), Vector2(122.0, c.y)])
				Gfx.snake_figure(self, boss, color, 28.0, Vector2.LEFT, _time, true, true)
				Gfx.sparkle(self, Vector2(59.0, c.y - 18.0), 7.0 + 2.0 * sin(_time * 9.0), Color("#ffe27a"), _time * 2.0)
			"bar":
				var left := 10.0
				var gap := 3.0
				var width := (size.x - 20.0 - gap * (hit_points - 1)) / hit_points
				var full := hit_points - (int(_time * 1.6) % (hit_points + 1))
				for i in hit_points:
					var cell := Rect2(left + i * (width + gap), c.y - 9.0, width, 18.0)
					if i < full:
						draw_rect(cell.grow(1.5), Color(0.2, 0.1, 0.25, 0.85))
						draw_rect(cell, color)
						draw_rect(Rect2(cell.position, Vector2(cell.size.x, 5.0)), Color(1, 1, 1, 0.35))
					else:
						draw_rect(cell, Color(0.2, 0.1, 0.25, 0.14))
						draw_rect(cell, Color(0.2, 0.1, 0.25, 0.5), false, 1.5)
				UIIcons.draw(self, &"trophy", Vector2(size.x - 20.0, c.y - 26.0), 24.0, DS.GOLD)
			"danger":
				Gfx.mine(self, Vector2(28.0, c.y + 4.0), 14.0, _time)
				draw_rect(Rect2(66.0, c.y - 2.0, 78.0, 14.0), Gfx.DANGER_OUTLINE)
				draw_rect(Rect2(68.0, c.y, 74.0, 10.0), Gfx.DANGER_RED)
				draw_rect(Rect2(68.0, c.y + 3.0, 74.0, 4.0), Color.WHITE)
				Gfx.warning_triangle(self, Vector2(105.0, c.y - 20.0), 9.0, 0.85 + 0.15 * sin(_time * 8.0))
