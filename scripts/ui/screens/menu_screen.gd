class_name MenuScreen
extends ScreenBase
## Main menu: profile pill + coins + settings on top, the logo and the mascot, what PLAY will start, a big PLAY
## button, the daily reward card and six colourful tiles.


## The calendar day the card was built for, and whether the daily gift was claimed from this screen.
var _built_day := ""
var _day_check := 30.0
var _gift_claimed := false


func _init() -> void:
	reserve_banner_space = true
	_built_day = StreakManager.today_string()


## A new day (the phone was asleep over midnight) makes the gift available again: rebuild the card instead of
## showing yesterday's state.
func _process(delta: float) -> void:
	_day_check -= delta
	if _day_check <= 0.0:
		_day_check = 30.0
		_check_new_day()


func _notification(what: int) -> void:  # (the base class handler still runs too: Godot calls every level)
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_check_new_day()


func _check_new_day() -> void:
	if StreakManager.today_string() != _built_day and get_tree().get_nodes_in_group("daily_reward_panel").is_empty():
		_built_day = StreakManager.today_string()
		navigate.emit(&"menu", {})


func build() -> void:
	StartupTrace.mark("MenuScreen.build begin")
	back_target = &""
	var mode := GameData.by_id("modes", Save.data["selected_mode"])
	if mode.is_empty():
		mode = GameData.by_id("modes", "survival")
	var world_def := GameData.by_id("worlds", Save.data["selected_world"])
	if not GameData.world_is_open(Save.data["selected_world"], int(Save.profile["level"])):
		world_def = GameData.by_id("worlds", "neon_city")

	_header.add_child(_build_profile())
	StartupTrace.mark("Menu: profile header built")

	# Spare height is shared by the logo gap and the mascot stage, so tall phones get more air, short ones scroll.
	content.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_END
	content.add_theme_constant_override("separation", 14)
	var top_gap := Control.new()
	top_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_gap.size_flags_stretch_ratio = 0.6
	content.add_child(top_gap)
	content.add_child(TitleArt.new())

	# --- the mascot on its glowing pedestal ----------------------------------------------------------
	var stage := MascotStage.new(186.0)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_stretch_ratio = 1.0
	content.add_child(stage)
	StartupTrace.mark("Menu: title and mascot stage added")

	# A labelled summary explains what Play starts. Change opens the choices.
	var tier := Difficulty.tier_for_mode(mode)
	var summary := UIKit.panel(DS.PRIMARY)
	var summary_row := HBoxContainer.new()
	summary_row.add_theme_constant_override("separation", DS.SPACE_SM)
	summary.add_child(summary_row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_row.add_child(words)
	var mode_line := UIKit.title("Play: " + str(mode["name"]), 26, DS.PRIMARY, HORIZONTAL_ALIGNMENT_LEFT)
	mode_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(mode_line)
	var place_line := UIKit.label("Place: %s   -   Speed: %s" % [str(world_def["name"]).capitalize(), Difficulty.NAMES[tier].capitalize()], 21, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	place_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(place_line)
	var change := UIKit.button("Change", DS.MUTED, Vector2(130, DS.TOUCH_MIN), 24)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.pressed.connect(func() -> void: navigate.emit(&"modes", {}))
	summary_row.add_child(change)
	content.add_child(summary)

	var play := PlayButton.new("Play!")
	play.pressed.connect(func() -> void:
		if int(Save.profile["runs"]) == 0:
			navigate.emit(&"help", {})
		else:
			navigate.emit(&"play", {"mode": str(mode["id"])}))
	content.add_child(play)

	var help := UIKit.button("How to play", DS.MUTED, Vector2(0, DS.TOUCH_MIN), 28, &"help")
	help.pressed.connect(func() -> void: navigate.emit(&"help", {}))
	content.add_child(help)
	content.add_child(UIKit.label("Eat dots. Grow big. Stay safe!", 22, DS.TEXT))
	StartupTrace.mark("Menu: play summary, Play and How-to-play buttons built")

	# --- daily reward / streak card ----------------------------------------------------------------
	content.add_child(_build_daily_banner())
	StartupTrace.mark("Menu: daily gift card built")

	# --- six tiles, three per row -----------------------------------------------------------------
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", DS.SPACE_MD)
	grid.add_theme_constant_override("v_separation", DS.SPACE_MD)
	content.add_child(grid)
	grid.add_child(_tile("Play styles", &"modes", &"gamepad", Color("#5ad8ff"), Color("#1f8be6")))
	grid.add_child(_tile("My snakes", &"snakes", &"snakes", Color("#ffbd4a"), Color("#ff7a1f")))
	grid.add_child(_tile("My powers", &"skills", &"bolt", Color("#c77dff"), Color("#8a3ff0")))
	var missions := _tile("Little goals", &"missions", &"missions", Color("#3be6cf"), Color("#12a3b8"))
	missions.set_badge(MissionManager.claimable_count())
	grid.add_child(missions)
	grid.add_child(_tile("Dress up", &"collection", &"collection", Color("#ff7aa2"), Color("#f03a6e")))
	var store := _tile("Coin shop", &"store", &"store", Color("#ffd95e"), Color("#ffab1a"))
	if StoreManager.has_free_stuff():
		store.set_tag("FREE", Color("#1fbf9a"))
	grid.add_child(store)

	# --- footer: quit on PC (the best score lives in the mode screens) -------------------------------------
	if OS.has_feature("pc"):
		var footer_row := HBoxContainer.new()
		footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
		footer.add_child(footer_row)
		var quit := UIKit.button("Quit game", DS.MUTED, Vector2(180, DS.BUTTON_SMALL), 24)
		quit.pressed.connect(func() -> void:
			Save.save_game()
			get_tree().quit())
		footer_row.add_child(quit)

	play.grab_focus.call_deferred()
	StartupTrace.mark("MenuScreen.build end")


## Tappable card: "DAILY REWARD ready" (pulses) or the current streak and what tomorrow pays.
func _build_daily_banner() -> Control:
	var info := StreakManager.status()
	var is_ready := bool(info["claimable"])
	var card := UIKit.card(DS.GOLD, Vector2(0, DS.TOUCH_MIN))
	card.pressed.connect(func() -> void:
		var panel := DailyRewardPanel.open(self, func(_coins: int) -> void: _gift_claimed = true)
		# the card, the coin total and the FREE tag were drawn before the claim: rebuild the menu once the panel is gone
		panel.closed.connect(func() -> void:
			if _gift_claimed:
				navigate.emit(&"menu", {})))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -18
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(IconBadge.new(&"gift" if is_ready else &"flame", Color("#ffe27a"), Color("#ffb21f"), 62.0))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var streak := int(info["current"])
	var title := "Your daily gift!" if is_ready else ("%d day%s of playing" % [streak, "" if streak == 1 else "s"] if streak > 0 else "Daily gift")
	var sub := "Tap to get %d coins" % int(info["amount"]) if is_ready else "Come back tomorrow for +%d coins" % StreakManager.REWARDS[streak % StreakManager.REWARDS.size()]
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(UIKit.title(title, DS.FONT_BODY - 3, DS.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	if is_ready:
		var dot := TagPill.new("", DS.GOLD)
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title_row.add_child(dot)
	texts.add_child(title_row)
	texts.add_child(UIKit.label(sub, DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var arrow := PanelContainer.new()
	arrow.add_theme_stylebox_override("panel", _glass_box(DS.GREEN, Color.WHITE, 22))
	arrow.custom_minimum_size = Vector2(44, 44)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arrow_center := CenterContainer.new()
	arrow_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.add_child(arrow_center)
	arrow_center.add_child(IconRect.new(&"chevron", Color.WHITE, 26.0))
	row.add_child(arrow)
	if is_ready:
		UIFx.pulse(card, 0.9, 1.4)
	return card


## Header: level pill (badge, name, XP bar), coins with a "+" that opens the store, and the settings button.
func _build_profile() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)

	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", Skins.box(DS.BORDER, Skins.Kind.PILL, 44))
	UIKit.cream_text_when_ready(pill)
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pill)
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override("separation", DS.SPACE_SM)
	pill.add_child(inside)
	var badge := LevelBadge.new(76.0)
	badge.level = int(Save.profile["level"])
	badge.progress = Progression.level_progress()
	badge.show_star = true
	inside.add_child(badge)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 6)
	inside.add_child(info)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	info.add_child(name_row)
	name_row.add_child(UIKit.label("Level %d" % badge.level, DS.FONT_SMALL + 1, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var need := Progression.xp_for_level(badge.level)
	name_row.add_child(UIKit.label("%d/%d stars" % [int(Save.profile["xp"]), need], DS.FONT_TINY, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var xp_bar := NeonBar.new(DS.PRIMARY, 10.0)
	xp_bar.value = badge.progress
	info.add_child(xp_bar)

	var coins := PanelContainer.new()
	var coins_style := Skins.box(DS.BORDER, Skins.Kind.PILL, 30).duplicate() as StyleBoxTexture
	for margin in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		coins_style.set_content_margin(margin, 0.0)  # the whole pill is the tap area; padding is added inside
	coins.add_theme_stylebox_override("panel", coins_style)
	UIKit.cream_text_when_ready(coins)
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coins)
	var coins_pad := MarginContainer.new()
	coins_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		coins_pad.add_theme_constant_override("margin_" + side, 16)
	coins.add_child(coins_pad)
	var coins_row := HBoxContainer.new()
	coins_row.add_theme_constant_override("separation", 8)
	coins_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins_pad.add_child(coins_row)
	var coin_icon := IconRect.new(&"coin", DS.GOLD, 38.0)
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(coin_icon)
	coins_row.add_child(UIKit.label(Config.format_number(int(Save.profile["coins"])), DS.FONT_BODY - 2, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	# the "+" is just the picture of a button: the whole coin pill (96 units tall) is one big tap target for the store
	var plus := PanelContainer.new()
	plus.custom_minimum_size = Vector2(36, 36)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.add_theme_stylebox_override("panel", _glass_box(DS.GREEN, Color.WHITE, 18))
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plus_center := CenterContainer.new()
	plus_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.add_child(plus_center)
	plus_center.add_child(IconRect.new(&"plus", Color.WHITE, 22.0))
	coins_row.add_child(plus)
	coins.custom_minimum_size = Vector2(0, DS.TOUCH_MIN)
	var coins_hit := Button.new()
	coins_hit.flat = true
	coins_hit.focus_mode = Control.FOCUS_NONE
	coins_hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nothing := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus"]:
		coins_hit.add_theme_stylebox_override(state, nothing)
	coins_hit.pressed.connect(func() -> void:
		Audio.play(&"click")
		navigate.emit(&"store", {}))
	coins.add_child(coins_hit)

	var gear := Button.new()
	gear.custom_minimum_size = Vector2(DS.TOUCH_MIN, DS.TOUCH_MIN)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.focus_mode = Control.FOCUS_NONE
	gear.add_theme_stylebox_override("normal", Skins.box(DS.PRIMARY, Skins.Kind.BUTTON, 33))
	gear.add_theme_stylebox_override("hover", Skins.box(DS.PRIMARY, Skins.Kind.HOVER, 33))
	gear.add_theme_stylebox_override("pressed", Skins.box(DS.PRIMARY, Skins.Kind.PRESSED, 33))
	gear.add_theme_stylebox_override("focus", Skins.box(DS.PRIMARY, Skins.Kind.HOVER, 33))
	UIKit.center_icon(gear, &"settings", Color.WHITE, 36.0)
	gear.pressed.connect(func() -> void:
		Audio.play(&"click")
		navigate.emit(&"settings", {}))
	row.add_child(gear)
	return row


func _tile(text: String, target: StringName, icon: StringName, top: Color, bottom: Color) -> MenuTile:
	var tile := MenuTile.new(text, icon, top, DS.TOUCH_MIN, top, bottom)
	var captions := {"modes": "Choose your adventure", "snakes": "Pick a snake friend", "skills": "Learn what powers do", "missions": "Play and earn gifts", "collection": "Colors, trails & worlds", "store": "Get more coins"}
	tile.set_caption(str(captions.get(str(target), "")))
	tile.pressed.connect(func() -> void: navigate.emit(target, {}))
	return tile


static func _glass_box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(2 if border.a > 0.0 else 0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
