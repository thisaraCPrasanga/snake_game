class_name Mascot
extends Control
## Cute coiled snake mascot. Eyes follow the pointer, it blinks, reacts to taps and can show moods.

signal booped
## Emitted instead of drawing a bubble when `external_bubble` is set (small header mascots).
signal said(text: String, seconds: float)

enum Mood { HAPPY, WOW, CHEER, SLEEPY, SAD }

var mood := Mood.HAPPY
var body_a := DS.PRIMARY
var body_b := Color("#2a5bff")
var belly := Color("#e6ffff")
var interactive := true
## Which screen the mascot lives on; picks its lines.
var context: StringName = &"menu"
var external_bubble := false
## Head-and-shoulders only (used where vertical space is tight).
var compact := false

var _time := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _jump := 0.0
var _jump_velocity := 0.0
var _squash := 0.0
var _look := Vector2.ZERO
var _tongue := 0.0
var _next_tongue := 3.0
var _speech := ""
var _speech_time := 0.0
var _speech_total := 2.2
var _mood_reset := 0.0
var _sparkles: Array[Dictionary] = []


func _init(mascot_size: Vector2 = Vector2(260, 190)) -> void:
	custom_minimum_size = mascot_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	use_skin(GameData.by_id("skins", Save.equipped("skin")))


func use_skin(skin: Dictionary) -> void:
	body_a = GameData.color_of(skin, "body_a", DS.PRIMARY)
	body_b = GameData.color_of(skin, "body_b", body_a.darkened(0.4))
	belly = body_a.lerp(Color.WHITE, 0.62)
	queue_redraw()


func set_mood(new_mood: Mood, seconds: float = 0.0) -> void:
	mood = new_mood
	_mood_reset = seconds


func say(text: String, seconds: float = 2.2) -> void:
	if external_bubble:
		said.emit(text, seconds)
		return
	_speech = text
	_speech_time = seconds
	_speech_total = seconds


## Greets with a line that fits the current screen (and the time of day).
func greet() -> void:
	var line := MascotLines.greeting(context)
	set_mood(MascotLines.mood_for(line[0]), 1.6)
	say(line[1], 2.8)
	Audio.play(&"giggle", 1.0, -8.0)


func boop() -> void:
	_jump_velocity = 520.0
	_squash = 1.0
	var line := MascotLines.tap(context)
	set_mood(MascotLines.mood_for(line[0]), 1.6)
	say(line[1], 2.4 if str(line[1]).length() < 24 else 3.0)
	_tongue = 0.35
	for i in 6:
		_sparkles.append({"pos": Vector2(size.x * 0.5 + randf_range(-60, 60), size.y * 0.35 + randf_range(-30, 20)), "age": 0.0, "dir": Vector2.from_angle(randf() * TAU) * randf_range(30, 90)})
	Audio.play(&"boop", randf_range(0.9, 1.25))
	UIKit.vibrate(12)
	booped.emit()


