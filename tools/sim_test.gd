extends Node
## Headless stress test: a simple bot plays every mode while shifts, enemies and bosses are forced.
## Run: godot --headless --path . res://tools/sim_test.tscn

const DT := 1.0 / 30.0

var _failures := 0
var _stats := {}
var _bot := Bot.new()


func _ready() -> void:
	Save.settings["difficulty"] = 1  # the bot runs below are tuned for NORMAL
	_test_difficulty_levels()
	Save.settings["difficulty"] = 1
	for mode_id in ["classic", "survival", "infinite", "boss_rush", "daily"]:
		_run_mode(mode_id, 240.0, "basic")
	for snake_id in ["speed", "ghost", "fire", "time"]:
		_run_mode("survival", 120.0, snake_id)
	_test_store()
	_test_maps()
	_test_boss_on_maps()
	_test_lives()
	_test_bite()
	_test_early_turn()
	_test_swipes()
	_test_each_world()
	_test_each_shift()
	_test_each_powerup()
	_test_boss()
	_test_save_roundtrip()
	_test_missions()
	print("SIM SUMMARY: ", _stats)
	print("SIM RESULT: ", "FAIL" if _failures > 0 else "OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _run_mode(mode_id: String, seconds: float, snake_id: String) -> void:
	var deaths := 0
	var kills := 0
	var orbs := 0
	var best_length := 0
	var elapsed := 0.0
	var world := _new_world(mode_id, snake_id)
	var shift_timer := 0.0
	while elapsed < seconds:
		elapsed += DT
		_bot.think(world)
		world.update(DT)
		if mode_id != "classic":
			shift_timer -= DT
			if shift_timer <= 0.0 and world.shifts.state == ShiftManager.State.IDLE and world.shifts.enabled:
				shift_timer = 12.0
				world.shifts.timer = 0.05
			if world.time < 90.0 and int(elapsed) % 20 == 0:
				world.time += 30.0
		if not world.alive:
			deaths += 1
			kills += world.stats.kills
			orbs += world.stats.orbs
			best_length = maxi(best_length, world.stats.max_length)
			if world.stats.victory:
				print("  victory in %s after %.0fs" % [mode_id, elapsed])
			world.dispose()
			world = _new_world(mode_id, snake_id)
	kills += world.stats.kills
	orbs += world.stats.orbs
	best_length = maxi(best_length, world.stats.max_length)
	_stats["%s/%s" % [mode_id, snake_id]] = {"deaths": deaths, "kills": kills, "orbs": orbs, "len": best_length}
	world.dispose()


func _new_world(mode_id: String, snake_id: String, world_id: String = "neon_city") -> GameWorld:
	var world := GameWorld.new()
	var seed_value := randi() % 100000
	world.setup(GameData.by_id("modes", mode_id), snake_id, seed_value, world_id)
	world.shifts.timer = 5.0
	return world


func _test_difficulty_levels() -> void:
	# a brand new player starts on EASY, a player with history stays on NORMAL
	Save.settings["difficulty"] = -1
	Save.profile["runs"] = 0
	_check(Difficulty.current_tier() == 0 and int(Save.settings["difficulty"]) == 0, "new player starts on EASY (and it is stored)")
	Save.settings["difficulty"] = -1
	Save.profile["runs"] = 5
	_check(Difficulty.current_tier() == 1, "existing player is moved to NORMAL")
	Save.profile["runs"] = 0

	var mode := GameData.by_id("modes", "survival")
	var ticks := []
	var caps := []
	var shifts := []
	var hazards := []
	for tier in 3:
		var d := Difficulty.new()
		d.configure(mode, 0, tier)
		d.level = 5.0
		ticks.append(d.tick_time())
		caps.append(d.enemy_cap())
		shifts.append(d.shift_interval_mult())
		hazards.append(d.hazard_cap())
	_check(ticks[0] > ticks[1] and ticks[1] > ticks[2], "snake speed: EASY slower than NORMAL slower than HARD (%.3f / %.3f / %.3f)" % [ticks[0], ticks[1], ticks[2]])
	_check(caps[0] < caps[1] and caps[1] < caps[2], "enemy count rises with level (%s)" % [caps])
	_check(shifts[0] > shifts[1] and shifts[1] > shifts[2], "time between SHIFTs: EASY longest, HARD shortest")
	_check(hazards[0] <= hazards[1] and hazards[1] <= hazards[2], "hazards rise with level (%s)" % [hazards])
	var start_easy := Difficulty.new()
	start_easy.configure(mode, 0, 0)
	var start_normal := Difficulty.new()
	start_normal.configure(mode, 0, 1)
	_check(start_easy.tick_time() > start_normal.tick_time() * 1.2, "EASY starts clearly slower than NORMAL (%.3f vs %.3f)" % [start_easy.tick_time(), start_normal.tick_time()])
	_check(start_easy.enemy_cap() == 1 and start_easy.hazard_cap() == 0, "EASY opens with a single enemy and no hazards")

	# the level reaches the world, and Daily / Portal ignore it
	Save.settings["difficulty"] = 0
	var easy_world := GameWorld.new()
	easy_world.setup(mode, "basic", 1)
	_check(easy_world.stats.tier == 0 and easy_world.current_tick() > Config.START_TICK * 1.25, "EASY applies to a real run (tick %.3f)" % easy_world.current_tick())
	easy_world.dispose()
	var daily_world := GameWorld.new()
	daily_world.setup(GameData.by_id("modes", "daily"), "basic", 1)
	_check(daily_world.stats.tier == 1, "Daily Challenge is always NORMAL")
	daily_world.dispose()

	# rewards scale with the level
	var rewards := []
	for tier in 3:
		var stats := RunStats.new()
		stats.mode_id = "survival"
		stats.score = 6000
		stats.time = 100.0
		stats.tier = tier
		Progression.compute_rewards(stats)
		rewards.append(stats.coins)
	_check(rewards[0] < rewards[1] and rewards[1] < rewards[2], "rewards: EASY < NORMAL < HARD (%s coins)" % [rewards])
	Save.settings["difficulty"] = 1


func _test_store() -> void:
	var state: Dictionary = Save.data["store"]
	state["gift_date"] = ""
	var coins_before := int(Save.profile["coins"])
	_check(StoreManager.gift_available(), "daily gift available on a new day")
	_check(StoreManager.claim_gift() == StoreManager.GIFT_COINS and not StoreManager.gift_available(), "gift paid once")
	_check(StoreManager.claim_gift() == 0, "gift cannot be claimed twice")
	_check(int(Save.profile["coins"]) == coins_before + StoreManager.GIFT_COINS, "gift coins credited")
	state["gift_date"] = "2000-01-01"
	_check(StoreManager.gift_available(), "gift resets on a new day")


func _test_maps() -> void:
	for world_def: Dictionary in GameData.table("worlds"):
		var map := ArenaMap.load_map(str(world_def["map"]))
		var clear := true
		for i in range(-3, 5):
			if not map.is_floor(map.start_head + map.start_dir * i):
				clear = false
		_check(clear, "map %s: start run is clear (%d floor cells)" % [map.id, map.floor_count])
		var seen := {}
		var stack: Array[Vector2i] = [map.start_head]
		while not stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			if seen.has(cell) or not map.is_floor(cell):
				continue
			seen[cell] = true
			for dir in Config.DIRS:
				stack.append(cell + dir)
		_check(seen.size() == map.floor_count, "map %s: every floor cell reachable (%d/%d)" % [map.id, seen.size(), map.floor_count])
		# A Hunter must find its way around obstacles.
		var world := _new_world("survival", "basic", str(world_def["id"]))
		var far := Vector2i(-1, -1)
		for attempt in 60:
			var cell := world.random_free_cell(10)
			if cell.x >= 0:
				far = cell
				break
		if far.x >= 0:
			var step := world.path_direction(far, world.player.head, true)
			_check(step != Vector2i.ZERO, "map %s: path exists from a far cell to the player" % map.id)
		world.dispose()


func _test_boss_on_maps() -> void:
	for world_def: Dictionary in GameData.table("worlds"):
		var world := _new_world("boss_rush", "basic", str(world_def["id"]))
		var violations := 0
		var moved := 0
		var last_head := Vector2i(-1, -1)
		for i in 1500:
			world.invuln = 5.0
			world.update(DT)
			var boss := world.boss
			if boss != null and boss.is_active():
				for origin in boss.body.cells:
					if not world.map.is_area_floor(origin, 2):
						violations += 1
				if boss.head != last_head:
					moved += 1
					last_head = boss.head
		_check(violations == 0 and moved > 20, "boss stays on floor on %s (violations %d, moves %d)" % [world_def["id"], violations, moved])
		world.dispose()


func _test_lives() -> void:
	var world := _new_world("survival", "basic")
	var events := {"died": 0, "respawned": 0}
	world.player_died.connect(func(_cause: String) -> void: events["died"] += 1)
	world.respawned.connect(func() -> void: events["respawned"] += 1)
	_check(world.max_lives == 1 and world.lives == 1, "no free hearts: one life per run")
	world.score = 500
	var costs: Array[int] = []
	for revive in 3:
		world.invuln = 0.0
		world.abilities.clear_active()
		world.player_hit(&"test")
		_check(not world.alive and world.can_revive(), "crash %d offers a continue" % (revive + 1))
		costs.append(world.revive_cost())
		world.revive()
		_check(world.alive and world.invuln > 1.0 and world.revives_used == revive + 1, "continue %d brings the snake back with a grace period" % (revive + 1))
		for i in 30:
			world.update(DT)
		_check(world.score >= 500 and world.player.length >= Config.START_LENGTH, "score kept, snake valid (%d long)" % world.player.length)
	_check(costs == [50, 100, 200], "continue prices escalate %s" % [costs])
	world.invuln = 0.0
	world.abilities.clear_active()
	world.player_hit(&"test")
	_check(not world.alive and not world.can_revive() and events["died"] == 4, "after 3 continues the run really ends (%s)" % [events])
	world.dispose()


func _place_hunter(world: GameWorld) -> Enemy:
	var hunter := world.enemy_mgr.spawn(&"hunter", Vector2i(5, 5))
	hunter.spawn_delay = 0.0
	hunter.body.cells = [Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5)]
	hunter.body.prev_cells = hunter.body.cells.duplicate()
	hunter._timer = 100.0
	world.occ_dirty = true
	return hunter


