class_name SnakeBody
extends RefCounted
## Grid snake used by the player and by every snake-like enemy.
## cells[0] is the head. prev_cells is aligned with cells for smooth interpolation.

var cells: Array[Vector2i] = []
var prev_cells: Array[Vector2i] = []
var prev_visual := PackedVector2Array()
var direction := Vector2i.RIGHT
var last_move := Vector2i.RIGHT
var pending_growth := 0
var _queue: Array[Vector2i] = []

var head: Vector2i:
	get: return cells[0]

var length: int:
	get: return cells.size()


func reset(head_cell: Vector2i, dir: Vector2i, count: int) -> void:
	cells.clear()
	for i in count:
		cells.append(head_cell - dir * i)
	prev_cells = cells.duplicate()
	_snapshot_visual(1.0)
	direction = dir
	last_move = dir
	pending_growth = 0
	_queue.clear()


## Replaces the whole body with an explicit path (head first), e.g. after a revive.
func set_body(path: Array[Vector2i], dir: Vector2i) -> void:
	cells = path.duplicate()
	prev_cells = cells.duplicate()
	_snapshot_visual(1.0)
	direction = dir
	last_move = dir
	pending_growth = 0
	_queue.clear()


## Returns true if the turn was accepted (a genuine 90-degree turn that fits the buffer).
func queue_direction(dir: Vector2i) -> bool:
	var previous_dir: Vector2i = _queue.back() if not _queue.is_empty() else last_move
	if dir == previous_dir or dir == -previous_dir or _queue.size() >= 3:
		return false
	_queue.append(dir)
	return true


func consume_queue() -> void:
	if not _queue.is_empty():
		direction = _queue.pop_front()


func clear_queue() -> void:
	_queue.clear()


func next_head() -> Vector2i:
	return cells[0] + direction


## `visual_t` is how far the previous step had visually progressed; segments glide on from
## where they are drawn, so an early (turn-triggered) step never makes the snake jump.
func move_to(new_head: Vector2i, visual_t: float = 1.0) -> void:
	var old := cells
	var growing := pending_growth > 0
	var origins := _visual_positions(visual_t)
	if growing:
		origins.append(origins[origins.size() - 1])
	prev_visual = origins
	prev_cells = old.duplicate()
	cells = [new_head]
	cells.append_array(old)
	if growing:
		pending_growth -= 1
		prev_cells.append(old.back())
	else:
		cells.pop_back()
	last_move = direction


func _visual_positions(t: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in cells.size():
		result.append(visual_pos(i, t))
	return result


func _snapshot_visual(t: float) -> void:
	prev_visual = _visual_positions(t)


func is_growing() -> bool:
	return pending_growth > 0


## Truncates the body so it keeps `keep` segments (the head side).
func cut_to(keep: int) -> void:
	keep = maxi(1, keep)
	if keep < cells.size():
		cells.resize(keep)
		prev_cells.resize(mini(keep, prev_cells.size()))
		prev_visual.resize(mini(keep, prev_visual.size()))


func contains(cell: Vector2i) -> bool:
	return cells.has(cell)


## Interpolated position of segment `index` in cell units.
func visual_pos(index: int, t: float) -> Vector2:
	var target := Vector2(cells[index])
	if index >= prev_visual.size():
		return target
	var origin := prev_visual[index]
	if origin.distance_squared_to(target) > 2.6:
		return target
	return origin.lerp(target, t)
