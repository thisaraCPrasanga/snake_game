class_name SkillsScreen
extends ScreenBase
## Skill mastery: one card per skill with its level, progress, what it does now and at the next level, and a TRAIN button.

var _list: VBoxContainer


func build() -> void:
	mascot_context = &"skills"
	set_header("My powers")
	var guide := UIKit.label("Powers help you stay safe. Use them to make them stronger.", 24, DS.TEXT)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(guide)
	var intro := UIKit.label("Upgrades cost coins. Playing also helps you practise!", DS.FONT_SMALL, DS.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", DS.SPACE_MD)
	content.add_child(_list)
	_rebuild()


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
		_list.remove_child(child)
	for id in SkillMastery.SKILLS:
		_list.add_child(_make_card(id))
	refresh_coins()


func _make_card(id: StringName) -> Control:
	var progress := SkillMastery.progress(id)
	var level := int(progress["level"])
	var master := level >= SkillMastery.MAX_LEVEL
	var color := DS.GOLD if master else DS.PRIMARY
	var def := GameData.by_id("powerups", id)
	var panel := UIKit.panel(color, DS.PANEL, master)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(row)

	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(84, 84)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_theme_stylebox_override("panel", Skins.box(color, Skins.Kind.TILE, 20))
	var center := CenterContainer.new()
	tile.add_child(center)
	center.add_child(SkillIcon.new(id, color, 56.0))
	row.add_child(tile)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	row.add_child(body)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DS.SPACE_SM)
	body.add_child(head)
	head.add_child(UIKit.title(str(def["name"]), DS.FONT_BODY + 2, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var chip := Chip.new("Level %d" % level, color, &"star" if master else &"")
	chip.font_size = 17
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)

	var bar := NeonBar.new(color, 14.0)
	bar.value = float(progress["fraction"])
	body.add_child(bar)
	var counter := "MASTERED!" if master else "%d / %d practice uses" % [int(progress["points"]), int(progress["next"])]
	body.add_child(UIKit.label(counter, DS.FONT_TINY + 2, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var meaning := UIKit.label(str(def["desc"]), 24, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(meaning)
	var now := UIKit.label(SkillMastery.describe(id, level), DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(now)
	if not master:

		var cost := SkillMastery.train_cost(id)
		var train := UIKit.button("Upgrade: %d coins" % cost, DS.GOLD, Vector2(0, 60), 22)
		train.disabled = int(Save.profile["coins"]) < cost
		train.pressed.connect(func() -> void: _on_train(id, train))
		body.add_child(train)
	return panel


func _on_train(id: StringName, button: Button) -> void:
	var result := SkillMastery.train(id)
	if not bool(result["ok"]):
		return
	Audio.play(&"powerup", 1.1)
	UIKit.vibrate(20)
	BurstFx.play(self, button.global_position - global_position + button.size * 0.5, DS.GOLD, 20)
	var gained := int(result["level"])
	_rebuild()
	if gained > 0:
		Audio.play(&"victory")
		RewardFlash.play(self, [str(GameData.by_id("powerups", id)["name"]), "LV %d  %s" % [gained, SkillMastery.LEVEL_NAMES[gained - 1]]], DS.GOLD, "SKILL UP!")
