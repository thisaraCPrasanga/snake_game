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
	_test_streak_and_levels()
	_test_skill_mastery()
	_test_new_player_defaults()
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


func _test_streak_and_levels() -> void:
	Save.data["streak"] = {"last_date": "", "count": 0, "best": 0}
	var coins0 := int(Save.profile["coins"])
	var info := StreakManager.status("2030-01-01")
	_check(info["claimable"] and info["slot"] == 0 and info["amount"] == 20 and info["current"] == 0, "fresh streak: day 1 pays 20")
	_check(StreakManager.claim("2030-01-01") == 20 and int(Save.profile["coins"]) == coins0 + 20, "day 1 claimed and coins credited")
	_check(not StreakManager.claimable("2030-01-01") and StreakManager.claim("2030-01-01") == 0, "cannot claim twice on the same day")
	_check(StreakManager.status("2030-01-01")["current"] == 1 and StreakManager.status("2030-01-01")["claimed_through"] == 0, "claimed day is marked")
	info = StreakManager.status("2030-01-02")
	_check(info["claimable"] and info["next_streak"] == 2 and info["amount"] == 30 and not info["broken"], "next day continues the streak (30)")
	_check(StreakManager.claim("2030-01-02") == 30, "day 2 pays 30")
	info = StreakManager.status("2030-01-05")
	_check(info["claimable"] and info["broken"] and info["amount"] == 20 and info["current"] == 0, "missing days restarts the streak")
	_check(StreakManager.claim("2030-01-05") == 20 and int(Save.data["streak"]["count"]) == 1, "restart pays day 1 again")
	var paid: Array[int] = []
	for day in range(6, 12):
		paid.append(StreakManager.claim("2030-01-%02d" % day))
	_check(paid == [30, 40, 60, 80, 100, 200], "days 2-7 grow: %s" % [paid])
	_check(int(Save.data["streak"]["count"]) == 7 and int(Save.data["streak"]["best"]) == 7, "7 day streak recorded")
	info = StreakManager.status("2030-01-12")
	_check(info["next_streak"] == 8 and info["slot"] == 0 and info["amount"] == 20 and info["claimed_through"] == -1, "day 8 starts a new cycle but keeps counting")
	_check(not StreakManager.claimable("2030-01-10"), "setting the clock back one day does not allow a claim")
	# 1.0.1: a claim date far ahead of today (the clock was wrong once) is ignored instead of locking the reward out
	_check(StreakManager.claimable("2029-12-31"), "a claim date more than 2 days ahead is not trusted (no months-long lock-out)")
	_check(StoreManager.gift_available() == StreakManager.claimable(), "store gift follows the streak")

	var unlocks := Progression.unlocks_between(1, 3)
	var names: Array[String] = []
	for unlock: Dictionary in unlocks:
		names.append(str(unlock["name"]))
	_check(names.size() >= 2, "level 2-3 unlock a snake and a world (%s)" % [names])
	_check(Progression.unlocks_between(3, 3).is_empty(), "no unlocks without a level change")
	_check(LevelUpPanel.bonus_coins(3, 5) == 25 * 4 + 25 * 5, "level bonus coins add up")
	Save.profile["xp"] = 0  # a known starting point
	var level_before := int(Save.profile["level"])
	var coins_before := int(Save.profile["coins"])
	var gained := Progression.add_xp(Progression.xp_for_level(level_before) + 1)
	_check(gained == 1 and int(Save.profile["level"]) == level_before + 1 and int(Save.profile["coins"]) == coins_before + 25 * (level_before + 1), "add_xp levels up and pays the bonus")


func _set_points(id: StringName, value: int) -> void:
	Save.data["skills"]["points"][str(id)] = value


func _test_new_player_defaults() -> void:
	var fresh := Save.defaults()
	_check(fresh["selected_world"] == "square_arena" and fresh["selected_mode"] == "classic", "new players start on the Square Arena in Classic mode")
	var world_def := GameData.by_id("worlds", "square_arena")
	var map := ArenaMap.load_map(str(world_def["map"]))
	_check(map.floor_count == 20 * 26, "the square map has no obstacles (%d floor cells)" % map.floor_count)
	_check(not bool(world_def.get("hidden", false)) and int(world_def["level"]) == 1, "the square arena is open from level 1")
	var tiers: Array[int] = []
	for id in ["square_arena", "neon_city", "digital_forest", "space_station", "virus_world", "ai_core"]:
		var probe := GameWorld.new()
		probe.setup(GameData.by_id("modes", "classic"), "basic", 1, id)
		tiers.append(probe._world_index(id))
		probe.dispose()
	_check(tiers == [0, 0, 1, 2, 3, 4], "world difficulty tiers are unchanged (%s)" % [tiers])


