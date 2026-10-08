class_name TouchControls
extends Control
## Draws the ability slots, special button and optional D-pad. Hit-testing is
## done by InputController so that multiple fingers work at once.

const SLOT := 116.0
const SPECIAL := 92.0
const MARGIN := 24.0
const DPAD_RADIUS := 105.0

var world: GameWorld:
	set(w):
		world = w
		if chips != null:
			chips.world = w
var show_dpad := false:
	set(v):
		show_dpad = v
		_layout()

var _slot_centers: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _special_center := Vector2.ZERO
var _dpad_center := Vector2.ZERO
var _pressed: Dictionary = {}
var _font: Font = DS.display_font()
var _slot_style := UIKit.style(Color(0.04, 0.05, 0.14, 0.85), Config.DIM, 20, 3, false)
var _time := 0.0
var _trail: Array[Dictionary] = []
var _gain: Array[float] = [0.0, 0.0]
var _use_fx: Array[float] = [0.0, 0.0]
var _use_color: Array[Color] = [Color.WHITE, Color.WHITE]
var _last_slots: Array[StringName] = [&"", &""]
var chips: EffectChips
const KEY_HINTS: Array[String] = ["SPACE", "E"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chips = EffectChips.new()
	chips.world = world
	add_child(chips)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var full_width := size.x
	if full_width <= 0.0:
		return
	var inset := SafeArea.insets(self)
	var w := minf(full_width, SafeArea.MAX_CONTENT_WIDTH)
	var x0 := (full_width - w) * 0.5
	var h := size.y - inset.w
	var y := h - MARGIN - SLOT * 0.5
	if show_dpad:
		_slot_centers[1] = Vector2(w - MARGIN - SLOT * 0.5, y)
		_slot_centers[0] = _slot_centers[1] - Vector2(SLOT + 14.0, 0)
		_special_center = _slot_centers[0] - Vector2(SLOT * 0.5 + 14.0 + SPECIAL * 0.5, 0)
		_dpad_center = Vector2(MARGIN + DPAD_RADIUS, h - MARGIN - DPAD_RADIUS)
		_slot_centers[0].x += x0
		_slot_centers[1].x += x0
		_special_center.x += x0
		_dpad_center.x += x0
	else:
		var total := SPECIAL + 14.0 + SLOT + 14.0 + SLOT
		var start := (w - total) * 0.5
		_special_center = Vector2(start + SPECIAL * 0.5, y)
		_slot_centers[0] = Vector2(start + SPECIAL + 14.0 + SLOT * 0.5, y)
		_slot_centers[1] = _slot_centers[0] + Vector2(SLOT + 14.0, 0)
		_slot_centers[0].x += x0
		_slot_centers[1].x += x0
		_special_center.x += x0
	if chips != null:
		var chip_x := 250.0 if show_dpad else MARGIN
		chips.position = Vector2(x0 + chip_x, y - SLOT * 0.5 - 46.0)
		chips.size = Vector2(w - chip_x - MARGIN, 34.0)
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
	for i in 2:
		if Rect2(_slot_centers[i] - Vector2.ONE * SLOT * 0.5, Vector2.ONE * SLOT).grow(8.0).has_point(pos):
			return {"type": "slot", "index": i}
	if world != null and not world.abilities.special.is_empty():
		if pos.distance_to(_special_center) <= SPECIAL * 0.5 + 16.0:
			return {"type": "special"}
	if show_dpad:
		var offset := pos - _dpad_center
		if offset.length() <= DPAD_RADIUS + 20.0:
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
	for i in 2:
		_draw_slot(i)
	if not world.abilities.special.is_empty():
		_draw_special()
	if show_dpad:
		_draw_dpad()
	_draw_trail()


func _draw_slot(index: int) -> void:
	var center := _slot_centers[index] + Vector2(0, -8)
	var id: StringName = world.abilities.slots[index]
	var pressed := _pressed.has("slot%d" % index)
	var gain: float = _gain[index]
	var burst: float = _use_fx[index]
	var radius := 50.0 * (1.0 + 0.22 * sin(gain / 0.35 * PI)) * (0.94 if pressed else 1.0)
	if id == &"":
		_draw_dashed_ring(center, radius, Color(DS.MUTED, 0.5))
		draw_string(DS.display_font(), center + Vector2(-50, 6), "EMPTY", HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color(DS.MUTED, 0.65))
	else:
		var def := GameData.by_id("powerups", id)
		var color := GameData.color_of(def, "color")
		var pulse := 0.5 + 0.5 * sin(_time * 4.0 + index)
		draw_circle(center, radius + 14.0, Color(color, 0.07 + 0.05 * pulse))
		draw_circle(center, radius + 6.0, Color(color, 0.12))
		draw_circle(center, radius, Color(0.03, 0.04, 0.12, 0.92))
		draw_circle(center, radius - 5.0, Color(color, 0.30 if pressed else 0.16))
		draw_arc(center, radius, 0.0, TAU, 40, color, 4.5, true)
		Icons.draw_powerup(self, id, center + Vector2(0, -2), 52.0, color)
		draw_string(DS.display_font(), center + Vector2(-60, radius + 24.0), str(def.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, DS.TEXT)
	if burst > 0.0:
		var t := 1.0 - burst / 0.4
		draw_arc(center, 50.0 + 60.0 * t, 0.0, TAU, 40, Color(_use_color[index], 0.8 * (1.0 - t)), 6.0 * (1.0 - t) + 1.0, true)
	draw_string(DS.display_font(), center + Vector2(-radius, -radius + 4.0), KEY_HINTS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(DS.TEXT, 0.5))


func _draw_dashed_ring(center: Vector2, radius: float, color: Color) -> void:
	for i in 14:
		var start := i * TAU / 14.0 + _time * 0.2
		draw_arc(center, radius, start, start + TAU / 14.0 * 0.55, 6, color, 3.0, true)


func _draw_special() -> void:
	var fraction := world.abilities.special_fraction()
	var ready := fraction >= 1.0
	var snake_color := GameData.color_of(world.snake_def, "color")
	var center := _special_center + Vector2(0, -4)
	var radius := SPECIAL * 0.5
	var pressed := _pressed.has("special")
	if ready:
		draw_circle(center, radius + 10.0, Color(snake_color, 0.10 + 0.07 * (0.5 + 0.5 * sin(_time * 5.0))))
	draw_circle(center, radius, Color(0.03, 0.04, 0.12, 0.92))
	draw_circle(center, radius - 4.0, Color(snake_color, 0.28 if pressed else 0.12))
	draw_arc(center, radius - 2.0, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 5.0, true)
	draw_arc(center, radius - 2.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 40, snake_color if ready else Color(snake_color, 0.6), 5.0, true)
	var label := str(world.abilities.special.get("label", "SPECIAL"))
	draw_string(DS.display_font(), center + Vector2(-40, 7), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, DS.TEXT if ready else Color(DS.TEXT, 0.5))
	draw_string(DS.display_font(), center + Vector2(-40, 30), "Q", HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(DS.TEXT, 0.4))


func _draw_dpad() -> void:
	var c := _dpad_center
	var arm := DPAD_RADIUS
	draw_circle(c, arm, Color(0.04, 0.05, 0.14, 0.45))
	draw_arc(c, arm, 0.0, TAU, 48, Color(Config.CYAN, 0.35), 3.0, true)
	for dir in Config.DIRS:
		var d := Vector2(dir)
		var tip := c + d * (arm - 18.0)
		var base := c + d * 34.0
		var side := d.orthogonal() * 30.0
		var lit := _pressed.has("dir%d_%d" % [dir.x, dir.y])
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(Color.WHITE if lit else Config.CYAN, 0.95 if lit else 0.65))


func _draw_trail() -> void:
	for i in range(1, _trail.size()):
		var fade := 1.0 - float(_trail[i]["age"]) / 0.28
		var from: Vector2 = _trail[i - 1]["pos"]
		var to: Vector2 = _trail[i]["pos"]
		draw_line(from, to, Color(Config.CYAN, 0.18 * fade), 16.0)
		draw_line(from, to, Color(1, 1, 1, 0.55 * fade), 5.0, true)
