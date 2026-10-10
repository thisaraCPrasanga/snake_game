class_name ShiftPill
extends Control
## Top-centre HUD capsule: next SHIFT countdown, active SHIFT timer, or boss health.

var title := ""
var subtitle := ""
var color := DS.MUTED
var fraction := 0.0
var icon: StringName = &"bolt"
var blink := false
var charges := 0
var _signature := ""
var _time := 0.0
static var _glass: StyleBoxFlat
static var _glass_flash: StyleBoxFlat


## A light, see-through capsule: it must never hide the game underneath.
static func _styles() -> void:
	if _glass != null:
		return
	_glass = StyleBoxFlat.new()
	_glass.bg_color = Color(1, 1, 1, 0.5)
	_glass.set_corner_radius_all(30)
	_glass.border_color = Color(1, 1, 1, 0.85)
	_glass.set_border_width_all(2)
	_glass_flash = _glass.duplicate()
	_glass_flash.bg_color = Color(1, 0.95, 0.8, 0.8)


func _init() -> void:
	custom_minimum_size = Vector2(0, 66)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(new_title: String, new_subtitle: String, new_color: Color, new_fraction: float, new_icon: StringName, new_blink: bool, new_charges: int) -> void:
	var signature := "%s|%s|%s|%d|%s|%s|%d" % [new_title, new_subtitle, new_color.to_html(), int(new_fraction * 80.0), new_icon, new_blink, new_charges]
	if signature == _signature:
		return
	_signature = signature
	title = new_title
	subtitle = new_subtitle
	color = new_color
	fraction = new_fraction
	icon = new_icon
	blink = new_blink
	charges = new_charges
	queue_redraw()


func _process(delta: float) -> void:
	if blink:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2(2, 4), size - Vector2(4, 8))
	_styles()
	draw_style_box(_glass, rect)
	if blink:
		var pulse := 0.5 + 0.5 * sin(_time * 12.0)
		if pulse > 0.5:
			draw_style_box(_glass_flash, rect)
	UIIcons.draw(self, icon, Vector2(34, size.y * 0.5 - 4.0), 30.0, color)
	var font := DS.display_font()
	draw_string_outline(font, Vector2(62, size.y * 0.5 - 2.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 70.0, 21, 5, Color(1, 1, 1, 0.8))
	draw_string(font, Vector2(62, size.y * 0.5 - 2.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 70.0, 21, DS.TEXT_DARK)
	draw_string_outline(DS.body_font(), Vector2(62, size.y * 0.5 + 17.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - 70.0, 15, 4, Color(1, 1, 1, 0.8))
	draw_string(DS.body_font(), Vector2(62, size.y * 0.5 + 17.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - 70.0, 15, Color(color.darkened(0.45), 0.98))
	var track := Rect2(rect.position.x + 20.0, rect.end.y - 14.0, rect.size.x - 40.0, 5.0)
	draw_rect(track, Color(0, 0, 0, 0.1))
	draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(fraction, 0.0, 1.0), track.size.y)), color)
	for i in charges:
		UIIcons.draw(self, &"combo", Vector2(rect.end.x - 26.0 - i * 24.0, size.y * 0.5 - 6.0), 20.0, DS.GOLD)
