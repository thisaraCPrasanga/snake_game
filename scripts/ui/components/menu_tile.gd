class_name MenuTile
extends Button
## Square-ish glass tile with an icon above a label and an optional notification badge.

var _badge: Chip
var _icon: IconRect


func _init(label_text: String = "", icon_name: StringName = &"", color: Color = DS.PRIMARY, min_height: float = 150.0) -> void:
	custom_minimum_size = Vector2(0, min_height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("normal", Skins.box(color, Skins.Kind.GLASS, DS.RADIUS_LG))
	for state in ["hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, Skins.box(DS.PRIMARY, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG))
	add_theme_stylebox_override("disabled", Skins.box(color, Skins.Kind.GLASS, DS.RADIUS_LG))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var badge := PanelContainer.new()
	var disc := StyleBoxFlat.new()
	disc.bg_color = Color(color, 0.18)
	disc.set_corner_radius_all(36)
	badge.add_theme_stylebox_override("panel", disc)
	badge.custom_minimum_size = Vector2(72, 72)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_center)
	_icon = IconRect.new(icon_name, color, 44.0)
	badge_center.add_child(_icon)
	box.add_child(badge)
	box.add_child(UIKit.label(label_text, 23, DS.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	mouse_entered.connect(func() -> void: UIFx.press_feedback(self, 1.05))
	mouse_exited.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	button_down.connect(func() -> void: UIFx.press_feedback(self, 0.94))
	button_up.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	pressed.connect(func() -> void:
		Audio.play(&"click", randf_range(0.95, 1.12))
		UIFx.sparkle(self, color, 8)
		_icon.pivot_offset = _icon.size * 0.5
		var wiggle := _icon.create_tween()
		wiggle.tween_property(_icon, "rotation", 0.35, 0.07)
		wiggle.tween_property(_icon, "rotation", -0.3, 0.1)
		wiggle.tween_property(_icon, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	ready.connect(func() -> void: UIFx.sway(self, 0.9, 3.0, randf() * 2.0))


func set_badge(count: int) -> void:
	if count <= 0:
		if _badge != null:
			_badge.queue_free()
			_badge = null
		return
	if _badge == null:
		_badge = Chip.new("", DS.DANGER)
		_badge.font_size = 20
		_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_badge.offset_left = -62
		_badge.offset_right = -10
		_badge.offset_top = 10
		_badge.offset_bottom = 50
		add_child(_badge)
	_badge.text = str(count)
