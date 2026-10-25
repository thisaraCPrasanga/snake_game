class_name SkillBar
extends Control
## The skill inventory bar above the controls: one tile for every kind of skill the player holds (a duplicate is not a
## second tile but a "x2" badge), scrolling sideways when there are more tiles than fit. It only DRAWS and scrolls: the
## touches are routed by InputController (a touch that starts on the bar is a tap or a scroll, never a snake move).
##
## The data lives in AbilityManager (stack_ids / counts); the bar reads it every frame, so it can never disagree with it.

const PAD := 8.0
const GAP := 10.0
## Space kept clear at both ends of the track so tiles never touch the rounded edge of the capsule.
const SIDE := 12.0
const TAP_SLOP := 14.0

var world: GameWorld:
	set(value):
		world = value
		_reset_cache()
var tile := 96.0
var _track: Control
var _scroll := 0.0
var _scroll_target := 0.0
var _drawn_x: Dictionary = {}
var _pop: Dictionary = {}
var _used: Dictionary = {}
var _bump: Dictionary = {}
var _pressed: Dictionary = {}
var _ghosts: Array[Dictionary] = []
var _last_counts: Dictionary = {}
var _defs: Dictionary = {}
var _time := 0.0
static var _glass: StyleBoxFlat


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_track = Track.new(self)
	add_child(_track)


func _ready() -> void:
	resized.connect(_on_resized)
	_on_resized()


static func _style() -> StyleBoxFlat:
	if _glass == null:
		_glass = StyleBoxFlat.new()
		_glass.bg_color = Color(1, 1, 1, 0.5)
		_glass.set_corner_radius_all(30)
		_glass.border_color = Color(1, 1, 1, 0.9)
		_glass.set_border_width_all(2)
		_glass.shadow_color = Color(0.05, 0.1, 0.3, 0.16)
		_glass.shadow_size = 6
		_glass.shadow_offset = Vector2(0, 3)
	return _glass


