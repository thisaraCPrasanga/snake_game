class_name PauseMenu
extends Control
## Glass pause card: run summary, quick audio switches and the three exits.

signal resume_pressed
signal restart_pressed
signal menu_pressed
signal guide_pressed

var _card: PanelContainer
var _score_chip: Chip
var _length_chip: Chip
var _time_chip: Chip
var _guide_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = DS.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	SafeArea.fit_overlay(center)
	_card = UIKit.panel(DS.PRIMARY)
	_card.custom_minimum_size = Vector2(560, 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_MD)
	_card.add_child(box)
	box.add_child(UIKit.title("Taking a break", 44, DS.PRIMARY))

	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(chips)
	_score_chip = Chip.new("0", DS.WARNING, &"trophy")
	_length_chip = Chip.new("0", DS.SUCCESS, &"length")
	_time_chip = Chip.new("0:00", DS.PRIMARY, &"time")
	for chip in [_score_chip, _length_chip, _time_chip]:
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chips.add_child(chip)

	var resume := UIKit.primary_button("Keep playing", DS.SUCCESS, &"play")
	resume.pressed.connect(func() -> void: resume_pressed.emit())
	box.add_child(resume)
	# only shown while a boss is on screen: the pictures that explain how to win
	_guide_button = UIKit.button("How to beat the big snake", DS.ACCENT, Vector2(0, DS.BUTTON_MAIN - 8), 28, &"kills")
	_guide_button.pressed.connect(func() -> void: guide_pressed.emit())
	_guide_button.visible = false
	box.add_child(_guide_button)
	var restart := UIKit.button("Start again", DS.MUTED, Vector2(0, DS.BUTTON_MAIN - 8), 30, &"xp")
	restart.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(restart)
	var menu := UIKit.button("Go home", DS.MUTED, Vector2(0, DS.BUTTON_MAIN - 8), 30, &"back")
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	box.add_child(menu)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", DS.SPACE_LG)
	audio_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(audio_row)
	audio_row.add_child(_audio_toggle("MUSIC", "music", 0.7))
	audio_row.add_child(_audio_toggle("SOUND", "sfx", 0.9))
	visible = false


func open(world: GameWorld) -> void:
	_score_chip.text = Config.format_number(world.score)
	_length_chip.text = str(world.player.length)
	_time_chip.text = Config.format_time(world.time)
	_guide_button.visible = world.boss != null
	visible = true
	UIFx.pop_in(_card, 0.92, DS.TIME_NORMAL)


func _audio_toggle(label_text: String, key: String, default_volume: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	row.add_child(UIKit.label(label_text, DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var switch := ToggleSwitch.new(float(Save.settings[key]) > 0.0, DS.PRIMARY)
	switch.custom_minimum_size = Vector2(84, 46)
	switch.toggled.connect(func(on: bool) -> void:
		Save.settings[key] = default_volume if on else 0.0
		Audio.apply_settings()
		Save.request_save())
	row.add_child(switch)
	return row
