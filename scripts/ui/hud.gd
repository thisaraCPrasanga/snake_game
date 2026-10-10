class_name HUD
extends Control
## In-game heads-up display: score (left), SHIFT / boss pill (centre), pause (right),
## and a slim strip with energy, combo and length underneath. Nothing covers the arena.

signal pause_pressed
signal layout_changed

var _score_label: Label
var _best_label: Label
var _length_label: Label
var _combo_label: Label
var _combo_bar: NeonBar
var _energy_bar: NeonBar
var _energy_icon: IconRect
var _energy_box: HBoxContainer
var _pill: ShiftPill
var _lives: LivesIndicator
var _pause_button: Button
var _root: VBoxContainer
var _best := 0
var _last_score := -1
var _last_length := -1
var _last_combo_text := ""
var _score_tween: Tween


func _ready() -> void:
	add_to_group(SafeArea.GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	_root = root
	root.resized.connect(func() -> void: layout_changed.emit())
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	root.offset_left = -336
	root.offset_right = 336
	root.offset_top = 10 + SafeArea.insets(self).y
	root.add_theme_constant_override("separation", 6)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var row1 := HBoxContainer.new()
	row1.custom_minimum_size = Vector2(0, DS.TOUCH_MIN)
	row1.add_theme_constant_override("separation", DS.SPACE_SM)
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row1)

	var score_box := VBoxContainer.new()
	score_box.custom_minimum_size = Vector2(210, 0)
	score_box.add_theme_constant_override("separation", -8)
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(score_box)
	var score_head := HBoxContainer.new()
	score_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_head.add_child(UIKit.label("SCORE", DS.FONT_TINY, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var head_filler := Control.new()
	head_filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_head.add_child(head_filler)
	_lives = LivesIndicator.new()
	score_head.add_child(_lives)
	score_box.add_child(score_head)
	_score_label = UIKit.label("0", 52, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	_score_label.resized.connect(func() -> void: _score_label.pivot_offset = Vector2(0, _score_label.size.y * 0.5))
	score_box.add_child(_score_label)
	_best_label = UIKit.label("BEST 0", DS.FONT_TINY + 1, Color("#fff0a0"), HORIZONTAL_ALIGNMENT_LEFT, true)
	score_box.add_child(_best_label)

	_pill = ShiftPill.new()
	row1.add_child(_pill)

	# a small see-through round button: the game stays visible
	_pause_button = Button.new()
	_pause_button.custom_minimum_size = Vector2(DS.TOUCH_MIN, DS.TOUCH_MIN)
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(1, 1, 1, 0.5)
	glass.set_corner_radius_all(32)
	glass.border_color = Color(1, 1, 1, 0.9)
	glass.set_border_width_all(2)
	var glass_pressed := glass.duplicate()
	glass_pressed.bg_color = Color(1, 1, 1, 0.8)
	for state in ["normal", "hover", "focus"]:
		_pause_button.add_theme_stylebox_override(state, glass)
	_pause_button.add_theme_stylebox_override("pressed", glass_pressed)
	_pause_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	UIKit.center_icon(_pause_button, &"pause", DS.TEXT_DARK, 34.0)
	row1.add_child(_pause_button)

	var row2 := HBoxContainer.new()
	row2.custom_minimum_size = Vector2(0, 38)
	row2.add_theme_constant_override("separation", DS.SPACE_MD)
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row2)

	var energy_box := HBoxContainer.new()
	_energy_box = energy_box
	energy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	energy_box.add_theme_constant_override("separation", 8)
	energy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(energy_box)
	_energy_icon = IconRect.new(&"bolt", DS.WARNING, 28.0)
	_energy_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_box.add_child(_energy_icon)
	energy_box.add_child(UIKit.label("Power", 20, Color("#fff0a0"), HORIZONTAL_ALIGNMENT_LEFT))
	_energy_bar = NeonBar.new(DS.WARNING, 14.0)
	_energy_bar.segments = 5
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_box.add_child(_energy_bar)

	var combo_box := VBoxContainer.new()
	combo_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combo_box.add_theme_constant_override("separation", 2)
	combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(combo_box)
	_combo_label = UIKit.label("", 24, Color("#ffe0ec"), HORIZONTAL_ALIGNMENT_CENTER, true)
	combo_box.add_child(_combo_label)
	_combo_bar = NeonBar.new(DS.ACCENT, 7.0)
	combo_box.add_child(_combo_bar)

	var length_box := HBoxContainer.new()
	length_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	length_box.alignment = BoxContainer.ALIGNMENT_END
	length_box.add_theme_constant_override("separation", 8)
	length_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(length_box)
	var length_icon := IconRect.new(&"length", DS.SUCCESS, 28.0)
	length_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	length_box.add_child(length_icon)
	_length_label = UIKit.label("4", 28, Color("#e4ffd2"), HORIZONTAL_ALIGNMENT_RIGHT, true)
	length_box.add_child(_length_label)


func setup(world: GameWorld, best_score: int) -> void:
	_best = best_score
	_best_label.text = "BEST %s" % Config.format_number(best_score)
	_last_score = -1
	_last_length = -1
	_lives.visible = world.max_lives > 1
	var energy_visible := bool(world.mode["powerups"])
	_energy_box.visible = energy_visible
	_energy_icon.icon = &"bolt" if energy_visible else &"star"
	_energy_icon.color = DS.WARNING if energy_visible else DS.SUCCESS
	_energy_bar.fill_color = DS.WARNING if energy_visible else DS.SUCCESS


func pulse_score() -> void:
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	_score_label.scale = Vector2(1.16, 1.16)
	_score_tween = create_tween()
	_score_tween.tween_property(_score_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func refresh(world: GameWorld) -> void:
	if world.score != _last_score:
		_last_score = world.score
		_score_label.text = Config.format_number(world.score)
		if world.score > _best and _best > 0:
			_best_label.text = "NEW BEST!"
			_best_label.add_theme_color_override("font_color", Color("#e4ffd2"))
	var length := world.player.length
	if length != _last_length:
		_last_length = length
		_length_label.text = str(length)
	_energy_bar.value = world.energy / Config.ENERGY_MAX
	_refresh_combo(world)
	_refresh_pill(world)


func _refresh_combo(world: GameWorld) -> void:
	var text := ""
	if world.combo >= 2:
		var multiplier := Config.combo_multiplier(world.combo)
		text = "COMBO %d" % world.combo if multiplier <= 1.0 else "x%s  COMBO %d" % [_trim(multiplier), world.combo]
	if text != _last_combo_text:
		_last_combo_text = text
		_combo_label.text = text
	_combo_bar.value = world.combo_timer / Config.COMBO_WINDOW if world.combo >= 2 else 0.0
	_combo_bar.visible = world.combo >= 2


func _refresh_pill(world: GameWorld) -> void:
	var limit := float(world.mode.get("time_limit", 0.0))
	if limit > 0.0:
		var left := maxf(0.0, limit - world.time)
		_pill.set_state("PORTAL OPEN", "%d s left" % ceili(left), DS.SECONDARY, left / limit, &"modes", left < 6.0, 0)
		return
	if world.boss != null:
		var boss := world.boss
		_pill.set_state(boss.display_name, "HP  %d / %d" % [boss.hp, boss.max_hp], boss.color, boss.hp_fraction(), &"kills", false, world.charges)
		return
	var shifts := world.shifts
	match shifts.state:
		ShiftManager.State.WARNING:
			_pill.set_state("Change coming!", shifts.current.display_name, shifts.current.color, shifts.phase_fraction(), &"bolt", true, 0)
		ShiftManager.State.ACTIVE:
			var left := int(ceilf(shifts.current.duration - shifts.current.elapsed))
			_pill.set_state(shifts.current.display_name, "%ds remaining" % left, shifts.current.color, shifts.phase_fraction(), &"bolt", false, 0)
		_:
			if shifts.enabled:
				var seconds := ceili(shifts.seconds_to_next())
				_pill.set_state("Arena changes", "in %ds" % seconds, DS.SECONDARY, 1.0 - clampf(seconds / 20.0, 0.0, 1.0), &"bolt", false, 0)
			else:
				_pill.set_state(str(world.mode["name"]), "Eat dots and grow!", DS.MUTED, 0.0, &"star", false, 0)


func on_safe_area_changed() -> void:
	if _root != null:
		var inset := SafeArea.insets(self)
		_root.offset_top = 10.0 + inset.y
		_root.offset_left = -minf(336.0, size.x * 0.5 - 8.0 - inset.x)
		_root.offset_right = -_root.offset_left
		layout_changed.emit()


func bottom_edge() -> float:
	return _root.position.y + _root.size.y


static func _trim(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")
