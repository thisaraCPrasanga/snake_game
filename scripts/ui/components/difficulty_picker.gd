class_name DifficultyPicker
extends VBoxContainer
## Three big face tiles: EASY / NORMAL / HARD, with a one-line description. Saves the choice immediately.

signal changed(tier: int)

const ICONS: Array[StringName] = [&"face_easy", &"face_normal", &"face_hard"]

var _tiles: Array[Button] = []
var _icons: Array[IconRect] = []
var _names: Array[Label] = []
var _caption: Label
var _accent := DS.PRIMARY


func _init(accent: Color = DS.PRIMARY) -> void:
	_accent = accent
	add_theme_constant_override("separation", DS.SPACE_SM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	add_child(row)
	for i in 3:
		row.add_child(_make_tile(i))
	_caption = UIKit.label("", DS.FONT_SMALL, DS.MUTED)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_caption)
	_refresh(Difficulty.current_tier())


func _make_tile(index: int) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(0, 124)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.focus_mode = Control.FOCUS_NONE
	tile.resized.connect(func() -> void: tile.pivot_offset = tile.size * 0.5)
	tile.button_down.connect(func() -> void: UIFx.press_feedback(tile, 0.95))
	tile.button_up.connect(func() -> void: UIFx.press_feedback(tile, 1.0))
	tile.pressed.connect(func() -> void: _choose(index))
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	tile.add_child(column)
	var icon := IconRect.new(ICONS[index], _accent, 56.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var label := UIKit.title(Difficulty.NAMES[index], DS.FONT_SMALL + 4, DS.TEXT)
	column.add_child(label)
	_tiles.append(tile)
	_icons.append(icon)
	_names.append(label)
	return tile


func _choose(index: int) -> void:
	if index == Difficulty.current_tier():
		return
	Save.settings["difficulty"] = index
	Save.request_save()
	Audio.play(&"click")
	UIKit.vibrate(8)
	_refresh(index)
	UIFx.pop_in(_tiles[index], 0.9, DS.TIME_NORMAL)
	changed.emit(index)


func _refresh(tier: int) -> void:
	for i in 3:
		var selected := i == tier
		var kind := Skins.Kind.GLASS_SELECTED if selected else Skins.Kind.TILE
		for state in ["normal", "hover", "pressed", "focus"]:
			_tiles[i].add_theme_stylebox_override(state, Skins.box(_accent, kind, DS.RADIUS_LG))
		_icons[i].color = _accent if selected else Color(_accent, 0.5)
		_names[i].add_theme_color_override("font_color", DS.TEXT_DARK if selected else DS.MUTED_DARK)
		_names[i].add_theme_constant_override("outline_size", 0)
	_caption.text = Difficulty.SUMMARY[tier]
	UIKit.adapt_text(_caption, DS.TEXT)
