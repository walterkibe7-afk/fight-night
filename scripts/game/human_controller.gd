class_name HumanController
extends RefCounted
## Reads keyboard / gamepad actions (desktop) and the touch overlay state (mobile).

var player_index := 0
var prefix := "p1"


func _init(p_index: int = 0) -> void:
	player_index = p_index
	prefix = "p1" if p_index == 0 else "p2"


func get_input(_fighter, _delta: float) -> Dictionary:
	var touch: Dictionary = GameInput.get_touch(player_index)
	var out := {}
	for a in GameInput.ACTIONS:
		var action := prefix + "_" + a
		var v := false
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			v = true
		if bool(touch.get(a, false)):
			v = true
		out[a] = v
	return out
