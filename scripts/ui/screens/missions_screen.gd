class_name MissionsScreen
extends ScreenBase

const STAT_ICONS := {
	"orbs": &"orb", "time": &"time", "kills": &"kills", "length": &"length", "combo": &"combo",
	"score": &"trophy", "powerups": &"bolt", "shifts": &"bolt", "bosses": &"trophy", "no_shield_time": &"time",
}

var _pool := "daily"
var _list: VBoxContainer
var _tabs: Segmented
var _toast: Label


func build() -> void:
	mascot_context = &"missions"
	set_header("Little goals")
	var guide := UIKit.label("Finish a goal while playing, then collect your gift.", 24, DS.TEXT)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(guide)
	_tabs = Segmented.new(_tab_labels(), 0, DS.ORANGE_ACCENT)
	_tabs.selected_changed.connect(func(i: int) -> void:
		_pool = "daily" if i == 0 else "regular"
		_rebuild())
	content.add_child(_tabs)
	_toast = UIKit.label("", DS.FONT_BODY, DS.SUCCESS, HORIZONTAL_ALIGNMENT_CENTER, true)
	_toast.visible = false
	content.add_child(_toast)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", DS.SPACE_MD)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_list)
	_rebuild()


func _tab_labels() -> Array[String]:
	var daily_ready := 0
	var regular_ready := 0
	for entry in MissionManager.list("daily"):
		if entry["done"] and not entry["claimed"]:
			daily_ready += 1
	for entry in MissionManager.list("regular"):
		if entry["done"] and not entry["claimed"]:
			regular_ready += 1
	return ["DAILY" + (" (%d)" % daily_ready if daily_ready > 0 else ""), "REGULAR" + (" (%d)" % regular_ready if regular_ready > 0 else "")]


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
		_list.remove_child(child)
	if _pool == "daily":
		_list.add_child(UIKit.label("New missions in %s" % _time_to_midnight(), DS.FONT_SMALL, DS.MUTED))
	for entry in MissionManager.list(_pool):
		_list.add_child(_make_card(entry))
	UIFx.stagger.call_deferred(_list.get_children(), 0.06, 0.5)


func _time_to_midnight() -> String:
	var now := Time.get_time_dict_from_system()
	var seconds_left := 86400 - (int(now["hour"]) * 3600 + int(now["minute"]) * 60 + int(now["second"]))
	return "%dh %02dm" % [seconds_left / 3600, (seconds_left % 3600) / 60]


func _make_card(entry: Dictionary) -> Control:
	var def: Dictionary = entry["def"]
	var done: bool = entry["done"]
	var claimed: bool = entry["claimed"]
	var accent := DS.SUCCESS if done and not claimed else DS.ORANGE_ACCENT
	var panel := UIKit.panel(accent, DS.PANEL, done and not claimed)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(head)
	head.add_child(IconRect.new(STAT_ICONS.get(def["stat"], &"orb"), accent, 38.0))
	var name_label := UIKit.title(str(def.get("name", "MISSION")), DS.FONT_BODY, accent if not claimed else DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	if claimed:
		head.add_child(Chip.new("DONE", DS.MUTED, &"check"))
	elif done:
		head.add_child(Chip.new("READY", DS.SUCCESS, &"check"))

	var description := UIKit.label(str(def["title"]), DS.FONT_BODY - 2, DS.TEXT if not claimed else DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(description)

	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", DS.SPACE_MD)
	box.add_child(progress_row)
	var bar := NeonBar.new(accent, 20.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_row.add_child(bar)
	var fraction := float(entry["progress"]) / float(def["target"])
	var tween := create_tween()
	tween.tween_property(bar, "value", fraction, 0.7).set_delay(0.15).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var amount := UIKit.label("%s / %s" % [Config.format_number(int(entry["progress"])), Config.format_number(int(def["target"]))], DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, true)
	amount.custom_minimum_size = Vector2(120, 0)
	progress_row.add_child(amount)

	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", DS.SPACE_SM)
	box.add_child(reward_row)
	reward_row.add_child(UIKit.label("REWARD", DS.FONT_TINY + 1, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	reward_row.add_child(Chip.new("+%d" % int(def["coins"]), DS.GOLD, &"coin"))
	reward_row.add_child(Chip.new("+%d XP" % int(def["xp"]), DS.SECONDARY, &"xp"))
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_row.add_child(filler)
	if not claimed:
		var claim := UIKit.button("Get gift", DS.SUCCESS, Vector2(170, 56), 24)
		claim.disabled = not done
		if done:
			UIFx.pulse(claim, 0.8, 1.2)
		claim.pressed.connect(func() -> void:
			var level_before := int(Save.profile["level"])
			var paid := MissionManager.claim(str(def["id"]))
			if not paid.is_empty():
				if int(paid.get("levels", 0)) > 0:
					LevelUpPanel.play(self, level_before, int(Save.profile["level"]))
				Audio.play(&"victory")
				_toast.text = "+%d COINS   +%d XP" % [paid["coins"], paid["xp"]]
				_toast.visible = true
				UIFx.pop_in(_toast, 0.7, 0.3)
				refresh_coins()
				_tabs.options = _tab_labels()
				_tabs.queue_redraw()
				_rebuild())
		reward_row.add_child(claim)
	return panel