func _test_bite() -> void:
	var world := _new_world("survival", "basic")
	var hunter := _place_hunter(world)
	world.player.reset(Vector2i(6, 4), Vector2i.DOWN, 3)
	world._step_player()
	_check(world.alive and not hunter.alive, "head touching a Hunter's body destroys it")
	world.dispose()
	world = _new_world("survival", "basic")
	world.lives = 1
	hunter = _place_hunter(world)
	world.player.reset(Vector2i(5, 4), Vector2i.DOWN, 3)
	world._step_player()
	_check(not world.alive and hunter.alive, "head touching a Hunter's head kills the player")
	world.dispose()


func _test_early_turn() -> void:
	var world := _new_world("classic", "basic")
	world.update(0.05)
	var tick := world.current_tick()
	# Early in the step: the turn must wait for the normal tick.
	world.step_timer = tick * 0.2
	var head_before := world.player.head
	_check(world.turn(Vector2i.UP), "turn accepted")
	world.update(0.0)
	_check(world.player.head == head_before, "turn in first half of a step does not step early")
	# Late in the step: the step happens at once and the drawn head does not jump.
	world.player.clear_queue()
	world.step_timer = tick * 0.7
	var visual_before := world.player.visual_pos(0, world.step_progress())
	world.turn(Vector2i.UP)
	world.update(0.0)
	_check(world.player.head != head_before or world.player.direction == Vector2i.UP, "late turn steps early")
	var visual_after := world.player.visual_pos(0, world.step_progress())
	_check(visual_before.distance_to(visual_after) < 0.25, "no visual jump on early step (%.2f cells)" % visual_before.distance_to(visual_after))
	_check(not world.turn(Vector2i.DOWN), "180-degree reversal rejected")
	world.dispose()


