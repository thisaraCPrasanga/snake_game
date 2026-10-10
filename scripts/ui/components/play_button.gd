class_name PlayButton
extends Button
## The big glossy PLAY button of the main menu: mint body, thick darker lip, a shiny band on top and a centred
## play triangle + label.

const MINT := DS.GREEN

var _label := "PLAY"


func _init(label_text: String = "PLAY") -> void:
	_label = label_text
	custom_minimum_size = Vector2(0, 120)
	add_theme_stylebox_override("normal", Skins.box(MINT, Skins.Kind.BUTTON, DS.RADIUS_LG))
	add_theme_stylebox_override("hover", Skins.box(MINT, Skins.Kind.PRESSED, DS.RADIUS_LG))
	add_theme_stylebox_override("pressed", Skins.box(MINT, Skins.Kind.PRESSED, DS.RADIUS_LG))
	add_theme_stylebox_override("focus", Skins.box(MINT, Skins.Kind.HOVER, DS.RADIUS_LG))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	mouse_entered.connect(func() -> void: UIFx.press_feedback(self, 1.03))
	mouse_exited.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	button_down.connect(func() -> void: UIFx.press_feedback(self, 0.96))
	button_up.connect(func() -> void: UIFx.press_feedback(self, 1.0))
	pressed.connect(func() -> void:
		Audio.play(&"click", randf_range(0.95, 1.12))
		UIFx.sparkle(self, MINT, 8)
		UIKit.vibrate(8))
	UIFx.pulse(self, 0.84, 1.8)


func _draw() -> void:
	var lip := float(Skins.lip_height(Skins.Kind.BUTTON))
	var body := size.y - lip
	var font := DS.display_font()
	var font_size := 54
	var text_width := font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var icon_size := 46.0
	var gap := 20.0
	var left := (size.x - (icon_size + gap + text_width)) * 0.5
	var middle := body * 0.5 + 3.0
	var outline := MINT.darkened(0.55)
	# the play triangle, with the same dark-green outline as the letters
	UIIcons.draw(self, &"play", Vector2(left + icon_size * 0.5, middle + 2.0), icon_size * 1.22, outline)
	UIIcons.draw(self, &"play", Vector2(left + icon_size * 0.5, middle), icon_size, Color.WHITE)
	var at := Vector2(left + icon_size + gap, middle + font_size * 0.34)
	draw_string_outline(font, at + Vector2(0, 2), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 12, outline)
	draw_string(font, at, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
