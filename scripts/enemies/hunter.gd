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
	var t := step_t()
	var points := Gfx.body_points(body, t)
	Gfx.polyline(canvas, points, Color(tint, 0.75), 14.0)
	var center := points[0]
	var forward := Vector2(body.last_move)
	var side := forward.orthogonal()
	var tip := center + forward * 15.0
	var tri := PackedVector2Array([tip, center - forward * 8.0 + side * 12.0, center - forward * 8.0 - side * 12.0])
	if Gfx.glow_enabled:
		canvas.draw_circle(center, 20.0, Color(tint, 0.18))
	canvas.draw_colored_polygon(tri, tint)
	canvas.draw_circle(center + forward * 2.0, 3.0 + sin(time * 10.0) * 0.8, Color.WHITE)
	if max_hp > 1:
		for i in hp:
			canvas.draw_circle(center + Vector2(-6.0 + i * 8.0, -20.0), 2.5, Config.TEXT)
