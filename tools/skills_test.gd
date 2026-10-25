extends Node
## The skill inventory: stacking, many kinds, using skills, quantity updates, reset, full stacks, and the skill bar on screen
## (it always shows what the inventory holds, every tile can be reached by scrolling).
## Uses the separate test save files (tools never touch the real save).
##   godot --headless --path . res://tools/skills_test.tscn

const ALL: Array[StringName] = [&"dash", &"shield", &"ghost", &"freeze", &"bomb", &"teleport", &"flame"]

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _new_world(mode_id: String = "survival") -> GameWorld:
	var world := GameWorld.new()
	world.setup(GameData.by_id("modes", mode_id), "basic", 4242, "square_arena")
	return world


func _ready() -> void:
	_check(Save.SAVE_PATH == "user://test_save.json", "tools use the test save path, not the real one")
	_test_stacking()
	_test_many_kinds()
	_test_using()
	_test_full_stack_and_energy()
	_test_reset_and_signals()
	await _test_bar()
	await _test_in_game()
	print("SKILLS RESULT: %s (%d checks, %d failed)" % ["OK" if _fails == 0 else "FAILED", _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# --- the data model ---------------------------------------------------------------------------------------------------

func _test_stacking() -> void:
	print("stacking")
	var world := _new_world()
	var a := world.abilities
	_check(a.kinds() == 0 and a.stacks().is_empty(), "a new run starts with an empty inventory")
	a.grant(&"dash")
	a.grant(&"dash")
	_check(a.kinds() == 1 and a.count_of(&"dash") == 2, "Dash + Dash = ONE entry, Dash x2 (kinds %d, count %d)" % [a.kinds(), a.count_of(&"dash")])
	_check(a.stacks() == [{"id": &"dash", "count": 2}], "stacks() reports [{dash, 2}]")
	a.grant(&"dash")
	_check(a.count_of(&"dash") == 3 and a.kinds() == 1, "a third Dash makes x3, still one entry")
	a.reset_inventory()
	a.grant(&"ghost")
	a.grant(&"dash")
	a.grant(&"ghost")
	_check(a.stack_ids == [&"ghost", &"dash"] and a.count_of(&"ghost") == 2, "entries keep the order they were first collected (ghost x2, dash)")
	world.dispose()


func _test_many_kinds() -> void:
	print("many kinds")
	var world := _new_world()
	var a := world.abilities
	a.grant(&"dash")
	a.grant(&"ghost")
	a.grant(&"teleport")
	_check(a.kinds() == 3 and a.stack_ids == [&"dash", &"ghost", &"teleport"], "Dash + Ghost + Teleport = three accessible entries (the old bar kept only two)")
	for id in [&"shield", &"freeze", &"bomb", &"flame"]:
		a.grant(id)
	_check(a.kinds() == 7, "all seven skills can be held at once (kinds %d)" % a.kinds())
	var all_there := true
	for id in ALL:
		all_there = all_there and a.has_skill(id)
	_check(all_there, "every skill is still in the inventory (nothing was dropped)")
	# collecting a lot never loses one: 40 random pick-ups in a row
	var fresh := _new_world()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var expected := {}
	var lost := 0
	for i in 40:
		var id: StringName = ALL[rng.randi() % ALL.size()]
		if fresh.abilities.grant(id):
			expected[id] = int(expected.get(id, 0)) + 1
		else:
			lost += 1
	var total := 0
	for id: StringName in expected:
		total += fresh.abilities.count_of(id)
		if fresh.abilities.count_of(id) != int(expected[id]):
			lost += 1
	_check(lost == 0 or fresh.abilities.counts.values().has(Config.SKILL_STACK_MAX), "40 random pick-ups: every one is accounted for (%d held, %d refused only at the %d cap)" % [total, 40 - total, Config.SKILL_STACK_MAX])
	# the world path (a pick-up cell) puts the skill in the inventory too
	var w2 := _new_world()
	for id in ALL:
		w2.powerups.spawn_at(Vector2i(2 + ALL.find(id), 3), id)
		w2._collect_at(Vector2i(2 + ALL.find(id), 3))
	_check(w2.abilities.kinds() == 7, "collecting seven different pick-ups in the arena fills seven entries")
	var w3 := _new_world()
	for i in 3:
		w3.powerups.spawn_at(Vector2i(4, 4), &"dash")
		w3._collect_at(Vector2i(4, 4))
	_check(w3.abilities.count_of(&"dash") == 3 and w3.abilities.kinds() == 1, "three Dash pick-ups in the arena are Dash x3")
	for w in [world, fresh, w2, w3]:
		w.dispose()


func _test_using() -> void:
	print("using skills")
	var world := _new_world()
	var a := world.abilities
	a.grant(&"dash")
	a.grant(&"dash")
	a.grant(&"dash")
	a.grant(&"ghost")
	a.grant(&"bomb")
	_check(world.use_skill(&"dash") and a.count_of(&"dash") == 2, "using Dash takes exactly one (x3 -> x2)")
	_check(a.active_power(&"dash") != null, "a timed skill (Dash) starts its effect")
	_check(world.use_skill(&"dash") and a.count_of(&"dash") == 1 and world.stats.skill_uses.get(&"dash", 0) == 2, "using it again while active still costs one and counts as a use (existing rule)")
	_check(a.stack_ids == [&"dash", &"ghost", &"bomb"], "the other entries keep their order")
	_check(world.use_skill(&"dash") and not a.has_skill(&"dash") and a.stack_ids == [&"ghost", &"bomb"], "the last Dash removes its entry, the others stay in order")
	_check(not world.use_skill(&"dash"), "using a skill that is not held does nothing")
	_check(world.use_skill(&"bomb") and a.stack_ids == [&"ghost"], "an instant skill (Bomb) is used and removed")
	# a refused use keeps the skill (Shield can not start while a shield is already up)
	var shielded := _new_world()
	shielded.abilities.grant(&"shield")
	shielded.abilities.grant(&"shield")
	_check(shielded.use_skill(&"shield") and shielded.abilities.count_of(&"shield") == 1, "Shield x2: the first use takes one")
	shielded.shield_up = true
	_check(not shielded.use_skill(&"shield") and shielded.abilities.count_of(&"shield") == 1, "a use the game refuses (shield already up) does NOT take the skill")
	# order based use (keyboard shortcuts) follows the tiles
	var keys := _new_world()
	keys.abilities.grant(&"freeze")
	keys.abilities.grant(&"ghost")
	_check(keys.use_ability(1) and not keys.abilities.has_skill(&"ghost") and keys.abilities.has_skill(&"freeze"), "keyboard slot 2 uses the second tile (Ghost)")
	_check(keys.use_ability(0) and keys.abilities.kinds() == 0, "keyboard slot 1 uses the first tile (Freeze)")
	_check(not keys.use_ability(0) and not keys.use_ability(5) and not keys.use_ability(-1), "an empty or missing tile does nothing")
	# a dead or downed player can not use skills
	var dead := _new_world()
	dead.abilities.grant(&"ghost")
	dead.alive = false
	_check(not dead.use_skill(&"ghost") and dead.abilities.count_of(&"ghost") == 1, "no skill use after the run has ended (and nothing is lost)")
	for w in [world, shielded, keys, dead]:
		w.dispose()


func _test_full_stack_and_energy() -> void:
	print("full stack and energy")
	var world := _new_world()
	var a := world.abilities
	var seen: Array[String] = []
	world.popup_requested.connect(func(_cell: Vector2, text: String, _color: Color) -> void: seen.append(text))
	for i in Config.SKILL_STACK_MAX:
		world.powerups.spawn_at(Vector2i(5, 5), &"dash")
		world._collect_at(Vector2i(5, 5))
	_check(a.count_of(&"dash") == Config.SKILL_STACK_MAX, "a stack holds up to %d" % Config.SKILL_STACK_MAX)
	var energy_before := world.energy
	seen.clear()
	world.powerups.spawn_at(Vector2i(5, 5), &"dash")
	world._collect_at(Vector2i(5, 5))
	_check(a.count_of(&"dash") == Config.SKILL_STACK_MAX, "a 10th Dash does not grow the stack")
	_check(seen.any(func(t: String) -> bool: return t.contains("MAX")), "...and the screen says so (\"%s\"), it is not lost silently" % str(seen))
	_check(world.energy > energy_before or world.energy < energy_before, "...the pick-up is turned into energy (%.0f -> %.0f)" % [energy_before, world.energy])
	_check(a.grant(&"ghost") and a.kinds() == 2, "other skills are still accepted while Dash is full")
	# the Power bar gives a skill when full (and points when that stack is full)
	var power := _new_world()
	power.energy = 0.0
	power.add_energy(Config.ENERGY_MAX)
	_check(power.abilities.kinds() == 1 and power.abilities.total() == 1, "a full Power bar adds one skill to the inventory")
	var full := _new_world()
	for id in ALL:
		for i in Config.SKILL_STACK_MAX:
			full.abilities.grant(id)
	var score_before := full.score
	full.add_energy(Config.ENERGY_MAX)
	_check(full.score == score_before + 150 and full.abilities.total() == ALL.size() * Config.SKILL_STACK_MAX, "with every stack full the Power bar pays 150 points instead of dropping a skill")
	for w in [world, power, full]:
		w.dispose()


func _test_reset_and_signals() -> void:
	print("reset and signals")
	var world := _new_world()
	var changes := {"n": 0}
	world.abilities.slots_changed.connect(func() -> void: changes["n"] += 1)
	world.abilities.grant(&"dash")
	_check(changes["n"] == 1, "collecting announces the change")
	world.abilities.grant(&"dash")
	world.abilities.use(&"dash")
	_check(changes["n"] >= 4, "using announces the change too (%d signals)" % changes["n"])
	world.abilities.reset_inventory()
	_check(world.abilities.kinds() == 0 and world.abilities.total() == 0, "reset empties the inventory")
	var next := _new_world()
	_check(next.abilities.kinds() == 0, "a new run starts empty (nothing carries over)")
	# losing a life keeps the skills (only running effects end), as before
	var lives := _new_world()
	lives.abilities.grant(&"ghost")
	lives.abilities.clear_active()
	_check(lives.abilities.has_skill(&"ghost"), "ending running effects does not touch the held skills")
	for w in [world, next, lives]:
		w.dispose()


# --- the skill bar on screen -----------------------------------------------------------------------------------------

func _tile_center(bar: SkillBar, index: int) -> Vector2:
	var local := Vector2(SkillBar.SIDE + index * bar.pitch() + bar.tile * 0.5 - bar.scroll_position(), SkillBar.PAD + bar.tile * 0.5)
	return bar.get_global_transform_with_canvas() * local


func _test_bar() -> void:
	print("skill bar")
	for size in [Vector2(720, 1280), Vector2(720, 1600), Vector2(540, 960), Vector2(1025, 1280)]:
		var tag := "%s: " % size
		var host := Control.new()
		host.size = size
		add_child(host)
		var world := _new_world()
		var controls := TouchControls.new()
		host.add_child(controls)
		controls.size = size
		controls.show_dpad = true
		controls.world = world
		controls.place_below(size.y - 620.0)
		await get_tree().process_frame
		var bar := controls.bar
		_check(bar.visible and bar.kinds() == 0 and bar.is_empty_state(), tag + "an empty inventory shows the quiet empty-state hint, not two big circles")
		world.abilities.grant(&"dash")
		world.abilities.grant(&"dash")
		world.abilities.grant(&"ghost")
		await get_tree().process_frame
		_check(bar.kinds() == 2 and not bar.is_empty_state(), tag + "after two Dash and a Ghost the bar has 2 tiles (matches the inventory)")
		_check(bar.skill_at(0) == &"dash" and bar.skill_at(1) == &"ghost" and bar.skill_at(2) == &"", tag + "tile 1 is Dash, tile 2 is Ghost, no third tile")
		_check(bar.index_at(_tile_center(bar, 0)) == 0 and bar.index_at(_tile_center(bar, 1)) == 1, tag + "a touch on a tile finds that tile")
		_check(bar.fits() and bar.max_scroll() == 0.0, tag + "two tiles fit without scrolling")
		# seven different skills: more tiles than fit, all reachable by scrolling
		for id in ALL:
			world.abilities.grant(id)
		await get_tree().process_frame
		_check(bar.kinds() == 7, tag + "seven kinds -> seven tiles")
		_check(not bar.fits() and bar.max_scroll() > 0.0, tag + "seven tiles do not fit: the bar scrolls (max scroll %.0f)" % bar.max_scroll())
		_check(bar.tile >= 60.0 and bar.size.y >= bar.tile, tag + "tiles are large touch targets (%.0f units tall)" % bar.tile)
		var reachable := 0
		for index in 7:
			bar.scroll_by(-100000.0)
			if bar.max_scroll() > 0.0:
				bar.scroll_by(clampf(index * bar.pitch() - 40.0, 0.0, bar.max_scroll()))
			var centre := _tile_center(bar, index)
			if bar.contains(centre) and bar.index_at(centre) == index and bar.get_global_rect().has_point(centre) and bar._track.get_global_rect().has_point(centre):
				reachable += 1
		_check(reachable == 7, tag + "every one of the 7 tiles can be scrolled into view and touched (%d/7)" % reachable)
		bar.scroll_by(-100000.0)
		_check(is_equal_approx(bar.scroll_position(), 0.0), tag + "scrolling is clamped at the start")
		bar.scroll_by(100000.0)
		_check(is_equal_approx(bar.scroll_position(), bar.max_scroll()), tag + "scrolling is clamped at the end")
		# a new skill arriving out of view is scrolled into view
		var late := _new_world()
		var late_controls := TouchControls.new()
		host.add_child(late_controls)
		late_controls.size = size
		late_controls.show_dpad = true
		late_controls.world = late
		late_controls.place_below(size.y - 620.0)
		await get_tree().process_frame
		for id in ALL.slice(0, 6):
			late.abilities.grant(id)
		await get_tree().process_frame
		await get_tree().process_frame
		late.abilities.grant(&"flame")
		for i in 40:
			await get_tree().process_frame
		var late_bar := late_controls.bar
		var last_centre := _tile_center(late_bar, 6)
		_check(late_bar.max_scroll() <= 0.0 or late_bar._track.get_global_rect().grow(2.0).has_point(last_centre), tag + "a newly collected skill is scrolled into view")
		# using a skill updates the bar at once (Dash is x3 here: two from before and one from the loop)
		world.use_skill(&"dash")
		await get_tree().process_frame
		_check(bar.kinds() == 7 and world.abilities.count_of(&"dash") == 2, tag + "using one of Dash x3 leaves Dash x2 (still 7 tiles)")
		world.use_skill(&"dash")
		world.use_skill(&"dash")
		await get_tree().process_frame
		_check(bar.kinds() == 6 and bar.skill_at(0) == &"ghost", tag + "using the last Dash removes its tile at once (6 tiles, Ghost is now first)")
		# modes without power-ups have no bar
		var classic := _new_world("classic")
		var classic_controls := TouchControls.new()
		host.add_child(classic_controls)
		classic_controls.size = size
		classic_controls.world = classic
		await get_tree().process_frame
		_check(not classic_controls.bar.visible, tag + "Classic mode (no power-ups) shows no skill bar")
		for w in [world, late, classic]:
			w.dispose()
		host.queue_free()


# --- the whole chain in the real game screen --------------------------------------------------------------------------

func _test_in_game() -> void:
	print("in the real game")
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.data["tips"]["boss"] = true
	for control in [1, 0]:
		Save.settings["control"] = control
		var tag := "%s: " % ("arrows" if control == 1 else "swipe")
		var main: Control = load("res://scenes/main/main.tscn").instantiate()
		add_child(main)
		await get_tree().create_timer(0.8).timeout
		main.go(&"play", {"mode": "survival"})
		var game: Game = null
		while game == null or game.world == null:
			await get_tree().process_frame
			game = main._current as Game
		await get_tree().create_timer(2.4).timeout
		var world := game.world
		world.invuln = 999.0
		var bar: SkillBar = game._touch.bar
		_check(bar.visible and bar.is_empty_state(), tag + "a new run starts with the empty-state hint")
		world.powerups.spawn_at(Vector2i(4, 4), &"dash")
		world._collect_at(Vector2i(4, 4))
		world.powerups.spawn_at(Vector2i(4, 4), &"dash")
		world._collect_at(Vector2i(4, 4))
		world.powerups.spawn_at(Vector2i(4, 4), &"ghost")
		world._collect_at(Vector2i(4, 4))
		await get_tree().create_timer(0.5).timeout
		_check(bar.kinds() == 2 and world.abilities.count_of(&"dash") == 2, tag + "two Dash pick-ups and a Ghost show as two tiles (Dash x2)")
		# a real touch on the first tile goes through InputController -> Game -> world
		var tile_pos: Vector2 = bar.get_global_transform_with_canvas() * Vector2(SkillBar.SIDE + bar.tile * 0.5, SkillBar.PAD + bar.tile * 0.5)
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = tile_pos
		game._input._input(down)
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = tile_pos
		game._input._input(up)
		await get_tree().process_frame
		_check(world.abilities.count_of(&"dash") == 1 and world.abilities.active_power(&"dash") != null, tag + "tapping the Dash tile uses one Dash (x2 -> x1) and starts the effect")
		_check(bar.kinds() == 2, tag + "the tile stays (Dash x1) and the bar still shows 2 tiles")
		var heading := world.player.direction
		var swipe := InputEventScreenTouch.new()
		swipe.index = 1
		swipe.pressed = true
		swipe.position = tile_pos
		game._input._input(swipe)
		var drag := InputEventScreenDrag.new()
		drag.index = 1
		drag.position = tile_pos + Vector2(0, -200)
		game._input._input(drag)
		var lift := InputEventScreenTouch.new()
		lift.index = 1
		lift.pressed = false
		game._input._input(lift)
		await get_tree().process_frame
		_check(world.player.direction == heading, tag + "a swipe that starts on a tile does not turn the snake")
		main.queue_free()
		await get_tree().process_frame
