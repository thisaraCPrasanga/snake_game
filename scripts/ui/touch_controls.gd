class_name TouchControls
extends Control
## The controls block under the arena: the power-up time chips, the skill inventory bar (with the snake's special button
## at its right end) and, with the on-screen arrows, the D-pad underneath. Hit-testing is done by InputController so that
## multiple fingers work at once.
##
## Layout, top to bottom: chips row, skill bar row, then (arrows mode only) the D-pad centred. The bar is in the same
## place in both control modes, so the screen looks the same whichever way the player steers.

const MARGIN := 24.0
const SPECIAL_MIN := 96.0
## Gap between the skill bar and the D-pad: wide enough that a thumb moving to an arrow can not hit a skill by accident.
const BAR_GAP := 16.0
## Four soft rounded keys (up, left, right, down). key_size() is a key's size, key_step() how far its centre is from the
## middle; both grow on screens where 96 units would be less than 48 dp (see DS.touch_scale)..
const BASE_KEY := 104.0
## Height of the row for the power-up time chips (they sit between the arena and the controls).
const CHIPS_ROW := 54.0
const BASE_KEY_STEP := 94.0
const INK := Color(0.03, 0.1, 0.2, 0.85)

var world: GameWorld:
	set(w):
		world = w
		if chips != null:
			chips.world = w
		if bar != null:
			bar.world = w
		_layout()
var show_dpad := false:
	set(v):
		show_dpad = v
		_layout()

## Where the controls start (top edge, in this control's coordinates): the game puts it just under the arena, so the
## controls always sit right next to the arena border. -1 means "bottom of the screen".
var top_y := -1.0
var _special := SPECIAL_MIN
var _special_center := Vector2.ZERO
var _dpad_center := Vector2.ZERO
var _pressed: Dictionary = {}
var _time := 0.0
var _trail: Array[Dictionary] = []
var chips: EffectChips
var bar: SkillBar


