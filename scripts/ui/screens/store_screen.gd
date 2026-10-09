class_name StoreScreen
extends ScreenBase
## Free coins: daily gift and rewarded ads. (Coins cannot be bought with real money.)

var _balance: Label
var _gift_button: Button
var _gift_panel: PanelContainer
var _ad_button: Button
var _ad_progress: Label
var _ad_dots: PageDots
var _ad_panel: PanelContainer
var _timer := 0.0


func build() -> void:
	mascot_context = &"store"
	set_header("STORE", false)

	var balance_panel := UIKit.panel(DS.GOLD, DS.PANEL, true)
	content.add_child(balance_panel)
	var balance_row := HBoxContainer.new()
	balance_row.alignment = BoxContainer.ALIGNMENT_CENTER
	balance_row.add_theme_constant_override("separation", DS.SPACE_MD)
	balance_panel.add_child(balance_row)
	balance_row.add_child(IconRect.new(&"coin", DS.GOLD, 64.0))
	var balance_box := VBoxContainer.new()
	balance_box.add_theme_constant_override("separation", -6)
	balance_row.add_child(balance_box)
	balance_box.add_child(UIKit.label("YOUR COINS", DS.FONT_TINY + 1, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	_balance = UIKit.title(Config.format_number(int(Save.profile["coins"])), 62, DS.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	balance_box.add_child(_balance)

	_gift_panel = _make_card("DAILY REWARD", "Come back every day: the reward grows for 7 days!", &"flame", DS.ACCENT)
	content.add_child(_gift_panel)
	_gift_button = UIKit.primary_button("CLAIM", DS.ACCENT, &"coin")
	_gift_button.pressed.connect(_on_gift)
	_card_box(_gift_panel).add_child(_gift_button)

	_ad_panel = _make_card("FREE COINS", "Watch a short rewarded video to receive +%d coins." % StoreManager.ad_coins(), &"play", DS.SUCCESS)
	content.add_child(_ad_panel)
	var ad_row := HBoxContainer.new()
	ad_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ad_row.add_theme_constant_override("separation", DS.SPACE_SM)
	_card_box(_ad_panel).add_child(ad_row)
	ad_row.add_child(Chip.new("+%d" % StoreManager.ad_coins(), DS.GOLD, &"coin"))
	_ad_progress = UIKit.label("", DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true)
	ad_row.add_child(_ad_progress)
	_ad_dots = PageDots.new()
	_ad_dots.count = maxi(1, StoreManager.daily_ad_limit())
	_ad_dots.visible = StoreManager.daily_ad_limit() > 0
	_ad_dots.color = DS.SUCCESS
	_card_box(_ad_panel).add_child(_ad_dots)
	_ad_button = UIKit.primary_button("WATCH AD", DS.SUCCESS, &"play")
	_ad_button.pressed.connect(_on_ad)
	_card_box(_ad_panel).add_child(_ad_button)

	var more := _make_card("EARN MORE", "Missions and level-ups pay coins too. Coins can't be bought with real money - play to earn them!", &"missions", DS.ORANGE_ACCENT)
	content.add_child(more)
	var missions_button := UIKit.button("OPEN MISSIONS", DS.MUTED, Vector2(0, DS.BUTTON_SMALL + 6), 26, &"missions")
	missions_button.pressed.connect(func() -> void: navigate.emit(&"missions", {}))
	_card_box(more).add_child(missions_button)
	_refresh()


func _make_card(title_text: String, description: String, icon: StringName, color: Color) -> PanelContainer:
	var panel := UIKit.panel(color)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	box.name = "Box"
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DS.SPACE_SM)
	head.add_child(IconRect.new(icon, color, 38.0))
	head.add_child(UIKit.title(title_text, DS.FONT_BODY, color, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(head)
	var text := UIKit.label(description, DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return panel


func _card_box(panel: PanelContainer) -> VBoxContainer:
	return panel.get_node("Box")


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.25
		_refresh()


func _refresh() -> void:
	var gift_ready := StoreManager.gift_available()
	_gift_button.get_child(0).visible = gift_ready
	_gift_button.text = "CLAIM  +%d" % int(StreakManager.status()["amount"]) if gift_ready else "SEE CALENDAR"
	var left := StoreManager.ads_left()
	var cooldown := StoreManager.cooldown_left()
	if StoreManager.daily_ad_limit() > 0:
		_ad_progress.text = "%d of %d watched today" % [StoreManager.ads_today(), StoreManager.daily_ad_limit()]
		_ad_dots.current = mini(StoreManager.ads_today(), StoreManager.daily_ad_limit() - 1)
	else:
		_ad_progress.text = "Watch as many as you like"
	if left <= 0:
		_ad_button.text = "ALL DONE TODAY"
		_ad_button.disabled = true
		_ad_button.get_child(0).visible = false
	elif cooldown > 0.0:
		_ad_button.text = "NEXT AD IN  0:%02d" % ceili(cooldown)
		_ad_button.disabled = true
		_ad_button.get_child(0).visible = false
	elif not StoreManager.can_watch_ad():
		_ad_button.text = "AD NOT READY"
		_ad_button.disabled = true
		_ad_button.get_child(0).visible = false
	else:
		_ad_button.text = "WATCH AD  +%d" % StoreManager.ad_coins()
		_ad_button.disabled = false
		_ad_button.get_child(0).visible = true
	_balance.text = Config.format_number(int(Save.profile["coins"]))


func _on_gift() -> void:
	DailyRewardPanel.open(self, func(coins: int) -> void: _celebrate(_gift_button, coins, DS.ACCENT))


func _on_ad() -> void:
	Ads.show(&"store_coins", self, func() -> void:
		var coins := StoreManager.grant_ad_reward()
		_celebrate(_ad_button, coins, DS.SUCCESS)
		RewardFlash.play(self, ["+%d COINS" % coins], DS.GOLD))


func _celebrate(source: Control, coins: int, color: Color) -> void:
	Audio.play(&"victory")
	UIKit.vibrate(30)
	BurstFx.play(self, source.global_position - global_position + source.size * 0.5, color, 46)
	var from := int(Save.profile["coins"]) - coins
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _balance.text = Config.format_number(int(v)), float(from), float(Save.profile["coins"]), 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	UIFx.pop_in(_balance, 0.85)
	_timer = 0.9
