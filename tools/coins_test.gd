extends Node
## The in-game coin counter and the coin economy it reads: the counter shows the saved balance plus "+N earned this run",
## updates at once when coins are spent or paid, matches what the result screen pays, and survives a restart.
## Uses the separate test save files (tools never touch the real save).
##   godot --headless --path . res://tools/coins_test.tscn

var _fails := 0
var _checks := 0
var _main: Control


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	_check(Save.SAVE_PATH == "user://test_save.json", "tools use the test save path, not the real one")
	StreakManager.popup_shown = true
	_test_formula_matches_1_0_0()
	await _test_counter()
	print("COINS RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## The 1.0.0 formula, copied here on purpose: the refactor into Progression.coins_for() must pay exactly the same.
func _old_coins(stats: RunStats) -> int:
	if stats.mode_id == "portal":
		return stats.orbs * int(AdConfig.reward("portal_coins_per_orb", 4))
	var coins := stats.score / 60 + stats.bonus_coins + stats.orbs / 10
	if stats.victory:
		coins += 100
	return int(round(coins * Difficulty.reward_mult(stats.tier)))


func _test_formula_matches_1_0_0() -> void:
	print("coin formula")
	var mismatches := 0
	var samples := 0
	for mode_id in ["classic", "survival", "infinite", "boss_rush", "daily", "portal"]:
		for tier in 3:
			for victory in [false, true]:
				for score in [0, 59, 60, 61, 119, 1234, 98765]:
					for orbs in [0, 9, 10, 55]:
						var stats := RunStats.new()
						stats.mode_id = mode_id
						stats.tier = tier
						stats.victory = victory
						stats.score = score
						stats.orbs = orbs
						stats.bonus_coins = (score / 7) % 40
						stats.kills = orbs / 3
						stats.time = float(score % 300)
						Progression.compute_rewards(stats)
						samples += 1
						if stats.coins != _old_coins(stats) or Progression.coins_for(stats, score) != stats.coins:
							mismatches += 1
	_check(mismatches == 0, "compute_rewards and the live preview pay the same coins as 1.0.0 in %d sample runs (mismatches: %d)" % [samples, mismatches])
	var stats := RunStats.new()
	stats.score = 6000
	stats.orbs = 30
	stats.bonus_coins = 4
	stats.tier = 1
	_check(Progression.coins_for(stats, 6000) == 6000 / 60 + 4 + 3, "example: score 6000, 30 orbs, 4 bonus coins = %d coins" % Progression.coins_for(stats, 6000))
	_check(Progression.coins_for(stats, 0) == 4 + 3 and Progression.coins_for(stats, 120) > Progression.coins_for(stats, 0), "the preview grows with the score")


func _text_of(node: Node, out: Array[String]) -> Array[String]:
	if node is Label:
		out.append((node as Label).text)
	for child in node.get_children():
		_text_of(child, out)
	return out


func _test_counter() -> void:
	print("coin counter")
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.profile["coins"] = 1250
	Save.settings["difficulty"] = 1
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.go(&"play", {"mode": "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await get_tree().create_timer(2.5).timeout
	var world := game.world
	var hud: HUD = game._hud
	world.invuln = 999.0
	var label: Label = hud._coin_label
	var gain: Label = hud._coin_gain_label
	_check(label.text == "1,250", "the counter starts at the saved balance (%s)" % label.text)
	_check(not gain.visible, "no \"+N\" before any coins are earned")
	# earning: the score rises, so does the preview, and the saved balance is untouched until the run ends
	world.score = 600
	hud.refresh(world)
	_check(gain.visible and gain.text == "+%d" % Progression.coins_for(world.stats, 600), "after scoring 600 the counter shows %s earned this run" % gain.text)
	_check(Save.profile["coins"] == 1250 and label.text == "1,250", "the saved balance is unchanged during the run (it is paid when the run ends)")
	world.stats.bonus_coins += 5  # an enemy was defeated
	hud.refresh(world)
	_check(gain.text == "+%d" % Progression.coins_for(world.stats, 600), "defeating an enemy raises the preview at once (%s)" % gain.text)
	# spending: revive with coins changes the counter immediately
	var cost := world.revive_cost()
	Save.spend_coins(cost)
	hud.refresh_coins(world)
	_check(label.text == Config.format_number(1250 - cost), "spending %d coins updates the counter at once (%s)" % [cost, label.text])
	Save.add_coins(cost)
	hud.refresh_coins(world)
	_check(label.text == "1,250", "getting coins back (a reward) updates it at once too")
	# the preview is exactly what the run pays
	world.score = 3000
	world.stats.score = 3000
	world.stats.orbs = 25
	hud.refresh(world)
	var shown := int(gain.text.trim_prefix("+").replace(",", ""))
	var before := int(Save.profile["coins"])
	Progression.apply_run(world.stats)
	_check(world.stats.coins == shown, "the \"+N\" on the HUD (%d) equals the coins the run really pays (%d)" % [shown, world.stats.coins])
	_check(int(Save.profile["coins"]) >= before + world.stats.coins, "the balance rose by the run's coins")
	# persistence: restart the app (save, forget, load)
	var balance := int(Save.profile["coins"])
	Save.save_game()
	Save.data = Save.defaults()
	Save.load_game()
	_check(int(Save.profile["coins"]) == balance, "after a restart the balance is still %d" % balance)
	# a new run and another map show the same persisted balance
	_main.go(&"play", {"mode": "classic"})
	await get_tree().create_timer(0.8).timeout
	game = _main._current as Game
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	game._hud.refresh(game.world)
	_check(game._hud._coin_label.text == Config.format_number(balance), "restarting shows the same balance (%s)" % game._hud._coin_label.text)
	Save.data["selected_world"] = "ai_core"
	_main.go(&"play", {"mode": "survival"})
	await get_tree().create_timer(0.8).timeout
	game = _main._current as Game
	game._hud.refresh(game.world)
	_check(game.world.world_def.get("id", "") == "ai_core" and game._hud._coin_label.text == Config.format_number(balance), "changing map keeps the balance (%s)" % game._hud._coin_label.text)
	# the capsule stays inside the screen and does not overlap the pause button
	await get_tree().create_timer(0.3).timeout
	var chip := game._hud._coin_chip
	var chip_rect := chip.get_global_rect()
	var pause_rect := game._hud._pause_button.get_global_rect()
	_check(not chip_rect.intersects(pause_rect), "the counter does not overlap the pause button")
	_check(chip_rect.position.x >= 0.0 and chip_rect.end.x <= game.size.x, "the counter is fully on screen")
	_main.queue_free()
