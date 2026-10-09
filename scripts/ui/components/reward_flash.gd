class_name RewardFlash
extends Control
## "REWARD RECEIVED!" celebration card shown after a rewarded ad completed.


static func play(parent: Control, lines: Array[String], color: Color = DS.SUCCESS, title_text: String = "REWARD RECEIVED!") -> void:
	var flash := RewardFlash.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 350
	parent.add_child(flash)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.add_child(center)
	var card := UIKit.panel(color, DS.PANEL, true)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(minf(560.0, parent.size.x - 60.0), 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	card.add_child(box)
	var icon := IconRect.new(&"check", color, 56.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(UIKit.title(title_text, DS.FONT_H2, color))
	for line in lines:
		box.add_child(UIKit.title(line, DS.FONT_H2 + 4, DS.TEXT))
	UIFx.pop_in(card, 0.8, DS.TIME_SLOW)
	Audio.play(&"victory")
	UIKit.vibrate(30)
	await flash.get_tree().process_frame
	if not is_instance_valid(flash) or not is_instance_valid(parent):
		return  # the screen was closed in the same instant
	BurstFx.play(flash, parent.size * 0.5, color, 50)
	var tween := flash.create_tween()
	tween.tween_interval(1.7)
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
