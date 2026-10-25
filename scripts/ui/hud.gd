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
var _energy_box: PanelContainer
var _combo_capsule: PanelContainer
var _pill: ShiftPill
var _lives: LivesIndicator
var _pause_button: Button
var _coin_chip: PanelContainer
var _coin_label: Label
var _coin_gain_label: Label
var _coin_icon: IconRect
var _last_coins := -1
var _last_gain := -1
var _coin_tween: Tween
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
	score_head.add_child(UIKit.label("SCORE", DS.FONT_TINY + 3, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true))
	var head_filler := Control.new()
	head_filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_head.add_child(head_filler)
	_lives = LivesIndicator.new()
	score_head.add_child(_lives)
	score_box.add_child(score_head)
	_score_label = UIKit.label("0", 52, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	_score_label.resized.connect(func() -> void: _score_label.pivot_offset = Vector2(0, _score_label.size.y * 0.5))
	score_box.add_child(_score_label)
	_best_label = UIKit.label("BEST 0", DS.FONT_TINY + 3, Color("#fff0a0"), HORIZONTAL_ALIGNMENT_LEFT, true)
	_best_label.add_theme_constant_override("outline_size", 6)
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
	row2.custom_minimum_size = Vector2(0, 40)
	row2.add_theme_constant_override("separation", DS.SPACE_SM)
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row2)

	# Left: the Power bar. Centre: the combo (a capsule only while a combo runs). Right: coins and snake length.
	# Everything sits in the same dark see-through capsule so it reads on every sky and map colour.
	var energy_capsule := _capsule(Color(DS.WARNING, 0.95))
	_energy_box = energy_capsule
	energy_capsule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	energy_capsule.size_flags_stretch_ratio = 1.1
	row2.add_child(energy_capsule)
	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 6)
	energy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_capsule.add_child(energy_row)
	_energy_icon = IconRect.new(&"bolt", DS.WARNING, 26.0)
	_energy_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_row.add_child(_energy_icon)
	energy_row.add_child(UIKit.label("Power", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true))
	_energy_bar = NeonBar.new(DS.WARNING, 14.0)
	_energy_bar.segments = 5
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_row.add_child(_energy_bar)

	_combo_capsule = _capsule(Color(DS.ACCENT, 0.95))
	_combo_capsule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combo_capsule.size_flags_stretch_ratio = 0.9
	_combo_capsule.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	row2.add_child(_combo_capsule)
	var combo_box := VBoxContainer.new()
	combo_box.add_theme_constant_override("separation", 0)
	combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_capsule.add_child(combo_box)
	_combo_label = UIKit.label("", 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	combo_box.add_child(_combo_label)
	_combo_bar = NeonBar.new(DS.ACCENT, 6.0)
	combo_box.add_child(_combo_bar)

	var right_box := HBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_stretch_ratio = 1.3
	right_box.alignment = BoxContainer.ALIGNMENT_END
	right_box.add_theme_constant_override("separation", 8)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(right_box)
	right_box.add_child(_build_coin_chip())
	var length_capsule := _capsule(Color(DS.SUCCESS, 0.95))
	right_box.add_child(length_capsule)
	var length_row := HBoxContainer.new()
	length_row.add_theme_constant_override("separation", 6)
	length_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	length_capsule.add_child(length_row)
	var length_icon := IconRect.new(&"length", DS.SUCCESS, 26.0)
	length_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	length_row.add_child(length_icon)
	_length_label = UIKit.label("4", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	length_row.add_child(_length_label)


## The shared look of the small HUD items: dark see-through capsule with a thin coloured edge.
static func _capsule_style(edge: Color) -> StyleBoxFlat:
	var capsule := StyleBoxFlat.new()
	capsule.bg_color = Color(0.12, 0.09, 0.22, 0.66)
	capsule.set_corner_radius_all(20)
	capsule.border_color = edge
	capsule.set_border_width_all(2)
	capsule.content_margin_left = 8
	capsule.content_margin_right = 12
	capsule.content_margin_top = 1
	capsule.content_margin_bottom = 1
	return capsule


func _capsule(edge: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.set_meta("edge", edge)
	box.add_theme_stylebox_override("panel", _capsule_style(edge))
	return box


## Coin counter: a dark see-through capsule (readable on every sky and map colour) with the coin icon, the coins the
## player owns (the saved balance, so it is the same number as in the menu) and "+N", the coins this run has earned
## so far (paid into the balance when the run ends, exactly as the result screen shows).
func _build_coin_chip() -> PanelContainer:
	_coin_chip = PanelContainer.new()
	_coin_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var capsule := _capsule_style(Color(DS.GOLD, 0.95))
	_coin_chip.add_theme_stylebox_override("panel", capsule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_chip.add_child(row)
	_coin_icon = IconRect.new(&"coin", DS.GOLD, 28.0)
	_coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_coin_icon)
	_coin_label = UIKit.label("0", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	row.add_child(_coin_label)
	_coin_gain_label = UIKit.label("", 20, Color("#b8ff9e"), HORIZONTAL_ALIGNMENT_LEFT, true)
	_coin_gain_label.visible = false
	row.add_child(_coin_gain_label)
	_coin_chip.resized.connect(func() -> void: _coin_chip.pivot_offset = _coin_chip.size * 0.5)
	return _coin_chip


func setup(world: GameWorld, best_score: int) -> void:
	_best = best_score
	_best_label.text = "BEST %s" % Config.format_number(best_score)
	_last_score = -1
	_last_length = -1
	_last_coins = -1
	_last_gain = -1
	_lives.visible = world.max_lives > 1
	var energy_visible := bool(world.mode["powerups"])
	_energy_box.visible = energy_visible
	_energy_icon.icon = &"bolt" if energy_visible else &"star"
	_energy_icon.color = DS.WARNING if energy_visible else DS.SUCCESS
	_energy_bar.fill_color = DS.WARNING if energy_visible else DS.SUCCESS


## A quick pop of the top capsule when the boss is hit.
func pulse_pill() -> void:
	_pill.pivot_offset = _pill.size * 0.5
	_pill.scale = Vector2(1.08, 1.08)
	create_tween().tween_property(_pill, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	refresh_coins(world)
	_energy_bar.value = world.energy / Config.ENERGY_MAX
	_refresh_combo(world)
	_refresh_pill(world)


## The coin capsule: the saved balance plus what this run has earned so far. Only touches the labels when a number
## changed (this runs every frame), and gives a small pop when coins arrive or are spent.
func refresh_coins(world: GameWorld) -> void:
	var coins := int(Save.profile["coins"])
	var gain := Progression.coins_for(world.stats, world.score)
	if coins == _last_coins and gain == _last_gain:
		return
	var first := _last_coins < 0
	var changed_up := not first and (gain > _last_gain or coins > _last_coins)
	_last_coins = coins
	_last_gain = gain
	_coin_label.text = Config.format_number(coins)
	_coin_gain_label.visible = gain > 0
	_coin_gain_label.text = "+%s" % Config.format_number(gain)
	if not first:
		_pop_coin_chip(changed_up)


func _pop_coin_chip(gained: bool) -> void:
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coin_chip.scale = Vector2(1.14, 1.14) if gained else Vector2(0.94, 0.94)
	_coin_tween = create_tween()
	_coin_tween.tween_property(_coin_chip, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_combo(world: GameWorld) -> void:
	var text := ""
	if world.combo >= 2:
		var multiplier := Config.combo_multiplier(world.combo)
		text = "COMBO %d" % world.combo if multiplier <= 1.0 else "x%s  COMBO %d" % [_trim(multiplier), world.combo]
	if text != _last_combo_text:
		_last_combo_text = text
		_combo_label.text = text
		_combo_capsule.add_theme_stylebox_override("panel", _capsule_style(Color(DS.ACCENT, 0.95)) if text != "" else StyleBoxEmpty.new())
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
		# always say what to do next: this is the line a first-time player reads
		var next_step := "GET READY" if not boss.is_active() else ("BUMP THE BOSS!" if world.charges > 0 or world.ramming else "EAT A GOLD DOT")
		_pill.set_state(boss.display_name, "HP %d/%d  -  %s" % [boss.hp, boss.max_hp, next_step], boss.color, boss.hp_fraction(), &"kills", false, world.charges, mini(boss.max_hp, 20))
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
