class_name CollectionScreen
extends ScreenBase
## Cosmetics: snake skins, trail effects and arena themes.

const TABS := [
	{"table": "skins", "category": "skins", "slot": "skin", "label": "Colors"},
	{"table": "trails", "category": "trails", "slot": "trail", "label": "Trails"},
	{"table": "themes", "category": "themes", "slot": "theme", "label": "Backgrounds"},
]

var _tab := 0
var _grid: GridContainer
var _dna_box: VBoxContainer
var _dna_timer := 0.0


func build() -> void:
	mascot_context = &"collection"
	set_header("Dress up")
	var guide := UIKit.label("Choose colors and trails for your snake.", 24, DS.TEXT)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(guide)
	var dna_panel := UIKit.panel(DS.SUCCESS)
	content.add_child(dna_panel)
	_dna_box = VBoxContainer.new()
	_dna_box.add_theme_constant_override("separation", DS.SPACE_SM)
	dna_panel.add_child(_dna_box)
	Ads.ad_finished.connect(func(_placement: StringName, _result: AdTypes.Result) -> void: _refresh_dna())
	_refresh_dna()
	var labels: Array[String] = []
	for tab: Dictionary in TABS:
		labels.append(tab["label"])
	var tabs := Segmented.new(labels, 0, DS.ACCENT)
	tabs.selected_changed.connect(func(i: int) -> void:
		_tab = i
		_rebuild())
	content.add_child(tabs)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", DS.SPACE_MD)
	_grid.add_theme_constant_override("v_separation", DS.SPACE_MD)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_grid)
	_rebuild()


func _process(delta: float) -> void:
	_dna_timer -= delta
	if _dna_timer <= 0.0:
		_dna_timer = 0.5
		_update_dna_button()


var _dna_button: Button
var _dna_note: Label


func _refresh_dna() -> void:
	for child in _dna_box.get_children():
		child.queue_free()
		_dna_box.remove_child(child)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DS.SPACE_SM)
	head.add_child(IconRect.new(&"length", DS.SUCCESS, 36.0))
	var title := UIKit.title("Secret snake puzzle", DS.FONT_BODY, DS.SUCCESS, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Chip.new("%d / %d" % [DnaManager.fragments(), DnaManager.required()], DS.SUCCESS, &"xp"))
	_dna_box.add_child(head)
	var bar := NeonBar.new(DS.SUCCESS, 18.0)
	bar.segments = DnaManager.required()
	bar.value = float(DnaManager.fragments()) / float(DnaManager.required())
	_dna_box.add_child(bar)
	if DnaManager.is_unlocked():
		var unlocked_note := UIKit.label("Puzzle finished! Find Helix in Colors below.", DS.FONT_SMALL, DS.SUCCESS)
		unlocked_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dna_box.add_child(unlocked_note)
		_dna_button = null
		return
	var info := UIKit.label("Collect 10 pieces for a new look. Play long runs, beat bosses, or try the bonus world.", DS.FONT_SMALL, DS.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dna_box.add_child(info)
	_dna_button = UIKit.button("Watch ad: get 1 puzzle piece", DS.SUCCESS, Vector2(0, DS.BUTTON_MAIN - 8), 24, &"play")
	_dna_button.pressed.connect(_on_dna_ad)
	_dna_box.add_child(_dna_button)
	_dna_note = UIKit.label("", DS.FONT_TINY + 3, DS.MUTED)
	_dna_box.add_child(_dna_note)
	_update_dna_button()
	if Ads.can_offer(DnaManager.PLACEMENT):
		Ads.track_offer(DnaManager.PLACEMENT)


func _update_dna_button() -> void:
	if _dna_button == null or not is_instance_valid(_dna_button):
		return
	var status := Ads.status(DnaManager.PLACEMENT)
	_dna_button.disabled = not status["ok"]
	_dna_note.text = "Watch a rewarded video to receive +1 DNA fragment. (%d left today)" % Ads.uses_left_today(DnaManager.PLACEMENT) if status["ok"] else str(status["reason"])


func _on_dna_ad() -> void:
	Ads.show(DnaManager.PLACEMENT, self, func() -> void:
		var unlocked := DnaManager.grant_ad_fragment()
		RewardFlash.play(self, ["+1 DNA FRAGMENT", "%d / %d" % [DnaManager.fragments(), DnaManager.required()]], DS.SUCCESS)
		if unlocked:
			UIFx.after(self, 2.0, func() -> void:
				RewardFlash.play(self, ["HELIX SKIN"], DS.SUCCESS, "SECRET SNAKE UNLOCKED")
				_rebuild())
		_refresh_dna())


func _rebuild() -> void:
	for child in _grid.get_children():
		child.queue_free()
		_grid.remove_child(child)
	var tab: Dictionary = TABS[_tab]
	for item: Dictionary in GameData.table(tab["table"]):
		if bool(item.get("world_only", false)):
			continue
		if bool(item.get("secret", false)) and not Save.is_unlocked(str(tab["category"]), str(item["id"])):
			continue
		_grid.add_child(_make_card(item, tab))
	UIFx.stagger.call_deferred(_grid.get_children(), 0.04, 0.4)


func _make_card(item: Dictionary, tab: Dictionary) -> Control:
	var id := str(item["id"])
	var unlocked := Save.is_unlocked(tab["category"], id)
	var equipped := Save.equipped(tab["slot"]) == id
	var panel := UIKit.panel(DS.SUCCESS if equipped else DS.ACCENT, DS.PANEL, equipped)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DS.SPACE_SM)
	panel.add_child(box)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 110)
	box.add_child(holder)
	var preview := SnakePreview.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match tab["table"]:
		"skins": preview.show_skin(item)
		"trails": preview.show_trail(item)
		_: preview.show_theme(item)
	preview.locked = not unlocked
	holder.add_child(preview)
	if not unlocked:
		UIKit.center_icon(holder, &"lock", DS.INK, 40.0)

	box.add_child(UIKit.title(str(item["name"]), DS.FONT_BODY - 2, DS.TEXT))
	var cost := int(item["cost"])
	var action := UIKit.button("", DS.GOLD if (not equipped and not unlocked) else DS.SUCCESS, Vector2(0, 60), 22)
	if equipped:
		action.text = "Using this"
		action.disabled = true
		UIKit.keep_colour_when_disabled(action, DS.SUCCESS)
	elif unlocked:
		action.text = "Use this"
	else:
		action.text = "Buy: " + Config.format_number(cost)
		UIKit.add_icon(action, &"coin", DS.GOLD, 30.0)
		action.disabled = int(Save.profile["coins"]) < cost
		if action.disabled:
			UIKit.keep_colour_when_disabled(action, DS.GOLD)
			action.modulate.a = 0.75  # clearly "not yet", but still readable
	action.pressed.connect(func() -> void:
		if unlocked or Save.spend_coins(cost):
			var was_locked := not unlocked
			Save.unlock(tab["category"], id)
			Save.equip(tab["slot"], id)
			Audio.play(&"victory" if was_locked else &"powerup")
			if was_locked:
				BurstFx.play(self, panel.global_position - global_position + panel.size * 0.5, DS.GOLD, 40)
			refresh_coins()
			_rebuild())
	box.add_child(action)
	return panel