## Puts the bar at `rect` (the parent's coordinates).
func set_rect(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	tile = clampf(rect.size.y - 2.0 * PAD, 60.0, 140.0)
	_on_resized()


func _on_resized() -> void:
	_track.position = Vector2(SIDE, 0.0)
	_track.size = Vector2(maxf(0.0, size.x - 2.0 * SIDE), size.y)
	_scroll_target = clampf(_scroll_target, 0.0, max_scroll())
	_scroll = clampf(_scroll, 0.0, max_scroll())


func _reset_cache() -> void:
	_drawn_x.clear()
	_pop.clear()
	_used.clear()
	_bump.clear()
	_ghosts.clear()
	_last_counts.clear()
	_scroll = 0.0
	_scroll_target = 0.0


# --- scrolling and hit-testing ------------------------------------------------------------------------------------

func pitch() -> float:
	return tile + GAP


func kinds() -> int:
	return world.abilities.kinds() if world != null else 0


func content_width() -> float:
	var n := kinds()
	return n * tile + maxi(0, n - 1) * GAP


func view_width() -> float:
	return _track.size.x


func max_scroll() -> float:
	return maxf(0.0, content_width() - view_width())


## True when every tile is visible without scrolling (then a tap acts at once; otherwise it waits for the finger to lift
## so a scroll is never mistaken for a tap).
func fits() -> bool:
	return max_scroll() <= 0.5


func scroll_by(delta: float) -> void:
	_scroll = clampf(_scroll + delta, 0.0, max_scroll())
	_scroll_target = _scroll


func scroll_position() -> float:
	return _scroll


func _local(viewport_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * viewport_pos


func contains(viewport_pos: Vector2) -> bool:
	return visible and Rect2(Vector2.ZERO, size).grow(6.0).has_point(_local(viewport_pos))


## Index of the tile under the finger (counting the gap after a tile as part of it), -1 for empty space.
func index_at(viewport_pos: Vector2) -> int:
	var local := _local(viewport_pos)
	var x := local.x - SIDE + _scroll
	if x < 0.0 or local.x > size.x - SIDE + 6.0:
		return -1
	var index := int(floor(x / pitch()))
	return index if index >= 0 and index < kinds() else -1


## True while the quiet "pick up power-ups" hint is what the bar shows.
func is_empty_state() -> bool:
	return world != null and world.abilities.kinds() == 0 and _ghosts.is_empty()


func skill_at(index: int) -> StringName:
	if world == null or index < 0 or index >= world.abilities.stack_ids.size():
		return &""
	return world.abilities.stack_ids[index]


func press(id: StringName) -> void:
	_pressed[id] = 0.14


## Scrolls so that the tile of `id` is fully visible.
func reveal(id: StringName) -> void:
	if world == null:
		return
	var index := world.abilities.stack_ids.find(id)
	if index < 0:
		return
	var left := index * pitch()
	var right := left + tile
	if left < _scroll_target:
		_scroll_target = maxf(0.0, left - 4.0)
	elif right > _scroll_target + view_width():
		_scroll_target = minf(max_scroll(), right - view_width() + 4.0)


# --- per-frame bookkeeping ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible or world == null:
		return
	_time += delta
	_sync()
	_scroll = move_toward(_scroll, _scroll_target, maxf(900.0 * delta, absf(_scroll_target - _scroll) * 10.0 * delta))
	for table: Dictionary in [_pop, _used, _bump, _pressed]:
		for id: StringName in table.keys():
			table[id] -= delta
			if table[id] <= 0.0:
				table.erase(id)
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i]["t"] -= delta
		if _ghosts[i]["t"] <= 0.0:
			_ghosts.remove_at(i)
	queue_redraw()
	_track.queue_redraw()


## Notices skills arriving, growing, being used and running out, to start the matching animation.
func _sync() -> void:
	var abilities := world.abilities
	for id in abilities.stack_ids:
		var count := abilities.count_of(id)
		var before := int(_last_counts.get(id, 0))
		if before == 0:
			_pop[id] = 0.45
			_drawn_x[id] = _target_x(abilities.stack_ids.find(id))
			reveal(id)
		elif count > before:
			_pop[id] = 0.4
			_bump[id] = 0.3
			reveal(id)
		elif count < before:
			_used[id] = 0.45
			_bump[id] = 0.3
	for id: StringName in _last_counts.keys():
		if not abilities.counts.has(id):
			_ghosts.append({"id": id, "x": float(_drawn_x.get(id, 0.0)), "t": 0.3})
			_drawn_x.erase(id)
	_last_counts = abilities.counts.duplicate()
	_scroll_target = clampf(_scroll_target, 0.0, max_scroll())


func _target_x(index: int) -> float:
	return index * pitch()


func _def(id: StringName) -> Dictionary:
	if not _defs.has(id):
		var def := GameData.by_id("powerups", id)
		_defs[id] = {"name": str(def.get("name", String(id))), "color": GameData.color_of(def, "color")}
	return _defs[id]


# --- drawing ---------------------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_style_box(_style(), Rect2(Vector2.ZERO, size))
	if world == null:
		return
	if is_empty_state():
		_draw_empty()
	elif not fits():
		_draw_edge_arrows()


func _draw_empty() -> void:
	var font := DS.body_font()
	var text := "Pick up power-ups to use them here"
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var mid := size * 0.5
	UIIcons.draw(self, &"bolt", Vector2(mid.x - width * 0.5 - 18.0, mid.y), 26.0, Color(DS.TEXT_DARK, 0.55))
	draw_string(font, Vector2(mid.x - width * 0.5 + 6.0, mid.y + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(DS.TEXT_DARK, 0.7))


## Small arrows at the ends tell the player there is more to scroll to.
func _draw_edge_arrows() -> void:
	var color := Color(DS.TEXT_DARK, 0.75)
	var mid := size.y * 0.5
	if _scroll > 1.0:
		draw_colored_polygon(PackedVector2Array([Vector2(8, mid), Vector2(16, mid - 8), Vector2(16, mid + 8)]), color)
	if _scroll < max_scroll() - 1.0:
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 8, mid), Vector2(size.x - 16, mid - 8), Vector2(size.x - 16, mid + 8)]), color)


## Called by the clipped track: draws every tile (and the fading ones that were just used up).
func draw_tiles(canvas: CanvasItem) -> void:
	if world == null:
		return
	var abilities := world.abilities
	var y := PAD
	for ghost in _ghosts:
		var fade: float = float(ghost["t"]) / 0.3
		_draw_tile(canvas, ghost["id"], Vector2(float(ghost["x"]) - _scroll, y), 0, 0.9 + 0.1 * fade, fade)
	for i in abilities.stack_ids.size():
		var id := abilities.stack_ids[i]
		var target := _target_x(i)
		var current: float = lerpf(float(_drawn_x.get(id, target)), target, 0.25)
		_drawn_x[id] = current
		_draw_tile(canvas, id, Vector2(current - _scroll, y), abilities.count_of(id), 1.0, 1.0)


