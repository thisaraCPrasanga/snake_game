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


## Cream and light-yellow buttons need dark text; the other bright buttons use white text with a dark outline.
static func uses_dark_text(button_color: Color) -> bool:
	if button_color.is_equal_approx(DS.MUTED):
		return true
	return _contrast_with_white(button_color) < 1.8


static func _contrast_with_white(color: Color) -> float:
	var channels: Array[float] = []
	for value in [color.r, color.g, color.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 1.05 / (0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2] + 0.05)


static func button(text: String, color: Color = DS.PRIMARY, min_size: Vector2 = Vector2(520, DS.BUTTON_MAIN), font_size: int = 34, icon: StringName = &"") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(maxf(min_size.x, DS.TOUCH_MIN), maxf(min_size.y, DS.TOUCH_MIN))
	b.add_theme_font_override("font", DS.display_font())
	b.add_theme_font_size_override("font_size", font_size)
	apply_button_skin(b, color)
	var dark_text := uses_dark_text(color)
	var text_color := DS.TEXT_DARK if dark_text else DS.TEXT
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, text_color)
	b.add_theme_color_override("font_disabled_color", Color("#52606d"))
	if not dark_text:
		b.add_theme_color_override("font_outline_color", color.darkened(0.6))
		b.add_theme_constant_override("outline_size", maxi(3, font_size / 5))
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


## A disabled button keeps its own colour and a readable text colour (Godot's default is grey text on a grey button, which
## is hard to read). Use it for buttons that say what is already true, such as "Using this".
static func keep_colour_when_disabled(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("disabled", Skins.box(color, Skins.Kind.BUTTON, DS.RADIUS_MD))
	b.add_theme_color_override("font_disabled_color", DS.TEXT_DARK if uses_dark_text(color) else DS.TEXT)


## The dominant call to action: taller, larger text, with a slow glow pulse.
static func primary_button(text: String, color: Color = DS.SUCCESS, icon: StringName = &"play") -> Button:
	var b := button(text, color, Vector2(0, DS.BUTTON_PRIMARY), 44, icon)
	b.add_theme_stylebox_override("normal", Skins.box(color, Skins.Kind.HOVER, DS.RADIUS_LG))
	b.add_theme_stylebox_override("hover", Skins.box(color, Skins.Kind.PRESSED, DS.RADIUS_LG))
	b.add_theme_stylebox_override("pressed", Skins.box(color, Skins.Kind.PRESSED, DS.RADIUS_LG))
	UIFx.pulse(b, 0.82, 1.6)
	return b


static func add_icon(b: Button, icon: StringName, color: Color, icon_size: float = DS.ICON_MD) -> IconRect:
	var rect := IconRect.new(icon, DS.TEXT_DARK if uses_dark_text(color) else DS.TEXT, icon_size)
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
	l.add_theme_color_override("font_outline_color", Color("#0f3a66", 0.95))
	l.add_theme_constant_override("outline_size", maxi(3, font_size / 9) if display else 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Heading style: heavy wide font.
static func title(text: String, font_size: int = DS.FONT_H1, color: Color = DS.PRIMARY, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return label(text, font_size, color, align, true)


## Glass container. Add a single child (usually a VBox/HBox).
static func panel(border: Color = DS.PRIMARY, _fill: Color = DS.PANEL, selected: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Skins.box(border, Skins.Kind.GLASS_SELECTED if selected else Skins.Kind.GLASS, DS.RADIUS_LG))
	cream_text_when_ready(p)
	return p


## Text on the sky is white; on a cream card it must be dark. Call this on any cream container and every Label
## inside it (made now or later in the same frame) switches to the matching dark colour.
static func cream_text_when_ready(node: Control) -> void:
	node.set_meta("cream", true)
	node.ready.connect(func() -> void: cream_text.call_deferred(node))


## True when `node` sits inside a cream card (so its text must be dark).
static func on_cream(node: Node) -> bool:
	var current := node
	while current != null:
		if current.has_meta("cream"):
			return true
		current = current.get_parent()
	return false


## Picks the right colour for text whose colour changes at run time (selection captions and so on).
static func adapt_text(label: Label, color: Color) -> void:
	if on_cream(label):
		label.add_theme_color_override("font_color", dark_version(color))
		label.add_theme_constant_override("outline_size", 0)
	else:
		label.add_theme_color_override("font_color", color)


static func dark_version(color: Color) -> Color:
	if color.is_equal_approx(DS.TEXT):
		return DS.TEXT_DARK
	if color.is_equal_approx(DS.MUTED):
		return DS.MUTED_DARK
	if color.is_equal_approx(DS.PRIMARY):
		return Color("#1368b8")
	if color.is_equal_approx(DS.GOLD):
		return Color("#955300")
	if color.is_equal_approx(DS.ACCENT):
		return Color("#c42560")
	if color.is_equal_approx(DS.GREEN):
		return Color("#237518")
	if color.is_equal_approx(DS.DANGER):
		return Color("#d42f45")
	return color


static func cream_text(root: Node) -> void:
	if not is_instance_valid(root):
		return
	if root is Label and (root as Label).has_theme_color_override("font_color"):
		var label := root as Label
		var current := label.get_theme_color("font_color")
		var dark := dark_version(current)
		if dark == current and current.get_luminance() > 0.5:
			dark = current.darkened(0.55)  # any other light colour (a snake's colour, for example) must stay readable
		if dark != current:
			label.add_theme_color_override("font_color", dark)
		label.add_theme_constant_override("outline_size", 0)
	for child in root.get_children():
		cream_text(child)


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
	cream_text_when_ready(p)
	return p


static func card(color: Color, min_size: Vector2) -> Button:
	var b := Button.new()
	cream_text_when_ready(b)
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
