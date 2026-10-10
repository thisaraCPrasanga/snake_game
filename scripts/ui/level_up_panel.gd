class_name LevelUpPanel
extends Control
## "LEVEL UP!" celebration: a cheering mascot, the level badge counting up, the bonus coins and anything new that
## just became available. Call LevelUpPanel.play(parent, old_level, new_level).

signal closed

var _old_level := 1
var _new_level := 2
var _card: PanelContainer
var _badge: LevelBadge
var _button: Button


static func play(parent: Control, old_level: int, new_level: int) -> LevelUpPanel:
	var panel := LevelUpPanel.new()
	panel.z_index = 320
	panel._old_level = old_level
	panel._new_level = new_level
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	panel._build()
	return panel


## Bonus coins paid for reaching levels old+1 .. new (matches Progression.add_xp).
static func bonus_coins(old_level: int, new_level: int) -> int:
	var total := 0
	for level in range(old_level + 1, new_level + 1):
		total += 25 * level
	return total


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
	_card.custom_minimum_size = Vector2(minf(620.0, size.x - 40.0), 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	_card.add_child(box)

	var mascot := Mascot.new(Vector2(260, 136))
	mascot.compact = true
	mascot.interactive = false
	mascot.set_mood(Mascot.Mood.CHEER)
	mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mascot)
	var title := UIKit.title("LEVEL UP!", 64, DS.ACCENT)
	box.add_child(title)
	UIFx.pulse(title, 0.9, 1.6)

	_badge = LevelBadge.new(190.0)
	_badge.color = DS.GOLD
	_badge.level = _old_level
	_badge.progress = 1.0
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_badge)

	var rewards := HBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(rewards)
	rewards.add_child(Chip.new("+%d BONUS COINS" % bonus_coins(_old_level, _new_level), DS.GOLD, &"coin"))

	var unlocks := Progression.unlocks_between(_old_level, _new_level)
	if not unlocks.is_empty():
		box.add_child(UIKit.label("JUST UNLOCKED", DS.FONT_TINY + 3, DS.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		for unlock: Dictionary in unlocks:
			var line := HBoxContainer.new()
			line.alignment = BoxContainer.ALIGNMENT_CENTER
			line.add_theme_constant_override("separation", DS.SPACE_SM)
			line.add_child(IconRect.new(&"star", DS.GOLD, 30.0))
			line.add_child(UIKit.title("%s: %s" % [unlock["kind"], unlock["name"]], DS.FONT_BODY, DS.TEXT))
			box.add_child(line)
	box.add_child(UIKit.spacer(6))
	_button = UIKit.primary_button("AWESOME!", DS.ACCENT, &"star")
	_button.pressed.connect(_close)
	box.add_child(_button)

	UIFx.pop_in(_card, 0.8, DS.TIME_SLOW)
	Audio.play(&"powerup")
	UIKit.vibrate(40)
	# The badge ring fills, then the number flips to the new level with a burst of confetti.
	var tween := create_tween()
	tween.tween_interval(0.7)
	tween.tween_callback(func() -> void:
		_badge.level = _new_level
		_badge.progress = 0.0
		Audio.play(&"victory")
		_confetti())
	tween.tween_method(func(value: float) -> void: _badge.progress = value, 0.0, Progression.level_progress(), 0.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	for i in 4:
		UIFx.after(self, 0.3 + i * 0.45, func() -> void: _confetti())


func _confetti() -> void:
	var colors: Array[Color] = [DS.GOLD, DS.ACCENT, DS.PRIMARY]
	for i in 3:
		var at := Vector2(size.x * randf_range(0.2, 0.8), size.y * randf_range(0.22, 0.5))
		BurstFx.play(self, at, colors[(i + randi()) % 3], 26)


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(func() -> void:
		closed.emit()
		queue_free())
