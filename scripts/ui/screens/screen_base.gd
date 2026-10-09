class_name ScreenBase
extends Control
## Shared frame for menu screens: header (back, title, coins), scrolling content, footer.

signal navigate(target: StringName, args: Dictionary)

var back_target: StringName = &"menu"
var content: VBoxContainer
var footer: VBoxContainer
var _header: VBoxContainer
var _coins_chip: Chip
var _margin: MarginContainer
## Set before set_header(): which screen's chatter the small header mascot uses.
var mascot_context: StringName = &""
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_tween: Tween
## Screens that show the bottom banner set this in _init() so their content stays clear of it.
var reserve_banner_space := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	resized.connect(_update_margins)
	if reserve_banner_space:
		Ads.banner_layout_changed.connect(_update_margins)
	_update_margins()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", DS.SPACE_MD)
	margin.add_child(root)
	_header = VBoxContainer.new()
	_header.add_theme_constant_override("separation", DS.SPACE_SM)
	root.add_child(_header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	TouchScroll.attach(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", DS.SPACE_MD)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_child(content)
	scroll.add_child(pad)
	footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", DS.SPACE_SM)
	root.add_child(footer)
	_build_bubble()
	build()
	_play_entrance()


func _update_margins() -> void:
	var inset := SafeArea.insets(self)
	var side := SafeArea.side_margin(size.x, DS.MARGIN)
	_margin.add_theme_constant_override("margin_left", int(side + inset.x))
	_margin.add_theme_constant_override("margin_right", int(side + inset.z))
	_margin.add_theme_constant_override("margin_top", int(DS.MARGIN + inset.y))
	var banner_space := Ads.banner_space(self) if reserve_banner_space else 0.0
	_margin.add_theme_constant_override("margin_bottom", int(24.0 + inset.w + banner_space))
	if _bubble != null:
		_bubble.offset_right = -(side + inset.z + 6.0)
		_bubble.offset_top = DS.MARGIN + inset.y + 78.0


## Override to fill `content` and `footer`.
func build() -> void:
	pass


func set_header(title_text: String, show_coins: bool = true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	_header.add_child(row)
	if back_target != &"":
		var back := UIKit.button("", DS.MUTED, Vector2(DS.BUTTON_SMALL, DS.BUTTON_SMALL), 20)
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(go_back)
		UIKit.center_icon(back, &"back", DS.TEXT, 36.0)
		row.add_child(back)
	var title_label := UIKit.title(title_text, DS.FONT_H1 - 6, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)
	if mascot_context != &"":
		row.add_child(_make_header_mascot())
	if show_coins:
		_coins_chip = Chip.new("", DS.GOLD, &"coin")
		_coins_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_coins_chip)
		refresh_coins()


## Small head-only mascot next to the title. Taps and greetings appear in a bubble under the header.
func _make_header_mascot() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(110, 78)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mascot := Mascot.new(Vector2(260, 136))
	mascot.compact = true
	mascot.context = mascot_context
	mascot.external_bubble = true
	mascot.scale = Vector2(0.6, 0.6)
	mascot.position = Vector2(-22, 2)
	mascot.said.connect(_on_mascot_said)
	holder.add_child(mascot)
	UIFx.after(self, 0.8, func() -> void:
		if is_instance_valid(mascot):
			mascot.greet())
	return holder


func _build_bubble() -> void:
	_bubble = UIKit.panel(DS.ACCENT)
	_bubble.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bubble.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_bubble.z_index = 10
	_bubble_label = UIKit.label("", DS.FONT_SMALL + 2, DS.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	_bubble.add_child(_bubble_label)
	add_child(_bubble)
	_update_margins()


func _on_mascot_said(text: String, seconds: float) -> void:
	_bubble_label.text = text
	var bubble_size := _bubble.get_combined_minimum_size()
	_bubble.offset_left = _bubble.offset_right - bubble_size.x
	_bubble.offset_bottom = _bubble.offset_top + bubble_size.y
	_bubble.visible = true
	UIFx.pop_in(_bubble, 0.8, DS.TIME_NORMAL)
	if _bubble_tween != null and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble_tween = create_tween()
	_bubble_tween.tween_interval(seconds)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.3)
	_bubble_tween.tween_callback(func() -> void: _bubble.visible = false)


func refresh_coins() -> void:
	if _coins_chip != null:
		_coins_chip.text = Config.format_number(int(Save.profile["coins"]))


## Kept for call sites; navigation lives in the header back button, Android Back and Esc.
func add_back_button(_text: String = "BACK") -> Button:
	return null


func go_back() -> void:
	if back_target == &"":
		return
	Audio.play(&"back")
	navigate.emit(back_target, {})


func _play_entrance() -> void:
	modulate.a = 0.0
	position.x = 40.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, DS.TIME_NORMAL)
	tween.tween_property(self, "position:x", 0.0, DS.TIME_NORMAL + 0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	UIFx.stagger.call_deferred(content.get_children(), 0.04, 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if back_target == &"":
			Save.save_game()
			get_tree().quit()
		else:
			go_back()
