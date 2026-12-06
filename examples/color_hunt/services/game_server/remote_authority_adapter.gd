class_name ColorHuntRemoteAuthorityAdapter
extends ColorHuntGameServerAdapter

var endpoint := ""
var access_token := ""
var protocol_version := 1
var socket := WebSocketPeer.new()
var reconnect_delay := 1.0
var reconnect_at := 0.0
var last_snapshot := 0
var _pending_join: Dictionary = {}
var _join_sent := false


func _init(game_server_url: String) -> void:
	super("remote")
	endpoint = game_server_url


func initialize() -> Variant:
	if endpoint.is_empty():
		error_received.emit("game_server_unconfigured")
		return HostedayError.new("game_server_unconfigured", 501)
	return await connect_socket()


func connect_socket() -> Variant:
	var error := socket.connect_to_url(endpoint)
	if error != OK:
		error_received.emit("game_server_connection_failed")
		_schedule_reconnect()
		return HostedayError.new("game_server_connection_failed")
	return null


func join_player(user_id: String, display_name: String) -> Dictionary:
	player_id = user_id
	_pending_join = {
		"user_id": user_id,
		"display_name": display_name,
	}
	_send_join_if_ready()
	return {}


func leave_player(_user_id: String) -> void:
	_send({
		"version": protocol_version,
		"type": "leave",
		"player_id": player_id,
	})
	_pending_join.clear()
	_join_sent = false
	socket.close(1000, "Client leave")
	_is_connected = false


func send_input(direction: Vector2, sequence: int) -> void:
	if not _is_connected:
		return
	_send({
		"version": protocol_version,
		"type": "input",
		"player_id": player_id,
		"sequence": sequence,
		"direction": [direction.x, direction.y],
	})


func poll(_delta: float) -> void:
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			_send_join_if_ready()
			while socket.get_available_packet_count() > 0:
				_handle_packet(socket.get_packet())
		WebSocketPeer.STATE_CLOSED:
			if _is_connected or _join_sent:
				_is_connected = false
				_join_sent = false
				disconnected.emit()
				_schedule_reconnect()
	if reconnect_at > 0.0 and Time.get_unix_time_from_system() >= reconnect_at:
		reconnect_at = 0.0
		connect_socket()


func _send_join_if_ready() -> void:
	if _join_sent or _pending_join.is_empty() or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_send({
		"version": protocol_version,
		"type": "join",
		"access_token": access_token,
		"player_id": _pending_join.user_id,
		"display_name": _pending_join.display_name,
	})
	_join_sent = true


func _handle_packet(packet: PackedByteArray) -> void:
	var message: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if not message is Dictionary or int(message.get("version", 0)) != protocol_version:
		error_received.emit("game_server_protocol_error")
		return
	if message.get("type") == "joined":
		_is_connected = true
		reconnect_delay = 1.0
		connected.emit()
		return
	if message.get("type") == "snapshot":
		var snapshot: Dictionary = message.get("snapshot", {})
		var version := int(snapshot.get("version", 0))
		if version >= last_snapshot:
			last_snapshot = version
			state_received.emit(snapshot)
		return
	if message.get("type") == "error":
		error_received.emit(str(message.get("code", "game_server_error")))


func _send(message: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(message))


func _schedule_reconnect() -> void:
	if reconnect_at > 0.0:
		return
	reconnect_at = Time.get_unix_time_from_system() + reconnect_delay
	reconnect_delay = minf(reconnect_delay * 2.0, 30.0)