func _gui_input(event: InputEvent) -> void:
	if interactive and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		boop()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_blink = maxf(0.0, _blink - delta)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.14
		_next_blink = randf_range(2.0, 4.5)
	_next_tongue -= delta
	if _next_tongue <= 0.0:
		_tongue = 0.3
		_next_tongue = randf_range(3.5, 7.0)
	_tongue = maxf(0.0, _tongue - delta)
	_speech_time = maxf(0.0, _speech_time - delta)
	if _mood_reset > 0.0:
		_mood_reset -= delta
		if _mood_reset <= 0.0 and mood != Mood.HAPPY:
			mood = Mood.HAPPY
	# Tiny physics for the bounce after a boop.
	_jump_velocity -= 1700.0 * delta
	_jump = maxf(0.0, _jump + _jump_velocity * delta)
	if _jump <= 0.0 and _jump_velocity < 0.0:
		if _jump_velocity < -200.0:
			_squash = minf(1.0, -_jump_velocity / 600.0)
		_jump_velocity = 0.0
	_squash = move_toward(_squash, 0.0, 3.2 * delta)
	var pointer := get_viewport().get_mouse_position()
	var head_global := get_global_transform_with_canvas() * Vector2(size.x * 0.5, size.y * 0.4)
	var direction := pointer - head_global
	var target := direction.limit_length(120.0) / 120.0
	_look = _look.lerp(target, minf(1.0, 10.0 * delta))
	for i in range(_sparkles.size() - 1, -1, -1):
		_sparkles[i]["age"] += delta
		if _sparkles[i]["age"] > 0.7:
			_sparkles.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5
	var base := size.y - 16.0
	var breathe := sin(_time * 2.2) * 2.5
	var squash_x := 1.0 + 0.16 * _squash
	var squash_y := 1.0 - 0.16 * _squash
	var lift := _jump

	# Soft shadow that shrinks while jumping.
	var shadow_scale := 1.0 - minf(0.5, lift / 260.0)
	draw_set_transform(Vector2(cx, base + 6.0), 0.0, Vector2(shadow_scale, 0.22 * shadow_scale))
	draw_circle(Vector2.ZERO, 88.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var origin := Vector2(cx, base - lift)
	var head_height := 62.0 if compact else 108.0
	if not compact:
		_draw_body(origin, breathe, squash_x, squash_y)
	_draw_head(origin + Vector2(-4.0, -head_height * squash_y - breathe * 0.8), squash_x, squash_y)
	for sparkle in _sparkles:
		var t: float = sparkle["age"] / 0.7
		var pos: Vector2 = sparkle["pos"] + sparkle["dir"] * t
		Gfx.star(self, pos, 10.0 * (1.0 - t) + 2.0, 3.0, 4, _time * 3.0, Color(DS.WARNING, 1.0 - t))
	if _speech_time > 0.0:
		_draw_speech(origin + Vector2(-4.0, -head_height))


func _draw_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(rx, ry))
	draw_circle(Vector2.ZERO, 1.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_body(origin: Vector2, breathe: float, sx: float, sy: float) -> void:
	# Two chubby coils in the head colour, a neck, little belly patches and a curled tail tip.
	var wobble := breathe * 0.4
	var low := body_a.lerp(body_b, 0.55)
	var mid := body_a.lerp(body_b, 0.25)
	_draw_ellipse(origin + Vector2(0, -22 * sy), 100 * sx, 32 * sy + wobble, low.darkened(0.12))
	_draw_ellipse(origin + Vector2(0, -28 * sy), 100 * sx, 30 * sy + wobble, low)
	_draw_ellipse(origin + Vector2(-8, -22 * sy), 46 * sx, 12 * sy, belly.lerp(low, 0.35))
	for i in 4:
		draw_circle(origin + Vector2((-66.0 + i * 44.0) * sx, -40 * sy), 7.0, low.darkened(0.2))
	_draw_ellipse(origin + Vector2(14, -54 * sy), 76 * sx, 28 * sy + wobble, mid.darkened(0.1))
	_draw_ellipse(origin + Vector2(14, -60 * sy), 76 * sx, 27 * sy + wobble, mid)
	_draw_ellipse(origin + Vector2(6, -54 * sy), 36 * sx, 10 * sy, belly.lerp(mid, 0.3))
	for i in 3:
		draw_circle(origin + Vector2((-30.0 + i * 38.0) * sx, -74 * sy), 6.0, mid.darkened(0.2))
	_draw_ellipse(origin + Vector2(-4, -84 * sy), 40 * sx, 30 * sy, body_a)
	var tail := origin + Vector2(100 * sx, -24 * sy)
	for i in 5:
		draw_circle(tail + Vector2(i * 7.0, -sin(i * 0.9 + _time * 3.0) * 6.0 - i * 4.0), 13.0 - i * 2.2, low.lerp(body_a, i / 5.0))


func _draw_head(center: Vector2, sx: float, sy: float) -> void:
	var radius := 58.0
	draw_set_transform(center, 0.0, Vector2(sx, sy))
	draw_circle(Vector2(0, 5), radius + 3.0, Color(0, 0, 0, 0.18))
	draw_circle(Vector2.ZERO, radius, body_a)
	# Glossy highlight and lighter forehead.
	draw_circle(Vector2(-18, -26), 26.0, Color(1, 1, 1, 0.18))
	draw_circle(Vector2(-24, -34), 8.0, Color(1, 1, 1, 0.55))
	draw_circle(Vector2(0, 22), 36.0, Color(belly, 0.55))
	_draw_sprout(radius)
	# Blush cheeks.
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(38.0 * side, 14.0), 11.0, Color("#ff8fb8", 0.55))
	for side in [-1.0, 1.0]:
		_draw_eye(Vector2(22.0 * side, -6.0))
	_draw_mouth()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mood == Mood.SLEEPY:
		var z := fposmod(_time, 1.6) / 1.6
		draw_string(DS.display_font(), center + Vector2(54 + z * 16, -40 - z * 36), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 + z * 12), Color(1, 1, 1, 1.0 - z))


