extends Node
## Rapidly hops between screens (faster than delayed greetings fire) to flush out freed-object errors.

var _main: Control


func _ready() -> void:
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(0.8).timeout
	var order := [&"settings", &"help", &"skills", &"menu", &"missions", &"menu", &"snakes", &"collection", &"modes", &"menu", &"play", &"menu"]
	for round in 4:
		for screen: StringName in order:
			_main.go(screen, {"mode": "survival"})
			await get_tree().create_timer(0.32).timeout
	await get_tree().create_timer(1.5).timeout
	print("STRESS DONE")
	get_tree().quit()
