class_name TitleFill
extends Control
## The gradient face of one line of the TitleArt logo. A tiny shader tints the letters from a light top colour to a
## deeper bottom colour; it needs the line's position on screen, so it is told where it is every frame.

const SHADER_CODE := """
shader_type canvas_item;
uniform vec4 top_color : source_color = vec4(1.0);
uniform vec4 bottom_color : source_color = vec4(0.5);
uniform float y_top = 0.0;
uniform float y_bottom = 100.0;
void fragment() {
	float t = clamp((FRAGCOORD.y - y_top) / max(1.0, y_bottom - y_top), 0.0, 1.0);
	vec4 c = mix(top_color, bottom_color, t);
	COLOR = vec4(c.rgb, COLOR.a);
}
"""

static var _shader: Shader

var _title: TitleArt
var _line := 0
var _material: ShaderMaterial


func _init(title: TitleArt = null, line_index: int = 0) -> void:
	_title = title
	_line = line_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("top_color", TitleArt.LINES[_line]["top"])
	_material.set_shader_parameter("bottom_color", TitleArt.LINES[_line]["bottom"])
	material = _material


func _draw() -> void:
	if _title == null:
		return
	# where the cap-height band of this line is, in window pixels (the stretch scaling is part of the transform)
	var to_window := get_viewport().get_final_transform() * get_global_transform_with_canvas()
	var baseline := _title.baseline_of(_line)
	var y_top: float = (to_window * Vector2(0.0, baseline - TitleArt.FONT_SIZE * 0.72)).y
	var y_bottom: float = (to_window * Vector2(0.0, baseline + 2.0)).y
	_material.set_shader_parameter("y_top", y_top)
	_material.set_shader_parameter("y_bottom", y_bottom)
	var font := DS.display_font()
	for glyph in _title.glyphs:
		if glyph["line"] != _line:
			continue
		draw_set_transform(glyph["origin"], glyph["spin"], Vector2.ONE)
		draw_string(font, Vector2(-float(glyph["advance"]) * 0.5, 0.0), glyph["ch"], HORIZONTAL_ALIGNMENT_LEFT, -1, TitleArt.FONT_SIZE, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
