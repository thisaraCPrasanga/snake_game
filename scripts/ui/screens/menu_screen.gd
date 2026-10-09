class_name MenuScreen
extends ScreenBase


func _init() -> void:
	reserve_banner_space = true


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
	content.add_theme_constant_override("separation", 12)
	content.add_child(TitleArt.new())

	# --- the mascot on its stage -------------------------------------------------------------
	var stage := MascotStage.new(196.0)
	content.add_child(stage)
	UIFx.after(self, 0.9, func() -> void:
		if is_instance_valid(stage.mascot):
			stage.mascot.greet())

	# --- what PLAY will start, as three friendly chips -------------------------------------------
	var tier := Difficulty.tier_for_mode(mode)
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", DS.SPACE_SM)
	content.add_child(chips)
	for chip: Chip in [Chip.new(str(mode["name"]), DS.PRIMARY, &"play"), Chip.new(str(world_def["name"]), DS.PRIMARY, &"modes"), Chip.new(Difficulty.NAMES[tier], DS.PRIMARY, [&"face_easy", &"face_normal", &"face_hard"][tier])]:
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chip.font_size = 18
		chips.add_child(chip)

	var play := UIKit.primary_button("PLAY", DS.PRIMARY, &"play")
	play.custom_minimum_size = Vector2(0, 100)
	play.pressed.connect(func() -> void: navigate.emit(&"play", {"mode": str(mode["id"])}))
	content.add_child(play)

	# --- daily reward / streak banner ----------------------------------------------------------
	content.add_child(_build_daily_banner())

	# --- six compact tiles, three per row ----------------------------------------------------------
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", DS.SPACE_SM)
	grid.add_theme_constant_override("v_separation", DS.SPACE_SM)
	content.add_child(grid)
	grid.add_child(_tile("MODES", &"modes", DS.PRIMARY, &"modes"))
	grid.add_child(_tile("SNAKES", &"snakes", DS.GOLD, &"snakes"))
	grid.add_child(_tile("SKILLS", &"skills", DS.ACCENT, &"bolt"))
	var missions := _tile("MISSIONS", &"missions", DS.PRIMARY, &"missions")
	missions.set_badge(MissionManager.claimable_count())
	grid.add_child(missions)
	grid.add_child(_tile("COLLECTION", &"collection", DS.ACCENT, &"collection"))
	var store := _tile("STORE", &"store", DS.GOLD, &"coin")
	if StoreManager.has_free_stuff():
		var free_badge := Chip.new("FREE", DS.PRIMARY)
		free_badge.font_size = 16
		free_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		free_badge.offset_left = -78
		free_badge.offset_right = -6
		free_badge.offset_top = 6
		free_badge.offset_bottom = 42
		store.add_child(free_badge)
	grid.add_child(store)

	# --- footer: best score, and quit on PC ---------------------------------------------------------
	var best := Save.high_score(str(mode["id"]))
	var footer_row := HBoxContainer.new()
	footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_row.add_theme_constant_override("separation", DS.SPACE_MD)
	footer.add_child(footer_row)
	footer_row.add_child(Chip.new("BEST  %s" % Config.format_number(best), DS.GOLD, &"trophy"))
	if OS.has_feature("pc"):
		var quit := UIKit.button("", DS.DANGER, Vector2(DS.BUTTON_SMALL - 8, DS.BUTTON_SMALL - 8), 20)
		UIKit.center_icon(quit, &"power", DS.INK, 30.0)
		quit.pressed.connect(func() -> void:
			Save.save_game()
			get_tree().quit())
		footer_row.add_child(quit)

	if StreakManager.claimable() and not StreakManager.popup_shown:
		StreakManager.popup_shown = true
		UIFx.after(self, 1.1, func() -> void: DailyRewardPanel.open(self))
	play.grab_focus.call_deferred()


## Tappable card: "DAILY REWARD ready" (pulses) or the current streak and what tomorrow pays.
func _build_daily_banner() -> Control:
	var info := StreakManager.status()
	var is_ready := bool(info["claimable"])
	var card := UIKit.card(DS.GOLD, Vector2(0, 84))
	card.pressed.connect(func() -> void: DailyRewardPanel.open(self))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var badge := PanelContainer.new()
	var disc := StyleBoxFlat.new()
	disc.bg_color = Color(DS.GOLD, 0.2)
	disc.set_corner_radius_all(30)
	badge.add_theme_stylebox_override("panel", disc)
	badge.custom_minimum_size = Vector2(60, 60)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_center)
	badge_center.add_child(IconRect.new(&"flame" if int(info["current"]) > 0 else &"star", DS.GOLD, 36.0))
	row.add_child(badge)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var streak := int(info["current"])
	var title := "DAILY REWARD READY!" if is_ready else ("%d DAY STREAK" % streak if streak > 0 else "DAILY REWARD")
	var sub := "Tap to claim +%d coins" % int(info["amount"]) if is_ready else "Come back tomorrow for +%d coins" % StreakManager.REWARDS[streak % StreakManager.REWARDS.size()]
	texts.add_child(UIKit.title(title, DS.FONT_BODY - 2, DS.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	texts.add_child(UIKit.label(sub, DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var arrow := IconRect.new(&"chevron", DS.GOLD, 34.0)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(arrow)
	if is_ready:
		UIFx.pulse(card, 0.9, 1.4)
	return card


func _build_profile() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	var badge := LevelBadge.new(84.0)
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
	var xp_bar := NeonBar.new(DS.PRIMARY, 14.0)
	xp_bar.value = badge.progress
	info.add_child(xp_bar)
	info.add_child(UIKit.label("%d / %d XP" % [int(Save.profile["xp"]), need], DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var coins := Chip.new(Config.format_number(int(Save.profile["coins"])), DS.GOLD, &"coin")
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coins)
	var gear := UIKit.button("", DS.MUTED, Vector2(66, 66), 20)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.focus_mode = Control.FOCUS_NONE
	UIKit.center_icon(gear, &"settings", DS.TEXT, 36.0)
	gear.pressed.connect(func() -> void: navigate.emit(&"settings", {}))
	row.add_child(gear)
	return row


func _tile(text: String, target: StringName, color: Color, icon: StringName) -> MenuTile:
	var tile := MenuTile.new(text, icon, color, 138.0)
	tile.pressed.connect(func() -> void: navigate.emit(target, {}))
	return tile
