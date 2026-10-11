extends Node
## Reproducible frame-time benchmark (windowed, real renderer): the same scripted scenarios every time, one line of
## statistics each (fps, p50/p95/p99/max frame time, script ms, draw calls, objects, static memory).
##   godot --path . res://tools/perf_bench.tscn --resolution 540x1200      (PERF_SECONDS=<n> changes the length)
## The bot is invulnerable so every scenario lasts the full time. Run it before and after a change and compare the lines.

var _main: Control
var _bot := Bot.new()
var _seconds := 15.0
var _lines: Array[String] = []


func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 12
	StreakManager.popup_shown = true
	if OS.get_environment("PERF_SECONDS") != "":
		_seconds = float(OS.get_environment("PERF_SECONDS"))
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _game() -> Game:
	return _main._current as Game


func _wait_game() -> void:
	while _game() == null or _game().world == null:
		await get_tree().process_frame


func _record(label: String, stats: PerfStats) -> void:
	var line := "BENCH %-22s %s" % [label, stats.summary()]
	print(line)
	_lines.append(line)
	for hitch in stats.hitches:
		print("  HITCH ", hitch)


func _measure(label: String, seconds: float, play: bool, each_frame: Callable = Callable()) -> void:
	var stats := PerfStats.new()
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		elapsed += delta
		stats.add(delta, label)
		if play and _game() != null and _game().world != null:
			var game := _game()
			if game.state == Game.State.PAUSED and not each_frame.is_valid():
				game._set_paused(false)  # an unfocused test window pauses the game by itself
			if game.world.alive and game.state == Game.State.PLAYING:
				game.world.invuln = maxf(game.world.invuln, 5.0)
				_bot.think(game.world)
		if each_frame.is_valid():
			each_frame.call(elapsed)
	_record(label, stats)


func _start_play(mode: String, difficulty: int) -> void:
	Save.settings["difficulty"] = difficulty
	_main.go(&"play", {"mode": mode})
	await _wait_game()


func _run() -> void:
	print("BENCH start: window=%s renderer=%s" % [DisplayServer.window_get_size(), RenderingServer.get_video_adapter_name()])
	await get_tree().create_timer(1.5).timeout
	await _measure("menu_idle", 8.0, false)

	await _start_play("survival", -1)
	await _measure("survival_normal", _seconds, true)
	await _start_play("survival", 2)
	await _measure("survival_fast", _seconds, true)
	await _start_play("boss_rush", 2)
	await _measure("boss_battle", _seconds, true)

	await _start_play("infinite", 2)
	_game().world.player.pending_growth = 90
	await _measure("long_snake", _seconds, true)

	await _start_play("survival", 2)
	_game().world.abilities.grant(&"shield")
	_game().world.abilities.grant(&"dash")
	await _measure("powerups_active", 8.0, true, func(t: float) -> void:
		if int(t * 2.0) % 3 == 0:
			_game().world.abilities.use_slot(0))

	# pause / resume every half second
	var toggle := {"t": 0.0, "paused": false}
	await _measure("pause_resume", 8.0, true, func(t: float) -> void:
		if t - float(toggle["t"]) >= 0.5:
			toggle["t"] = t
			toggle["paused"] = not bool(toggle["paused"])
			_game()._set_paused(bool(toggle["paused"])))
	if _game().state == Game.State.PAUSED:
		_game()._set_paused(false)

	# leaving and entering screens: menu -> play -> menu ... (scene creation and deletion)
	var stats := PerfStats.new()
	for i in 6:
		_main.go(&"menu", {})
		for f in 40:
			await get_tree().process_frame
			stats.add(get_process_delta_time(), "to_menu")
		_main.go(&"play", {"mode": "survival"})
		for f in 80:
			await get_tree().process_frame
			stats.add(get_process_delta_time(), "to_play")
	_record("screen_transitions", stats)

	print("BENCH DONE (%d scenarios)" % _lines.size())
	get_tree().quit()
