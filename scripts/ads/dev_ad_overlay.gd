class_name DevAdOverlay
extends Control
## Stand-in for a rewarded video during development. Clearly labelled, with buttons that simulate
## each outcome so reward / failure / cancel paths can be tested by hand.

signal started
signal finished(result: AdTypes.Result)

const AD_SECONDS := 5.0
const START_DELAY := 0.5

var placement: StringName = &""
## If set ("success", "fail", "cancel", "show_error") the overlay resolves itself, for automated tests.
var forced_result := ""

var _phase := 0 # 0 starting, 1 playing, 2 complete
var _clock := 0.0
var _remaining := AD_SECONDS
var _done := false
var _ring: RingTimer
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 300
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.98)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := UIKit.panel(DS.ACCENT)
	card.custom_minimum_size = Vector2(minf(580.0, size.x - 40.0), 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	card.add_child(box)
	var tag := Chip.new("DEV ADS - TEST PROVIDER", DS.WARNING, &"play")
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(tag)
	box.add_child(UIKit.title("REWARDED AD", DS.FONT_H2, DS.TEXT))
	box.add_child(UIKit.label("placement: %s" % placement, DS.FONT_TINY + 3, DS.MUTED))
	_status = UIKit.label("Advertisement starting...", DS.FONT_BODY, DS.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	box.add_child(_status)
	_ring = RingTimer.new(150.0)
	_ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ring.color = DS.ACCENT
	box.add_child(_ring)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(row)
	row.add_child(_dev_button("COMPLETE NOW", DS.SUCCESS, AdTypes.Result.SUCCESS))
	row.add_child(_dev_button("FAIL", DS.DANGER, AdTypes.Result.FAILED))
	row.add_child(_dev_button("SHOW ERROR", DS.ORANGE_ACCENT, AdTypes.Result.SHOW_ERROR))
	var close := UIKit.button("CLOSE AD (CANCEL)", DS.MUTED, Vector2(0, DS.BUTTON_SMALL), 22, &"close")
	close.pressed.connect(func() -> void: _finish(AdTypes.Result.CANCELLED))
	box.add_child(close)
	UIFx.pop_in(card, 0.92)
	_update_ring()


func _dev_button(text: String, color: Color, result: AdTypes.Result) -> Button:
	var button := UIKit.button(text, color, Vector2(0, DS.BUTTON_SMALL - 8), 18)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: _finish(result))
	return button


func _process(delta: float) -> void:
	if _done or _paused_by_focus:
		return
	_clock += delta
	if _phase == 0 and _clock >= START_DELAY:
		_phase = 1
		_status.text = "Watching..."
		started.emit()
	elif _phase == 1:
		_remaining = maxf(0.0, _remaining - delta)
		_update_ring()
		if forced_result != "" and _clock >= START_DELAY + 0.8:
			_finish(_forced_to_result())
		elif _remaining <= 0.0:
			_phase = 2
			_status.text = "Ad complete!"
			_clock = 0.0
	elif _phase == 2 and _clock >= 0.5:
		_finish(AdTypes.Result.SUCCESS)


var _paused_by_focus := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_paused_by_focus = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_paused_by_focus = false


func _forced_to_result() -> AdTypes.Result:
	match forced_result:
		"fail": return AdTypes.Result.FAILED
		"cancel": return AdTypes.Result.CANCELLED
		"show_error": return AdTypes.Result.SHOW_ERROR
	return AdTypes.Result.SUCCESS


func _update_ring() -> void:
	_ring.fraction = 1.0 - _remaining / AD_SECONDS
	_ring.text = str(ceili(_remaining)) if _remaining > 0.0 else "OK"


func _finish(result: AdTypes.Result) -> void:
	if _done:
		return
	_done = true
	finished.emit(result)


## If the screen that owns this overlay disappears mid-ad, count it as cancelled. Without this the ad system would
## stay "busy" forever and no later ad could be shown.
func _exit_tree() -> void:
	_finish(AdTypes.Result.CANCELLED)