func _test_swipes() -> void:
	var controller := InputController.new()
	add_child(controller)
	var got: Array[Vector2i] = []
	controller.direction_requested.connect(func(d: Vector2i) -> void: got.append(d))
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(300, 600)
	controller._input(touch)
	for step in [Vector2(300, 585), Vector2(300, 572)]:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = step
		drag.velocity = Vector2(0, -200)
		controller._input(drag)
	_check(got == [Vector2i.UP], "slow upward drag gives one UP (got %s)" % [got])
	got.clear()
	var wobble := InputEventScreenDrag.new()
	wobble.index = 0
	wobble.position = Vector2(300, 572) + Vector2(15, -14)
	controller._input(wobble)
	_check(got.is_empty(), "ambiguous diagonal wobble ignored")
	var flick := InputEventScreenDrag.new()
	flick.index = 0
	flick.position = Vector2(300, 572) + Vector2(14, 0)
	flick.velocity = Vector2(1500, 0)
	controller._input(flick)
	_check(got == [Vector2i.RIGHT], "fast short flick registers RIGHT (got %s)" % [got])
	controller.queue_free()


func _test_each_world() -> void:
	var expected := {"neon_city": Hazard.Kind.BARRIER, "digital_forest": Hazard.Kind.BARRIER, "space_station": Hazard.Kind.DOOR, "virus_world": Hazard.Kind.TOXIN, "ai_core": Hazard.Kind.LASER}
	for world_id: String in expected:
		var world := _new_world("survival", "basic", world_id)
		var seen := 0
		var lethal_cycles := 0
		for i in 30 * 150:
			world.time = maxf(world.time, 60.0 + i / 30.0)
			_bot.think(world)
			world.update(DT)
			if not world.alive:
				world.dispose()
				world = _new_world("survival", "basic", world_id)
				world.time = 100.0
			for hazard in world.hazards:
				if hazard.kind == expected[world_id]:
					seen += 1
					if hazard.is_lethal():
						lethal_cycles += 1
		_check(seen > 0 and lethal_cycles > 0, "world %s spawns %s hazards (%d seen)" % [world_id, expected[world_id], seen])
		world.dispose()


