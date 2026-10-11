class_name RevivePanel
extends Control
## "OOPS!" continue offer after a crash: watch an ad (free) or pay coins, or give up.
## The ad is never started here; the panel only emits what the player chose.

signal revive_with_coins
signal revive_with_ad
signal declined

const OFFER_SECONDS := 30.0

var _remaining := OFFER_SECONDS
var _paused := false
var _finished := false
var _bar: NeonBar
var _skip: Button


func present(score: int, length: int, revive_number: int, revives_total: int, cost: int, coins: int) -> void:
	PerfStats.event("revive_panel")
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
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(minf(600.0, size.x - 48.0), 0)
	column.add_theme_constant_override("separation", DS.SPACE_SM)
	center.add_child(column)

	# Sad little mascot + a short, friendly question.
	var mascot := Mascot.new(Vector2(240, 150))
	mascot.compact = true
	mascot.interactive = false
	mascot.set_mood(Mascot.Mood.SAD)
	column.add_child(mascot)
	column.add_child(UIKit.title("OOPS!", 64, DS.GOLD))
	column.add_child(UIKit.label("Want to keep playing?", DS.FONT_BODY + 2, DS.TEXT))
	column.add_child(UIKit.label("Score %s   -   Length %d" % [Config.format_number(score), length], DS.FONT_SMALL, DS.MUTED))

	# What the player gets, in three icons.
	var fraction := int(round(float(AdConfig.reward("save_run_length_fraction", 0.7)) * 100.0))
	var seconds := int(AdConfig.reward("save_run_invulnerable_seconds", 3.0))
	var perks := HBoxContainer.new()
	perks.alignment = BoxContainer.ALIGNMENT_CENTER
	perks.add_theme_constant_override("separation", DS.SPACE_SM)
	for perk: Chip in [Chip.new("%d%% size" % fraction, DS.SUCCESS, &"length"), Chip.new("Shield", DS.PRIMARY, &"star"), Chip.new("Safe for %ds" % seconds, DS.WARNING, &"time")]:
		perks.add_child(perk)
	column.add_child(_spacer(6))
	column.add_child(perks)
	column.add_child(_spacer(6))

	# Option 1: free, with an ad.
	var ad_status := Ads.status(&"save_run")
	var ad_button := UIKit.button("Watch ad to continue", DS.SUCCESS, Vector2(0, 104), 34, &"play")
	ad_button.disabled = not ad_status["ok"]
	ad_button.pressed.connect(func() -> void:
		if _finished or _paused:
			return
		_paused = true
		revive_with_ad.emit())
	column.add_child(ad_button)
	if ad_status["ok"]:
		Ads.track_offer(&"save_run")
	else:
		column.add_child(UIKit.label(str(ad_status["reason"]), DS.FONT_TINY + 3, DS.MUTED))

	# Option 2: pay with coins.
	var coin_button := UIKit.button("Use %s coins" % Config.format_number(cost), DS.WARNING, Vector2(0, 84), 30, &"coin")
	coin_button.disabled = coins < cost
	coin_button.pressed.connect(func() -> void: _choose(revive_with_coins))
	column.add_child(coin_button)
	if coins < cost:
		column.add_child(UIKit.label("You have %s - need %s more" % [Config.format_number(coins), Config.format_number(cost - coins)], DS.FONT_TINY + 3, DS.MUTED))

	# Countdown bar and the way out.
	column.add_child(_spacer(4))
	_bar = NeonBar.new(DS.ACCENT, 10.0)
	column.add_child(_bar)
	_skip = UIKit.button("", DS.MUTED, Vector2(0, DS.BUTTON_SMALL), 24)
	_skip.pressed.connect(func() -> void: _choose(declined))
	column.add_child(_skip)
	column.add_child(UIKit.label("Continue %d of %d" % [revive_number, revives_total], DS.FONT_TINY + 3, DS.MUTED))

	UIFx.pop_in(column, 0.92, DS.TIME_SLOW)
	_update_timer()


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


## Called after an ad that did not give a reward: resume the countdown.
func resume() -> void:
	_paused = false


func _choose(action: Signal) -> void:
	if _finished:
		return
	_finished = true
	action.emit()


func _process(delta: float) -> void:
	if _paused or _finished:
		return
	_remaining -= delta
	_update_timer()
	if _remaining <= 0.0:
		_choose(declined)


func _update_timer() -> void:
	_bar.value = _remaining / OFFER_SECONDS
	_skip.text = "Finish game (%d)" % maxi(0, ceili(_remaining))
