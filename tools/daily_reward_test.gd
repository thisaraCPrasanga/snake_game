extends Control
## Daily reward (StreakManager + DailyRewardPanel + main-menu card) tests with a fake clock. Needs no waiting: the
## calendar is set through StreakManager.clock. Uses the separate test save files (tools never touch the real save).
##   godot --headless --path . res://tools/daily_reward_test.tscn
## Exit code 0 = all passed. Every line prints "ok" or "FAIL".

var _fails := 0
var _checks := 0
var _today := "2031-03-01"


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _set_day(date: String) -> void:
	_today = date


func _fresh() -> void:
	for p in [Save.SAVE_PATH, Save.BACKUP_PATH, Save.TEMP_PATH, Save.SAVE_PATH + ".corrupt"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Save.data = Save.defaults()


func _coins() -> int:
	return int(Save.profile["coins"])


## Pretends the app was closed and started again: the next start only knows what is in the save file.
func _restart() -> void:
	Save.save_game()
	Save.data = Save.defaults()
	Save.load_game()


func _find_text(node: Node, text: String) -> bool:
	if (node is Label and (node as Label).text == text) or (node is Button and (node as Button).text == text):
		return true
	for child in node.get_children():
		if _find_text(child, text):
			return true
	return false


func _ready() -> void:
	_check(Save.SAVE_PATH == "user://test_save.json", "tools use the test save path, not the real one")
	StreakManager.clock = func() -> String: return _today
	size = Vector2(720, 1280)
	_test_calendar_math()
	_test_first_claim_and_coins()
	_test_same_day_rejected()
	_test_restart_keeps_claim()
	_test_next_eligibility_and_midnight()
	_test_month_and_year_ends()
	_test_streak_rules()
	_test_clock_manipulation()
	_test_corrupted_data()
	_test_failed_save()
	await _test_panel_state_and_rapid_taps()
	await _test_failed_save_in_panel()
	await _test_menu_refresh()
	StreakManager.clock = Callable()
	_check(StreakManager.today_string() == Time.get_date_string_from_system(), "without a test clock the device date is used")
	_fresh()
	print("DAILY REWARD RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# --- calendar maths ---------------------------------------------------------------------------------------------

func _test_calendar_math() -> void:
	print("calendar maths")
	_check(StreakManager.day_number("1970-01-01") == 0 and StreakManager.day_number("1970-01-02") == 1, "day numbers start at 1970-01-01 = 0")
	_check(StreakManager.day_number("2024-02-29") == 19782, "known day number: 2024-02-29")
	# Cross-check every day of 2020..2110 against the engine's own calendar.
	var mismatches := 0
	var date_unix := int(Time.get_unix_time_from_datetime_string("2020-01-01T00:00:00"))
	for i in 365 * 91:
		var stamp := Time.get_date_string_from_unix_time(date_unix + i * 86400)
		if StreakManager.day_number(stamp) != (date_unix + i * 86400) / 86400:
			mismatches += 1
	_check(mismatches == 0, "day_number agrees with the engine calendar for 33000 days (2020-2110), mismatches: %d" % mismatches)
	for bad in ["", "banana", "2031-13-01", "2031-00-10", "2031-02-29", "2100-02-29", "2031-04-31", "2031-1-1", "2031/03/01", "20310301", "1969-12-31", "2031-03-1x", "+031-03-01", "2031-03-01 "]:
		_check(StreakManager.day_number(bad) == -1, "invalid date \"%s\" is rejected without an engine error" % bad)
	_check(StreakManager.day_number("2000-02-29") > 0 and StreakManager.day_number("2400-02-29") > 0, "leap days of 2000 and 2400 exist")


# --- 1, 2: first claim and coins --------------------------------------------------------------------------------

func _test_first_claim_and_coins() -> void:
	print("first claim")
	_fresh()
	_set_day("2031-03-01")
	var info := StreakManager.status()
	_check(info["claimable"] and info["slot"] == 0 and info["amount"] == 20 and info["current"] == 0 and not info["broken"], "a first-time player can claim day 1 (20 coins)")
	var result := StreakManager.claim_detailed()
	_check(result["ok"] and result["amount"] == 20 and result["reason"] == "claimed", "claim result says claimed, 20 coins")
	_check(_coins() == 20, "the reward is added to the coin balance (0 -> 20)")
	Save.profile["coins"] = 1000
	_set_day("2031-03-02")
	var before := _coins()
	_check(StreakManager.claim() == 30 and _coins() == before + 30, "day 2 adds exactly 30 on top of the existing balance")


# --- 3, 4: same period and rapid presses ------------------------------------------------------------------------

func _test_same_day_rejected() -> void:
	print("same reward period")
	_fresh()
	_set_day("2031-03-01")
	StreakManager.claim()
	var coins := _coins()
	var result := StreakManager.claim_detailed()
	_check(not result["ok"] and result["reason"] == "already_claimed" and _coins() == coins, "a second claim on the same day is rejected, balance unchanged")
	var paid := 0
	for i in 20:
		paid += StreakManager.claim()
	_check(paid == 0 and _coins() == coins, "20 rapid claim calls on the same day pay nothing")
	_check(not StreakManager.claimable(), "claimable() is false after the claim")


# --- 5: restart ------------------------------------------------------------------------------------------------

func _test_restart_keeps_claim() -> void:
	print("restart")
	_fresh()
	_set_day("2031-03-01")
	StreakManager.claim()
	_restart()
	_check(_coins() == 20 and int(Save.data["streak"]["count"]) == 1 and Save.data["streak"]["last_date"] == "2031-03-01", "after a restart the coins, streak count and claim date are still there")
	_check(not StreakManager.claimable() and StreakManager.claim() == 0 and _coins() == 20, "after a restart the same day can not be claimed again")
	_set_day("2031-03-02")
	_check(StreakManager.claimable() and StreakManager.status()["current"] == 1, "after a restart the next day is claimable and the streak is intact")
	_restart()
	_check(StreakManager.claim() == 30 and _coins() == 50, "claiming after two restarts pays day 2 once (coins 50)")


# --- 6, 7: next eligibility and midnight -----------------------------------------------------------------------

func _test_next_eligibility_and_midnight() -> void:
	print("eligibility and midnight")
	_fresh()
	_set_day("2031-03-01")
	StreakManager.claim()
	# The reward follows the calendar date, so 00:00 is the boundary: 23:59 still shows 03-01, 00:00 shows 03-02.
	_set_day("2031-03-01")
	_check(not StreakManager.claimable(), "23:59 on the claim day: still not claimable")
	_set_day("2031-03-02")
	var info := StreakManager.status()
	_check(info["claimable"] and info["next_streak"] == 2 and info["amount"] == 30 and not info["broken"], "00:00 the next day: claimable, streak continues with 30 coins")
	_check(StreakManager.claim("2031-03-02") == 30, "an explicit date works the same as the clock")
	_check(not StreakManager.claimable("2031-03-02"), "and is claimed once")
	_check(StreakManager.status("2031-03-02")["claimed_through"] == 1, "the day-2 tile is marked as claimed")


# --- 8: month end, year end, leap years ------------------------------------------------------------------------

func _test_month_and_year_ends() -> void:
	print("month end / year end / leap years")
	var cases := [
		["2031-01-31", "2031-02-01", "month end (31 days)"],
		["2031-04-30", "2031-05-01", "month end (30 days)"],
		["2031-02-28", "2031-03-01", "February in a normal year"],
		["2032-02-28", "2032-02-29", "leap day exists in 2032"],
		["2032-02-29", "2032-03-01", "after the leap day"],
		["2100-02-28", "2100-03-01", "2100 is not a leap year"],
		["2031-12-31", "2032-01-01", "year end"],
		["2099-12-31", "2100-01-01", "century change"],
	]
	for case in cases:
		_fresh()
		StreakManager.claim(case[0])
		var info := StreakManager.status(case[1])
		_check(info["claimable"] and info["next_streak"] == 2 and not info["broken"], "%s: %s -> %s continues the streak" % [case[2], case[0], case[1]])
		_check(not StreakManager.claimable(case[0]), "%s: the claim day itself is closed" % case[2])
	_fresh()
	StreakManager.claim("2031-02-28")
	_check(StreakManager.status("2031-03-02")["broken"], "2031-02-28 then 03-02 is a missed day (2031 has no Feb 29)")
	_fresh()
	StreakManager.claim("2032-02-28")
	_check(StreakManager.status("2032-03-01")["broken"], "2032-02-28 then 03-01 skips the leap day (02-29): streak breaks")


# --- 9: streak rules -------------------------------------------------------------------------------------------

func _test_streak_rules() -> void:
	print("streak rules")
	_fresh()
	var paid: Array[int] = []
	for day in range(1, 8):
		paid.append(StreakManager.claim("2031-05-%02d" % day))
	_check(paid == [20, 30, 40, 60, 80, 100, 200], "seven consecutive days pay the documented schedule %s" % str(paid))
	var info := StreakManager.status("2031-05-08")
	_check(info["next_streak"] == 8 and info["slot"] == 0 and info["amount"] == 20 and info["claimed_through"] == -1, "day 8 starts a new cycle (20) but the streak keeps counting")
	_check(StreakManager.claim("2031-05-08") == 20 and int(Save.data["streak"]["count"]) == 8 and int(Save.data["streak"]["best"]) == 8, "day 8 paid 20, streak 8, best 8")
	info = StreakManager.status("2031-05-10")
	_check(info["claimable"] and info["broken"] and info["amount"] == 20 and info["current"] == 0, "missing one whole day (gap of 2) restarts the streak at day 1")
	_check(StreakManager.claim("2031-05-10") == 20 and int(Save.data["streak"]["count"]) == 1 and int(Save.data["streak"]["best"]) == 8, "after the miss: day 1 pays 20, streak 1, best streak is kept")
	_check(StreakManager.claim("2031-05-11") == 30, "a new streak grows again")
	_check(StreakManager.status("2031-08-01")["broken"] and StreakManager.claim("2031-08-01") == 20, "a long absence also restarts at day 1")


# --- clock changes (device-clock manipulation) -----------------------------------------------------------------

func _test_clock_manipulation() -> void:
	print("clock changes")
	_fresh()
	StreakManager.claim("2031-06-10")
	_check(not StreakManager.claimable("2031-06-09") and not StreakManager.claimable("2031-06-08"), "the clock set back 1-2 days does not allow a second claim")
	_check(StreakManager.claim("2031-06-09") == 0, "claiming with the clock set back pays nothing")
	_check(StreakManager.status("2031-06-09")["current"] == 1, "the streak is not lost by a small clock change back")
	_fresh()
	StreakManager.claim("2031-06-10")
	_check(StreakManager.claimable("2031-01-01"), "a claim date far in the future (clock was set forward once, then back) does not lock the player out for months")
	_check(StreakManager.claim("2031-01-01") == 20 and int(Save.data["streak"]["count"]) == 1, "...the streak restarts at day 1 (no escalation by clock tricks)")
	# Documented limitation: moving the device date forward one day at a time claims every "day".
	_fresh()
	var total := 0
	for day in range(1, 8):
		total += StreakManager.claim("2031-07-%02d" % day)
	var cycle := 0
	for amount in StreakManager.REWARDS:
		cycle += amount
	_check(total == cycle and cycle == 530, "KNOWN LIMITATION: a player who advances the device date by hand earns the full 7-day cycle (%d) at once; an offline game can not prevent this" % cycle)


# --- 10: corrupted data ----------------------------------------------------------------------------------------

func _test_corrupted_data() -> void:
	print("corrupted data")
	for bad_date in ["banana", "2031-13-45", "", "0000-00-00", "9999-12-31", "2031-02-30", "😀"]:
		_fresh()
		Save.data["streak"]["last_date"] = bad_date
		var info := StreakManager.status("2031-03-01")
		var ok: bool = info["claimable"] and info["amount"] == 20 and info["current"] == 0
		_check(ok, "saved claim date \"%s\" -> treated as no claim, reward available, no crash" % bad_date)
		_check(StreakManager.claim("2031-03-01") == 20 and _coins() == 20, "...and it pays once (20)")
	_fresh()
	Save.data["streak"]["count"] = -7
	Save.data["streak"]["last_date"] = "2031-02-28"
	var info := StreakManager.status("2031-03-01")
	_check(info["next_streak"] == 1 and info["amount"] == 20, "negative saved streak count -> treated as 0")
	_fresh()
	Save.data["streak"]["count"] = 4000000000
	Save.data["streak"]["last_date"] = "2031-02-28"
	info = StreakManager.status("2031-03-01")
	_check(int(info["slot"]) >= 0 and int(info["slot"]) < 7 and int(info["amount"]) > 0, "a huge saved streak count still gives a valid reward slot")
	_fresh()
	Save.data["streak"] = "not a dictionary"
	_check(StreakManager.claimable("2031-03-01") and StreakManager.claim("2031-03-01") == 20, "the streak entry replaced by a string is rebuilt")
	_fresh()
	Save.data.erase("streak")
	_check(StreakManager.claim("2031-03-01") == 20, "a missing streak entry is rebuilt")
	_fresh()
	Save.data["streak"] = {"last_date": 12345, "count": "many"}
	_check(StreakManager.claim("2031-03-01") == 20, "wrong value types and missing keys do not crash")
	# The same through the real file loader.
	_fresh()
	var f := FileAccess.open(Save.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"profile":{"coins":5},"streak":{"last_date":["x"],"count":-3,"best":"zz"}}')
	f.close()
	Save.data = Save.defaults()
	Save.load_game()
	_check(_coins() == 5 and StreakManager.claimable("2031-03-01"), "a save file with a damaged streak section loads and the reward works")
	_fresh()
	f = FileAccess.open(Save.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"streak": 17, ')
	f.close()
	Save.data = Save.defaults()
	Save.load_game()
	_check(StreakManager.claim("2031-03-01") == 20, "a truncated save file falls back to a fresh start and the reward works")


# --- 12: failed persistence ------------------------------------------------------------------------------------

func _test_failed_save() -> void:
	print("failed save")
	_fresh()
	Save.profile["coins"] = 100
	var good_temp := Save.TEMP_PATH
	Save.TEMP_PATH = "user://no_such_folder/x.tmp"  # makes every write fail
	var result := StreakManager.claim_detailed("2031-03-01")
	_check(not result["ok"] and result["reason"] == "save_failed" and result["amount"] == 0, "storage failure is reported as save_failed, not as a claim")
	_check(_coins() == 100, "the balance is rolled back (100)")
	_check(int(Save.data["streak"]["count"]) == 0 and Save.data["streak"]["last_date"] == "", "the streak state is rolled back")
	_check(StreakManager.claimable("2031-03-01"), "the reward is still available to try again")
	_check(StreakManager.claim("2031-03-01") == 0 and _coins() == 100, "retrying while storage still fails pays nothing")
	Save.TEMP_PATH = good_temp
	_check(StreakManager.claim("2031-03-01") == 20 and _coins() == 120, "when storage works again the claim pays once (120)")
	_restart()
	_check(_coins() == 120 and not StreakManager.claimable("2031-03-01"), "and survives a restart")
	_check(Save.save_game() == true, "save_game() reports success when the file is written")
	Save.TEMP_PATH = "user://no_such_folder/x.tmp"
	_check(Save.save_game() == false, "save_game() reports failure when the file can not be written")
	Save.TEMP_PATH = good_temp


# --- 4, 11: the claim popup -------------------------------------------------------------------------------------

func _test_panel_state_and_rapid_taps() -> void:
	print("claim popup")
	_fresh()
	_set_day("2031-04-01")
	var panel := DailyRewardPanel.open(self)
	await get_tree().create_timer(0.3).timeout
	_check(StreakManager.claimable() and panel._button.text == "CLAIM  +20" and not panel._button.disabled, "popup before claiming: button says CLAIM +20 and matches the reward state")
	var claimed_events: Array[int] = []
	panel.claimed.connect(func(c: int) -> void: claimed_events.append(c))
	for i in 10:
		panel._on_button()
	_check(_coins() == 20 and claimed_events == [20], "10 rapid presses pay once: coins 20, one claimed signal")
	_check(panel._button.text == "AWESOME!" and not StreakManager.claimable(), "popup after claiming: AWESOME! and the state is claimed")
	_check(is_instance_valid(panel) and not panel.is_queued_for_deletion(), "rapid presses right after the claim do not close the popup before the reward is seen")
	await get_tree().create_timer(0.9).timeout
	panel._on_button()
	await get_tree().create_timer(0.5).timeout
	_check(not is_instance_valid(panel), "a later press closes the popup")
	_check(_coins() == 20, "closing paid nothing extra")
	var again := DailyRewardPanel.open(self)
	await get_tree().create_timer(0.3).timeout
	_check(again._button.text == "OK" and String(again._note.text).begins_with("Already claimed today"), "reopening the same day: OK, 'Already claimed today' (matches the reward state)")
	again._on_button()
	await get_tree().create_timer(0.5).timeout
	_check(_coins() == 20, "pressing OK pays nothing")
	_set_day("2031-04-02")
	var next := DailyRewardPanel.open(self)
	await get_tree().create_timer(0.3).timeout
	_check(next._button.text == "CLAIM  +30", "next day: the popup offers day 2 (30)")
	# Two popups open at once (menu card + store button): only one can pay.
	var twin := DailyRewardPanel.open(self)
	await get_tree().create_timer(0.3).timeout
	next._on_button()
	twin._on_button()
	_check(_coins() == 50, "two popups open at once pay only once (coins 50)")
	_check(twin._button.text == "OK" and String(twin._note.text).begins_with("Already claimed today"), "the second popup switches to the claimed state")
	for leftover in [next, twin, again]:
		if is_instance_valid(leftover):
			leftover.queue_free()


func _test_failed_save_in_panel() -> void:
	print("claim popup with a failed save")
	_fresh()
	_set_day("2031-04-01")
	var good_temp := Save.TEMP_PATH
	Save.TEMP_PATH = "user://no_such_folder/x.tmp"
	var panel := DailyRewardPanel.open(self)
	await get_tree().create_timer(0.3).timeout
	var events: Array[int] = []
	panel.claimed.connect(func(c: int) -> void: events.append(c))
	panel._on_button()
	_check(events.is_empty() and _coins() == 0 and panel._button.text == "CLAIM  +20" and not panel._button.disabled, "failed save: no celebration, no coins, the CLAIM button is still there")
	_check(String(panel._note.text).contains("could not be saved"), "failed save: the popup says so instead of pretending")
	Save.TEMP_PATH = good_temp
	panel._on_button()
	_check(events == [20] and _coins() == 20 and panel._button.text == "AWESOME!", "pressing again once storage works pays 20 once")
	panel.queue_free()


# --- 11: main menu card follows the reward state ---------------------------------------------------------------

func _test_menu_refresh() -> void:
	print("main menu")
	_fresh()
	_set_day("2031-04-01")
	var menu := MenuScreen.new()
	add_child(menu)
	var navigations: Array[StringName] = []
	menu.navigate.connect(func(target: StringName, _args: Dictionary) -> void: navigations.append(target))
	await get_tree().create_timer(0.4).timeout
	_check(_find_text(menu, "Your daily gift!") and _find_text(menu, "Tap to get 20 coins"), "menu card shows the gift as available")
	var card := _find_card(menu)
	_check(card != null, "found the daily card button")
	card.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var panels := get_tree().get_nodes_in_group("daily_reward_panel")
	_check(panels.size() == 1, "tapping the card opens one popup")
	var panel: DailyRewardPanel = panels[0]
	panel._on_button()
	await get_tree().create_timer(0.9).timeout
	panel._on_button()  # AWESOME! closes it
	await get_tree().create_timer(0.6).timeout
	_check(_coins() == 20, "claimed from the menu card: 20 coins")
	_check(navigations == [&"menu"], "after the popup closes the menu rebuilds itself (so the card and the coin total refresh)")
	menu.queue_free()
	var fresh_menu := MenuScreen.new()
	add_child(fresh_menu)
	await get_tree().create_timer(0.4).timeout
	_check(not _find_text(fresh_menu, "Your daily gift!") and _find_text(fresh_menu, "1 day of playing") and _find_text(fresh_menu, "Come back tomorrow for +30 coins"), "rebuilt menu: card shows the streak and tomorrow's reward, no 'available' state")
	_check(_find_text(fresh_menu, "20"), "rebuilt menu: the coin total reads 20")
	# A new day while the menu stays open (phone asleep over midnight).
	var nav2: Array[StringName] = []
	fresh_menu.navigate.connect(func(target: StringName, _args: Dictionary) -> void: nav2.append(target))
	_set_day("2031-04-02")
	fresh_menu._check_new_day()
	_check(nav2 == [&"menu"], "a new calendar day while the menu is open rebuilds it (gift available again)")
	fresh_menu._check_new_day()
	_check(nav2 == [&"menu"], "...only once")
	fresh_menu.queue_free()


func _find_card(node: Node) -> Button:
	if node is Button and _find_text(node, "Your daily gift!"):
		return node
	for child in node.get_children():
		var found := _find_card(child)
		if found != null:
			return found
	return null
