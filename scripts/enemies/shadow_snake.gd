class_name ShadowSnake
extends Enemy
## AI snake that competes for orbs. Loses head-to-head fights against longer snakes.

const MAX_LENGTH := 14


func init_at(cell: Vector2i, definition: Dictionary, world: GameWorld) -> void:
	super.init_at(cell, definition, world)
	bitable = true


func think(world: GameWorld) -> void:
	var options := open_directions(world, false)
	if options.is_empty():
		world.kill_enemy(self, &"crash")
		return
	var target := _nearest_orb_cell(world)
	var dir: Vector2i
	if target.x < 0:
		dir = options[world.rng.randi() % options.size()]
	else:
		dir = pick_toward(world, options, target, 0.6 + world.difficulty.intelligence() * 0.4)
	body.direction = dir
	if world.enemy_step(self, head + dir):
		var orb := world.orb_at(head)
		if orb != null:
			world.steal_orb(orb, self)
			if body.length + body.pending_growth < MAX_LENGTH:
				body.pending_growth += 1


func contact_result(world: GameWorld, cell: Vector2i) -> Contact:
	if world.ghost:
		return Contact.PASS
	if cell == head and world.player.length >= body.length:
		return Contact.ENEMY_DIES
	return super.contact_result(world, cell)


func _nearest_orb_cell(world: GameWorld) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := 1 << 30
	for orb in world.orbs:
		var distance := Config.manhattan(head, orb.cell)
		if distance < best_distance:
			best_distance = distance
			best = orb.cell
	return best


func _draw_body(canvas: CanvasItem, tint: Color, _time: float) -> void:
	var t := step_t()
	var points := Gfx.body_points(body, t)
	Gfx.polyline(canvas, points, Color(tint, 0.55), 17.0)
	var center := points[0]
	var forward := Vector2(body.last_move)
	var side := forward.orthogonal()
	Gfx.glow_circle(canvas, center, 11.0, Color(tint, 0.9))
	canvas.draw_circle(center + forward * 3.0 + side * 4.5, 2.6, Color.WHITE)
	canvas.draw_circle(center + forward * 3.0 - side * 4.5, 2.6, Color.WHITE)
