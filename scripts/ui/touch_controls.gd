class_name TouchControls
extends Control
## Draws the ability slots, special button and optional D-pad. Hit-testing is
## done by InputController so that multiple fingers work at once.
##
## Layout: with swipe controls the three buttons sit in one centred row. With the on-screen arrows the D-pad is centred
## at the bottom, with the ability buttons on its left and right, so both thumbs reach everything.

const MARGIN := 24.0
const SWIPE_SLOT := 140.0
const SWIPE_SPECIAL := 112.0
const PAD_SLOT := 124.0
const PAD_SPECIAL := 100.0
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
var show_dpad := false:
	set(v):
		show_dpad = v
		_layout()

## Where the controls start (top edge, in this control's coordinates): the game puts it just under the arena, so the
## controls always sit right next to the arena border. -1 means "bottom of the screen".
var top_y := -1.0
var _slot := SWIPE_SLOT
var _special := SWIPE_SPECIAL
var _slot_centers: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _special_center := Vector2.ZERO
var _dpad_center := Vector2.ZERO
var _pressed: Dictionary = {}
var _time := 0.0
var _trail: Array[Dictionary] = []
var _gain: Array[float] = [0.0, 0.0]
var _use_fx: Array[float] = [0.0, 0.0]
var _use_color: Array[Color] = [Color.WHITE, Color.WHITE]
var _last_slots: Array[StringName] = [&"", &""]
var chips: EffectChips
const KEY_HINTS: Array[String] = ["SPACE", "E"]


