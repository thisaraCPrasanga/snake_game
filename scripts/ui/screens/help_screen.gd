class_name HelpScreen
extends ScreenBase
## Picture-led instructions, available from the menu at any time.

func build() -> void:
	set_header("How to play", false)
	var friend := Mascot.new(Vector2(240, 140))
	friend.interactive = false
	friend.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(friend)
	content.add_child(UIKit.title("Let's grow together!", 34, DS.TEXT))
	_add_step("1. Turn your snake", "Swipe or tap the arrows." if OS.has_feature("mobile") else "Press the arrow keys or WASD.", &"gamepad", DS.PRIMARY)
	if OS.has_feature("mobile"):
		var demo := ControlDemo.new(ControlDemo.Kind.BOTH)
		demo.active = true
		content.add_child(demo)
	_add_step("2. Eat glowing dots", "Each dot makes you longer and earns points.", &"orb", DS.GOLD)
	_add_step("3. Stay safe", "Don't bump into walls, your tail, or enemy heads.", &"heart", DS.ACCENT)
	_add_step("4. Try an adventure", "In Survival, the arena changes! A warning tells you what comes next.", &"modes", DS.PRIMARY)
	var power_help := "Powers you collect line up under the arena. Tap one to use it. Two of a kind stack: x2!" if OS.has_feature("mobile") else "Powers you collect line up under the arena. Click one, or press Space / E, to use it."
	_add_step("5. Use a power", power_help, &"bolt", DS.GOLD)
	_add_step("6. Beat the big snake", "Eat a gold dot, then bump the big snake with your head. Empty its health bar to win!", &"kills", DS.ACCENT)
	var note := UIKit.label("Start with Classic + Easy. Take your time!", DS.FONT_BODY, DS.TEXT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(note)
	var play := UIKit.primary_button("Let's play!", DS.PRIMARY)
	play.pressed.connect(func() -> void: navigate.emit(&"play", {"mode": str(Save.data["selected_mode"])}))
	footer.add_child(play)

func _add_step(heading: String, explanation: String, icon: StringName, color: Color) -> void:
	var panel := UIKit.panel(color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	panel.add_child(row)
	var picture := IconRect.new(icon, color, 64.0)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var title := UIKit.title(heading, 28, color, HORIZONTAL_ALIGNMENT_LEFT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	var caption := UIKit.label(explanation, 24, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(caption)
	content.add_child(panel)
