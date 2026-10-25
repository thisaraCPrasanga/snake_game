extends Node
## "Legend sheet": every dangerous and every helpful object in one frozen arena, to check at a glance that they can not
## be confused. The world stops updating (so nothing moves or expires) but the arena keeps animating.
##   SHOT_DIR=<dir> SHOT_SHEET=danger|helpful|boss SHOT_WORLD=square_arena SHOT_LABEL=x
##   godot --path . res://tools/shot_legend.tscn --resolution 540x1200

var _main: Control


func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.data["selected_world"] = OS.get_environment("SHOT_WORLD") if OS.get_environment("SHOT_WORLD") != "" else "square_arena"
	StreakManager.popup_shown = true
	Save.data["tips"]["boss"] = true  # no tutorial overlay in the screenshot
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _freeze(enemy: Enemy) -> void:
	for i in 3:  # a one-cell body draws nothing: let it grow a few cells like it does in play
		enemy.body.move_to(enemy.head + Vector2i.RIGHT)
	enemy.spawn_delay = 0.0
	enemy.period = 999.0
	enemy._timer = 999.0


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var sheet := OS.get_environment("SHOT_SHEET") if OS.get_environment("SHOT_SHEET") != "" else "danger"
	_main.go(&"play", {"mode": "boss_rush" if sheet == "boss" else "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await get_tree().create_timer(2.6).timeout  # countdown
	var w: GameWorld = game.world
	w.invuln = 9999.0
	match sheet:
		"danger": _danger(w)
		"helpful": _helpful(w)
		"boss": _boss(w)
	game._hud.refresh(w)
	game.state = Game.State.READY  # the world stops updating, the arena keeps drawing
	game._hint.visible = false
	game._banner.hide_now()
	await get_tree().create_timer(1.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/legend_%s.png" % [OS.get_environment("SHOT_DIR"), OS.get_environment("SHOT_LABEL")])
	get_tree().quit()


func _danger(w: GameWorld) -> void:
	w.hazards.clear()
	w.orbs.clear()
	# row 2: roadblocks (about to appear / real), toxic puddle (about to appear / real)
	w.add_hazard(Vector2i(1, 2), Hazard.Kind.BARRIER, 999.0, 999.0)
	for x in [3, 4, 5]:
		w.add_hazard(Vector2i(x, 2), Hazard.Kind.BARRIER, 0.0, 999.0)
	w.add_hazard(Vector2i(8, 2), Hazard.Kind.TOXIN, 999.0, 999.0)
	for c in [Vector2i(11, 2), Vector2i(10, 2), Vector2i(12, 2), Vector2i(11, 1), Vector2i(11, 3)]:
		w.add_hazard(c, Hazard.Kind.TOXIN, 0.0, 999.0)
	# row 2 right: mines (about to appear / real) and a lightning strike (about to / real)
	w.add_hazard(Vector2i(14, 2), Hazard.Kind.MINE, 0.7, 999.0)
	w.add_hazard(Vector2i(16, 2), Hazard.Kind.MINE, 0.0, 999.0)
	w.add_hazard(Vector2i(18, 2), Hazard.Kind.STORM, 0.5, 999.0)
	# row 6: laser line (about to fire) and laser beam (firing)
	for x in range(1, 8):
		w.add_hazard(Vector2i(x, 6), Hazard.Kind.LASER, 999.0, 999.0)
	for x in range(10, 18):
		w.add_hazard(Vector2i(x, 6), Hazard.Kind.LASER, 0.0, 999.0)
	w.add_hazard(Vector2i(14, 8), Hazard.Kind.STORM, 0.0, 999.0)
	# row 10: the four enemy kinds
	var kinds := [&"hunter", &"shadow", &"virus", &"collector"]
	for i in kinds.size():
		var enemy := w.enemy_mgr.spawn(kinds[i], Vector2i(2 + i * 4, 10))
		if enemy != null:
			_freeze(enemy)
	# row 16: moving walls (previewed / real)
	var preview := WallBar.new()
	preview.cells.clear()
	for x in range(2, 7):
		preview.cells.append(Vector2i(x, 16))
	preview.warn = 999.0
	w.walls.append(preview)
	var real := WallBar.new()
	real.cells.clear()
	for x in range(11, 16):
		real.cells.append(Vector2i(x, 16))
	real.warn = 0.0
	w.walls.append(real)
	# row 20: the same things next to pick-ups, to compare shapes
	w.spawn_orb(&"normal", Vector2i(2, 20))
	w.spawn_orb(&"big", Vector2i(4, 20))
	w.spawn_orb(&"rare", Vector2i(6, 20))
	w.spawn_orb(&"drop", Vector2i(8, 20))
	w.add_hazard(Vector2i(12, 20), Hazard.Kind.TOXIN, 0.0, 999.0)
	w.add_hazard(Vector2i(14, 20), Hazard.Kind.BARRIER, 0.0, 999.0)
	w.add_hazard(Vector2i(16, 20), Hazard.Kind.MINE, 0.0, 999.0)


func _helpful(w: GameWorld) -> void:
	w.hazards.clear()
	w.orbs.clear()
	var orb_kinds := [&"normal", &"big", &"rare", &"charge", &"drop"]
	for i in orb_kinds.size():
		w.spawn_orb(orb_kinds[i], Vector2i(2 + i * 3, 3))
	var ids := [&"dash", &"shield", &"ghost", &"freeze", &"bomb", &"teleport", &"flame"]
	for i in ids.size():
		w.powerups.spawn_at(Vector2i(1 + i * 3, 7), ids[i])
	w.powerups.items.map(func(item: PowerUpManager.Item) -> void: item.ttl = 9999.0)


func _boss(w: GameWorld) -> void:
	w.boss_mgr.spawn_boss()
	var boss := w.boss
	boss.spawn_delay = 0.0
	boss.period = 999.0
	boss._timer = 999.0
	boss.body.reset(Vector2i(2, 5), Vector2i.RIGHT, 1)
	boss.body.pending_growth = 10
	for x in range(3, 13):
		boss.body.move_to(Vector2i(x, 5))
	w.add_hazard(Vector2i(4, 10), Hazard.Kind.MINE, 0.0, 999.0)
	w.add_hazard(Vector2i(8, 10), Hazard.Kind.MINE, 0.7, 999.0)
	w.add_hazard(Vector2i(12, 10), Hazard.Kind.MINE, 0.0, 999.0)
	for x in range(1, 19):
		w.add_hazard(Vector2i(x, 17), Hazard.Kind.LASER, 999.0 if x < 10 else 0.0, 999.0)
	w.orbs.clear()
	w.spawn_orb(&"charge", Vector2i(15, 8))
	w.charges = 0