## A tiny two-leaf sprout growing from the top of the head.
func _draw_sprout(radius: float) -> void:
	var base := Vector2(0.0, -radius + 4.0)
	var stem_top := base + Vector2(0.0, -17.0)
	draw_line(base, stem_top, Color("#3cae5d"), 4.5, true)
	for side in [-1.0, 1.0]:
		var leaf := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			var along := Vector2(side * 25.0, -12.0) * t
			leaf.append(stem_top + along + Vector2(0.0, -sin(t * PI) * 9.0))
		for i in 9:
			var t := 1.0 - i / 8.0
			var along := Vector2(side * 25.0, -12.0) * t
			leaf.append(stem_top + along + Vector2(0.0, sin(t * PI) * 5.0))
		draw_colored_polygon(leaf, Color("#6be28c") if side < 0.0 else Color("#4fcf74"))


func _draw_eye(pos: Vector2) -> void:
	var dark := Color(0.08, 0.06, 0.16)
	if mood == Mood.CHEER:
		draw_arc(pos + Vector2(0, 4), 12.0, PI * 1.12, PI * 1.88, 10, dark, 5.0, true)
		return
	if _blink > 0.0 or mood == Mood.SLEEPY:
		draw_arc(pos, 11.0, PI * 0.1, PI * 0.9, 10, dark, 4.5, true)
		return
	var radius := 17.0 if mood == Mood.WOW else 15.0
	if mood == Mood.SAD:
		radius = 14.0
	draw_circle(pos, radius + 2.0, Color(0, 0, 0, 0.15))
	draw_circle(pos, radius, Color.WHITE)
	var pupil := pos + _look * 5.5
	draw_circle(pupil, radius * 0.56, dark)
	draw_circle(pupil + Vector2(-3, -3.5), radius * 0.2, Color.WHITE)
	if mood == Mood.SAD:
		# Worried brows: the inner ends are raised.
		var outer := signf(pos.x)
		draw_line(pos + Vector2(outer * radius, -radius + 1), pos + Vector2(-outer * radius, -radius - 7), dark, 3.5, true)


