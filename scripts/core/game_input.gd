extends Node
## Global input setup. Touch controls are the primary mobile input; keyboard and
## gamepad bindings are registered as a convenience for desktop testing.

const ACTIONS := ["left", "right", "up", "down", "light", "heavy", "special", "super"]
const P1_KEYS := {
	"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S],
	"light": [KEY_F], "heavy": [KEY_G], "special": [KEY_H], "super": [KEY_T],
}
const P2_KEYS := {
	"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN],
	"light": [KEY_J, KEY_KP_1], "heavy": [KEY_K, KEY_KP_2], "special": [KEY_L, KEY_KP_3], "super": [KEY_O, KEY_KP_5],
}

## Touch input state written by TouchControls and read by HumanController.
var p1_touch: Dictionary = {}
var p2_touch: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_actions()
	reset_touch()


func _setup_actions() -> void:
	for prefix in ["p1", "p2"]:
		for a in ACTIONS:
			var action := "%s_%s" % [prefix, a]
			if InputMap.has_action(action):
				InputMap.erase_action(action)
			InputMap.add_action(action, 0.35)
	# pause
	if InputMap.has_action("game_pause"):
		InputMap.erase_action("game_pause")
	InputMap.add_action("game_pause", 0.5)
	_key("game_pause", KEY_ESCAPE)
	_key("game_pause", KEY_P)
	_joy_button("game_pause", JOY_BUTTON_START, 0)

	for a in ACTIONS:
		# keyboard
		for k in P1_KEYS[a]:
			_key("p1_" + a, k)
		for k in P2_KEYS[a]:
			_key("p2_" + a, k)
		# gamepad 0 -> P1, gamepad 1 -> P2
		_joy_button("p1_" + a, _joy_action_button(a), 0)
		_joy_button("p2_" + a, _joy_action_button(a), 1)
	_joy_axis("p1_left", JOY_AXIS_LEFT_X, -1.0, 0)
	_joy_axis("p1_right", JOY_AXIS_LEFT_X, 1.0, 0)
	_joy_axis("p1_up", JOY_AXIS_LEFT_Y, -1.0, 0)
	_joy_axis("p1_down", JOY_AXIS_LEFT_Y, 1.0, 0)
	_joy_axis("p2_left", JOY_AXIS_LEFT_X, -1.0, 1)
	_joy_axis("p2_right", JOY_AXIS_LEFT_X, 1.0, 1)
	_joy_axis("p2_up", JOY_AXIS_LEFT_Y, -1.0, 1)
	_joy_axis("p2_down", JOY_AXIS_LEFT_Y, 1.0, 1)
	# d-pad directions
	_joy_button("p1_left", JOY_BUTTON_DPAD_LEFT, 0)
	_joy_button("p1_right", JOY_BUTTON_DPAD_RIGHT, 0)
	_joy_button("p1_up", JOY_BUTTON_DPAD_UP, 0)
	_joy_button("p1_down", JOY_BUTTON_DPAD_DOWN, 0)
	_joy_button("p2_left", JOY_BUTTON_DPAD_LEFT, 1)
	_joy_button("p2_right", JOY_BUTTON_DPAD_RIGHT, 1)
	_joy_button("p2_up", JOY_BUTTON_DPAD_UP, 1)
	_joy_button("p2_down", JOY_BUTTON_DPAD_DOWN, 1)


func _joy_action_button(a: String) -> int:
	match a:
		"light": return JOY_BUTTON_X
		"heavy": return JOY_BUTTON_Y
		"special": return JOY_BUTTON_A
		"super": return JOY_BUTTON_B
	return -1


func _key(action: String, keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _joy_button(action: String, button: int, device: int) -> void:
	if button < 0:
		return
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.device = device
	InputMap.action_add_event(action, ev)


func _joy_axis(action: String, axis: int, value: float, device: int) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	ev.device = device
	InputMap.action_add_event(action, ev)


func reset_touch() -> void:
	p1_touch = _empty_state()
	p2_touch = _empty_state()


func _empty_state() -> Dictionary:
	var d := {}
	for a in ACTIONS:
		d[a] = false
	return d


func get_touch(player: int) -> Dictionary:
	return p1_touch if player == 0 else p2_touch


func clear_touch(player: int) -> void:
	var d := p1_touch if player == 0 else p2_touch
	for a in ACTIONS:
		d[a] = false