func _test_skill_mastery() -> void:
	Save.data["skills"] = {"points": {}}
	SkillMastery.enabled = true
	var expected := {0: 1, 4: 1, 5: 2, 13: 2, 14: 3, 27: 3, 28: 4, 47: 4, 48: 5, 74: 5, 75: 6, 110: 7, 155: 8, 210: 9, 279: 9, 280: 10, 900: 10}
	var levels_ok := true
	for points: int in expected:
		_set_points(&"ghost", points)
		levels_ok = levels_ok and SkillMastery.level(&"ghost") == int(expected[points])
	_check(levels_ok and SkillMastery.MAX_LEVEL == 10 and SkillMastery.LEVEL_NAMES.size() == 10 and SkillMastery.THRESHOLDS.size() == 10, "ten mastery levels with rising thresholds")

	# every level improves something, for every skill
	var always_better := true
	for id in SkillMastery.SKILLS:
		for lvl in range(1, SkillMastery.MAX_LEVEL):
			if SkillMastery.describe(id, lvl) == SkillMastery.describe(id, lvl + 1) and not (id == &"shield" and false):
				always_better = false
				print("    no change for ", id, " level ", lvl, " -> ", lvl + 1, ": ", SkillMastery.describe(id, lvl))
	_check(always_better, "every skill gets stronger at every level")

	_set_points(&"ghost", 0)
	var ghost1 := PowerUpRegistry.create(&"ghost")
	_set_points(&"ghost", 280)
	var ghost10 := PowerUpRegistry.create(&"ghost")
	_check(is_equal_approx(ghost1.duration, 5.0) and is_equal_approx(ghost10.duration, 10.4), "GHOST lasts 5 s at level 1 and 10.4 s at MASTER")
	_set_points(&"dash", 280)
	_check(is_equal_approx(PowerUpRegistry.create(&"dash").duration, 7.15) and is_equal_approx(SkillMastery.dash_speed(10), 1.825), "DASH: longer and faster at MASTER")
	_set_points(&"freeze", 280)
	var freeze := PowerUpRegistry.create(&"freeze") as FreezePower
	var world := _new_world("survival", "basic")
	freeze.apply_modifiers(world)
	_check(is_equal_approx(freeze.duration, 10.5) and world.enemy_time_scale < 0.13, "FREEZE: 10.5 s and much slower enemies at MASTER (%.3f)" % world.enemy_time_scale)
	_check([SkillMastery.blast_radius(&"bomb", 1), SkillMastery.blast_radius(&"bomb", 5), SkillMastery.blast_radius(&"bomb", 10)] == [5, 7, 9], "BOMB radius 5 / 7 / 9")
	_check([SkillMastery.blast_radius(&"flame", 1), SkillMastery.blast_radius(&"flame", 10)] == [4, 8], "FLAME radius 4 -> 8")
	_check([SkillMastery.teleport_distance(1), SkillMastery.teleport_distance(10)] == [6, 10] and SkillMastery.teleport_grace(10) > SkillMastery.teleport_grace(2) and SkillMastery.teleport_grace(1) == 0.0, "TELEPORT jumps further and lands safer")
	_check(SkillMastery.energy_refund(&"bomb", 10) == 27.0 and SkillMastery.energy_refund(&"flame", 10) == 18.0 and SkillMastery.energy_refund(&"dash", 10) == 0.0, "BOMB and FLAME give energy back")

	# a mastered bomb really refunds energy and uses the big radius
	_set_points(&"bomb", 280)
	world.energy = 0.0
	world.abilities.grant(&"bomb")
	world.abilities.use_slot(0)
	_check(world.energy >= 26.0, "a MASTER bomb gives its energy back (%.1f)" % world.energy)

	# SHIELD: one hit normally, two from level 5, three at MASTER, and a longer grace period
	_set_points(&"shield", 0)
	world.abilities.grant_active(&"shield")
	_check(world.abilities.consume_shield() and not world.abilities.consume_shield(), "SHIELD blocks one hit at level 1")
	world.abilities.clear_active()
	_set_points(&"shield", 48)
	world.abilities.grant_active(&"shield")
	var two := [world.abilities.consume_shield(), world.abilities.consume_shield(), world.abilities.consume_shield()]
	_check(two == [true, true, false], "SHIELD blocks two hits from level 5")
	world.abilities.clear_active()
	_set_points(&"shield", 280)
	world.abilities.grant_active(&"shield")
	var three := [world.abilities.consume_shield(), world.abilities.consume_shield(), world.abilities.consume_shield(), world.abilities.consume_shield()]
	_check(three == [true, true, true, false], "SHIELD blocks three hits at MASTER")
	_check(SkillMastery.shield_grace(10) > SkillMastery.shield_grace(5) and SkillMastery.shield_grace(5) > SkillMastery.shield_grace(1), "SHIELD grace grows with mastery")
	world.dispose()

	# practising: uses become points, level-ups are reported, training costs coins
	Save.data["skills"] = {"points": {}}
	var ups := SkillMastery.award({"bomb": 5, "dash": 3})
	_check(ups.size() == 1 and ups[0]["id"] == &"bomb" and ups[0]["level"] == 2 and SkillMastery.points(&"dash") == 3, "practice raises mastery and reports level-ups")
	Save.profile["coins"] = 500
	var cost := SkillMastery.train_cost(&"dash")
	var trained := SkillMastery.train(&"dash")
	_check(bool(trained["ok"]) and int(Save.profile["coins"]) == 500 - cost and SkillMastery.points(&"dash") == 3 + SkillMastery.TRAIN_POINTS, "training costs coins and adds points (%d)" % cost)
	Save.profile["coins"] = 0
	_check(not bool(SkillMastery.train(&"dash")["ok"]), "training needs enough coins")
	_set_points(&"dash", 280)
	_check(SkillMastery.train_cost(&"dash") == -1, "a MASTER skill cannot be trained further")

	# fairness: Daily Challenge and Portal ignore mastery, normal modes use it
	_set_points(&"ghost", 280)
	var daily := _new_world("daily", "basic")
	_check(not SkillMastery.enabled and SkillMastery.level(&"ghost") == 1, "Daily Challenge ignores mastery")
	daily.dispose()
	var normal := _new_world("survival", "basic")
	_check(SkillMastery.enabled and SkillMastery.level(&"ghost") == 10, "normal modes use mastery")
	normal.dispose()
	Save.data["skills"] = {"points": {}}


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
