extends Node
## Hostile-player QA: rapid navigation, restart loops, pause/resume spam, double revive, Back during an ad,
## result-screen button spam, leaving a screen mid-ad, window resizing.
##   godot --path . res://tools/qa_stress.tscn --resolution 540x960      (windowed; read the output for FAIL / SCRIPT ERROR)

var _main: Control
var _failed := 0
var _bot := Bot.new()


func _check(ok: bool, label: String) -> void:
	print(("  ok: " if ok else "  FAIL: ") + label)
	if not ok:
		_failed += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _game() -> Game:
	return _main._current as Game


func _ready() -> void:
	Save.profile["coins"] = 900
	Save.settings["difficulty"] = 1
	StreakManager.popup_shown = true
	Ads.dev_reset_limits()
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _idle_main() -> void:
	var guard := 0
	while _main._busy and guard < 300:
		await _frames(1)
		guard += 1


## Starts a run and waits until it is PLAYING (the snake is made safe from walls while we poke at the UI).
func _start_run(mode: String = "survival") -> Game:
	await _idle_main()
	var previous: Control = _main._current
	_main.go(&"play", {"mode": mode})
	var waited := 0.0
	while waited < 8.0:
		await _frames(1)
		waited += get_process_delta_time()
		var g := _game()
		if g != null and g != previous and g.world != null and g.state == Game.State.PAUSED:
			g.toggle_pause()  # the window was not focused: the run paused itself, which is correct
		if g != null and g != previous and g.world != null and g.state == Game.State.PLAYING:
			g.world.invuln = 999.0
			return g
	return _game()


