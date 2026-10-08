extends Node
## Continue flow screenshots. SHOT_DIR=<dir> godot --path . res://tools/shot_revive.tscn --resolution 540x960

var _main: Control


func _ready() -> void:
	Save.profile["coins"] = 120
	Ads.dev_reset_limits()
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/rev_%s.png" % [OS.get_environment("SHOT_DIR"), label])


func _press_claim(node: Node) -> bool:
	if node is Button and (node as Button).text == "CLAIM LIFE" and (node as Button).visible:
		(node as Button).pressed.emit()
		return true
	for child in node.get_children():
		if _press_claim(child):
			return true
	return false


func _tour() -> void:
	await get_tree().create_timer(1.0).timeout
	_main.go(&"play", {"mode": "survival"})
	await get_tree().create_timer(2.8).timeout
	var game := _main._current as Game
	game.world.score = 3200
	game.world.invuln = 0.0
	game.world.player_hit(&"test")
	await get_tree().create_timer(2.0).timeout
	print("state after crash (expect REVIVE=4): ", game.state)
	await _shot("offer")
	game._revive_panel.revive_with_coins.emit()
	await get_tree().create_timer(2.6).timeout
	print("state after coin revive (expect PLAYING=1): ", game.state, " coins left: ", Save.profile["coins"], " alive: ", game.world.alive)
	await _shot("back")
	game.world.abilities.clear_active()
	game.world.invuln = 0.0
	game.world.player_hit(&"test")
	await get_tree().create_timer(2.0).timeout
	print("second crash state (expect REVIVE=4): ", game.state)
	game._revive_panel.revive_with_ad.emit()
	await get_tree().create_timer(1.5).timeout
	await _shot("ad")
	await get_tree().create_timer(5.8).timeout
	await _shot("ad_done")
	await get_tree().create_timer(2.6).timeout
	print("state after ad: ", game.state, " alive: ", game.world.alive, " revives used: ", game.world.revives_used, " shield: ", game.world.abilities.active_power(&"shield") != null)
	get_tree().quit()