func _ready() -> void:
	add_to_group(SafeArea.GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chips = EffectChips.new()
	chips.world = world
	add_child(chips)
	resized.connect(_layout)
	Ads.banner_layout_changed.connect(_layout)
	_layout()


static func key_size() -> float:
	return BASE_KEY * DS.touch_scale()


static func key_step() -> float:
	return BASE_KEY_STEP * DS.touch_scale()


static func dpad_radius() -> float:
	return key_step() + key_size() * 0.5


## Height of the whole control block: the chips row, then the D-pad or the button row.
func block_height() -> float:
	return CHIPS_ROW + (dpad_radius() * 2.0 if show_dpad else 44.0 + SWIPE_SLOT)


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
	if full_width <= 0.0:
		return
	var w := minf(full_width, SafeArea.MAX_CONTENT_WIDTH)
	var x0 := (full_width - w) * 0.5
	var top := controls_top()
	if chips != null:
		chips.size = Vector2(minf(w - 2.0 * MARGIN, 520.0), 46.0)
		chips.position = Vector2(x0 + (w - chips.size.x) * 0.5, top)
	if show_dpad:
		_dpad_center = Vector2(x0 + w * 0.5, top + CHIPS_ROW + dpad_radius())
		# the ability buttons live between the screen edge (keeping out of Android's 24 dp back-gesture strip) and the D-pad
		var edge := 24.0 * DS.TOUCH_MIN / 48.0 + 4.0
		var room := w * 0.5 - dpad_radius() - 8.0 - edge
		_slot = clampf(PAD_SLOT * maxf(1.0, DS.touch_scale() * 0.95), DS.TOUCH_MIN, maxf(DS.TOUCH_MIN, room))
		_special = clampf(PAD_SPECIAL * maxf(1.0, DS.touch_scale() * 0.95), DS.TOUCH_MIN, maxf(DS.TOUCH_MIN, room))
		var left_x := x0 + edge + room * 0.5
		var right_x := x0 + w - edge - room * 0.5
		_slot_centers[0] = Vector2(left_x, _dpad_center.y - 34.0)
		_slot_centers[1] = Vector2(right_x, _dpad_center.y - 34.0)
		_special_center = Vector2(right_x, _dpad_center.y + 88.0)
	else:
		_slot = SWIPE_SLOT
		_special = SWIPE_SPECIAL
		var y := top + CHIPS_ROW + 44.0 + _slot * 0.5
		var gap := 16.0
		var total := _special + gap + _slot + gap + _slot
		var start := x0 + (w - total) * 0.5
		_special_center = Vector2(start + _special * 0.5, y)
		_slot_centers[0] = Vector2(start + _special + gap + _slot * 0.5, y)
		_slot_centers[1] = _slot_centers[0] + Vector2(_slot + gap, 0)
	queue_redraw()


## Detects power-ups arriving in / leaving a slot to trigger the pop and burst animations.
func _track_slot_changes(delta: float) -> void:
	for i in 2:
		_gain[i] = maxf(0.0, _gain[i] - delta)
		_use_fx[i] = maxf(0.0, _use_fx[i] - delta)
		if world == null:
			continue
		var now: StringName = world.abilities.slots[i]
		if now != _last_slots[i]:
			if now != &"":
				_gain[i] = 0.35
			elif _last_slots[i] != &"":
				_use_fx[i] = 0.4
				_use_color[i] = GameData.color_of(GameData.by_id("powerups", _last_slots[i]), "color")
			_last_slots[i] = now


func press_feedback(key: String) -> void:
	_pressed[key] = 0.15


func hit_test(viewport_pos: Vector2) -> Dictionary:
	var pos := get_global_transform_with_canvas().affine_inverse() * viewport_pos
	if world != null and bool(world.mode.get("powerups", false)):
		for i in 2:
			if Rect2(_slot_centers[i] - Vector2.ONE * _slot * 0.5, Vector2.ONE * _slot).grow(8.0).has_point(pos):
				return {"type": "slot", "index": i}
	if world != null and not world.abilities.special.is_empty():
		if pos.distance_to(_special_center) <= _special * 0.5 + 16.0:
			return {"type": "special"}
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
	_track_slot_changes(delta)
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
	if bool(world.mode.get("powerups", false)):
		for i in 2:
			_draw_slot(i)
	if not world.abilities.special.is_empty():
		_draw_special()
	if show_dpad:
		_draw_dpad()
	_draw_trail()


## A pill with dark text on cream: used for the power-up names, so they read on any background.
func _label_pill(center: Vector2, text: String, font_size: int = 18) -> void:
	var font := DS.display_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 26.0
	var rect := Rect2(center - Vector2(width * 0.5, 16.0), Vector2(width, 32.0))
	draw_style_box(Skins.box(DS.BORDER, Skins.Kind.PILL, 16), rect)
	draw_string(font, Vector2(rect.position.x + 13.0, rect.position.y + 22.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DS.TEXT_DARK)


func _draw_slot(index: int) -> void:
	var center := _slot_centers[index]
	var id: StringName = world.abilities.slots[index]
	var pressed := _pressed.has("slot%d" % index)
	var gain: float = _gain[index]
	var burst: float = _use_fx[index]
	var radius := _slot * 0.43 * (1.0 + 0.22 * sin(gain / 0.35 * PI)) * (0.94 if pressed else 1.0)
	draw_circle(center + Vector2(0, 4), radius + 4.0, Color(0, 0, 0, 0.18))
	if id == &"":
		draw_circle(center, radius + 3.0, Color(1, 1, 1, 0.9))
		draw_circle(center, radius, Color(1.0, 0.97, 0.88, 0.62))
		_draw_dashed_ring(center, radius - 5.0, Color(DS.BORDER_DARK, 0.7))
		var font := DS.display_font()
		var label_width := font.get_string_size("Eat dots", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(font, center + Vector2(-label_width * 0.5, 7.0), "Eat dots", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, DS.TEXT_DARK)
	else:
		var def := GameData.by_id("powerups", id)
		var color := GameData.color_of(def, "color")
		var pulse := 0.5 + 0.5 * sin(_time * 4.0 + index)
		draw_circle(center, radius + 12.0 + pulse * 3.0, Color(color, 0.22))
		draw_circle(center, radius + 4.0, INK)
		draw_circle(center, radius, color.darkened(0.05))
		draw_circle(center, radius - 8.0, Color("#fff6dc") if not pressed else Color("#ffe9b8"))
		draw_circle(center + Vector2(-radius * 0.36, -radius * 0.42), radius * 0.16, Color(1, 1, 1, 0.9))
		Icons.draw_powerup(self, id, center + Vector2(0, 1.0), _slot * 0.46, color.darkened(0.5))
		_label_pill(center + Vector2(0, -radius - 22.0), str(def.get("name", "")))
	if burst > 0.0:
		var t := 1.0 - burst / 0.4
		draw_arc(center, radius + 60.0 * t, 0.0, TAU, 40, Color(_use_color[index], 0.8 * (1.0 - t)), 6.0 * (1.0 - t) + 1.0, true)
	if OS.has_feature("pc"):
		draw_string(DS.display_font(), center + Vector2(-radius, radius + 18.0), KEY_HINTS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DS.TEXT_DARK)


func _draw_dashed_ring(center: Vector2, radius: float, color: Color) -> void:
	for i in 14:
		var start := i * TAU / 14.0 + _time * 0.2
		draw_arc(center, radius, start, start + TAU / 14.0 * 0.55, 6, color, 3.5, true)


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
		draw_circle(center, radius + 10.0 + 3.0 * sin(_time * 5.0), Color(snake_color, 0.25))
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
