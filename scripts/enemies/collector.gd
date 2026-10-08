class_name Collector
extends Enemy
## Goes for the nearest energy orb. Harmless to touch, and worth hunting down.


func think(world: GameWorld) -> void:
	var options := open_directions(world, false)
	if options.is_empty():
		return
	var target := _nearest_orb_cell(world)
	var dir: Vector2i
	if target.x < 0:
		dir = options[world.rng.randi() % options.size()]
	else:
		dir = pick_toward(world, options, target, 0.5 + world.difficulty.intelligence() * 0.5)
	body.direction = dir
	if world.enemy_step(self, head + dir):
		var orb := world.orb_at(head)
		if orb != null:
			world.steal_orb(orb, self)


func contact_result(world: GameWorld, _cell: Vector2i) -> Contact:
	return Contact.PASS if world.ghost else Contact.ENEMY_DIES


func _nearest_orb_cell(world: GameWorld) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := 1 << 30
	for orb in world.orbs:
		var distance := Config.manhattan(head, orb.cell)
		if distance < best_distance:
			best_distance = distance
			best = orb.cell
	return best


func _draw_body(canvas: CanvasItem, tint: Color, time: float) -> void:
	var pos := Config.cell_center(body.visual_pos(0, step_t()))
	var rect := Rect2(pos - Vector2(11, 11), Vector2(22, 22))
	Gfx.glow_rect(canvas, rect, tint, 0.3)
	canvas.draw_rect(rect.grow(-6.0), Color(0.12, 0.1, 0.0))
	var open := 0.5 + 0.5 * sin(time * 8.0)
	canvas.draw_arc(pos + Vector2(0, -12), 7.0, PI, TAU, 10, Config.RED, 3.0)
	canvas.draw_circle(pos + Vector2(0, 1), 2.0 + open * 1.5, Config.CYAN)
