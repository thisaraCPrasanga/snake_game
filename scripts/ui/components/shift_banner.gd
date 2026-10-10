class_name ShiftBanner
extends Control
## Large glass banner that slides in for SHIFT warnings, activations, boss intros and phase changes.

var _title := ""
var _subtitle := ""
var _color := DS.PRIMARY
var _warning := false
var _icon: StringName = &"bolt"
var _age := 0.0
var _duration := 0.0
var _active := false

const SLIDE_IN := 0.28
const SLIDE_OUT := 0.3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 96)
	set_process(false)


func show_banner(title_text: String, subtitle_text: String, color: Color, duration: float, warning: bool = false, icon: StringName = &"bolt") -> void:
	_title = title_text
	_subtitle = subtitle_text
	_color = color
	_warning = warning
	_icon = icon
	_duration = maxf(duration, SLIDE_IN + SLIDE_OUT + 0.1)
	_age = 0.0
	_active = true
	visible = true
	set_process(true)


func hide_now() -> void:
	if _active:
		_age = maxf(_age, _duration - SLIDE_OUT)


func _process(delta: float) -> void:
	_age += delta
	modulate.a = minf(clampf(_age / SLIDE_IN, 0.0, 1.0), clampf((_duration - _age) / SLIDE_OUT, 0.0, 1.0))
	if _age >= _duration:
		_active = false
		visible = false
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var fade_in := clampf(_age / SLIDE_IN, 0.0, 1.0)
	var fade_out := clampf((_duration - _age) / SLIDE_OUT, 0.0, 1.0)
	var alpha := 1.0
	var eased := 1.0 - pow(1.0 - fade_in, 3.0)
	var offset_x := (1.0 - eased) * -90.0 + (1.0 - fade_out) * 60.0
	var margin := 28.0
	var rect := Rect2(Vector2(margin + offset_x, 6.0), Vector2(size.x - margin * 2.0, size.y - 12.0))
	# see-through card, so the game underneath stays visible
	var style := Skins.box(_color, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG).duplicate() as StyleBoxTexture
	style.modulate_color = Color(1, 1, 1, 0.55)
	draw_style_box(style, rect)
	var icon_center := Vector2(rect.position.x + 46.0, rect.get_center().y)
	var pulse := 1.0 + 0.1 * sin(_age * (14.0 if _warning else 6.0))
	draw_circle(icon_center, 28.0 * pulse, Color(1, 1, 1, 0.55))
	UIIcons.draw(self, _icon, icon_center, 36.0 * pulse, Color(_color.darkened(0.2), alpha))
	var title_alpha := alpha
	if _warning:
		title_alpha *= 0.7 + 0.3 * sin(_age * 14.0)
	var font := DS.display_font()
	var title_size := 32 if _title.length() < 18 else 26
	var text_x := rect.position.x + 88.0
	var text_width := rect.size.x - 100.0
	var title_at := Vector2(text_x, rect.get_center().y - 2.0)
	var subtitle_at := Vector2(text_x, rect.get_center().y + 22.0)
	# dark text with a light outline: readable on any floor colour, even through the see-through card
	draw_string_outline(font, title_at, _title, HORIZONTAL_ALIGNMENT_LEFT, text_width, title_size, 7, Color(1, 1, 1, 0.85 * title_alpha))
	draw_string(font, title_at, _title, HORIZONTAL_ALIGNMENT_LEFT, text_width, title_size, Color(DS.TEXT_DARK, title_alpha))
	draw_string_outline(DS.body_font(), subtitle_at, _subtitle, HORIZONTAL_ALIGNMENT_LEFT, text_width, 19, 5, Color(1, 1, 1, 0.85 * alpha))
	draw_string(DS.body_font(), subtitle_at, _subtitle, HORIZONTAL_ALIGNMENT_LEFT, text_width, 19, Color(DS.TEXT_DARK, alpha))
	if _warning:
		var progress := clampf(_age / _duration, 0.0, 1.0)
		draw_rect(Rect2(rect.position.x + 24.0, rect.end.y - 12.0, (rect.size.x - 48.0) * progress, 4.0), Color(_color.darkened(0.2), alpha))
