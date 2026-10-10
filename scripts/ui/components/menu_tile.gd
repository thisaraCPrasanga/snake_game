class_name MenuTile
extends Button
## Cream card for the main menu: a colourful candy icon badge on the left, a big label and a small caption on the
## right. Optional tag ("FREE") on the corner and a dot when something is waiting.

var _tag: TagPill
var _dot: TagPill
var _icon: IconBadge
var _words: VBoxContainer


func _init(label_text: String = "", icon_name: StringName = &"", color: Color = DS.PRIMARY, min_height: float = 150.0,
		icon_top: Color = Color.WHITE, icon_bottom: Color = Color.GRAY) -> void:
	custom_minimum_size = Vector2(0, min_height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("normal", Skins.box(DS.BORDER, Skins.Kind.GLASS, DS.RADIUS_LG))
	for state in ["hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, Skins.box(DS.GREEN, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG))
	add_theme_stylebox_override("disabled", Skins.box(DS.BORDER, Skins.Kind.GLASS, DS.RADIUS_LG))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -10
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_icon = IconBadge.new(icon_name, icon_top, icon_bottom, 66.0)
	row.add_child(_icon)
	_words = VBoxContainer.new()
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_words.add_theme_constant_override("separation", 0)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_words)
	var title := UIKit.label(label_text, 25, DS.TEXT_DARK, HORIZONTAL_ALIGNMENT_LEFT, true)
	title.add_theme_constant_override("outline_size", 0)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_child(title)
	resized.connect(_place_tags)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	mouse_entered.connect(func() -> void: UIFx.press_feedback(self, 1.03))
	mouse_exited.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	button_down.connect(func() -> void: UIFx.press_feedback(self, 0.96))
	button_up.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	pressed.connect(func() -> void:
		Audio.play(&"click", randf_range(0.95, 1.12))
		UIFx.sparkle(self, icon_top, 8)
		_icon.pivot_offset = _icon.size * 0.5
		var wiggle := _icon.create_tween()
		wiggle.tween_property(_icon, "rotation", 0.3, 0.07)
		wiggle.tween_property(_icon, "rotation", -0.25, 0.1)
		wiggle.tween_property(_icon, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))


func set_caption(caption: String) -> void:
	var label := UIKit.label(caption, 17, DS.MUTED_DARK, HORIZONTAL_ALIGNMENT_LEFT)
	label.add_theme_constant_override("outline_size", 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_child(label)


## A small label on the top-right corner, half outside the tile ("FREE").
func set_tag(text: String, color: Color) -> void:
	if _tag != null:
		_tag.queue_free()
		_tag = null
	if text == "":
		return
	_tag = TagPill.new(text, color)
	add_child(_tag)
	_place_tags()


## A dot on the top-right corner when something is waiting (a mission to claim); the count is not shown.
func set_badge(count: int) -> void:
	if count <= 0:
		if _dot != null:
			_dot.queue_free()
			_dot = null
		return
	if _dot == null:
		_dot = TagPill.new("", DS.ACCENT)
		add_child(_dot)
		_place_tags()


func _place_tags() -> void:
	if _tag != null:
		_tag.position = Vector2(size.x - _tag.size.x + 8.0, -12.0)
	if _dot != null:
		_dot.position = Vector2(size.x - _dot.size.x - 14.0, 14.0)
