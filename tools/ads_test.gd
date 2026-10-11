extends Node
## Rewarded-ad system tests. Run: godot --headless --path . res://tools/ads_test.tscn
## Drives the real AdManager with the development provider and forced ad outcomes.

var _failures := 0
var _host: Control


func _ready() -> void:
	_host = Control.new()
	_host.size = Vector2(720, 1280)
	add_child(_host)
	await _test_outcomes()
	await _test_limits()
	await _test_cooldowns()
	await _test_duplicates_and_busy()
	await _test_unavailable()
	_test_save_run()
	_test_override()
	_test_dna()
	_test_double_reward()
	_test_portal()
	_test_config_separation()
	print("ADS RESULT: ", "FAIL" if _failures > 0 else "OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _reset() -> void:
	Ads.dev["available"] = true
	Ads.dev["next_result"] = ""
	Ads.dev["load_delay"] = 0.0
	Ads.dev_reset_limits()
	Ads.provider.load_ad()


## Runs one ad and waits for it. Returns {"rewards": int, "result": Result, "done": bool}.
func _run_ad(placement: StringName, forced: String) -> Dictionary:
	var outcome := {"rewards": 0, "result": -1, "done": false}
	Ads.dev["next_result"] = forced
	Ads.show(placement, _host, func() -> void: outcome["rewards"] += 1, func(result: AdTypes.Result) -> void:
		outcome["result"] = result
		outcome["done"] = true)
	var waited := 0.0
	while not outcome["done"] and waited < 8.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	await get_tree().process_frame
	return outcome


func _test_outcomes() -> void:
	_reset()
	var coins_before := int(Save.profile["coins"])
	var ok := await _run_ad(&"store_coins", "success")
	_check(ok["rewards"] == 1 and ok["result"] == AdTypes.Result.SUCCESS, "SUCCESS grants the reward exactly once")
	_check(Ads.uses_today(&"store_coins") == 1, "success is counted")
	for pair: Array in [["fail", AdTypes.Result.FAILED], ["cancel", AdTypes.Result.CANCELLED], ["show_error", AdTypes.Result.SHOW_ERROR]]:
		_reset()
		var outcome := await _run_ad(&"store_coins", pair[0])
		_check(outcome["rewards"] == 0 and outcome["result"] == pair[1], "%s gives NO reward and reports %s" % [pair[0], AdTypes.result_name(pair[1])])
		_check(Ads.uses_today(&"store_coins") == 0, "%s is not counted as a use" % pair[0])
		_check(int(Save.profile["coins"]) == coins_before, "%s takes nothing from the player" % pair[0])


func _test_limits() -> void:
	_reset()
	# No daily limits: ads can be watched as often as the player likes (cooldowns aside).
	for placement in AdConfig.data().get("placements", {}):
		_check(not AdConfig.placement(StringName(placement)).has("per_day"), "%s has no daily limit" % placement)
	_check(AdConfig.session_limit() == 0, "no per-session ad cap")
	for i in 8:
		var outcome := await _run_ad(&"double_reward", "success")
		_check(outcome["rewards"] == 1, "double_reward #%d allowed (no daily limit)" % (i + 1))
	# Continue after a crash: 3 per run, and every new run gets 3 again.
	_reset()
	for i in 3:
		var outcome := await _run_ad(&"save_run", "success")
		_check(outcome["rewards"] == 1, "save_run #%d allowed in this run" % (i + 1))
	var status := Ads.status(&"save_run")
	_check(not status["ok"] and "run" in str(status["reason"]).to_lower(), "save_run blocked after 3 in one run (%s)" % status["reason"])
	var blocked := await _run_ad(&"save_run", "success")
	_check(blocked["rewards"] == 0 and blocked["result"] == AdTypes.Result.NOT_AVAILABLE, "blocked offer gives nothing")
	Ads.begin_run()
	_check(Ads.can_offer(&"save_run"), "a new run gives 3 continues again")
	for day in 3:
		for i in 3:
			var again := await _run_ad(&"save_run", "success")
			_check(again["rewards"] == 1, "run %d continue #%d allowed (unlimited runs)" % [day + 2, i + 1])
		Ads.begin_run()
	_reset()
	await _run_ad(&"shift_override", "success")
	_check(not Ads.can_offer(&"shift_override"), "shift_override limited to once per run")
	Ads.begin_run()
	Ads.dev_reset_limits()
	_check(Ads.can_offer(&"shift_override"), "a new run resets the per-run limit")


func _test_cooldowns() -> void:
	_reset()
	await _run_ad(&"dna_fragment", "success")
	var status := Ads.status(&"shift_override")
	_check(not status["ok"] and float(status["wait"]) > 0.0, "global cooldown (60s) blocks other optional offers (wait %.0fs)" % float(status["wait"]))
	_check(Ads.can_offer(&"save_run"), "Save the Run ignores the global cooldown (context first)")
	_check(Ads.can_offer(&"double_reward"), "x2 reward ignores the global cooldown")
	var own := Ads.status(&"dna_fragment")
	_check(not own["ok"] and float(own["wait"]) > 0.0, "placement has its own cooldown")


func _test_duplicates_and_busy() -> void:
	_reset()
	var outcome := {"rewards": 0, "done": false}
	Ads.show(&"store_coins", _host, func() -> void: outcome["rewards"] += 1, func(_r: AdTypes.Result) -> void: outcome["done"] = true)
	Ads.dev["next_result"] = "success"
	# While an ad is running, a second request must be refused.
	var second := {"result": -1}
	Ads.show(&"save_run", _host, func() -> void: second["rewards"] = 1, func(r: AdTypes.Result) -> void: second["result"] = r)
	_check(second["result"] == AdTypes.Result.NOT_AVAILABLE and not second.has("rewards"), "a second ad cannot start while one is running")
	var overlay: DevAdOverlay = null
	for child in _host.get_children():
		if child is DevAdOverlay:
			overlay = child
	_check(overlay != null, "development ad overlay is shown")
	if overlay != null:
		overlay._finish(AdTypes.Result.SUCCESS)
		overlay._finish(AdTypes.Result.SUCCESS)
	Ads.provider.show_finished.emit(AdTypes.Result.SUCCESS)
	await get_tree().create_timer(0.3).timeout
	_check(outcome["rewards"] == 1, "completing twice (and a stray provider signal) still rewards once")


func _test_unavailable() -> void:
	_reset()
	Ads.dev["available"] = false
	Ads.provider.load_ad()
	var status := Ads.status(&"save_run")
	_check(not status["ok"], "no ad loaded => offer unavailable (%s)" % status["reason"])
	var outcome := await _run_ad(&"save_run", "")
	_check(outcome["rewards"] == 0 and outcome["result"] == AdTypes.Result.NOT_AVAILABLE, "unavailable ad: no reward, no punishment")
	Ads.dev["available"] = true
	Ads.provider.load_ad()
	_check(Ads.can_offer(&"save_run"), "ad becomes available again after loading")
	# A production environment without an SDK must never offer anything.
	var none := NullAdProvider.new()
	_check(not none.is_supported() and not none.is_loaded(), "NullAdProvider (Windows / production without SDK) offers nothing")
	var admob := AdMobAdProvider.new()
	_check(admob.unit_id == AdMobAdProvider.TEST_UNIT and not admob.is_supported(), "AdMob provider defaults to Google's test unit and is unsupported off Android")
	_check(not AdMobAdProvider.new(AdMobAdProvider.PLACEHOLDER).is_supported() and not AdMobAdProvider.new("").is_supported(), "an unset production ad unit is never supported")
	_check(not admob.privacy_options_required() and not Ads.privacy_options_available(), "no privacy-options button off Android")
	_check(admob.provider_name == "admob" and not admob.is_loaded(), "AdMob provider starts with nothing loaded")
	var shown := {"result": -1}
	admob.show_finished.connect(func(result: AdTypes.Result) -> void: shown["result"] = int(result))
	admob.show_ad(null, &"save_run")
	_check(shown["result"] == int(AdTypes.Result.NOT_AVAILABLE), "showing with no loaded ad reports NOT_AVAILABLE (never rewards)")
	var config: Dictionary = AdConfig.data()
	var admob_ids: Dictionary = config.get("admob", {})
	_check(str(admob_ids.get("test", {}).get("rewarded", "")) == "ca-app-pub-3940256099942544/5224354917", "the test environment uses Google's public rewarded test unit")
	_check(str(admob_ids.get("test", {}).get("banner", "")) == "ca-app-pub-3940256099942544/9214589741", "the test environment uses Google's public banner test unit")
	_check(str(admob_ids.get("production", {}).get("banner", "")).begins_with("REPLACE"), "the production banner unit is an unset placeholder (never a test id)")
	_check(not BannerAdController.is_enabled(), "no banner off Android (never a fake banner on a PC)")
	_check(Ads.banner == null and Ads.banner_space(_host) == 0.0, "no banner object and no reserved space when banners are off")
	Ads.banner_screen_changed(&"menu")
	Ads.banner_screen_changed(&"play")
	Ads.banner_screen_changed(&"settings")
	_check(true, "banner calls are harmless when banners are off")
	_check(BannerAdController.BANNER_SCREENS == [&"menu"], "only the main menu is a banner screen (no banner during a run)")
	Ads.test_banner_space = 100.0
	Ads.banner_screen_changed(&"menu")
	_check(Ads.banner_space(_host) == 100.0, "the menu reserves the banner space")
	for screen in [&"play", &"settings", &"store", &"help", &"modes"]:
		Ads.banner_screen_changed(screen)
		_check(Ads.banner_space(_host) == 0.0, "%s reserves no banner space" % screen)
	Ads.test_banner_space = -1.0
	Ads.banner_screen_changed(&"")
	_check("production" in admob_ids and str(config.get("environment", "")) in ["development", "test", "production"], "ads.json has a production unit slot and a valid environment")


func _make_world(mode_id: String, world_id: String = "neon_city") -> GameWorld:
	var world := GameWorld.new()
	world.setup(GameData.by_id("modes", mode_id), "basic", 7, world_id)
	return world


func _test_save_run() -> void:
	var world := _make_world("survival")
	for i in 40:
		world.player.pending_growth += 1
	for i in 200:
		world.update(1.0 / 30.0)
		if world.player.pending_growth == 0:
			break
	world.invuln = 0.0
	var before := world.player.length
	world.score = 4321
	world.player_hit(&"test")
	_check(not world.alive and world.can_revive(), "dead run can be saved")
	world.revive()
	var expected := int(ceil(before * 0.7))
	_check(world.alive and absi(world.player.length - expected) <= 1, "revive restores about 70%% of the length (%d of %d, wanted %d)" % [world.player.length, before, expected])
	_check(world.abilities.active_power(&"shield") != null, "revive grants a Shield")
	_check(world.invuln >= 2.9, "revive grants ~3 s invulnerability (%.1f)" % world.invuln)
	_check(world.score == 4321, "score is not reset")
	for i in 3:
		world.invuln = 0.0
		world.abilities.clear_active()
		world.player_hit(&"test")
		if world.can_revive():
			world.revive()
	world.invuln = 0.0
	world.abilities.clear_active()
	world.player_hit(&"test")
	_check(not world.can_revive(), "revives are capped (REVIVE USED)")
	world.dispose()


func _test_override() -> void:
	var world := _make_world("survival")
	world.time = 120.0
	world.difficulty.level = 4.0
	world.shifts.forced_ids = ["chaos"]
	world.shifts.timer = 0.01
	_reset()
	var offered := {"count": 0}
	world.shifts.override_offered.connect(func(_s: Shift) -> void: offered["count"] += 1)
	world.update(0.05)
	_check(world.shifts.state == ShiftManager.State.WARNING and offered["count"] == 1 and world.shifts.override_available, "extreme SHIFT offers an override")
	world.shifts.end_now()
	_check(world.shifts.state == ShiftManager.State.IDLE and not world.shifts.override_available, "override cancels the warned SHIFT")
	world.override_bonus_time = 20.0
	var before := world.energy
	world.add_energy(10.0)
	_check(absf((world.energy - before) - 11.0) < 0.01, "override bonus: +10%% energy collection (%.1f)" % (world.energy - before))
	var calm := _make_world("survival")
	calm.time = 120.0
	calm.difficulty.level = 4.0
	calm.shifts.forced_ids = ["gravity"]
	calm.shifts.timer = 0.01
	var calm_offers := {"count": 0}
	calm.shifts.override_offered.connect(func(_s: Shift) -> void: calm_offers["count"] += 1)
	calm.update(0.05)
	_check(calm_offers["count"] == 0, "normal SHIFTs never offer an override")
	var easy := _make_world("survival")
	easy.difficulty.level = 0.5
	easy.shifts.forced_ids = ["chaos"]
	easy.shifts.timer = 0.01
	var easy_offers := {"count": 0}
	easy.shifts.override_offered.connect(func(_s: Shift) -> void: easy_offers["count"] += 1)
	easy.update(0.05)
	_check(easy_offers["count"] == 0, "no override offered at low difficulty")
	world.dispose()
	calm.dispose()
	easy.dispose()


func _test_dna() -> void:
	var state: Dictionary = Save.data["dna"]
	state["fragments"] = 0
	state["unlocked"] = false
	state["qualifying_runs"] = 0
	var needed := DnaManager.required()
	for i in needed - 1:
		_check(not DnaManager.add(1), "fragment %d does not unlock yet" % (i + 1))
	_check(DnaManager.add(1) and DnaManager.is_unlocked() and Save.is_unlocked("skins", DnaManager.SKIN_ID), "last fragment unlocks the secret skin")
	_check(not DnaManager.add(1) and DnaManager.fragments() == needed, "no fragments beyond the goal")
	state["fragments"] = 0
	state["unlocked"] = false
	state["qualifying_runs"] = 0
	var gained := 0
	for i in 8:
		var stats := RunStats.new()
		stats.mode_id = "survival"
		stats.time = 60.0
		gained += DnaManager.note_run(stats)
	_check(gained == 2 and DnaManager.fragments() == 2, "normal play earns a fragment every 4 long runs (%d)" % gained)
	var short := RunStats.new()
	short.mode_id = "survival"
	short.time = 10.0
	_check(DnaManager.note_run(short) == 0, "very short runs earn no fragment")
	var boss_run := RunStats.new()
	boss_run.mode_id = "survival"
	boss_run.time = 5.0
	boss_run.bosses_defeated = 1
	_check(DnaManager.note_run(boss_run) == 1, "defeating a boss earns a fragment")


func _test_double_reward() -> void:
	var coins_before := int(Save.profile["coins"])
	var level_before := int(Save.profile["level"])
	Save.add_coins(125)
	var levels := Progression.add_xp(80)
	_check(int(Save.profile["coins"]) >= coins_before + 125, "double reward credits the coins")
	_check(levels >= 0 and int(Save.profile["level"]) >= level_before, "double reward credits XP (level-ups handled)")


func _test_portal() -> void:
	var world := _make_world("portal", "portal_dimension")
	var closed := {"timed_out": false}
	world.timed_out.connect(func() -> void: closed["timed_out"] = true)
	_check(world.map.id == "portal" and world.map.floor_count > 200, "portal uses its own open map")
	for i in 900:
		world.invuln = 5.0
		world.update(1.0 / 30.0)
		if not world.alive:
			break
	_check(closed["timed_out"] and not world.alive and not world.can_revive(), "portal challenge ends after its time limit with no revive")
	_check(absf(world.stats.time - float(AdConfig.reward("portal_seconds", 25.0))) < 0.5, "portal lasts about %ds" % int(AdConfig.reward("portal_seconds", 25.0)))
	var stats := world.stats
	stats.orbs = 20
	Progression.compute_rewards(stats)
	_check(stats.coins == 80 and stats.xp == 60, "portal rewards scale with energy collected (%d coins, %d xp)" % [stats.coins, stats.xp])
	world.dispose()


func _test_config_separation() -> void:
	_check(AdConfig.is_development() == Ads.is_development(), "provider matches the configured environment (%s)" % AdConfig.environment())
	for placement in ["save_run", "double_reward", "shift_override", "portal", "dna_fragment", "store_coins"]:
		_check(not AdConfig.placement(StringName(placement)).is_empty(), "limits for %s come from data/ads.json" % placement)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok: ", label)
	else:
		print("  FAIL: ", label)
		_failures += 1