func _ready() -> void:
	add_to_group(SafeArea.GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chips = EffectChips.new()
	chips.world = world
	add_child(chips)
	bar = SkillBar.new()
	bar.world = world
	add_child(bar)
	resized.connect(_layout)
	Ads.banner_layout_changed.connect(_layout)
	_layout()


## 1.0 normally. On a screen too short for the arena at its smallest size plus the controls, the game lowers it so the
## controls shrink a little instead of covering the arena (never below 44 dp, see lowest_compaction()).
static var compaction := 1.0


static func key_size() -> float:
	return BASE_KEY * DS.touch_scale() * compaction


static func key_step() -> float:
	return BASE_KEY_STEP * DS.touch_scale() * compaction


## The smallest factor that keeps every control at 44 dp or more.
static func lowest_compaction() -> float:
	return minf(1.0, maxf(44.6 * DS.units_per_dp_now / maxf(DS.TOUCH_MIN, 96.0), 0.6))


static func dpad_radius() -> float:
	return key_step() + key_size() * 0.5


## True when the skill bar is part of this run (modes without power-ups have none).
func has_bar() -> bool:
	return world != null and bool(world.mode.get("powerups", false))


func has_special() -> bool:
	return world != null and not world.abilities.special.is_empty()


## Height of the skill row: a full-size touch tile plus the bar's padding.
static func bar_height() -> float:
	return maxf(DS.TOUCH_MIN, 96.0) * compaction + 2.0 * SkillBar.PAD


func _row_used() -> bool:
	return has_bar() or has_special()


## Height of the whole control block: the chips row, the skill row and the D-pad (arrows mode).
func block_height() -> float:
	var height := CHIPS_ROW
	if _row_used():
		height += bar_height()
	if show_dpad:
		height += (BAR_GAP if _row_used() else 0.0) + dpad_radius() * 2.0
	return height


## Space at the bottom for a banner ad: 0 on screens without a banner, which now includes the game screen. If a banner is
## ever shown here again, a gap is added above it: an ad must never sit right next
## to a game control, or players tap it by accident.
func banner_room() -> float:
	var banner := Ads.banner_space(self)
	return banner + 32.0 if banner > 0.0 else 0.0


## The lowest y the control block may reach (above the banner and the screen's bottom bar).
func bottom_limit() -> float:
	return size.y - SafeArea.bottom(self) - banner_room() - MARGIN


## Top edge of the control block now.
func controls_top() -> float:
	return top_y if top_y >= 0.0 else bottom_limit() - block_height()


## Places the block just under the arena, but never lower than the screen allows.
func place_below(arena_bottom: float) -> void:
	var wanted := arena_bottom + 10.0
	var limit := bottom_limit() - block_height()
	top_y = minf(wanted, limit) if limit > 0.0 else wanted
	_layout()


func on_safe_area_changed() -> void:
	_layout()


func _layout() -> void:
	var full_width := size.x
	if full_width <= 0.0 or chips == null or bar == null:
		return
	var w := minf(full_width, SafeArea.MAX_CONTENT_WIDTH)
	var x0 := (full_width - w) * 0.5
	var top := controls_top()
	chips.size = Vector2(minf(w - 2.0 * MARGIN, 520.0), 46.0)
	chips.position = Vector2(x0 + (w - chips.size.x) * 0.5, top)
	var row_top := top + CHIPS_ROW
	var row_height := bar_height()
	# Keep out of Android's back-gesture strip along both screen edges (24 dp each).
	var edge := 24.0 * DS.TOUCH_MIN / 48.0 + 4.0
	var left := x0 + edge
	var right := x0 + w - edge
	if has_special():
		_special = maxf(SPECIAL_MIN * compaction, row_height - 8.0)
		_special_center = Vector2(right - _special * 0.5, row_top + row_height * 0.5)
		right -= _special + 12.0
	bar.visible = has_bar()
	if has_bar():
		bar.set_rect(Rect2(left, row_top, maxf(0.0, right - left), row_height))
	if show_dpad:
		var pad_top := row_top + (row_height + BAR_GAP if _row_used() else 0.0)
		_dpad_center = Vector2(x0 + w * 0.5, pad_top + dpad_radius())
	queue_redraw()


func press_feedback(key: String) -> void:
	_pressed[key] = 0.15


func hit_test(viewport_pos: Vector2) -> Dictionary:
	var pos := get_global_transform_with_canvas().affine_inverse() * viewport_pos
	if has_special():
		if pos.distance_to(_special_center) <= _special * 0.5 + 12.0:
			return {"type": "special"}
	if has_bar() and bar.contains(viewport_pos):
		var index := bar.index_at(viewport_pos)
		return {"type": "bar", "item": index, "id": bar.skill_at(index)}
	if show_dpad:
		var offset := pos - _dpad_center
		if offset.length() <= dpad_radius() + 20.0:
			var dir := Vector2i.ZERO
			if offset.length() > 18.0:
				if absf(offset.x) > absf(offset.y):
					dir = Vector2i.RIGHT if offset.x > 0.0 else Vector2i.LEFT
				else:
					dir = Vector2i.DOWN if offset.y > 0.0 else Vector2i.UP
			return {"type": "dpad", "dir": dir}
	return {}


## Fading line that follows the finger so swipes feel acknowledged.
func begin_trail(viewport_pos: Vector2) -> void:
	_trail.clear()
	add_trail_point(viewport_pos)


func add_trail_point(viewport_pos: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_pos
	_trail.append({"pos": local, "age": 0.0})
	if _trail.size() > 24:
		_trail.pop_front()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i]["age"] += delta
		if _trail[i]["age"] > 0.28:
			_trail.remove_at(i)
	for key: String in _pressed.keys():
		_pressed[key] -= delta
		if _pressed[key] <= 0.0:
			_pressed.erase(key)
	if visible:
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	if has_special():
		_draw_special()
	if show_dpad:
		_draw_dpad()
	_draw_trail()


func _draw_special() -> void:
	var fraction := world.abilities.special_fraction()
	var is_ready := fraction >= 1.0
	var snake_color := GameData.color_of(world.snake_def, "color")
	var ring_color := snake_color.darkened(0.25)
	var center := _special_center
	var radius := _special * 0.5
	var pressed := _pressed.has("special")
	draw_circle(center + Vector2(0, 4), radius + 4.0, Color(0, 0, 0, 0.18))
	if is_ready:
		draw_circle(center, radius + 8.0 + 3.0 * sin(_time * 5.0), Color(snake_color, 0.25))
	draw_circle(center, radius + 3.0, INK)
	draw_circle(center, radius, Color("#ffe9b8") if pressed else Color("#fff6dc"))
	# the "charging" ring: a dark track, with a thick coloured arc that fills up
	draw_arc(center, radius - 8.0, 0.0, TAU, 40, Color(0.35, 0.22, 0.1, 0.25), 9.0, true)
	if fraction > 0.01:
		draw_arc(center, radius - 8.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 40, ring_color, 9.0, true)
	var label := str(world.abilities.special.get("label", "SPECIAL"))
	var font := DS.display_font()
	var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(font, center + Vector2(-label_width * 0.5, 7.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, DS.TEXT_DARK if is_ready else DS.MUTED_DARK)


func _draw_dpad() -> void:
	var mint := Color("#7fdcae")
	for dir in Config.DIRS:
		var d := Vector2(dir)
		var lit := _pressed.has("dir%d_%d" % [dir.x, dir.y])
		var size_now := key_size() * (0.94 if lit else 1.0)
		var key_center := _dpad_center + d * key_step()
		var rect := Rect2(key_center - Vector2.ONE * size_now * 0.5, Vector2.ONE * size_now)
		draw_style_box(Skins.box(mint, Skins.Kind.PRESSED if lit else Skins.Kind.BUTTON, 32), rect)
		# a soft white shine on the upper part of the key
		draw_colored_polygon(IconBadge.rounded_points(Rect2(rect.position + Vector2(size_now * 0.16, size_now * 0.1), Vector2(size_now * 0.68, size_now * 0.22)), size_now * 0.09), Color(1, 1, 1, 0.3))
		# the chevron pointing the way
		var tip := key_center + d * size_now * 0.17 - Vector2(0, 3.0)
		var wing := d.orthogonal() * size_now * 0.2
		var back := -d * size_now * 0.17
		draw_polyline(PackedVector2Array([tip + back + wing, tip, tip + back - wing]), Color("#1d3a52") if not lit else Color("#0f2a3f"), 9.0, true)


func _draw_trail() -> void:
	for i in range(1, _trail.size()):
		var fade := 1.0 - float(_trail[i]["age"]) / 0.28
		var from: Vector2 = _trail[i - 1]["pos"]
		var to: Vector2 = _trail[i]["pos"]
		draw_line(from, to, Color(1, 1, 1, 0.22 * fade), 16.0)
		draw_line(from, to, Color(1, 1, 1, 0.8 * fade), 5.0, true)
