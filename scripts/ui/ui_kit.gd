class_name UIKit
extends RefCounted
## Factory helpers that give every screen the same premium neon arcade look (built on DS + Skins).


## Flat style kept for the few places that still want a plain box.
static func style(bg: Color, border: Color, radius: int = 14, border_width: int = 3, glow: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	if glow:
		box.shadow_color = Color(border, 0.3)
		box.shadow_size = 8
	return box


static func tint(color: Color, amount: float) -> Color:
	return DS.tint(color, amount)


static func apply_button_skin(b: Button, color: Color, radius: int = DS.RADIUS_MD) -> void:
	b.add_theme_stylebox_override("normal", Skins.box(color, Skins.Kind.BUTTON, radius))
	b.add_theme_stylebox_override("hover", Skins.box(color, Skins.Kind.HOVER, radius))
	b.add_theme_stylebox_override("pressed", Skins.box(color, Skins.Kind.PRESSED, radius))
	b.add_theme_stylebox_override("focus", Skins.box(color, Skins.Kind.HOVER, radius))
	b.add_theme_stylebox_override("disabled", Skins.box(color, Skins.Kind.DISABLED, radius))


static func button(text: String, color: Color = DS.PRIMARY, min_size: Vector2 = Vector2(520, DS.BUTTON_MAIN), font_size: int = 34, icon: StringName = &"") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", DS.display_font())
	b.add_theme_font_size_override("font_size", font_size)
	apply_button_skin(b, color)
	var text_color := DS.TEXT if color.is_equal_approx(DS.MUTED) else DS.INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, text_color)
	b.add_theme_color_override("font_disabled_color", Color(DS.TEXT, 0.4))
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			UIFx.press_feedback(b, 1.04))
	b.mouse_exited.connect(func() -> void: UIFx.press_feedback(b, 1.0))
	b.button_down.connect(func() -> void: UIFx.press_feedback(b, 0.95))
	b.button_up.connect(func() -> void: UIFx.press_feedback(b, 1.0))
	b.pressed.connect(func() -> void:
		Audio.play(&"click", randf_range(0.95, 1.12))
		UIFx.sparkle(b, color, 6)
		vibrate(8))
	if icon != &"":
		add_icon(b, icon, color)
	return b


## The dominant call to action: taller, larger text, with a slow glow pulse.
static func primary_button(text: String, color: Color = DS.SUCCESS, icon: StringName = &"play") -> Button:
	var b := button(text, color, Vector2(0, DS.BUTTON_PRIMARY), 44, icon)
	b.add_theme_stylebox_override("normal", Skins.box(color, Skins.Kind.HOVER, DS.RADIUS_LG))
	b.add_theme_stylebox_override("hover", Skins.box(color, Skins.Kind.PRESSED, DS.RADIUS_LG))
	b.add_theme_stylebox_override("pressed", Skins.box(color, Skins.Kind.PRESSED, DS.RADIUS_LG))
	UIFx.pulse(b, 0.82, 1.6)
	return b


static func add_icon(b: Button, icon: StringName, color: Color, icon_size: float = DS.ICON_MD) -> IconRect:
	var rect := IconRect.new(icon, DS.TEXT if color.is_equal_approx(DS.MUTED) else DS.INK, icon_size)
	rect.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	rect.offset_left = 22
	rect.offset_right = 22 + icon_size
	rect.offset_top = -icon_size * 0.5
	rect.offset_bottom = icon_size * 0.5
	b.add_child(rect)
	return rect


## Centers an icon inside a button (or any control).
static func center_icon(parent: Control, icon: StringName, color: Color, icon_size: float = DS.ICON_MD) -> IconRect:
	var rect := IconRect.new(icon, color, icon_size)
	rect.set_anchors_preset(Control.PRESET_CENTER)
	rect.offset_left = -icon_size * 0.5
	rect.offset_right = icon_size * 0.5
	rect.offset_top = -icon_size * 0.5
	rect.offset_bottom = icon_size * 0.5
	parent.add_child(rect)
	return rect


static func label(text: String, font_size: int = DS.FONT_BODY, color: Color = DS.TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, display: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", DS.display_font() if display else DS.body_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(DS.INK, 0.9))
	l.add_theme_constant_override("outline_size", maxi(2, font_size / (5 if display and font_size >= 28 else 8)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Heading style: heavy wide font.
static func title(text: String, font_size: int = DS.FONT_H1, color: Color = DS.PRIMARY, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return label(text, font_size, color, align, true)


## Glass container. Add a single child (usually a VBox/HBox).
static func panel(border: Color = DS.PRIMARY, _fill: Color = DS.PANEL, selected: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Skins.box(border, Skins.Kind.GLASS_SELECTED if selected else Skins.Kind.GLASS, DS.RADIUS_LG))
	return p


static func spacer(height: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, height)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func toggle_text(on: bool) -> String:
	return "ON" if on else "OFF"


## A selectable card: a glass button with labels laid over it.
## A sunken box for use INSIDE a card (stat boxes, reward strips): clearly darker than the card around it.
static func inset(radius: int = DS.RADIUS_MD) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Skins.box(DS.PRIMARY, Skins.Kind.INSET, radius))
	return p


static func card(color: Color, min_size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	set_card_selected(b, color, false)
	b.add_theme_stylebox_override("hover", Skins.box(DS.PRIMARY, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG))
	b.add_theme_stylebox_override("pressed", Skins.box(DS.PRIMARY, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG))
	b.add_theme_stylebox_override("focus", Skins.box(DS.PRIMARY, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG))
	b.add_theme_stylebox_override("disabled", Skins.box(color, Skins.Kind.GLASS, DS.RADIUS_LG))
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func() -> void: UIFx.press_feedback(b, 0.97))
	b.button_up.connect(func() -> void: UIFx.press_feedback(b, 1.0))
	b.pressed.connect(func() -> void:
		Audio.play(&"click", randf_range(0.95, 1.1))
		UIFx.sparkle(b, color, 6))
	return b


static func set_card_selected(b: Button, color: Color, selected: bool) -> void:
	# One selection colour keeps the UI calm; `color` only matters for the quiet unselected card.
	b.add_theme_stylebox_override("normal", Skins.box(DS.PRIMARY if selected else color, Skins.Kind.GLASS_SELECTED if selected else Skins.Kind.GLASS, DS.RADIUS_LG))


static func selected_card_style(color: Color) -> StyleBox:
	return Skins.box(color, Skins.Kind.GLASS_SELECTED, DS.RADIUS_LG)


static func vibrate(ms: int) -> void:
	if bool(Save.settings["vibration"]) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
