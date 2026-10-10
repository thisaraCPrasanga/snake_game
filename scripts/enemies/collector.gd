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
	var rect := Rect2(pos - Vector2(13, 12), Vector2(26, 25))
	canvas.draw_colored_polygon(IconBadge.rounded_points(rect.grow(3.0), 12.0), Gfx.OUTLINE)
	canvas.draw_colored_polygon(IconBadge.rounded_points(rect, 10.0), tint)
	canvas.draw_colored_polygon(IconBadge.rounded_points(Rect2(rect.position + Vector2(3, 2), Vector2(rect.size.x * 0.55, 7.0)), 3.5), Color(1, 1, 1, 0.3))
	canvas.draw_arc(pos + Vector2(0, -12), 7.0, PI, TAU, 12, Gfx.OUTLINE, 5.0, true)
	canvas.draw_arc(pos + Vector2(0, -12), 7.0, PI, TAU, 12, Config.RED, 2.6, true)
	Gfx.cute_eyes(canvas, pos + Vector2(0, -1.0), 5.0, 3.6, Vector2(0, 0.2))
	var open := 0.5 + 0.5 * sin(time * 8.0)
	canvas.draw_circle(pos + Vector2(0, 7.0), 2.0 + open * 1.4, Color(0.55, 0.08, 0.25))

