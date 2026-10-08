class_name WallBar
extends RefCounted
## A line of wall cells that sweeps back and forth across the arena.

var cells: Array[Vector2i] = []
var direction := Vector2i.RIGHT
var period := 0.4
var warn := 0.0
var fading := 0.0
var _timer := 0.0


func is_lethal() -> bool:
	return warn <= 0.0 and fading <= 0.0


func update(world: GameWorld, dt: float) -> void:
	if warn > 0.0:
		warn -= dt
		return
	if fading > 0.0:
		fading -= dt
		return
	_timer += dt * world.env_time_scale
	while _timer >= period:
		_timer -= period
		_step(world)


func is_dead() -> bool:
	return fading < 0.0


func begin_fade() -> void:
	fading = 0.6


func _step(world: GameWorld) -> void:
	var blocked := false
	for cell in cells:
		if not world.is_floor(cell + direction):
			blocked = true
			break
	if blocked:
		direction = -direction
	for i in cells.size():
		cells[i] += direction
	if world.alive and cells.has(world.player.head) and not world.ghost:
		world.player_hit(&"wall")
