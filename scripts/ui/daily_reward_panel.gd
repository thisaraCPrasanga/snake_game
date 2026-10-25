class_name DailyRewardPanel
extends Control
## "DAILY REWARD" popup: the 7 day calendar, today's reward highlighted, one big claim button.
## Open it with DailyRewardPanel.open(parent, on_claimed). It pays out through StreakManager.claim().

signal claimed(amount: int)
signal closed

var _info: Dictionary
var _tiles: Array[PanelContainer] = []
var _amount_labels: Array[Label] = []
var _icons: Array[IconRect] = []
var _streak_holder: HBoxContainer
var _note: Label
var _button: Button
var _later: Button
var _card: PanelContainer
var _paid := false
var _busy := false
var _tap_ready_at := 0


static func open(parent: Control, on_claimed: Callable = Callable()) -> DailyRewardPanel:
	var panel := DailyRewardPanel.new()
	panel.add_to_group("daily_reward_panel")
	panel.z_index = 300
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	if on_claimed.is_valid():
		panel.claimed.connect(on_claimed)
	panel._build()
	return panel


func _build() -> void:
	_info = StreakManager.status()
	var dim := ColorRect.new()
	dim.color = DS.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	SafeArea.fit_overlay(center)
	_card = UIKit.panel(DS.GOLD, DS.PANEL, true)
	_card.custom_minimum_size = Vector2(minf(660.0, size.x - 32.0), 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	_card.add_child(box)

	var mascot := Mascot.new(Vector2(260, 136))
	mascot.compact = true
	mascot.interactive = false
	mascot.set_mood(Mascot.Mood.CHEER if _info["claimable"] else Mascot.Mood.HAPPY)
	mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mascot)
	box.add_child(UIKit.title("DAILY REWARD", 52, DS.GOLD))
	_streak_holder = HBoxContainer.new()
	_streak_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_streak_holder)
	_refresh_streak_chip()
	_note = UIKit.label("", DS.FONT_SMALL, DS.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note)
	box.add_child(UIKit.spacer(4))

	var week := HBoxContainer.new()
	week.add_theme_constant_override("separation", 6)
	box.add_child(week)
	for i in StreakManager.REWARDS.size():
		week.add_child(_make_tile(i))
	box.add_child(UIKit.spacer(6))

	_button = UIKit.primary_button("", DS.GOLD, &"coin")
	_button.pressed.connect(_on_button)
	box.add_child(_button)
	_later = UIKit.button("LATER", DS.MUTED, Vector2(0, DS.BUTTON_SMALL - 6), 22)
	_later.pressed.connect(_close)
	box.add_child(_later)
	_apply_state()
	UIFx.pop_in(_card, 0.9, DS.TIME_SLOW)
	Audio.play(&"powerup", 1.1, -8.0)


func _make_tile(index: int) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(0, 128)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(column)
	column.add_child(UIKit.label("DAY %d" % (index + 1), DS.FONT_TINY + 1, DS.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
	var icon := IconRect.new(&"star" if index == StreakManager.REWARDS.size() - 1 else &"coin", DS.GOLD, 36.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var amount := UIKit.title("%d" % StreakManager.REWARDS[index], DS.FONT_BODY, DS.TEXT)
	column.add_child(amount)
	_tiles.append(tile)
	_icons.append(icon)
	_amount_labels.append(amount)
	return tile


## Colours the seven tiles: claimed (check), today (gold outline), upcoming (sunken).
func _apply_state() -> void:
	var through := int(_info["claimed_through"])
	var today_slot := int(_info["slot"]) if _info["claimable"] and not _paid else -1
	for i in _tiles.size():
		var kind := Skins.Kind.INSET
		var icon_color := Color(DS.GOLD, 0.45)
		var text_color := Color(DS.TEXT, 0.55)
		var icon_name: StringName = &"star" if i == _tiles.size() - 1 else &"coin"
		if i <= through:
			kind = Skins.Kind.TILE
			icon_name = &"check"
			icon_color = DS.PRIMARY
			text_color = DS.MUTED
		elif i == today_slot:
			kind = Skins.Kind.GLASS_SELECTED
			icon_color = DS.GOLD
			text_color = DS.TEXT
		_tiles[i].add_theme_stylebox_override("panel", Skins.box(DS.GOLD, kind, 18))
		_icons[i].icon = icon_name
		_icons[i].color = icon_color
		_amount_labels[i].add_theme_color_override("font_color", text_color)
	if today_slot >= 0:
		UIFx.pulse(_tiles[today_slot], 0.92, 1.4)
	if _paid:
		_button.text = "AWESOME!"
		_later.visible = false
		var next_slot := (int(_info["next_streak"])) % StreakManager.REWARDS.size()
		_note.text = "Come back tomorrow for +%d coins!" % StreakManager.REWARDS[next_slot]
	elif _info["claimable"]:
		_button.text = "CLAIM  +%d" % int(_info["amount"])
		_note.text = "Your streak restarted - welcome back!" if _info["broken"] else "Play every day: the reward grows!"
	else:
		var next := (int(_info["current"])) % StreakManager.REWARDS.size()
		_button.text = "OK"
		_button.get_child(0).visible = false
		_later.visible = false
		_note.text = "Already claimed today. Tomorrow: +%d coins!" % StreakManager.REWARDS[next]


func _refresh_streak_chip() -> void:
	for child in _streak_holder.get_children():
		child.queue_free()
	var days := int(_info["next_streak"]) if _paid else int(_info["current"])
	if days > 0:
		_streak_holder.add_child(Chip.new("%d DAY STREAK" % days, DS.GOLD, &"flame"))
	else:
		_streak_holder.add_child(UIKit.label("Start your streak today!", DS.FONT_BODY, DS.TEXT))


func _on_button() -> void:
	# Fast repeated taps: the first one claims, later ones are ignored for a moment so the player sees the reward
	# before "AWESOME!" can close the panel, and nothing can be paid twice.
	if _busy or Time.get_ticks_msec() < _tap_ready_at:
		return
	if _paid or not _info["claimable"]:
		_close()
		return
	_busy = true
	var slot := int(_info["slot"])
	var result := StreakManager.claim_detailed()
	if not bool(result["ok"]):
		_busy = false
		if result["reason"] == "save_failed":
			_note.text = "Oops! Your gift could not be saved. Please try again."
			Audio.play(&"hit", 1.0, -8.0)
			return
		_info = StreakManager.status()  # claimed elsewhere (or the clock moved back): show the real state
		_apply_state()
		_refresh_streak_chip()
		return
	var amount := int(result["amount"])
	_paid = true
	_tap_ready_at = Time.get_ticks_msec() + 700
	_busy = false
	_info = StreakManager.status()
	_info["next_streak"] = int(Save.data["streak"]["count"])
	_refresh_streak_chip()
	_apply_state()
	_info["claimed_through"] = slot
	Audio.play(&"victory")
	UIKit.vibrate(30)
	var tile := _tiles[slot]
	tile.pivot_offset = tile.size * 0.5
	var pop := tile.create_tween()
	pop.tween_property(tile, "scale", Vector2(1.18, 1.18), 0.12)
	pop.tween_property(tile, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	BurstFx.play(self, tile.global_position - global_position + tile.size * 0.5, DS.GOLD, 40)
	claimed.emit(amount)


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(func() -> void:
		closed.emit()
		queue_free())
