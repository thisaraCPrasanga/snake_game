class_name MenuScreen
extends ScreenBase


func build() -> void:
	back_target = &""
	var mode := GameData.by_id("modes", Save.data["selected_mode"])
	if mode.is_empty():
		mode = GameData.by_id("modes", "survival")
	var world_def := GameData.by_id("worlds", Save.data["selected_world"])
	if world_def.is_empty() or int(Save.profile["level"]) < int(world_def.get("level", 1)):
		world_def = GameData.by_id("worlds", "neon_city")

	_header.add_child(_build_profile())

	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(TitleArt.new())
	var mascot := Mascot.new(Vector2(480, 190))
	content.add_child(mascot)
	UIFx.after(self, 0.9, func() -> void:
		if is_instance_valid(mascot):
			mascot.greet())

	var play := UIKit.primary_button("PLAY", DS.SUCCESS, &"play")
	play.pressed.connect(func() -> void: navigate.emit(&"play", {"mode": str(mode["id"])}))
	content.add_child(play)
	var level_text := "" if str(mode["id"]) == "daily" else "  -  %s" % Difficulty.NAMES[Difficulty.current_tier()]
	var subtitle := UIKit.label("%s  -  %s%s" % [mode["name"], world_def["name"], level_text], DS.FONT_SMALL, DS.MUTED)
	content.add_child(subtitle)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", DS.SPACE_MD)
	grid.add_theme_constant_override("v_separation", DS.SPACE_MD)
	content.add_child(grid)
	grid.add_child(_tile("MODES", &"modes", DS.PRIMARY, &"modes"))
	grid.add_child(_tile("SNAKES", &"snakes", DS.WARNING, &"snakes"))
	var missions := _tile("MISSIONS", &"missions", DS.ORANGE_ACCENT, &"missions")
	missions.set_badge(MissionManager.claimable_count())
	grid.add_child(missions)
	grid.add_child(_tile("COLLECTION", &"collection", DS.ACCENT, &"collection"))

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", DS.SPACE_MD)
	content.add_child(bottom)
	var store := UIKit.button("STORE", DS.GOLD, Vector2(0, DS.BUTTON_SMALL + 8), 24, &"coin")
	store.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store.pressed.connect(func() -> void: navigate.emit(&"store", {}))
	bottom.add_child(store)
	if StoreManager.has_free_stuff():
		var free_badge := Chip.new("FREE", DS.SUCCESS)
		free_badge.font_size = 18
		free_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		free_badge.offset_left = -92
		free_badge.offset_right = -8
		free_badge.offset_top = -12
		free_badge.offset_bottom = 30
		store.add_child(free_badge)
		UIFx.sway(free_badge, 4.0, 0.9)
	var settings := UIKit.button("SETTINGS", DS.MUTED, Vector2(0, DS.BUTTON_SMALL + 8), 22, &"settings")
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func() -> void: navigate.emit(&"settings", {}))
	bottom.add_child(settings)
	if OS.has_feature("pc"):
		var quit := UIKit.button("", DS.DANGER, Vector2(DS.BUTTON_SMALL + 8, DS.BUTTON_SMALL + 8), 20)
		UIKit.center_icon(quit, &"power", DS.TEXT, 36.0)
		quit.pressed.connect(func() -> void:
			Save.save_game()
			get_tree().quit())
		bottom.add_child(quit)

	var best := Save.high_score(str(mode["id"]))
	footer.add_child(UIKit.label("BEST  %s" % Config.format_number(best), DS.FONT_SMALL, DS.MUTED))
	play.grab_focus.call_deferred()


func _build_profile() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	var badge := LevelBadge.new(92.0)
	badge.level = int(Save.profile["level"])
	badge.progress = Progression.level_progress()
	row.add_child(badge)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	info.add_child(UIKit.label("PILOT LEVEL %d" % badge.level, DS.FONT_SMALL + 2, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var need := Progression.xp_for_level(badge.level)
	var xp_bar := NeonBar.new(DS.SECONDARY, 14.0)
	xp_bar.value = badge.progress
	info.add_child(xp_bar)
	info.add_child(UIKit.label("%d / %d XP" % [int(Save.profile["xp"]), need], DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var coins := Chip.new(Config.format_number(int(Save.profile["coins"])), DS.GOLD, &"coin")
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coins)
	return row


func _tile(text: String, target: StringName, color: Color, icon: StringName) -> MenuTile:
	var tile := MenuTile.new(text, icon, color)
	tile.pressed.connect(func() -> void: navigate.emit(target, {}))
	return tile
