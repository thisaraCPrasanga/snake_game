class_name SettingsScreen
extends ScreenBase
## Settings in plain words: a few friendly groups, one big icon per setting, one short hint under each.

const QUALITY_NAMES: Array[String] = ["LOW", "MEDIUM", "HIGH"]
const QUALITY_HINTS: Array[String] = ["Fewest effects. Best for older phones.", "A good balance.", "All the sparkles."]

var _reset_armed := false
var _reset_button: Button


func build() -> void:
	mascot_context = &"settings"
	set_header("SETTINGS", false)
	var settings: Dictionary = Save.settings

	# --- How hard is the game? -----------------------------------------------------------------
	var play := _group("HOW HARD?", &"face_normal", DS.SUCCESS)
	play.add_child(DifficultyPicker.new())

	# --- Sound ---------------------------------------------------------------------------------
	var sound := _group("SOUND", &"music", DS.WARNING)
	sound.add_child(_slider_row("Music", "Background tunes", &"music", DS.PRIMARY, float(settings["music"]), _on_music))
	sound.add_child(_slider_row("Sound effects", "Pops, beeps and boops", &"speaker", DS.WARNING, float(settings["sfx"]), _on_sfx))
	sound.add_child(_row("Vibration", "Little buzzes when you play", &"vibrate", DS.ACCENT, _toggle("vibration")))

	# --- Controls ------------------------------------------------------------------------------
	var controls := _group("HOW DO YOU STEER?", &"dpad", DS.SECONDARY)
	controls.add_child(ControlPicker.new())
	if OS.has_feature("pc"):
		controls.add_child(UIKit.label("Keyboard: arrows or WASD  -  Space / E abilities  -  Q special  -  Esc pause", DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))

	# --- Looks ---------------------------------------------------------------------------------
	var looks := _group("LOOKS", &"sparkle", DS.ACCENT)
	var quality_hint := UIKit.label(QUALITY_HINTS[int(settings["quality"])], DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	quality_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var quality := Segmented.new(QUALITY_NAMES, int(settings["quality"]), DS.ACCENT)
	quality.selected_changed.connect(func(i: int) -> void:
		Save.settings["quality"] = i
		Save.request_save()
		quality_hint.text = QUALITY_HINTS[i])
	looks.add_child(_stacked_row("Picture quality", &"sparkle", DS.ACCENT, quality, quality_hint))
	looks.add_child(_row("Screen shake", "The screen wiggles on big hits", &"shake", DS.WARNING, _toggle("shake")))
	if OS.has_feature("pc"):
		var fullscreen := ToggleSwitch.new(bool(settings["fullscreen"]), DS.ACCENT)
		fullscreen.toggled.connect(func(on: bool) -> void:
			Save.settings["fullscreen"] = on
			DisplaySettings.apply()
			Save.request_save())
		looks.add_child(_row("Full screen", "Press F11 any time", &"modes", DS.PRIMARY, fullscreen))

	# --- More ----------------------------------------------------------------------------------
	var more := _group("MORE", &"settings", DS.MUTED)
	var language := Segmented.new(["ENGLISH"] as Array[String], 0, DS.MUTED)
	language.custom_minimum_size = Vector2(190, 56)
	language.size_flags_horizontal = Control.SIZE_SHRINK_END
	more.add_child(_row("Language", "More languages are coming", &"globe", DS.PRIMARY, language))

	if Ads.is_development():
		_build_dev_section()

	_reset_button = UIKit.button("START OVER (ERASE ALL PROGRESS)", DS.DANGER, Vector2(0, DS.BUTTON_SMALL), 22, &"close")
	_reset_button.pressed.connect(_on_reset)
	content.add_child(UIKit.spacer(10))
	content.add_child(_reset_button)
	content.add_child(UIKit.label("SNAKE//SHIFT  -  made with love", DS.FONT_TINY + 2, DS.MUTED))


## A titled glass card; returns the VBox the rows are added to.
func _group(title_text: String, icon: StringName, color: Color) -> VBoxContainer:
	var panel := UIKit.panel(color)
	content.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DS.SPACE_SM)
	head.add_child(IconRect.new(icon, color, 38.0))
	head.add_child(UIKit.title(title_text, DS.FONT_BODY + 2, color, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(head)
	return box


## Rounded coloured tile with an icon, the visual anchor of every setting.
func _icon_tile(icon: StringName, color: Color) -> Control:
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(68, 68)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_theme_stylebox_override("panel", Skins.box(color, Skins.Kind.TILE, 18))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(center)
	center.add_child(IconRect.new(icon, color.lerp(Color.WHITE, 0.25), 38.0))
	return tile


func _texts(title_text: String, hint: String) -> Control:
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UIKit.title(title_text, DS.FONT_BODY, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	if hint != "":
		var hint_label := UIKit.label(hint, DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(hint_label)
	return texts


## Icon tile, title + hint, and the control on the right.
func _row(title_text: String, hint: String, icon: StringName, color: Color, control: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	row.add_child(_icon_tile(icon, color))
	row.add_child(_texts(title_text, hint))
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	return row


## Icon tile and title on top, the wide control underneath, then a hint that follows the choice.
func _stacked_row(title_text: String, icon: StringName, color: Color, control: Control, hint: Label) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DS.SPACE_MD)
	top.add_child(_icon_tile(icon, color))
	top.add_child(_texts(title_text, ""))
	box.add_child(top)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(control)
	box.add_child(hint)
	return box


## Icon tile, title, a live percentage and a slider underneath.
func _slider_row(title_text: String, hint: String, icon: StringName, color: Color, initial: float, handler: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DS.SPACE_MD)
	top.add_child(_icon_tile(icon, color))
	top.add_child(_texts(title_text, hint))
	var percent := UIKit.title("%d%%" % int(round(initial * 100.0)), DS.FONT_BODY, color)
	percent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	percent.custom_minimum_size = Vector2(84, 0)
	top.add_child(percent)
	box.add_child(top)
	var slider := NeonSlider.new(initial, color)
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = "%d%%" % int(round(value * 100.0))
		handler.call(value))
	box.add_child(slider)
	return box


func _toggle(key: String) -> ToggleSwitch:
	var switch := ToggleSwitch.new(bool(Save.settings[key]))
	switch.toggled.connect(func(on: bool) -> void:
		Save.settings[key] = on
		Save.request_save())
	return switch


## Test-only tools, shown only while data/ads.json has "environment": "development".
func _build_dev_section() -> void:
	var dev := _group("DEVELOPER - ADS (TEST ONLY)", &"power", DS.WARNING)
	var available := ToggleSwitch.new(bool(Ads.dev["available"]), DS.WARNING)
	available.toggled.connect(func(on: bool) -> void:
		Ads.dev["available"] = on
		Ads.provider.load_ad())
	dev.add_child(_row("Ads available", "Off = test the 'no ad available' paths", &"play", DS.WARNING, available))
	var slow := ToggleSwitch.new(float(Ads.dev["load_delay"]) > 0.0, DS.WARNING)
	slow.toggled.connect(func(on: bool) -> void: Ads.dev["load_delay"] = 3.0 if on else 0.0)
	dev.add_child(_row("Slow ad loading", "Adds a 3 second load delay", &"time", DS.WARNING, slow))
	var outcomes := ["AUTO", "FAIL", "CANCEL", "ERROR"] as Array[String]
	var codes := ["", "fail", "cancel", "show_error"]
	var result := Segmented.new(outcomes, maxi(0, codes.find(str(Ads.dev["next_result"]))), DS.WARNING)
	result.selected_changed.connect(func(i: int) -> void: Ads.dev["next_result"] = codes[i])
	var result_hint := UIKit.label("Forces the outcome of the next ad only.", DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	dev.add_child(_stacked_row("Next ad result", &"bolt", DS.WARNING, result, result_hint))
	var reset := UIKit.button("RESET AD LIMITS & COOLDOWNS", DS.WARNING, Vector2(0, DS.BUTTON_SMALL), 22)
	reset.pressed.connect(func() -> void:
		Ads.dev_reset_limits()
		Toast.show_on(self, "Ad limits reset", DS.WARNING))
	dev.add_child(reset)
	var counts: Dictionary = Save.data["analytics"]
	var lines: Array[String] = []
	for event: String in Analytics.EVENTS:
		if int(counts.get(event, 0)) > 0:
			lines.append("%s: %d" % [event, int(counts[event])])
	dev.add_child(UIKit.label("\n".join(lines) if not lines.is_empty() else "No analytics events yet.", DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))


func _on_music(value: float) -> void:
	Save.settings["music"] = value
	Audio.apply_settings()
	Save.request_save()


func _on_sfx(value: float) -> void:
	Save.settings["sfx"] = value
	Audio.apply_settings()
	Audio.play(&"pickup")
	Save.request_save()


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "TAP AGAIN TO ERASE EVERYTHING"
		return
	Save.reset_all()
	Audio.apply_settings()
	navigate.emit(&"menu", {})
