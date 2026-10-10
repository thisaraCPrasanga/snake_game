class_name TitleArt
extends Control
## Bouncy 3D "sticker" SNAKE // SHIFT logo: a coloured gradient face with a darker rim and a thick extruded edge
## underneath. Letters float gently; tap it and they ripple. The gradient face is drawn by TitleFill (a shader).

const LINES: Array[Dictionary] = [
	{"text": "SNAKE", "top": Color("#fff6a8"), "bottom": Color("#ffb21f"), "rim": Color("#d96a00"), "deep": Color("#8f3d0c")},
	{"text": "// SHIFT", "top": Color("#ffffff"), "bottom": Color("#ff8fb8"), "rim": Color("#e0407f"), "deep": Color("#9c1f58")},
]
const FONT_SIZE := 78
const LINE_STEP := 80.0
const DEPTH := 11.0

## One entry per visible letter: {line, ch, origin, spin}. Rebuilt every frame; TitleFill draws the faces from it.
var glyphs: Array[Dictionary] = []

var _time := 0.0
var _wave := -1.0
var _stars: Array[Vector3] = []
var _fills: Array[TitleFill] = []


func _init() -> void:
	custom_minimum_size = Vector2(480, 160)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 7:
		_stars.append(Vector3(randf(), randf(), randf_range(0.0, TAU)))
	for i in LINES.size():
		_fills.append(TitleFill.new(self, i))


func _ready() -> void:
	for fill in _fills:
		add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_wave = 0.0
		Audio.play(&"boop", randf_range(1.0, 1.3))
		UIKit.vibrate(10)
		BurstFx.play(self, event.position, DS.ACCENT, 14)


func _process(delta: float) -> void:
	_time += delta
	if _wave >= 0.0:
		_wave += delta
		if _wave > 1.6:
			_wave = -1.0
	_layout()
	queue_redraw()
	for fill in _fills:
		fill.queue_redraw()


## Baseline of a line, in this control's coordinates.
func baseline_of(line: int) -> float:
	return size.y * 0.5 + (line - 0.5) * LINE_STEP + FONT_SIZE * 0.34


func _layout() -> void:
	glyphs.clear()
	var font := DS.display_font()
	for line in LINES.size():
		var text: String = LINES[line]["text"]
		var total := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var x := (size.x - total) * 0.5
		for i in text.length():
			var letter := text[i]
			var advance := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			if letter != " ":
				var bob := sin(_time * 2.4 + i * 0.6 + line * 5.0) * 3.0
				var ripple := 0.0
				var spin := 0.0
				if _wave >= 0.0:
					var local := _wave - (i + line * 2.0) * 0.07
					if local > 0.0:
						ripple = -30.0 * sin(local * 13.0) * exp(-local * 3.2)
						spin = 0.16 * sin(local * 11.0) * exp(-local * 3.0)
				glyphs.append({"line": line, "ch": letter, "advance": advance,
					"origin": Vector2(x + advance * 0.5, baseline_of(line) + bob + ripple), "spin": spin})
			x += advance


func _draw() -> void:
	var font := DS.display_font()
	for glyph in glyphs:
		var line: Dictionary = LINES[glyph["line"]]
		var at := Vector2(-float(glyph["advance"]) * 0.5, 0.0)
		var letter: String = glyph["ch"]
		draw_set_transform(glyph["origin"], glyph["spin"], Vector2.ONE)
		# thick extruded edge: a stack of darker copies going down, then a rim around the face
		for step in range(int(DEPTH), 0, -2):
			var shade: Color = (line["deep"] as Color).lerp(line["rim"], 1.0 - float(step) / DEPTH)
			draw_string_outline(font, at + Vector2(0, step), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 9, shade)
		draw_string_outline(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 8, line["rim"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for star in _stars:
		var twinkle := 0.5 + 0.5 * sin(_time * 2.5 + star.z)
		Gfx.star(self, Vector2(star.x * size.x, star.y * size.y), 3.0 + 6.0 * twinkle, 1.4, 4, _time + star.z, Color(1, 1, 1, 0.2 + 0.55 * twinkle))
