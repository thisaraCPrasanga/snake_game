class_name SnakesScreen
extends ScreenBase
## Snake collection: big preview stage, ratings, ability, locked-state requirements.

var _index := 0
var _stage: PanelContainer
var _preview: SnakePreview
var _lock_icon: Control
var _name_label: Label
var _swatch: PanelContainer
var _state_row: HBoxContainer
var _desc_label: Label
var _stats_box: VBoxContainer
var _ability_title: Label
var _ability_desc: Label
var _requirements: VBoxContainer
var _dots: PageDots
var _action: Button
var _drag_start := -1.0
var _flash: ColorRect


func build() -> void:
	mascot_context = &"snakes"
	set_header("My snakes")
	var guide := UIKit.label("Pick a friend. Each snake plays a little differently.", 24, DS.TEXT)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(guide)
	var snakes := GameData.table("snakes")
	for i in snakes.size():
		if snakes[i]["id"] == Save.equipped("snake"):
			_index = i

	_stage = UIKit.panel(DS.PRIMARY)
	_stage.gui_input.connect(_on_stage_input)
	content.add_child(_stage)
	var stage_box := VBoxContainer.new()
	stage_box.add_theme_constant_override("separation", DS.SPACE_SM)
	_stage.add_child(stage_box)
	var preview_holder := Control.new()
	preview_holder.custom_minimum_size = Vector2(0, 230)
	stage_box.add_child(preview_holder)
	_preview = SnakePreview.new()
	_preview.spotlight = true
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview.offset_left = 92.0  # leave room for the arrows on both sides
	_preview.offset_right = -92.0
	preview_holder.add_child(_preview)
	# a round gold badge with a dark lock: readable on any snake colour (a bare white lock vanished on the pale card)
	var badge := PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = DS.GOLD
	badge_style.set_corner_radius_all(36)
	badge_style.border_color = DS.BORDER_DARK
	badge_style.set_border_width_all(4)
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_preset(Control.PRESET_CENTER)
	badge.offset_left = -36
	badge.offset_right = 36
	badge.offset_top = -36
	badge.offset_bottom = 36
	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_center)
	badge_center.add_child(IconRect.new(&"lock", DS.INK, 44.0))
	_lock_icon = badge
	preview_holder.add_child(_lock_icon)
	preview_holder.add_child(_make_arrow(-1))
	preview_holder.add_child(_make_arrow(1))
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", DS.SPACE_SM)
	stage_box.add_child(name_row)
	_swatch = PanelContainer.new()
	_swatch.custom_minimum_size = Vector2(34, 34)
	_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_swatch)
	# always dark brown on the cream card (about 8:1 contrast); the snake's own colour lives in the swatch
	_name_label = UIKit.title("", DS.FONT_H1, DS.TEXT_DARK)
	_name_label.add_theme_constant_override("outline_size", 0)
	name_row.add_child(_name_label)
	_state_row = HBoxContainer.new()
	_state_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_box.add_child(_state_row)
	_desc_label = UIKit.label("", DS.FONT_SMALL + 2, DS.TEXT)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_box.add_child(_desc_label)

	var stats_panel := UIKit.panel(DS.MUTED)
	content.add_child(stats_panel)
	_stats_box = VBoxContainer.new()
	_stats_box.add_theme_constant_override("separation", 2)
	stats_panel.add_child(_stats_box)

	var ability_panel := UIKit.panel(DS.WARNING)
	content.add_child(ability_panel)
	var ability_box := VBoxContainer.new()
	ability_box.add_theme_constant_override("separation", 4)
	ability_panel.add_child(ability_box)
	_ability_title = UIKit.title("", DS.FONT_BODY, DS.WARNING, HORIZONTAL_ALIGNMENT_LEFT)
	ability_box.add_child(_ability_title)
	_ability_desc = UIKit.label("", DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_ability_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability_box.add_child(_ability_desc)

	_requirements = VBoxContainer.new()
	_requirements.add_theme_constant_override("separation", DS.SPACE_SM)
	content.add_child(_requirements)
	content.move_child(_requirements, _stage.get_index() + 1)  # the cost is the first thing to see under a locked snake

	_dots = PageDots.new()
	_dots.count = snakes.size()
	for snake: Dictionary in snakes:
		_dots.locked.append(not Save.is_unlocked("snakes", str(snake["id"])))
	footer.add_child(_dots)
	_action = UIKit.button("", DS.SUCCESS, Vector2(0, DS.BUTTON_MAIN), 32)
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.pressed.connect(_on_action)
	footer.add_child(_action)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_refresh()


## Round arrow button sitting in the middle of the preview, on the left (-1) or right (+1) edge.
func _make_arrow(direction: int) -> Button:
	var diameter := 80.0
	var edge := 4.0
	var button := UIKit.button("", DS.MUTED, Vector2(diameter, diameter), 30)
	button.focus_mode = Control.FOCUS_NONE
	var icon := UIKit.center_icon(button, &"back", DS.TEXT_DARK, 42.0)
	if direction > 0:
		icon.pivot_offset = Vector2(21, 21)
		icon.scale = Vector2(-1, 1)
	button.pressed.connect(func() -> void: _step(direction))
	button.set_anchors_preset(Control.PRESET_CENTER_LEFT if direction < 0 else Control.PRESET_CENTER_RIGHT)
	if direction < 0:
		button.offset_left = edge
		button.offset_right = edge + diameter
	else:
		button.offset_left = -edge - diameter
		button.offset_right = -edge
	button.offset_top = -diameter * 0.5
	button.offset_bottom = diameter * 0.5
	return button


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_start = event.position.x
		else:
			if _drag_start >= 0.0 and absf(event.position.x - _drag_start) < 12.0:
				_preview.boop()
				BurstFx.play(_stage, event.position, GameData.color_of(_current(), "color"), 10)
			_drag_start = -1.0
	elif event is InputEventMouseMotion and _drag_start >= 0.0:
		var delta: float = event.position.x - _drag_start
		if absf(delta) > 70.0:
			_drag_start = -1.0
			_step(-1 if delta > 0.0 else 1)


func _step(delta: int) -> void:
	var count := GameData.table("snakes").size()
	_index = posmod(_index + delta, count)
	Audio.play(&"click")
	_refresh()
	_stage.pivot_offset = _stage.size * 0.5
	_stage.scale = Vector2(0.97, 0.97)
	create_tween().tween_property(_stage, "scale", Vector2.ONE, DS.TIME_NORMAL).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _current() -> Dictionary:
	return GameData.table("snakes")[_index]


func _on_action() -> void:
	var snake := _current()
	var id := str(snake["id"])
	if Save.is_unlocked("snakes", id):
		Save.equip("snake", id)
		Audio.play(&"powerup")
	elif int(Save.profile["level"]) >= int(snake["level"]) and Save.spend_coins(int(snake["cost"])):
		Save.unlock("snakes", id)
		Save.equip("snake", id)
		_dots.locked[_index] = false
		_celebrate_unlock(GameData.color_of(snake, "color"))
	else:
		Audio.play(&"back")
	refresh_coins()
	_refresh()


func _celebrate_unlock(color: Color) -> void:
	Audio.play(&"victory")
	UIKit.vibrate(40)
	BurstFx.play(self, _stage.global_position - global_position + _stage.size * Vector2(0.5, 0.3), color, 60)
	_flash.color = Color(color, 0.35)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	_stage.pivot_offset = _stage.size * 0.5
	_stage.scale = Vector2(1.06, 1.06)
	create_tween().tween_property(_stage, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	var snake := _current()
	var id := str(snake["id"])
	var color := GameData.color_of(snake, "color")
	var unlocked := Save.is_unlocked("snakes", id)
	var equipped := Save.equipped("snake") == id

	_preview.show_snake(snake)
	_preview.locked = not unlocked
	_lock_icon.visible = not unlocked
	_stage.add_theme_stylebox_override("panel", Skins.box(color, Skins.Kind.GLASS_SELECTED if equipped else Skins.Kind.GLASS, DS.RADIUS_LG))
	_name_label.text = str(snake["name"])
	var swatch_style := StyleBoxFlat.new()
	swatch_style.bg_color = color
	swatch_style.set_corner_radius_all(17)
	swatch_style.border_color = DS.INK
	swatch_style.set_border_width_all(3)
	_swatch.add_theme_stylebox_override("panel", swatch_style)
	_swatch.modulate.a = 1.0 if unlocked else 0.75
	_desc_label.text = str(snake["desc"])
	_dots.current = _index
	_dots.color = color

	for child in _state_row.get_children():
		child.queue_free()
	if equipped:
		_state_row.add_child(Chip.new("Your snake", DS.SUCCESS, &"check"))
	elif unlocked:
		_state_row.add_child(Chip.new("Ready to choose", DS.PRIMARY, &"check"))
	else:
		_state_row.add_child(Chip.new("LOCKED", DS.GOLD, &"lock"))

	for child in _stats_box.get_children():
		child.queue_free()
	var stats: Dictionary = snake.get("stats", {})
	for pair: Array in [["SPEED", "speed"], ["SCORE", "score"], ["CONTROL", "control"], ["ABILITY", "ability"]]:
		_stats_box.add_child(StatRow.new(pair[0], int(stats.get(pair[1], 1)), color))

	var special: Variant = snake.get("special")
	_ability_title.text = ("Special power: " + str(special["label"])) if special is Dictionary else "A simple snake friend"
	_ability_desc.text = str(snake.get("ability_desc", ""))

	_refresh_requirements(snake, unlocked)
	if equipped:
		_action.text = "Your chosen snake"
		_action.disabled = true
		_style_action(DS.GREEN)
	elif unlocked:
		_action.text = "Choose this friend"
		_action.disabled = false
		_style_action(DS.GREEN)
	else:
		var level_ok := int(Save.profile["level"]) >= int(snake["level"])
		_action.text = "Unlock: %s coins" % Config.format_number(int(snake["cost"])) if level_ok else "Reach level %d to unlock" % int(snake["level"])
		_action.disabled = not level_ok or int(Save.profile["coins"]) < int(snake["cost"])
		# a locked button that can not be pressed yet must still read clearly: warm orange, white text, no grey
		_style_action(DS.SUCCESS if not _action.disabled else Color("#c2561a"))


## Colours the big button for every state, including "disabled" (the default disabled look is grey text on a grey button).
func _style_action(color: Color) -> void:
	_action.add_theme_stylebox_override("normal", Skins.box(color, Skins.Kind.BUTTON, DS.RADIUS_MD))
	_action.add_theme_stylebox_override("disabled", Skins.box(color, Skins.Kind.BUTTON, DS.RADIUS_MD))
	var text_color := DS.TEXT_DARK if UIKit.uses_dark_text(color) else DS.TEXT
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		_action.add_theme_color_override(state, text_color)
	_action.add_theme_color_override("font_outline_color", color.darkened(0.6))
	_action.add_theme_constant_override("outline_size", 0 if text_color == DS.TEXT_DARK else 7)


func _refresh_requirements(snake: Dictionary, unlocked: bool) -> void:
	for child in _requirements.get_children():
		child.queue_free()
	_requirements.visible = not unlocked
	if unlocked:
		return
	var level_ok := int(Save.profile["level"]) >= int(snake["level"])
	var coins := int(Save.profile["coins"])
	var cost := int(snake["cost"])
	var panel := UIKit.panel(DS.DANGER)
	_requirements.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	panel.add_child(box)
	box.add_child(UIKit.title("TO UNLOCK THIS SNAKE", DS.FONT_SMALL + 2, DS.TEXT_DARK, HORIZONTAL_ALIGNMENT_LEFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(row)
	row.add_child(Chip.new("LEVEL %d" % int(snake["level"]), DS.SUCCESS if level_ok else DS.DANGER, &"check" if level_ok else &"lock"))
	row.add_child(Chip.new("%s COINS" % Config.format_number(cost), DS.SUCCESS if coins >= cost else DS.GOLD, &"coin"))
	var bar := NeonBar.new(DS.GOLD, 16.0)
	bar.value = float(coins) / maxf(1.0, float(cost))
	box.add_child(bar)
	box.add_child(UIKit.label("%s / %s" % [Config.format_number(coins), Config.format_number(cost)], DS.FONT_TINY + 2, DS.MUTED))
