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
	var spin := time * 3.0
	Gfx.glow_circle(canvas, pos, 8.0, tint, 0.3)
	Gfx.star(canvas, pos, 15.0, 7.5, 6, spin, tint)
	canvas.draw_circle(pos, 4.0, Color(0.02, 0.1, 0.04))
	canvas.draw_circle(pos, 2.0, Color.WHITE)