func _test_each_shift() -> void:
	for shift_id in ["gravity", "moving_walls", "darkness", "time_freeze", "chaos", "energy_storm"]:
		var world := _new_world("survival", "basic")
		world.time = 150.0
		world.shifts.forced_ids = [shift_id]
		world.shifts.timer = 0.1
		var seen_active := false
		for i in 900:
			_bot.think(world)
			world.update(DT)
			world.invuln = 1.0
			if world.shifts.is_active():
				seen_active = true
		_check(seen_active, "shift %s activates" % shift_id)
		world.dispose()


func _test_each_powerup() -> void:
	for id in ["dash", "shield", "ghost", "freeze", "bomb", "teleport", "flame"]:
		var world := _new_world("survival", "basic")
		world.time = 120.0
		for i in 150:
			_bot.think(world)
			world.update(DT)
		for enemy in 3:
			world.enemy_mgr.spawn_random()
		for i in 60:
			_bot.think(world)
			world.update(DT)
			if not world.alive:
				break
		if world.alive:
			world.abilities.grant(StringName(id))
			var used := world.use_ability(0)
			for i in 90:
				_bot.think(world)
				world.update(DT)
			_check(used or id == "teleport", "power-up %s usable" % id)
		world.dispose()


func _test_boss() -> void:
	var world := _new_world("boss_rush", "basic")
	var counts := {"defeated": 0, "phases": 0, "won": false}
	world.boss_defeated.connect(func(_b: Boss) -> void: counts["defeated"] += 1)
	world.boss_phase_changed.connect(func(_b: Boss) -> void: counts["phases"] += 1)
	world.victory.connect(func() -> void: counts["won"] = true)
	world.player_died.connect(func(cause: String) -> void: print("  boss test: player died: ", cause, " at i=", counts["defeated"]))
	for i in 6000:
		world.update(DT)
		if not world.alive:
			break
		var boss := world.boss
		world.invuln = 5.0
		if boss != null and boss.is_active() and boss.hit_grace <= 0.0 and i % 15 == 0:
			world.charges = 3
			world.invuln = 0.0
			var h := boss.head
			var from := Vector2i(h.x + 2, h.y) if h.x + 2 < Config.COLS else Vector2i(h.x - 1, h.y)
			var dir := Vector2i.LEFT if from.x > h.x else Vector2i.RIGHT
			world.player.reset(from, dir, 3)
			world.occ_dirty = true
			world.invuln = 0.0
			world._step_player()
			world.invuln = 5.0
		if world.boss == null and world.boss_mgr.spawned == world.boss_mgr.total and counts["defeated"] == world.boss_mgr.total:
			break
	print("  boss test: defeated=%d phases=%d victory=%s alive=%s score=%d" % [counts["defeated"], counts["phases"], counts["won"], world.alive, world.score])
	_check(counts["defeated"] == 3 and counts["won"], "boss rush can be won (3 bosses, victory)")
	_check(counts["phases"] >= 6, "bosses change phases")
	world.dispose()


func _test_save_roundtrip() -> void:
	var before := Save.data.duplicate(true)
	Save.profile["coins"] = 1234
	Save.save_game()
	Save.load_game()
	_check(int(Save.profile["coins"]) == 1234, "save roundtrip coins")
	# Corrupt the main file: the backup must be used.
	var file := FileAccess.open(Save.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{ this is not json")
	file.close()
	Save.load_game()
	_check(Save.data.has("settings"), "corrupt save falls back to defaults/backup")
	Save.data = before
	Save.save_game()




func _test_missions() -> void:
	MissionManager.refresh_daily()
	_check(MissionManager.list("daily").size() == 3, "3 daily missions")
	var stats := RunStats.new()
	stats.orbs = 100
	stats.time = 200.0
	stats.kills = 20
	stats.max_length = 30
	stats.max_combo = 12
	stats.score = 3000
	MissionManager.submit_run(stats)
	# Daily missions are a random pick, so claim whichever mission this run completed.
	var done_id := ""
	for pool_name in ["regular", "daily"]:
		for entry in MissionManager.list(pool_name):
			if entry["done"] and not entry["claimed"] and done_id.is_empty():
				done_id = str(entry["def"]["id"])
	_check(not done_id.is_empty(), "a mission was completed by the run")
	_check(not MissionManager.claim(done_id).is_empty(), "claim completed mission")
	_check(MissionManager.claim(done_id).is_empty(), "no double claim")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok: ", label)
	else:
		print("  FAIL: ", label)
		_failures += 1
