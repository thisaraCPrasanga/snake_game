extends Node
## Plays and quits repeatedly; the object count must stay flat.

var _main: Control
var _bot := Bot.new()


func _ready() -> void:
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	await _wait(1.0)
	var counts: Array[int] = []
	for i in 7:
		_main.go(&"play", {"mode": "survival"})
		await _wait(0.8)
		var game := _main._current as Game
		var elapsed := 0.0
		while elapsed < 3.0:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
			if game.world.alive and game.state == Game.State.PLAYING:
				_bot.think(game.world)
		game.world.player_died.emit("test")
		_main.go(&"menu", {})
		await _wait(1.0)
		counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		print("run %d: objects=%d nodes=%d orphans=%d" % [i, counts[-1], Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("LEAK RESULT: ", "OK" if counts[-1] - counts[1] < 40 else "GROWING")
	get_tree().quit()
