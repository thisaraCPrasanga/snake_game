class_name Virus
extends Enemy
## Wanders unpredictably and leaves toxic cells behind.

const TOXIN_EVERY := 3
const TOXIN_WARN := 0.5
const TOXIN_LIFE := 5.0

var _moves := 0


func think(world: GameWorld) -> void:
	var dir := body.last_move
	if world.rng.randf() < 0.35:
		dir = Config.DIRS[world.rng.randi() % 4]
	var tries := 0
	while tries < 4 and (dir == -body.last_move or not world.enemy_can_enter(head + dir, true, true)):
		dir = Config.DIRS[world.rng.randi() % 4]
		tries += 1
	if tries >= 4 or dir == -body.last_move:
		return
	var previous := head
	body.direction = dir
	if world.enemy_step(self, head + dir):
		_moves += 1
		if _moves % TOXIN_EVERY == 0 and world.hazards_enabled:
			world.add_hazard(previous, Hazard.Kind.TOXIN, TOXIN_WARN, TOXIN_LIFE)


func _draw_body(canvas: CanvasItem, tint: Color, time: float) -> void:
	var pos := Config.cell_center(body.visual_pos(0, step_t()))
	var wobble := 1.0 + 0.06 * sin(time * 6.0)
	Gfx.rounded_star(canvas, pos, 17.0 * wobble, 12.0, 8, time * 0.8, tint)
	canvas.draw_circle(pos + Vector2(-5.0, -6.0), 4.5, Color(1, 1, 1, 0.3))
	Gfx.cute_eyes(canvas, pos + Vector2(0, -1.5), 5.0, 3.6, Vector2(0, 0.3))
	canvas.draw_arc(pos + Vector2(0, 3.5), 3.6, 0.15 * PI, 0.85 * PI, 8, Color(0.08, 0.05, 0.16), 1.8, true)

