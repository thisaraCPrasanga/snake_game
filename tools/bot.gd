class_name Bot
extends RefCounted
## Simple autoplayer used by the dev tools to exercise the game.

var _last_head := Vector2i(-99, -99)


func think(world: GameWorld) -> void:
	if not world.alive:
		return
	world.ensure_occ()
	var head := world.player.head
	if head == _last_head:
		return
	_last_head = head
	var target := _pick_target(world)
	var best_dir := world.player.direction
	var best_score := -INF
	for dir in Config.DIRS:
		if dir == -world.player.last_move:
			continue
		var cell := head + dir
		var score := 0.0
		if not Config.in_bounds(cell):
			score = -1000.0
		else:
			var code := world.occ[Config.cell_index(cell)]
			if code != 0:
				var kind := code & 15
				if kind == GameWorld.K_PBODY and (code >> 4) == world.player.length - 1:
					score = 0.0
				elif kind == GameWorld.K_ENEMY or kind == GameWorld.K_BOSS:
					score = -400.0 if world.charges == 0 and not world.ramming else 30.0
				else:
					score = -500.0
			# Open space ahead is safer.
			var open := 0
			var probe := cell
			for i in 4:
				probe += dir
				if Config.in_bounds(probe) and world.occ[Config.cell_index(probe)] == 0:
					open += 1
				else:
					break
			score += mini(open, 3) * 3.0
			score -= Config.manhattan(cell, target) * 10.0
		if score > best_score:
			best_score = score
			best_dir = dir
	world.turn(best_dir)
	if world.rng.randf() < 0.02:
		world.use_ability(world.rng.randi() % 2)
	if world.rng.randf() < 0.01:
		world.use_special()


func _pick_target(world: GameWorld) -> Vector2i:
	if world.boss != null:
		if world.charges > 0 or world.ramming:
			return world.boss.head + Vector2i.ONE
		for orb in world.orbs:
			if orb.kind == &"charge":
				return orb.cell
	var best := world.player.head
	var best_distance := 1 << 30
	for orb in world.orbs:
		var distance := Config.manhattan(world.player.head, orb.cell)
		if distance < best_distance:
			best_distance = distance
			best = orb.cell
	return best
