extends Node
## Boss battle: the tuning numbers (data/bosses.json), the rules a player relies on, and the first-fight guide.
## Uses the separate test save files (tools never touch the real save). Needs a window for the screenshot only when
## SHOT_DIR is set; otherwise it also runs headless:
##   godot --headless --path . res://tools/boss_test.tscn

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
	_test_numbers()
	_test_rules()
	await _test_guide()
	print("BOSS RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _new_world(tier: int) -> GameWorld:
	Save.settings["difficulty"] = tier
	var world := GameWorld.new()
	world.setup(GameData.by_id("modes", "boss_rush"), "basic", 12345, "square_arena")
	return world


func _spawn(world: GameWorld, level_index: int) -> Boss:
	var boss := GiantBoss.new()
	boss.init_boss(Vector2i(4, 4), GameData.by_id("bosses", "giant"), world, level_index)
	return boss


# --- numbers --------------------------------------------------------------------------------------------------------

func _test_numbers() -> void:
	print("tuning (1.0.0 -> now)")
	var def := GameData.by_id("bosses", "giant")
	_check(int(def["hp"]) == 8 and is_equal_approx(float(def["hp_growth"]), 0.3), "base health 10 -> 8, growth per extra boss 0.45 -> 0.3")
	var old_hp := [10, 15, 19]  # round(10 * (1 + 0.45 * (n - 1))) in 1.0.0
	var totals := {0: 0, 1: 0, 2: 0}
	for tier in 3:
		var world := _new_world(tier)
		var line := ""
		for n in [1, 2, 3]:
			var hp := _spawn(world, n).max_hp
			totals[tier] += hp
			line += "%d " % hp
		print("    game level %s: boss HP per boss = %s(was %s)" % [Difficulty.NAMES[tier], line, str(old_hp)])
	_check(totals[1] == 31, "NORMAL: a 3-boss Boss battle is 31 hits (was 44)")
	_check(totals[0] < totals[1] and totals[0] == 24, "EASY is gentler: 24 hits (new players start on EASY)")
	_check(totals[2] == totals[1], "HARD keeps the NORMAL boss health (HARD is harder through speed and enemies)")
	var world := _new_world(1)
	var boss := _spawn(world, 1)
	_check(boss.max_hp >= 3 and boss.hp == boss.max_hp, "a boss always has at least 3 hit points")
	_check(is_equal_approx(boss.period, 0.40), "phase 1 step time 0.36 -> 0.40 s")
	boss.take_hit(boss.max_hp - 5)  # 5 of 8 left: between the 66% and 33% marks
	_check(boss.phase == 1 and is_equal_approx(boss.period, 0.32), "phase 2 (below 66%) step time 0.28 -> 0.32 s")
	boss.take_hit(3)  # 2 of 8 left: below 33%
	_check(boss.phase == 2 and is_equal_approx(boss.period, 0.24), "phase 3 (below 33%) step time 0.20 -> 0.24 s")
	_check(is_equal_approx(boss.tune_phase("chase", [], 0), 0.35) and is_equal_approx(boss.tune_phase("chase", [], 2), 0.59), "boss chases less often (0.40/0.58/0.76 -> 0.35/0.47/0.59)")
	_check(float(boss.tune("mine_warn", 0.0)) == 1.6 and float(boss.tune("laser_warn", 0.0)) == 1.9, "warnings last longer: mines 1.2 -> 1.6 s, lasers 1.5 -> 1.9 s")
	_check(boss.tune_phase("mine_interval", [], 0) == 8.0 and boss.tune_phase("minion_interval", [], 1) == 16.0 and boss.tune_phase("laser_interval", [], 2) == 9.0, "slower attacks: mines every 8 s (was 7), hunters every 16 s (was 13), lasers every 9 s (was 7)")
	_check(int(boss.tune("minion_max", 0)) == 3 and float(boss.tune("charge_first", 0.0)) == 1.5 and float(boss.tune("charge_every", 0.0)) == 1.5, "at most 3 hunters (was 4); gold dots come back every 1.5 s (was 2.0)")
	# the boss still has teeth: an unscaled fight is not trivial
	_check(boss.max_hp * 1 >= 6, "the boss is still a real fight (6+ hits on NORMAL)")
	# defaults equal the 1.0.0 numbers when a key is missing from the JSON
	var bare := GiantBoss.new()
	bare.def = {"id": "x", "name": "X", "color": "#ffffff", "hp": 10, "period": [0.36], "phases": [0.66, 0.33], "length": 3, "score": 1, "coins": 1}
	_check(float(bare.tune("hp_growth", 0.45)) == 0.45 and bare.tune_phase("chase", [0.4, 0.58, 0.76], 1) == 0.58, "missing keys fall back to the shipped 1.0.0 values")


# --- rules -----------------------------------------------------------------------------------------------------------

func _test_rules() -> void:
	print("rules")
	var world := _new_world(1)
	world.boss_mgr.spawn_boss()
	var boss := world.boss
	boss.spawn_delay = 0.0
	_check(boss != null and world.boss_active_blocking(), "a boss fight starts and blocks normal enemies")
	var hp := boss.hp
	world.charges = 1
	world.invuln = 0.0
	world._player_strikes_boss(boss.head)
	_check(boss.hp == hp - 1 and world.charges == 0, "bumping with one charge: boss -1 hit point, charge used")
	# the contact rule: no charge means the player is hurt, a charge means the boss is
	var contact_without := boss.contact_result(world, boss.head)
	world.charges = 2
	var contact_with := boss.contact_result(world, boss.head)
	_check(contact_without == Enemy.Contact.KILLS_PLAYER and contact_with == Enemy.Contact.ENEMY_DIES, "touching the boss without a charge hurts you; with a charge it is hit")
	# gold dots keep coming
	world.charges = 0
	world.orbs.clear()
	world.boss_mgr._charge_timer = 0.0
	world.boss_mgr._update_charge_orbs(0.1)
	var gold := 0
	for orb in world.orbs:
		if orb.kind == &"charge":
			gold += 1
	_check(gold == 1, "a gold dot is always on the arena while the player has none")
	# defeating the last hit point wins the boss
	var fresh := _new_world(1)
	fresh.boss_mgr.spawn_boss()
	var counts := {"defeated": 0}
	fresh.boss_defeated.connect(func(_b: Boss) -> void: counts["defeated"] += 1)
	fresh.boss.spawn_delay = 0.0
	for i in 40:
		if fresh.boss == null:
			break
		fresh.boss.hit_grace = 0.0
		fresh.damage_boss(1, Vector2(fresh.boss.head))
	_check(counts["defeated"] == 1 and fresh.boss == null, "emptying the health bar defeats the boss exactly once")


# --- first-fight guide -----------------------------------------------------------------------------------------------

func _find_text(node: Node, text: String) -> bool:
	if (node is Label and (node as Label).text.contains(text)) or (node is Button and (node as Button).text.contains(text)):
		return true
	for child in node.get_children():
		if _find_text(child, text):
			return true
	return false


func _test_guide() -> void:
	print("first-fight guide")
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.data["tips"]["boss"] = false
	Save.settings["difficulty"] = 1
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.go(&"play", {"mode": "boss_rush"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await get_tree().create_timer(2.5).timeout
	_check(game.state == Game.State.PLAYING, "the run is playing")
	game.world.boss_mgr._rest = 0.0
	var waited := 0.0
	while get_tree().get_nodes_in_group("boss_guide").is_empty() and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var guides := get_tree().get_nodes_in_group("boss_guide")
	_check(guides.size() == 1 and game.world.boss != null, "the first boss opens exactly one guide")
	_check(game.state == Game.State.PAUSED, "the run is paused while the guide is open")
	var guide: BossGuidePanel = guides[0]
	for line in ["Eat a gold dot", "Bump the big snake", "Empty its health bar", "Dodge red things", "GOT IT!"]:
		_check(_find_text(guide, line), "guide says \"%s\"" % line)
	await get_tree().create_timer(0.6).timeout
	if OS.get_environment("SHOT_DIR") != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/boss_guide_%s.png" % [OS.get_environment("SHOT_DIR"), OS.get_environment("SHOT_LABEL")])
	var time_open := game.world.time
	await get_tree().create_timer(1.0).timeout
	_check(is_equal_approx(game.world.time, time_open), "the game clock does not run behind the guide")
	_check(not bool(Save.data["tips"]["boss"]), "not marked as seen until it is closed")
	# Android back button closes the guide first (and does not also resume twice)
	game._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().create_timer(0.6).timeout
	_check(get_tree().get_nodes_in_group("boss_guide").is_empty(), "the Android back button closes the guide")
	_check(bool(Save.data["tips"]["boss"]), "the guide is remembered as seen")
	game.world.invuln = 999.0  # the snake keeps moving by itself: do not let a wall end the test run
	await get_tree().create_timer(2.2).timeout
	_check(game.state == Game.State.PLAYING, "after the guide the run resumes (short countdown), state is %d" % game.state)
	_check(not game._pause_menu.visible, "the pause menu did not open behind the guide")
	# not shown again for the next boss
	game.world.boss = null
	game.world.boss_mgr._rest = 0.0
	await get_tree().create_timer(1.0).timeout
	_check(get_tree().get_nodes_in_group("boss_guide").is_empty(), "later bosses do not show the guide again")
	# pause menu while a boss is on screen offers it again
	game._set_paused(true)
	await get_tree().create_timer(0.4).timeout
	_check(game._pause_menu._guide_button.visible == (game.world.boss != null), "pause menu shows 'How to beat the big snake' only while a boss is on screen")
	game._resume()
	# the HUD capsule says what to do next, and shows one bar segment per hit point
	var live := _new_world(1)
	live.boss_mgr.spawn_boss()
	live.boss.spawn_delay = 0.0
	game.world = live
	live.charges = 0
	game._hud.refresh(live)
	var pill: ShiftPill = game._hud._pill
	_check(pill.title == "THE GIANT" and pill.subtitle.contains("EAT A GOLD DOT") and pill.subtitle.begins_with("HP %d/%d" % [live.boss.hp, live.boss.max_hp]), "HUD hint with no charge: \"%s\"" % pill.subtitle)
	_check(pill.segments == live.boss.max_hp, "HUD health bar has one segment per hit point (%d)" % pill.segments)
	live.charges = 1
	game._hud.refresh(live)
	_check(pill.subtitle.contains("BUMP THE BOSS!") and pill.charges == 1, "HUD hint with a charge: \"%s\"" % pill.subtitle)
	_main.queue_free()
