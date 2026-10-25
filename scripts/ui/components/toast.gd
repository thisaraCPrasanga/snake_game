class_name Toast
extends PanelContainer
## Small floating notice (ad unavailable, daily limit...). Fades by itself.


static func show_on(parent: Control, text: String, color: Color = DS.PRIMARY, seconds: float = 2.6) -> void:
	var toast := Toast.new()
	toast.add_theme_stylebox_override("panel", Skins.box(color, Skins.Kind.GLASS_SELECTED, 22))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 400
	var label := UIKit.label(text, DS.FONT_SMALL + 2, DS.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(minf(520.0, parent.size.x - 80.0), 0)
	toast.add_child(label)
	parent.add_child(toast)
	# Centred on purpose with explicit offsets: set_anchors_preset alone keeps the old offsets, which left the notice
	# hanging half off the screen (its left edge sat on the centre line or beyond the edge).
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var half_width := toast.get_combined_minimum_size().x * 0.5
	toast.offset_left = -half_width
	toast.offset_right = half_width
	toast.offset_top = 120.0 + SafeArea.insets(parent).y
	toast.offset_bottom = toast.offset_top
	toast.modulate.a = 0.0
	var tween := toast.create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.18)
	tween.tween_interval(seconds)
	tween.tween_property(toast, "modulate:a", 0.0, 0.3)
	tween.tween_callback(toast.queue_free)
