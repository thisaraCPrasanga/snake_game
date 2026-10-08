class_name InputSetup
extends RefCounted
## Registers gameplay input actions in code so bindings can be made configurable later.

const BINDINGS := {
	&"move_up": [KEY_UP, KEY_W],
	&"move_down": [KEY_DOWN, KEY_S],
	&"move_left": [KEY_LEFT, KEY_A],
	&"move_right": [KEY_RIGHT, KEY_D],
	&"ability_1": [KEY_SPACE, KEY_1, KEY_J],
	&"ability_2": [KEY_E, KEY_2, KEY_K],
	&"special": [KEY_Q, KEY_F, KEY_SHIFT],
	&"pause": [KEY_ESCAPE, KEY_P],
}


static func register() -> void:
	for action: StringName in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: int in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