func _steer_for(g: Game, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds and is_instance_valid(g):
		await _frames(1)
		elapsed += get_process_delta_time()
		if g.world != null and g.world.alive and g.state == Game.State.PLAYING:
			g.world.invuln = 999.0
			_bot.think(g.world)


func _kill(g: Game) -> void:
	g.world.invuln = 0.0
	g.world.abilities.clear_active()
	g.world.player_hit(&"qa")


func _wait_state(g: Game, wanted: Game.State, seconds: float) -> bool:
	var waited := 0.0
	while waited < seconds and is_instance_valid(g):
		if g.state == wanted:
			return true
		await _frames(1)
		waited += get_process_delta_time()
	return is_instance_valid(g) and g.state == wanted


## QA_STOP_AFTER=N (environment) ends the test after scenario N, to bisect problems.
func _stop_after(n: int) -> bool:
	var value := OS.get_environment("QA_STOP_AFTER")
	return value != "" and int(value) == n


func _finish() -> void:
	print("QA RESULT: ", "FAIL (%d)" % _failed if _failed > 0 else "OK")
	get_tree().quit(1 if _failed > 0 else 0)


func _run() -> void:
	await _wait(1.8)
	var objects_before := int(Performance.get_monitor(Performance.OBJECT_COUNT))

	print("S1 rapid navigation")
	for id in [&"modes", &"snakes", &"skills", &"settings", &"collection", &"store", &"missions", &"menu"]:
		_main.go(id, {})
	await _wait(1.2)
	await _idle_main()
	_check(not _main._busy and is_instance_valid(_main._current) and _main._holder.get_child_count() == 1, "many go() calls in one frame settle on exactly one screen")
	for id in [&"modes", &"snakes", &"skills", &"settings", &"collection", &"store", &"missions", &"menu"]:
		_main.go(id, {})
		await _wait(0.12)
	await _wait(1.0)
	await _idle_main()
	_check(not _main._busy and _main._holder.get_child_count() == 1, "back-to-back navigation every 0.12 s stays consistent")

	if _stop_after(1):
		_finish()
		return
	print("S2 restart loop (20 runs)")
	var stable := true
	for i in 20:
		await _idle_main()
		_main.go(&"play", {"mode": "survival" if i % 2 == 0 else "classic"})
		await _wait(0.45)
		await _idle_main()
		stable = stable and _main._holder.get_child_count() == 1
		_main.go(&"menu", {})
		await _wait(0.45)
		await _idle_main()
		stable = stable and _main._holder.get_child_count() == 1
	_check(stable, "20 play/menu cycles never leave two screens alive")

	if _stop_after(2):
		_finish()
		return
	print("S3 pause / resume / back spam while playing")
	var g := await _start_run()
	_check(g != null and g.state == Game.State.PLAYING, "a run starts")
	var events := [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_GO_BACK_REQUEST]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 80:
		g._notification(events[rng.randi() % events.size()])
		if i % 7 == 0:
			g.toggle_pause()
		await _frames(rng.randi_range(0, 3))
	await _wait(4.0)
	if g.state == Game.State.PAUSED:
		g.toggle_pause()
		await _wait(2.0)
	var t0 := g.world.time
	await _steer_for(g, 1.0)
	_check(g.state == Game.State.PLAYING and g.world.time > t0 + 0.5, "the run is still playable after 80 pause/resume/back events (state %d)" % g.state)

	print("S3b leaving the app during the 3-2-1 countdown")
	await _idle_main()
	var before_node: Control = _main._current
	_main.go(&"play", {"mode": "classic"})
	var cd := 0.0
	while cd < 4.0 and (_game() == null or _game() == before_node or _game().world == null or _game().state != Game.State.READY):
		await _frames(1)
		cd += get_process_delta_time()
	var counting := _game()
	_check(counting != null and counting.state == Game.State.READY, "a run starts in its countdown")
	if counting != null:
		counting._notification(NOTIFICATION_APPLICATION_PAUSED)
		await _wait(4.5)
		_check(counting.state == Game.State.PAUSED, "switching apps during the countdown pauses the run instead of starting it (state %d)" % counting.state)
		counting.world.invuln = 999.0
		counting.toggle_pause()
		await _wait(3.0)
		_check(counting.state == Game.State.PLAYING, "resuming afterwards counts down again and plays (state %d)" % counting.state)
		g = counting

	if _stop_after(3):
		_finish()
		return
	print("S4 double revive taps")
	Save.profile["coins"] = 900
	await _steer_for(g, 0.2)
	_kill(g)
	var reached := await _wait_state(g, Game.State.REVIVE, 6.0)
	_check(reached, "the continue offer appears after a crash")
	if reached:
		var coins_before := int(Save.profile["coins"])
		g._on_revive_coins()
		g._on_revive_coins()
		g._on_revive_coins()
		g._decline_revive()
		await _wait(0.5)
		_check(g.world.revives_used == 1 and coins_before - int(Save.profile["coins"]) == Config.REVIVE_COSTS[0], "three rapid coin taps revive once and charge once (used %d, paid %d)" % [g.world.revives_used, coins_before - int(Save.profile["coins"])])

	if _stop_after(4):
		_finish()
		return
	print("S5 Back pressed during a revive ad / failed ad")
	await _wait(3.5)
	await _steer_for(g, 0.5)
	Ads.dev_reset_limits()
	_kill(g)
	reached = await _wait_state(g, Game.State.REVIVE, 6.0)
	if reached:
		Ads.dev["available"] = true
		Ads.provider.load_ad()
		await _frames(2)
		var used_before := g.world.revives_used
		g._on_revive_ad()
		await _wait(0.8)
		g._notification(NOTIFICATION_WM_GO_BACK_REQUEST)  # Back while the ad is showing must be ignored
		g._on_revive_coins()  # and so must a stray coin tap
		await _wait(0.3)
		_check(g.state == Game.State.AD, "Back and stray taps are ignored while the ad is showing (state %d)" % g.state)
		var overlay := _find_overlay(g)
		if overlay != null:
			overlay._finish(AdTypes.Result.SUCCESS)
		await _wait(1.0)
		_check((g.state == Game.State.READY or g.state == Game.State.PLAYING) and g.world.revives_used == used_before + 1, "the completed ad revives the run exactly once (used %d)" % g.world.revives_used)
	else:
		_check(false, "continue offer for the ad test")
	await _wait(3.5)
	await _steer_for(g, 0.5)
	Ads.dev_reset_limits()
	_kill(g)
	reached = await _wait_state(g, Game.State.REVIVE, 6.0)
	if reached:
		Ads.provider.load_ad()
		await _frames(2)
		g._on_revive_ad()
		await _wait(0.8)
		var overlay2 := _find_overlay(g)
		if overlay2 != null:
			overlay2._finish(AdTypes.Result.CANCELLED)
		await _wait(0.6)
		_check(g.state == Game.State.REVIVE and is_instance_valid(g._revive_panel), "a cancelled ad returns to the continue offer (state %d)" % g.state)
		g._decline_revive()
		await _wait(0.5)
		_check(g.state == Game.State.OVER, "declining afterwards ends the run")
	else:
		_check(false, "continue offer for the cancelled-ad test")

	if _stop_after(5):
		_finish()
		return
	print("S6 result-screen button spam")
	g = await _start_run()
	g.world.revives_used = 3
	await _steer_for(g, 0.3)
	_kill(g)
	reached = await _wait_state(g, Game.State.OVER, 6.0)
	_check(reached, "the result screen appears")
	if reached and g._over_panel != null:
		for i in 4:
			g._over_panel.retry_pressed.emit()
		g._over_panel.menu_pressed.emit()
		g._over_panel.menu_pressed.emit()
	await _wait(1.6)
	await _idle_main()
	_check(_main._holder.get_child_count() == 1 and _count_games(_main) <= 1, "spamming RETRY and MENU leaves a single screen (games alive: %d)" % _count_games(_main))
	_main.go(&"menu", {})
	await _wait(1.0)

	if _stop_after(6):
		_finish()
		return
	print("S7 leaving a screen while an ad is showing")
	await _idle_main()
	Ads.dev_reset_limits()
	_main.go(&"collection", {})
	await _wait(1.0)
	var screen := _main._current as Control
	Ads.dev["available"] = true
	Ads.provider.load_ad()
	await _frames(2)
	Ads.show(&"dna_fragment", screen, func() -> void: pass)
	await _wait(0.4)
	_check(Ads.is_busy(), "an ad is showing")
	_main.go(&"menu", {})
	await _wait(1.2)
	await _idle_main()
	_check(not Ads.is_busy(), "the ad system is not stuck busy after its screen disappeared")
	Ads.dev_reset_limits()
	var again := Ads.status(&"store_coins")
	_check(bool(again["ok"]), "ads can be shown again afterwards (%s)" % str(again["reason"]))

	if _stop_after(7):
		_finish()
		return
	print("S8 autoload signal after a screen is gone")
	Ads.ad_finished.emit(&"qa", AdTypes.Result.SUCCESS)
	await _frames(3)
	_check(true, "no crash when an ad signal fires after the collection screen closed (check the log for errors)")

	if _stop_after(8):
		_finish()
		return
	print("S9 window resizing")
	var sizes: Array[Vector2i] = [Vector2i(540, 960), Vector2i(1280, 720), Vector2i(360, 800), Vector2i(900, 900), Vector2i(480, 1100), Vector2i(540, 960)]
	g = await _start_run()
	for s in sizes:
		get_window().size = s
		await _frames(6)
		await _steer_for(g, 0.15)
	await _wait(0.5)
	_check(is_instance_valid(g) and g.world != null, "resizing the window during a run does not break it")
	_main.go(&"menu", {})
	await _wait(1.0)
	for s in sizes:
		get_window().size = s
		await _frames(6)
	_check(is_instance_valid(_main._current), "resizing on the menu does not break it")

	await _wait(1.0)
	var objects_after := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(objects_after - objects_before < 600, "no object growth after all of that (%d -> %d, orphan nodes %d)" % [objects_before, objects_after, orphans])
	print("QA RESULT: ", "FAIL (%d)" % _failed if _failed > 0 else "OK")
	get_tree().quit(1 if _failed > 0 else 0)


func _find_overlay(node: Node) -> DevAdOverlay:
	if node is DevAdOverlay:
		return node
	for child in node.get_children():
		var found := _find_overlay(child)
		if found != null:
			return found
	return null


func _count_games(node: Node) -> int:
	var count := 1 if node is Game else 0
	for child in node.get_children():
		count += _count_games(child)
	return count
