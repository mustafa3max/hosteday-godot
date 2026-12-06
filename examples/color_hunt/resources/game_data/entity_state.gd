class_name ColorHuntEntityState
extends RefCounted

var id := ""
var display_name := ""
var is_bot := false
var position := Vector2.ZERO
var velocity := Vector2.ZERO
var body_color := 0
var target_color := 0
var captures := 0
var protection_until := 0.0
var ai_state := "SearchingTarget"
var last_input_sequence := 0


func to_dictionary() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_bot": is_bot,
		"position": [position.x, position.y],
		"velocity": [velocity.x, velocity.y],
		"body_color": body_color,
		"target_color": target_color,
		"captures": captures,
		"protection_remaining": maxf(0.0, protection_until - Time.get_unix_time_from_system()),
		"ai_state": ai_state,
		"last_input_sequence": last_input_sequence,
	}


static func from_dictionary(value: Dictionary) -> ColorHuntEntityState:
	var state := ColorHuntEntityState.new()
	state.id = str(value.get("id", ""))
	state.display_name = str(value.get("display_name", ""))
	state.is_bot = bool(value.get("is_bot", false))
	var position: Variant = value.get("position", [0, 0])
	var velocity: Variant = value.get("velocity", [0, 0])
	if position is Array and position.size() == 2:
		state.position = Vector2(float(position[0]), float(position[1]))
	if velocity is Array and velocity.size() == 2:
		state.velocity = Vector2(float(velocity[0]), float(velocity[1]))
	state.body_color = int(value.get("body_color", 0))
	state.target_color = int(value.get("target_color", 0))
	state.captures = int(value.get("captures", 0))
	state.ai_state = str(value.get("ai_state", "SearchingTarget"))
	state.last_input_sequence = int(value.get("last_input_sequence", 0))
	var remaining := float(value.get("protection_remaining", 0.0))
	state.protection_until = Time.get_unix_time_from_system() + maxf(0.0, remaining)
	return state
