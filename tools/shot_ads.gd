extends Node
## Screenshots of the rewarded-ad offers. SHOT_DIR=<dir> godot --path . res://tools/shot_ads.tscn --resolution 540x960

var _bot := Bot.new()
var _main: Control


func _ready() -> void:
	Save.profile["coins"] = 420
	Save.profile["level"] = 6
	Save.data["dna"] = {"fragments": 7, "qualifying_runs": 0, "unlocked": false}
	Save.data["portal"] = {"runs_since": 9}
	Ads.dev_reset_limits()
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ads_%s.png" % [OS.get_environment("SHOT_DIR"), label])
	print("shot ", label)


func _play(game: Game, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if game.world.alive and game.state == Game.State.PLAYING:
			game.world.invuln = maxf(game.world.invuln, 5.0)
			_bot.think(game.world)


func _tour() -> void:
	await get_tree().create_timer(1.0).timeout
	# 1. SHIFT override offer
	_main.go(&"play", {"mode": "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	var world := game.world
	await _play(game, 3.2)
	world.time = 140.0
	world.difficulty.level = 4.0
	world.shifts.forced_ids = ["chaos"]
	world.shifts.timer = 0.05
	await _play(game, 1.6)
	await _shot("override")
	# 2. Finish the run with all continues used, to see the result offers.
	world.revives_used = 3
	world.score = 12450
	world.stats.time = 95.0
	world.stats.max_length = 87
	world.invuln = 0.0
	world.abilities.clear_active()
	world.player_hit(&"test")
	await get_tree().create_timer(5.0).timeout
	await _shot("result")
	# 3. Collection with the DNA card
	_main.go(&"collection", {})
	await get_tree().create_timer(1.6).timeout
	await _shot("dna")
	# 4. Settings, scrolled to the developer section
	_main.go(&"settings", {})
	await get_tree().create_timer(1.4).timeout
	var scroll := _find_scroll(_main)
	if scroll != null:
		scroll.scroll_vertical = 100000
	await get_tree().create_timer(0.4).timeout
	await _shot("dev")
	# 5. Portal challenge
	_main.go(&"play", {"mode": "portal"})
	var portal: Game = null
	while portal == null or portal.world == null or portal.world.mode["id"] != "portal":
		await get_tree().process_frame
		portal = _main._current as Game
	portal.world.player_died.connect(func(cause: String) -> void: print("PORTAL DIED: ", cause, " t=", portal.world.time, " head=", portal.world.player.head))
	print("portal state at start: ", portal.state, " t=", portal.world.time)
	await _play(portal, 8.0)
	await _shot("portal")
	await _play(portal, 24.0)
	await get_tree().create_timer(3.0).timeout
	await _shot("portal_result")
	get_tree().quit()


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node
	for child in node.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null
