class_name ModesScreen
extends ScreenBase

var _selected := "survival"
var _cards: Dictionary = {}
var _chips: Dictionary = {}
var _world_label: Label
var _world_title: Label
var _thumb: MapThumb
var _play_button: Button


func build() -> void:
	mascot_context = &"modes"
	set_header("Play styles", false)
	content.add_child(UIKit.label("Pick a place and a way to play.", 24, DS.TEXT))
	_selected = str(Save.data["selected_mode"])
	if GameData.by_id("modes", _selected).is_empty():
		_selected = "survival"

	content.add_child(UIKit.label("How fast?", 26, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	content.add_child(DifficultyPicker.new())
	content.add_child(UIKit.label("Where shall we play?", 26, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var worlds := GridContainer.new()
	worlds.columns = 2
	worlds.add_theme_constant_override("v_separation", 12)
	worlds.add_theme_constant_override("separation", 6)
	content.add_child(worlds)
	var level := int(Save.profile["level"])
	if not GameData.world_is_open(Save.data["selected_world"], level):
		Save.data["selected_world"] = "neon_city"
		Save.request_save()
	for world_def: Dictionary in GameData.table("worlds"):
		if bool(world_def.get("hidden", false)) or not bool(world_def.get("playable", true)):
			continue
		var world_id := str(world_def["id"])
		var open := bool(world_def["playable"]) and level >= int(world_def.get("level", 1))
		var nice_name := str(world_def["name"]).capitalize().replace("Ai ", "AI ")
		var label := nice_name if open else "%s
Level %d to open" % [nice_name, int(world_def.get("level", 1))]
		var chip := UIKit.button(label, DS.MUTED, Vector2(0, 92), 24)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.disabled = not open
		chip.focus_mode = Control.FOCUS_NONE
		chip.pressed.connect(func() -> void:
			Save.data["selected_world"] = world_id
			Save.request_save()
			_refresh())
		worlds.add_child(chip)
		_chips[world_id] = chip
	var info_panel := UIKit.panel(DS.PRIMARY)
	content.add_child(info_panel)
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", DS.SPACE_MD)
	info_panel.add_child(info_row)
	_thumb = MapThumb.new()
	info_row.add_child(_thumb)
	var info_text := VBoxContainer.new()
	info_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_text.alignment = BoxContainer.ALIGNMENT_CENTER
	info_text.add_theme_constant_override("separation", 2)
	info_row.add_child(info_text)
	_world_title = UIKit.title("", DS.FONT_BODY + 2, DS.PRIMARY, HORIZONTAL_ALIGNMENT_LEFT)
	info_text.add_child(_world_title)
	_world_label = UIKit.label("", DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_world_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_text.add_child(_world_label)
	content.add_child(UIKit.spacer(4))

	for mode: Dictionary in GameData.table("modes"):
		if bool(mode.get("hidden", false)):
			continue
		content.add_child(_make_card(mode))
	_refresh()

	_play_button = UIKit.primary_button("Play!", DS.SUCCESS, &"play")
	_play_button.pressed.connect(func() -> void: navigate.emit(&"play", {"mode": _selected}))
	footer.add_child(_play_button)
	add_back_button()


func _make_card(mode: Dictionary) -> Button:
	var card := UIKit.card(DS.MUTED, Vector2(0, 164))
	card.pressed.connect(func() -> void:
		_selected = str(mode["id"])
		_refresh())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -18
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	text_box.add_theme_constant_override("separation", 2)
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_box)
	text_box.add_child(UIKit.title(str(mode["name"]), 32, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var desc := UIKit.label(str(mode["desc"]), 24, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(desc)
	var best_box := VBoxContainer.new()
	best_box.alignment = BoxContainer.ALIGNMENT_CENTER
	best_box.custom_minimum_size = Vector2(130, 0)
	best_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(best_box)
	best_box.add_child(UIKit.label("Best score", 20, DS.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var best := Save.high_score(str(mode["id"]))
	if mode["id"] == "daily":
		var daily: Dictionary = Save.data["daily"]
		best = int(daily["best"]) if daily["date"] == Time.get_date_string_from_system() else 0
	best_box.add_child(UIKit.label(Config.format_number(best), 28, DS.WARNING, HORIZONTAL_ALIGNMENT_RIGHT, true))
	_cards[str(mode["id"])] = card
	return card


func _refresh() -> void:
	var selected_world := str(Save.data["selected_world"])
	for world_id: String in _chips:
		var chip: Button = _chips[world_id]
		var world_def := GameData.by_id("worlds", world_id)
		if world_id == selected_world and not chip.disabled:
			chip.add_theme_stylebox_override("normal", Skins.box(DS.PRIMARY, Skins.Kind.GLASS_SELECTED, DS.RADIUS_MD))
			_world_title.text = str(world_def["name"])
			_world_title.add_theme_color_override("font_color", DS.PRIMARY)
			_world_label.text = "%s
Watch for: %s" % [world_def["shape_name"], world_def["hazard_name"]]
			_thumb.map_id = str(world_def["map"])
			_thumb.color = DS.PRIMARY
		elif not chip.disabled:
			chip.add_theme_stylebox_override("normal", Skins.box(DS.MUTED, Skins.Kind.BUTTON, DS.RADIUS_MD))
	for id: String in _cards:
		var card: Button = _cards[id]
		UIKit.set_card_selected(card, DS.MUTED, id == _selected)
	if _play_button != null:
		_play_button.text = "Play " + str(GameData.by_id("modes", _selected)["name"])
