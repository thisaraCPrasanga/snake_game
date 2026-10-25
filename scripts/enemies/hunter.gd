class_name Hunter
extends Enemy
## Chases the player's head. Gets smarter as difficulty rises.


func init_at(cell: Vector2i, definition: Dictionary, world: GameWorld) -> void:
	super.init_at(cell, definition, world)
	bitable = true
	allow_player_cells = true
	max_hp += world.difficulty.enemy_hp_bonus()
	hp = max_hp


func think(world: GameWorld) -> void:
	var options := open_directions(world, true)
	if options.is_empty():
		return
	var target := world.player.head
	if world.difficulty.intelligence() > 0.6:
		var lead := target + world.player.direction * 2
		if world.is_floor(lead):
			target = lead
	var dir := pick_toward(world, options, target, world.difficulty.intelligence())
	body.direction = dir
	world.enemy_step(self, head + dir)


func _draw_body(canvas: CanvasItem, tint: Color, time: float) -> void:
	var points := Gfx.body_points(body, step_t())
	Gfx.snake_figure(canvas, points, tint, 20.0, Vector2(body.last_move), time, true, true)
	if max_hp > 1:
		var center := points[0]
		for i in hp:
			canvas.draw_circle(center + Vector2(-8.0 + i * 8.0, -26.0), 3.4, Color(0.03, 0.1, 0.2, 0.9))
			canvas.draw_circle(center + Vector2(-8.0 + i * 8.0, -26.0), 2.4, Color("#ffe27a"))

