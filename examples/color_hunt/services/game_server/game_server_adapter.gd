class_name ColorHuntGameServerAdapter
extends RefCounted

signal connected()
signal disconnected()
signal state_received(snapshot: Dictionary)
signal error_received(message_key: String)

var player_id := ""
var _is_connected := false
var mode := "unknown"


func _init(p_mode: String) -> void:
	mode = p_mode


func initialize() -> Variant:
	return HostedayError.new("game_server_unconfigured", 501)


func join_player(user_id: String, display_name: String) -> Dictionary:
	player_id = user_id
	return {}


func leave_player(_user_id: String) -> void:
	_is_connected = false
	disconnected.emit()


func send_input(_direction: Vector2, _sequence: int) -> void:
	pass


func poll(_delta: float) -> void:
	pass


func is_connected_to_authority() -> bool:
	return _is_connected


func dispose() -> void:
	_is_connected = false