func _draw_tile(canvas: CanvasItem, id: StringName, top_left: Vector2, count: int, base_scale: float, alpha: float) -> void:
	if top_left.x > _track.size.x or top_left.x + tile < 0.0:
		return
	var info := _def(id)
	var color: Color = info["color"]
	var pop: float = float(_pop.get(id, 0.0))
	var pressed := _pressed.has(id)
	var grow := base_scale * (1.0 + 0.2 * sin(pop / 0.4 * PI)) * (0.93 if pressed else 1.0)
	var center := top_left + Vector2(tile, tile) * 0.5
	var half := Vector2(tile, tile) * 0.5 * grow
	var rect := Rect2(center - half, half * 2.0)
	canvas.draw_colored_polygon(IconBadge.rounded_points(Rect2(rect.position + Vector2(0, 4), rect.size).grow(3.0), 24.0), Color(0, 0, 0, 0.16 * alpha))
	canvas.draw_colored_polygon(IconBadge.rounded_points(rect.grow(3.0), 24.0), Color(0.03, 0.1, 0.2, 0.85 * alpha))
	canvas.draw_colored_polygon(IconBadge.rounded_points(rect, 21.0), Color(color, alpha))
	canvas.draw_colored_polygon(IconBadge.rounded_points(rect.grow(-5.0), 17.0), Color("#ffe9b8" if pressed else "#fff6dc", alpha))
	canvas.draw_colored_polygon(IconBadge.rounded_points(Rect2(rect.position + Vector2(10, 9), Vector2(rect.size.x * 0.38, 7.0)), 3.5), Color(1, 1, 1, 0.8 * alpha))
	Icons.draw_powerup(canvas, id, center + Vector2(0, -8.0 * grow), tile * 0.42 * grow, Color(color.darkened(0.5), alpha))
	var font := DS.display_font()
	var label: String = info["name"]
	var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	canvas.draw_string(font, Vector2(center.x - label_width * 0.5, rect.end.y - 11.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(DS.TEXT_DARK, alpha))
	# the glow ring when a skill was just used
	var used: float = float(_used.get(id, 0.0))
	if used > 0.0:
		var t := 1.0 - used / 0.45
		canvas.draw_arc(center, tile * 0.5 + 30.0 * t, 0.0, TAU, 36, Color(color, 0.85 * (1.0 - t)), 6.0 * (1.0 - t) + 1.0, true)
	# sparkles when a skill was just collected
	if pop > 0.0:
		var spread := 1.0 - pop / 0.45
		for k in 4:
			var spot := center + Vector2.from_angle(k * TAU / 4.0 + 0.6) * (tile * 0.45 + 16.0 * spread)
			Gfx.sparkle(canvas, spot, 6.0 * (1.0 - spread * 0.6), Color(1, 1, 1, 0.95 * (1.0 - spread)), _time * 2.0)
	if count > 1:
		_draw_badge(canvas, rect, count, float(_bump.get(id, 0.0)))


## The "x2" quantity badge on the tile's top-right corner.
func _draw_badge(canvas: CanvasItem, rect: Rect2, count: int, bump: float) -> void:
	var text := "×%d" % count
	var font := DS.display_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18.0
	var scale_now := 1.0 + 0.35 * sin(bump / 0.3 * PI)
	var badge := Rect2(Vector2(rect.end.x - width * 0.72, rect.position.y - 7.0), Vector2(width, 30.0))
	var anchor := badge.get_center()
	badge = Rect2(anchor - badge.size * 0.5 * scale_now, badge.size * scale_now)
	canvas.draw_colored_polygon(IconBadge.rounded_points(badge.grow(2.5), 15.0), Color(1, 1, 1, 0.95))
	canvas.draw_colored_polygon(IconBadge.rounded_points(badge, 13.0), Color("#3a2a5a"))
	canvas.draw_string(font, Vector2(badge.position.x + 9.0 * scale_now, badge.position.y + badge.size.y * 0.5 + 7.0 * scale_now), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * scale_now), Color.WHITE)


## The clipped area the tiles scroll inside.
class Track extends Control:
	var bar: SkillBar

	func _init(owner_bar: SkillBar) -> void:
		bar = owner_bar
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		bar.draw_tiles(self)
