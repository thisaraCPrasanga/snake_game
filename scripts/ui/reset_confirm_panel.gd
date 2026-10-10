class_name ResetConfirmPanel
extends Control
## "Erase everything?" popup. Erasing needs a deliberate 3 second HOLD, so it cannot happen by an accidental tap,
## and the big friendly button is the safe one. Open it with ResetConfirmPanel.open(parent, on_confirmed).

signal confirmed
signal closed

const HOLD_SECONDS := 3.0

var _holding := false
var _held := 0.0
var _done := false
var _bar: NeonBar
var _erase_button: Button
var _card: PanelContainer


static func open(parent: Control, on_confirmed: Callable) -> ResetConfirmPanel:
	var panel := ResetConfirmPanel.new()
	panel.z_index = 300
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)
	panel.confirmed.connect(on_confirmed)
	panel._build()
	return panel


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = DS.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	SafeArea.fit_overlay(center)
	_card = UIKit.panel(DS.DANGER, DS.PANEL, true)
	_card.custom_minimum_size = Vector2(minf(660.0, size.x - 32.0), 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_MD)
	_card.add_child(box)

	box.add_child(UIKit.title("ERASE EVERYTHING?", 46, DS.DANGER))
	var text := UIKit.label("All of this will be deleted for good:", DS.FONT_BODY, DS.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	var stats := UIKit.label(_summary(), DS.FONT_BODY, DS.GOLD)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stats)
	var warning := UIKit.label("Levels, coins, unlocks, skills and best scores. This cannot be undone.", DS.FONT_SMALL, DS.MUTED)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	box.add_child(UIKit.spacer(4))

	var keep := UIKit.primary_button("KEEP MY PROGRESS", DS.SUCCESS, &"check")
	keep.pressed.connect(_close)
	box.add_child(keep)

	_bar = NeonBar.new(DS.DANGER, 14.0)
	box.add_child(_bar)
	_erase_button = UIKit.button("HOLD 3 SECONDS TO ERASE", DS.DANGER, Vector2(0, DS.BUTTON_SMALL), 22, &"close")
	_erase_button.button_down.connect(_on_down)
	_erase_button.button_up.connect(_on_up)
	box.add_child(_erase_button)
	UIFx.pop_in(_card, 0.9, DS.TIME_SLOW)


func _summary() -> String:
	var profile: Dictionary = Save.profile
	var lines: Array[String] = [
		"Pilot level %d  -  %s coins" % [int(profile["level"]), Config.format_number(int(profile["coins"]))],
		"%d runs played" % int(profile["runs"]),
	]
	var best := 0
	for mode_id: String in Save.data["high_scores"]:
		best = maxi(best, int(Save.data["high_scores"][mode_id]))
	if best > 0:
		lines.append("Best score %s" % Config.format_number(best))
	return "\n".join(lines)


func _process(delta: float) -> void:
	if _done:
		return
	if _holding:
		_held += delta
		_bar.value = _held / HOLD_SECONDS
		_erase_button.text = "KEEP HOLDING...  %d" % ceili(HOLD_SECONDS - _held)
		if _held >= HOLD_SECONDS:
			_done = true
			confirmed.emit()
			queue_free()
	elif _held > 0.0:
		_held = maxf(0.0, _held - delta * 4.0)
		_bar.value = _held / HOLD_SECONDS


func _on_down() -> void:
	_holding = true
	_held = 0.0


func _on_up() -> void:
	_holding = false
	_erase_button.text = "HOLD 3 SECONDS TO ERASE"


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _done:
		return
	_done = true
	closed.emit()
	queue_free()