func _draw_mouth() -> void:
	var dark := Color(0.35, 0.08, 0.2)
	var mouth := Vector2(0, 30)
	match mood:
		Mood.WOW:
			draw_circle(mouth, 8.0, dark)
			draw_circle(mouth + Vector2(0, 3), 4.0, Color("#ff7a9a"))
		Mood.CHEER:
			draw_circle(mouth + Vector2(0, -2), 14.0, dark)
			draw_rect(Rect2(mouth + Vector2(-16, -18), Vector2(32, 16)), body_a)
			draw_circle(mouth + Vector2(0, 5), 7.0, Color("#ff7a9a"))
		Mood.SAD:
			draw_arc(mouth + Vector2(0, 8), 11.0, PI * 1.15, PI * 1.85, 10, dark, 4.0, true)
		Mood.SLEEPY:
			draw_circle(mouth + Vector2(0, 2), 4.0, dark)
		_:
			draw_arc(mouth + Vector2(-8, -2), 9.0, 0.15 * PI, 0.85 * PI, 10, dark, 4.0, true)
			draw_arc(mouth + Vector2(8, -2), 9.0, 0.15 * PI, 0.85 * PI, 10, dark, 4.0, true)
	if _tongue > 0.0 and mood == Mood.HAPPY:
		var flick := sin(_tongue / 0.3 * PI)
		var tip := mouth + Vector2(0, 14.0 + 20.0 * flick)
		draw_line(mouth + Vector2(0, 6), tip, Color("#ff5f86"), 4.5, true)
		draw_line(tip, tip + Vector2(-6, 7), Color("#ff5f86"), 3.5, true)
		draw_line(tip, tip + Vector2(6, 7), Color("#ff5f86"), 3.5, true)


## The speech bubble beside the head. It picks the side of the head that has more room on screen, wraps long sentences
## into as many lines as they need so they always fit, and never covers the face.
func _draw_speech(head: Vector2) -> void:
	var font := DS.display_font()
	var font_size := 22
	var fade := minf(1.0, minf(_speech_time / 0.25, (_speech_total - _speech_time) / 0.15 + 0.01))
	var pop := 1.0 + 0.1 * sin(_speech_time * 12.0) * clampf(_speech_time - (_speech_total - 0.6), 0.0, 1.0)
	var alpha := clampf(fade, 0.0, 1.0)
	# how much room there is on each side of the head, measured on screen and converted back to this control's units
	var scale_factor := maxf(0.1, get_global_transform_with_canvas().get_scale().x)
	var head_on_screen := get_global_transform_with_canvas() * head
	var screen_width := get_viewport_rect().size.x
	var gap := 78.0
	var room_right := (screen_width - 44.0 - head_on_screen.x) / scale_factor - gap
	var room_left := (head_on_screen.x - 44.0) / scale_factor - gap
	var on_right := room_right >= room_left
	var room := maxf(room_right if on_right else room_left, 120.0)
	var max_text := clampf(room - 40.0, 100.0, 320.0)
	var lines := _wrap(_speech, font, font_size, max_text)
	var text_width := 0.0
	for line in lines:
		text_width = maxf(text_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var line_height := 28.0
	var box := Vector2(text_width + 40.0, lines.size() * line_height + 18.0)
	var x := head.x + gap if on_right else head.x - gap - box.x
	var rect := Rect2(Vector2(x, head.y - box.y * 0.5 - 14.0), box)
	draw_set_transform(rect.get_center(), 0.0, Vector2(pop, pop))
	var local := Rect2(-rect.size * 0.5, rect.size)
	var side := -1.0 if on_right else 1.0
	var edge_x := local.position.x if on_right else local.end.x
	var tail_y := clampf(head.y - rect.position.y - 6.0, 14.0, box.y - 14.0) - box.y * 0.5
	var tail := PackedVector2Array([Vector2(edge_x + side * 10.0, tail_y), Vector2(edge_x - side * 6.0, tail_y - 11.0), Vector2(edge_x - side * 6.0, tail_y + 11.0)])
	draw_colored_polygon(tail, Color(DS.BORDER, alpha))
	draw_style_box(Skins.box(DS.BORDER, Skins.Kind.GLASS, 24), local)
	for i in lines.size():
		var line: String = lines[i]
		var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(-line_width * 0.5, local.position.y + 9.0 + line_height * (i + 0.5) + 8.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(DS.TEXT_DARK, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Splits `text` at spaces into lines no wider than `max_width` (a single very long word may still be wider).
static func _wrap(text: String, font: Font, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in text.split(" "):
		var attempt := word if current == "" else current + " " + word
		if current != "" and font.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
			lines.append(current)
			current = word
		else:
			current = attempt
	if current != "":
		lines.append(current)
	return lines
