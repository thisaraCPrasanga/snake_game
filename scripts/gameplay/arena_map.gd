class_name ArenaMap
extends RefCounted
## The shape of an arena: which grid cells are floor, solid obstacles or empty space.
## Maps come from data/maps.json ('.' floor, 'X' solid block, '#' outside the shape).

const VOID := 0
const FLOOR := 1
const SOLID := 2

static var _cache: Dictionary = {}

var id := ""
var display_name := ""
var cells := PackedByteArray()
var start_head := Config.START_CELL
var start_dir := Vector2i.RIGHT
var has_obstacles := false
var floor_count := 0
var base_occ := PackedInt32Array()
var floor_rects: Array[Rect2] = []
var solid_cells: Array[Vector2i] = []
var grid_lines := PackedVector2Array()
var border_lines := PackedVector2Array()
## The parts of border_lines that surround obstacle blocks (SOLID) and the parts that are the outer edge of the arena (VOID).
var solid_border_lines := PackedVector2Array()
var outer_border_lines := PackedVector2Array()


static func load_map(map_id: String) -> ArenaMap:
	if _cache.has(map_id):
		return _cache[map_id]
	var def := GameData.by_id("maps", map_id)
	var map := ArenaMap.new()
	map._build(def, map_id)
	_cache[map_id] = map
	return map


func is_floor(cell: Vector2i) -> bool:
	return Config.in_bounds(cell) and cells[Config.cell_index(cell)] == FLOOR


func is_area_floor(top_left: Vector2i, size: int) -> bool:
	for dx in size:
		for dy in size:
			if not is_floor(top_left + Vector2i(dx, dy)):
				return false
	return true


func _build(def: Dictionary, map_id: String) -> void:
	id = map_id
	display_name = str(def.get("name", map_id.to_upper()))
	cells.resize(Config.COLS * Config.ROWS)
	var rows: Array = def.get("rows", [])
	for y in Config.ROWS:
		var row := str(rows[y]) if y < rows.size() else ".".repeat(Config.COLS)
		for x in Config.COLS:
			var ch := row[x] if x < row.length() else "."
			cells[y * Config.COLS + x] = FLOOR if ch == "." else (SOLID if ch == "X" else VOID)
	if def.has("start"):
		start_head = Vector2i(int(def["start"][0]), int(def["start"][1]))
		start_dir = Vector2i(int(def["dir"][0]), int(def["dir"][1]))
	base_occ.resize(cells.size())
	for i in cells.size():
		if cells[i] == FLOOR:
			floor_count += 1
		else:
			base_occ[i] = GameWorld.K_VOID
			has_obstacles = true
	_build_render_data()


func _build_render_data() -> void:
	var cell := float(Config.CELL)
	for y in Config.ROWS:
		var run_start := -1
		for x in range(Config.COLS + 1):
			var floor_here := x < Config.COLS and is_floor(Vector2i(x, y))
			if floor_here and run_start < 0:
				run_start = x
			elif not floor_here and run_start >= 0:
				floor_rects.append(Rect2(run_start * cell, y * cell, (x - run_start) * cell, cell))
				run_start = -1
		for x in Config.COLS:
			var here := Vector2i(x, y)
			if cells[y * Config.COLS + x] == SOLID:
				solid_cells.append(here)
			if not is_floor(here):
				continue
			# Right edge and bottom edge: interior grid line or outline.
			_edge(Vector2i(x + 1, y), Vector2(x + 1, y) * cell, Vector2(x + 1, y + 1) * cell)
			_edge(Vector2i(x, y + 1), Vector2(x, y + 1) * cell, Vector2(x + 1, y + 1) * cell)
			if not is_floor(Vector2i(x - 1, y)):
				_border(Vector2i(x - 1, y), Vector2(x, y) * cell, Vector2(x, y + 1) * cell)
			if not is_floor(Vector2i(x, y - 1)):
				_border(Vector2i(x, y - 1), Vector2(x, y) * cell, Vector2(x + 1, y) * cell)


func _edge(neighbour: Vector2i, from: Vector2, to: Vector2) -> void:
	if is_floor(neighbour):
		grid_lines.append(from)
		grid_lines.append(to)
	else:
		_border(neighbour, from, to)


## One edge of the arena shape. `beyond` is the non-floor cell on the other side (an obstacle block or empty space).
func _border(beyond: Vector2i, from: Vector2, to: Vector2) -> void:
	border_lines.append(from)
	border_lines.append(to)
	var target := solid_border_lines if Config.in_bounds(beyond) and cells[Config.cell_index(beyond)] == SOLID else outer_border_lines
	target.append(from)
	target.append(to)
