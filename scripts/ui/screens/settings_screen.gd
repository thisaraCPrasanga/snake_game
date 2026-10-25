class_name SettingsScreen
extends ScreenBase
## Settings in plain words: a few friendly groups, one big icon per setting, one short hint under each.

const QUALITY_NAMES: Array[String] = ["LOW", "MEDIUM", "HIGH"]
const QUALITY_HINTS: Array[String] = ["Fewest effects. Best for older phones.", "A good balance.", "All the sparkles."]

## Colour of the box being built: every detail inside one box uses it.
var _accent := DS.PRIMARY
var _reset_button: Button


func build() -> void:
	mascot_context = &"settings"
	set_header("Settings", false)
	var settings: Dictionary = Save.settings

	# --- How hard is the game? -----------------------------------------------------------------
	var play := _group("HOW HARD?", &"face_normal", DS.PRIMARY)
	play.add_child(DifficultyPicker.new(_accent))

	# --- Sound ---------------------------------------------------------------------------------
	var sound := _group("SOUND", &"music", DS.ACCENT)
	sound.add_child(_slider_row("Music", "Background tunes", &"music", float(settings["music"]), _on_music))
	sound.add_child(_slider_row("Sound effects", "Pops, beeps and boops", &"speaker", float(settings["sfx"]), _on_sfx))
	sound.add_child(_row("Vibration", "Little buzzes when you play", &"vibrate", _toggle("vibration")))

	# --- Controls ------------------------------------------------------------------------------
	var controls := _group("HOW DO YOU STEER?", &"dpad", DS.PRIMARY)
	controls.add_child(ControlPicker.new(_accent))
	if OS.has_feature("pc"):
		var keys := UIKit.label("Keyboard: arrows or WASD  -  Space / E first two powers  -  Q special  -  Esc pause", DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		controls.add_child(keys)

	# --- Looks ---------------------------------------------------------------------------------
	var looks := _group("LOOKS", &"sparkle", DS.ACCENT)
	var quality_hint := UIKit.label(QUALITY_HINTS[int(settings["quality"])], DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	quality_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var quality := Segmented.new(QUALITY_NAMES, int(settings["quality"]), _accent)
	quality.selected_changed.connect(func(i: int) -> void:
		Save.settings["quality"] = i
		Save.request_save()
		DisplaySettings.apply_smoothing()
		quality_hint.text = QUALITY_HINTS[i])
	looks.add_child(_stacked_row("Picture quality", &"sparkle", quality, quality_hint))
	looks.add_child(_row("Screen shake", "The screen wiggles on big hits", &"shake", _toggle("shake")))
	if OS.has_feature("pc"):
		var fullscreen := ToggleSwitch.new(bool(settings["fullscreen"]), _accent)
		fullscreen.toggled.connect(func(on: bool) -> void:
			Save.settings["fullscreen"] = on
			DisplaySettings.apply()
			Save.request_save())
		looks.add_child(_row("Full screen", "Press F11 any time", &"modes", fullscreen))

	# --- More ----------------------------------------------------------------------------------
	var more := _group("MORE", &"settings", DS.PRIMARY)
	var language := Segmented.new(["ENGLISH"] as Array[String], 0, _accent)
	language.custom_minimum_size = Vector2(190, 56)
	language.size_flags_horizontal = Control.SIZE_SHRINK_END
	var rate := UIKit.button("RATE", DS.GOLD, Vector2(190, 56), 24, &"star")
	rate.size_flags_horizontal = Control.SIZE_SHRINK_END
	rate.pressed.connect(_on_rate)
	more.add_child(_row("Rate Snake Shift", "Enjoying it? Tell us on Google Play", &"star", rate))
	# Hidden until a real https address is set in data/links.json (see Links).
	var policy_url := Links.privacy_policy_url()
	if policy_url != "":
		var policy := UIKit.button("OPEN", DS.PRIMARY, Vector2(190, 56), 24, &"lock")
		policy.size_flags_horizontal = Control.SIZE_SHRINK_END
		policy.pressed.connect(_on_privacy_policy.bind(policy_url))
		more.add_child(_row("Privacy policy", "How the game and its ads use data", &"lock", policy))
	if Ads.privacy_options_available():
		var privacy := UIKit.button("OPEN", DS.PRIMARY, Vector2(190, 56), 24, &"lock")
		privacy.size_flags_horizontal = Control.SIZE_SHRINK_END
		privacy.pressed.connect(Ads.show_privacy_options)
		more.add_child(_row("Privacy settings", "Change your ad choices", &"lock", privacy))
	more.add_child(_row("Language", "More languages are coming", &"globe", language))

	if Ads.is_development():
		_build_dev_section()

	# Quiet and grey on purpose: erasing everything must never feel like a normal button. It asks first (hold to confirm).
	_reset_button = UIKit.button("START OVER...", DS.MUTED, Vector2(0, DS.BUTTON_SMALL - 8), 20)
	_reset_button.pressed.connect(_on_reset)
	content.add_child(UIKit.spacer(10))
	content.add_child(_reset_button)
	content.add_child(UIKit.label("Snake Shift  -  made with love", DS.FONT_TINY + 2, DS.MUTED))


## A titled glass card; returns the VBox the rows are added to.
func _group(title_text: String, icon: StringName, color: Color) -> VBoxContainer:
	_accent = color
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
func _row(title_text: String, hint: String, icon: StringName, control: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	row.add_child(_icon_tile(icon, _accent))
	row.add_child(_texts(title_text, hint))
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	return row


## Icon tile and title on top, the wide control underneath, then a hint that follows the choice.
func _stacked_row(title_text: String, icon: StringName, control: Control, hint: Label) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DS.SPACE_MD)
	top.add_child(_icon_tile(icon, _accent))
	top.add_child(_texts(title_text, ""))
	box.add_child(top)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(control)
	box.add_child(hint)
	return box


## Icon tile, title, a live percentage and a slider underneath.
func _slider_row(title_text: String, hint: String, icon: StringName, initial: float, handler: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DS.SPACE_MD)
	top.add_child(_icon_tile(icon, _accent))
	top.add_child(_texts(title_text, hint))
	var percent := UIKit.title("%d%%" % int(round(initial * 100.0)), DS.FONT_BODY, _accent)
	percent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	percent.custom_minimum_size = Vector2(84, 0)
	top.add_child(percent)
	box.add_child(top)
	var slider := NeonSlider.new(initial, _accent)
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = "%d%%" % int(round(value * 100.0))
		handler.call(value))
	box.add_child(slider)
	return box


func _toggle(key: String) -> ToggleSwitch:
	var switch := ToggleSwitch.new(bool(Save.settings[key]), _accent)
	switch.toggled.connect(func(on: bool) -> void:
		Save.settings[key] = on
		Save.request_save())
	return switch


## Test-only tools, shown only while data/ads.json has "environment": "development".
func _build_dev_section() -> void:
	var dev := _group("DEVELOPER - ADS (TEST ONLY)", &"power", DS.GOLD)
	var available := ToggleSwitch.new(bool(Ads.dev["available"]), _accent)
	available.toggled.connect(func(on: bool) -> void:
		Ads.dev["available"] = on
		Ads.provider.load_ad())
	dev.add_child(_row("Ads available", "Off = test the 'no ad available' paths", &"play", available))
	var slow := ToggleSwitch.new(float(Ads.dev["load_delay"]) > 0.0, _accent)
	slow.toggled.connect(func(on: bool) -> void: Ads.dev["load_delay"] = 3.0 if on else 0.0)
	dev.add_child(_row("Slow ad loading", "Adds a 3 second load delay", &"time", slow))
	var outcomes := ["AUTO", "FAIL", "CANCEL", "ERROR"] as Array[String]
	var codes := ["", "fail", "cancel", "show_error"]
	var result := Segmented.new(outcomes, maxi(0, codes.find(str(Ads.dev["next_result"]))), _accent)
	result.selected_changed.connect(func(i: int) -> void: Ads.dev["next_result"] = codes[i])
	var result_hint := UIKit.label("Forces the outcome of the next ad only.", DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	dev.add_child(_stacked_row("Next ad result", &"bolt", result, result_hint))
	var reset := UIKit.button("RESET AD LIMITS & COOLDOWNS", DS.GOLD, Vector2(0, DS.BUTTON_SMALL), 22)
	reset.pressed.connect(func() -> void:
		Ads.dev_reset_limits()
		Toast.show_on(self, "Ad limits reset", DS.GOLD))
	dev.add_child(reset)
	var counts: Dictionary = Save.data["analytics"]
	var lines: Array[String] = []
	for event: String in Analytics.EVENTS:
		if int(counts.get(event, 0)) > 0:
			lines.append("%s: %d" % [event, int(counts[event])])
	dev.add_child(UIKit.label("\n".join(lines) if not lines.is_empty() else "No analytics events yet.", DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))


## Opens the game's Google Play page (the Play Store app on a phone). Rating is never rewarded.
func _on_rate() -> void:
	if OS.shell_open(Config.STORE_URL) != OK:
		Toast.show_on(self, "Couldn't open Google Play.", DS.WARNING)


func _on_privacy_policy(url: String) -> void:
	if OS.shell_open(url) != OK:
		Toast.show_on(self, "Couldn't open the privacy policy.", DS.WARNING)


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
	ResetConfirmPanel.open(self, func() -> void:
		Save.reset_all()
		Audio.apply_settings()
		navigate.emit(&"menu", {}))
