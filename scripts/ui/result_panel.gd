class_name ResultPanel
extends Control
## "Well played!" screen: animated score, best-score comparison, stats, rewards and XP progress.

signal retry_pressed
signal menu_pressed
signal portal_requested

## Set before present():
var portal_offer := false
var dna_gained := 0
var title_override := ""

var _card: PanelContainer
var _coin_label: Label
var _xp_label: Label
var _coin_total := 0
var _xp_total := 0
var _badge: LevelBadge
var _xp_bar: NeonBar


func present(stats: RunStats, mode_name: String, world_name: String, best_before: int, level_before: int, progress_before: float, next_goal: String, missions_ready: int) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = DS.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var fitted := SafeArea.fit_overlay(scroll)
	TouchScroll.attach(scroll)
	var center := CenterContainer.new()
	center.custom_minimum_size = fitted
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var accent := DS.WARNING if stats.victory else DS.PRIMARY
	_card = UIKit.panel(accent, DS.PANEL, true)
	_card.custom_minimum_size = Vector2(minf(640.0, size.x - 40.0), 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	_card.add_child(box)

	var sections: Array[Control] = []
	var mascot := Mascot.new(Vector2(260, 136))
	mascot.compact = true
	mascot.set_mood(Mascot.Mood.CHEER if (stats.victory or stats.new_best) else (Mascot.Mood.SAD if stats.time < 20.0 else Mascot.Mood.HAPPY))
	mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sections.append(mascot)
	UIFx.after(self, 0.7, func() -> void:
		if is_instance_valid(mascot):
			mascot.say("New record!!" if stats.new_best else ("You did it!" if stats.victory else ("Oops... again?" if stats.time < 20.0 else "Nice run!")), 3.0)
			Audio.play(&"giggle" if (stats.new_best or stats.victory) else &"boop", 1.0, -4.0))
	sections.append(_title_row(title_override if title_override != "" else ("VICTORY" if stats.victory else "Well played!"), accent))
	var level_text := "" if stats.tier == 1 else "  -  %s" % Difficulty.NAMES[stats.tier]
	sections.append(UIKit.label("%s  -  %s%s" % [mode_name, world_name, level_text], DS.FONT_SMALL, DS.MUTED))
	var score_label := UIKit.title("0", 92, DS.TEXT)
	score_label.add_theme_color_override("font_outline_color", Color(accent, 0.55))
	score_label.add_theme_constant_override("outline_size", 10)
	sections.append(score_label)
	if stats.mode_id != "portal":
		sections.append(_stars_row(stats, best_before))
		sections.append(_best_row(stats, best_before))
	sections.append(_stat_grid(stats))
	sections.append(_rewards(stats, level_before, progress_before))
	if not stats.skill_levelups.is_empty():
		sections.append(_skill_strip(stats))
	if stats.coins + stats.xp >= 20 and stats.mode_id != "portal" and Ads.is_supported():
		sections.append(_double_strip(stats))
	if portal_offer:
		sections.append(_portal_strip())
	if dna_gained > 0:
		sections.append(UIKit.title("+%d puzzle piece (%d / %d)" % [dna_gained, DnaManager.fragments(), DnaManager.required()], DS.FONT_BODY, DS.SUCCESS))
	if stats.revives > 0:
		sections.append(UIKit.label("Continues used: %d" % stats.revives, DS.FONT_SMALL, DS.MUTED))
	if stats.leveled_up > 0:
		sections.append(UIKit.title("LEVEL UP!  LV %d" % int(Save.profile["level"]), DS.FONT_H2, DS.SECONDARY))
	if missions_ready > 0:
		sections.append(UIKit.label("%d little goal %s ready!" % [missions_ready, "gift is" if missions_ready == 1 else "gifts are"], DS.FONT_SMALL, DS.SUCCESS))
	if next_goal != "":
		sections.append(UIKit.label(next_goal, DS.FONT_TINY + 3, DS.MUTED))
	if stats.tier > 0 and stats.time < 20.0 and not stats.victory and not (stats.mode_id in ["daily", "portal"]):
		sections.append(_easier_strip())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", DS.SPACE_SM)
	var retry := UIKit.primary_button("Play again", DS.SUCCESS, &"play")
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.size_flags_stretch_ratio = 2.0
	retry.pressed.connect(func() -> void: retry_pressed.emit())
	buttons.add_child(retry)
	var menu := UIKit.button("Home", DS.MUTED, Vector2(0, DS.BUTTON_PRIMARY), 30)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	buttons.add_child(menu)
	sections.append(buttons)
	for section in sections:
		box.add_child(section)

	UIFx.pop_in(_card, 0.9, DS.TIME_SLOW)
	UIFx.count_to(score_label, stats.score, 1.1)
	UIFx.stagger.call_deferred(sections.slice(5), 0.09, 0.9)
	retry.grab_focus.call_deferred()
	if stats.leveled_up > 0:
		UIFx.after(self, 1.7, func() -> void: LevelUpPanel.play(self, level_before, int(Save.profile["level"])))
	if stats.new_best:
		UIFx.after(self, 0.9, func() -> void:
			BurstFx.play(self, size * Vector2(0.5, 0.36), DS.GOLD, 70)
			Audio.play(&"combo"))


## Shown after a very short run: offers the EASY level in one tap.
func _easier_strip() -> Control:
	var panel := UIKit.inset()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(UIKit.title("TOO FAST?", DS.FONT_SMALL + 2, DS.SUCCESS, HORIZONTAL_ALIGNMENT_LEFT))
	text.add_child(UIKit.label("EASY: slower snake, fewer enemies", DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var button := UIKit.button("TRY EASY", DS.SUCCESS, Vector2(176, 72), 24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		Save.settings["difficulty"] = 0
		Save.request_save()
		Analytics.track("easy_suggestion_accepted")
		retry_pressed.emit())
	row.add_child(button)
	return panel


## 1-3 stars: one for playing, one for a solid run, one for a record or a win. They pop in one by one.
func _stars_row(stats: RunStats, best_before: int) -> Control:
	var earned := 1
	if stats.time >= 45.0 or (best_before > 0 and stats.score >= int(best_before * 0.4)):
		earned += 1
	if stats.victory or (stats.new_best and stats.time >= 30.0):
		earned += 1
	earned = mini(earned, 3)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	var icons: Array[IconRect] = []
	for i in 3:
		var star := IconRect.new(&"star_empty", Color(DS.GOLD, 0.35), 62.0 if i == 1 else 50.0)
		star.size_flags_vertical = Control.SIZE_SHRINK_END
		icons.append(star)
		row.add_child(star)
	for i in earned:
		UIFx.after(self, 0.9 + i * 0.28, func() -> void:
			if not is_instance_valid(icons[i]):
				return
			icons[i].icon = &"star"
			icons[i].color = DS.GOLD
			icons[i].pivot_offset = icons[i].size * 0.5
			icons[i].scale = Vector2(0.2, 0.2)
			var pop := icons[i].create_tween()
			pop.tween_property(icons[i], "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			Audio.play(&"combo", 0.9 + 0.12 * i, -6.0)
			BurstFx.play(self, icons[i].global_position - global_position + icons[i].size * 0.5, DS.GOLD, 12))
	return row


## "SKILL UP!" strip: shown when practising in this run raised a skill's mastery level.
func _skill_strip(stats: RunStats) -> Control:
	var panel := UIKit.inset()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", DS.SPACE_XS)
	panel.add_child(column)
	column.add_child(UIKit.title("SKILL UP!", DS.FONT_BODY, DS.GOLD))
	for up: Dictionary in stats.skill_levelups:
		var level := int(up["level"])
		var skill_name := str(GameData.by_id("powerups", up["id"]).get("name", ""))
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", DS.SPACE_SM)
		line.add_child(SkillIcon.new(up["id"], DS.GOLD, 40.0))
		line.add_child(UIKit.title("%s  LV %d  %s" % [skill_name, level, SkillMastery.LEVEL_NAMES[level - 1]], DS.FONT_BODY - 2, DS.TEXT))
		column.add_child(line)
	UIFx.after(self, 1.3, func() -> void:
		if is_instance_valid(panel):
			UIFx.pulse(panel, 0.9, 1.5)
			Audio.play(&"powerup", 1.15, -4.0))
	return panel


func _title_row(text: String, accent: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	row.add_child(_line(accent))
	row.add_child(UIKit.title(text, 42, accent))
	row.add_child(_line(accent))
	return row


func _line(color: Color) -> Control:
	var line := ColorRect.new()
	line.color = Color(color, 0.7)
	line.custom_minimum_size = Vector2(0, 3)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return line


func _best_row(stats: RunStats, best_before: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	if stats.new_best:
		var chip := Chip.new("NEW BEST!", DS.GOLD, &"trophy")
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIFx.pulse(chip, 0.7, 0.9)
		row.add_child(chip)
		if best_before > 0:
			row.add_child(UIKit.label("previous %s" % Config.format_number(best_before), DS.FONT_SMALL, DS.MUTED))
	else:
		var chip := Chip.new("BEST  %s" % Config.format_number(best_before), DS.WARNING, &"trophy")
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_child(chip)
		if best_before > stats.score:
			row.add_child(UIKit.label("-%s" % Config.format_number(best_before - stats.score), DS.FONT_SMALL, DS.DANGER))
	return row


func _stat_grid(stats: RunStats) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", DS.SPACE_SM)
	grid.add_theme_constant_override("v_separation", DS.SPACE_SM)
	var cells := [
		[&"length", str(stats.max_length), "LENGTH", DS.SUCCESS],
		[&"time", Config.format_time(stats.time), "TIME", DS.PRIMARY],
		[&"orb", str(stats.orbs), "ORBS", DS.PRIMARY],
		[&"kills", str(stats.kills), "DESTROYED", DS.DANGER],
		[&"combo", "x%d" % stats.max_combo, "BEST COMBO", DS.ACCENT],
		[&"bolt", str(stats.shifts_survived), "SHIFTS", DS.WARNING],
	]
	for cell: Array in cells:
		var panel := UIKit.inset()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		panel.add_child(box)
		var icon := IconRect.new(cell[0], cell[3], 34.0)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
		box.add_child(UIKit.title(cell[1], 30, DS.TEXT))
		box.add_child(UIKit.label(cell[2], DS.FONT_TINY, DS.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		grid.add_child(panel)
	return grid


func _rewards(stats: RunStats, level_before: int, progress_before: float) -> Control:
	var panel := UIKit.inset()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", DS.SPACE_LG)
	box.add_child(top)
	_coin_total = stats.coins
	_xp_total = stats.xp
	top.add_child(_reward_counter(&"coin", stats.coins, "COINS", DS.GOLD))
	top.add_child(_reward_counter(&"xp", stats.xp, "XP", DS.SECONDARY))

	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override("separation", DS.SPACE_MD)
	box.add_child(level_row)
	var badge := LevelBadge.new(76.0)
	badge.level = level_before
	badge.progress = progress_before
	level_row.add_child(badge)
	var bar := NeonBar.new(DS.SECONDARY, 20.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = progress_before
	level_row.add_child(bar)
	_badge = badge
	_xp_bar = bar
	_animate_xp(stats, badge, bar, progress_before)
	return panel


func _reward_counter(icon: StringName, amount: int, caption: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	row.add_child(IconRect.new(icon, color, 40.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	row.add_child(column)
	var value := UIKit.title("+0", 40, color, HORIZONTAL_ALIGNMENT_LEFT)
	column.add_child(value)
	column.add_child(UIKit.label(caption, DS.FONT_TINY, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	UIFx.count_to(value, amount, 1.0, "+")
	if icon == &"coin":
		_coin_label = value
	else:
		_xp_label = value
	return row


## Compact "x2 reward" offer. It states the exact result before the player chooses and never starts by itself.
func _double_strip(stats: RunStats) -> Control:
	var status := Ads.status(&"double_reward")
	var panel := UIKit.inset()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(row)
	var badge := UIKit.title("x2", 64, DS.GOLD)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(UIKit.title("DOUBLE YOUR REWARD", DS.FONT_SMALL + 2, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var total := UIKit.label("", DS.FONT_BODY, DS.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	total.text = "+%s coins  +%s XP more" % [Config.format_number(stats.coins), Config.format_number(stats.xp)]
	text.add_child(total)
	if not status["ok"]:
		var reason := UIKit.label(str(status["reason"]), DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # "No ad is ready yet. Try again in a moment." must not widen the strip
		text.add_child(reason)
	var button := UIKit.button("WATCH AD", DS.GOLD, Vector2(176, 80), 24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.disabled = not status["ok"]
	if status["ok"]:
		Ads.track_offer(&"double_reward")
		UIFx.pulse(button, 0.8, 1.3)
	button.pressed.connect(func() -> void:
		Ads.show(&"double_reward", self, func() -> void: _grant_double(stats, button)))
	row.add_child(button)
	return panel


func _grant_double(stats: RunStats, button: Button) -> void:
	Save.add_coins(stats.coins)
	Progression.add_xp(stats.xp)
	Analytics.track("double_reward_used", {"coins": stats.coins, "xp": stats.xp})
	var coins_from := _coin_total
	var xp_from := _xp_total
	_coin_total += stats.coins
	_xp_total += stats.xp
	var tween := create_tween().set_parallel(true)
	tween.tween_method(func(v: float) -> void: _coin_label.text = "+%s" % Config.format_number(int(v)), float(coins_from), float(_coin_total), 0.8)
	tween.tween_method(func(v: float) -> void: _xp_label.text = "+%s" % Config.format_number(int(v)), float(xp_from), float(_xp_total), 0.8)
	_badge.level = int(Save.profile["level"])
	_badge.progress = Progression.level_progress()
	_xp_bar.value = Progression.level_progress()
	button.text = "DOUBLED!"
	button.disabled = true
	RewardFlash.play(self, ["+%s COINS" % Config.format_number(stats.coins), "+%s XP" % Config.format_number(stats.xp)])


func _portal_strip() -> Control:
	var seconds := int(AdConfig.reward("portal_seconds", 25.0))
	var panel := UIKit.inset()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(row)
	var icon := IconRect.new(&"modes", DS.SECONDARY, 56.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(UIKit.title("BONUS PORTAL", DS.FONT_SMALL + 2, DS.SECONDARY, HORIZONTAL_ALIGNMENT_LEFT))
	text.add_child(UIKit.label("%d s energy challenge" % seconds, DS.FONT_BODY, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var button := UIKit.button("ENTER", DS.SECONDARY, Vector2(176, 80), 24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ads.track_offer(&"portal")
	UIFx.pulse(button, 0.75, 1.1)
	button.pressed.connect(func() -> void:
		Ads.show(&"portal", self, func() -> void:
			Analytics.track("portal_used")
			portal_requested.emit()))
	row.add_child(button)
	return panel


func _animate_xp(stats: RunStats, badge: LevelBadge, bar: NeonBar, _progress_before: float) -> void:
	var final_progress := Progression.level_progress()
	var tween := create_tween()
	tween.tween_interval(0.7)
	if stats.leveled_up > 0:
		tween.tween_property(bar, "value", 1.0, 0.7).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void:
			badge.level = int(Save.profile["level"])
			bar.value = 0.0
			BurstFx.play(self, badge.global_position - global_position + badge.size * 0.5, DS.SECONDARY, 50)
			Audio.play(&"powerup")
			UIKit.vibrate(40))
	tween.tween_property(bar, "value", final_progress, 0.7).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(badge, "progress", final_progress, 0.7)
	if stats.leveled_up == 0:
		badge.level = int(Save.profile["level"])
