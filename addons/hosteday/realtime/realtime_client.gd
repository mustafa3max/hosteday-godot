class_name HostedayRealtimeClient
extends RefCounted

signal connection_state_changed(state: String)
signal event_received(channel_name: String, event: HostedayRealtimeEvent)
signal error_received(error: HostedayError)

const PONG_TIMEOUT := 30.0
const MIN_RECONNECT_DELAY := 1.0
const MAX_RECONNECT_DELAY := 30.0

var config: HostedayConfig
var http: HostedayHttpClient
var auth: HostedayAuth
var connection_state := "DISCONNECTED"
var is_connected := false
var socket_id := ""
var channels: Dictionary = {}
var pending_subscriptions: Array[String] = []
var last_error: HostedayError
var _socket := WebSocketPeer.new()
var _last_activity := 0.0
var _last_ping := 0.0
var _pong_deadline := 0.0
var _activity_timeout := 120.0
var _manual_disconnect := false
var _connecting := false
var _reconnect_at := 0.0
var _reconnect_delay := MIN_RECONNECT_DELAY
var _subscribing: Dictionary = {}


func _init(
		p_config: HostedayConfig,
		p_http: HostedayHttpClient,
		p_auth: HostedayAuth,
		) -> void:
	config = p_config
	http = p_http
	auth = p_auth


func websocket_url() -> String:
	return "%s://%s:%d/app/%s?protocol=7&client=hosteday-godot&version=1.0.0&flash=false" % [
		config.realtime_scheme,
		config.realtime_host,
		config.realtime_port,
		config.realtime_app_key,
	]


func connect_realtime() -> Variant:
	if is_connected or _connecting:
		return null
	if config.realtime_host.is_empty() or config.realtime_app_key.is_empty():
		return HostedayError.new("Realtime host and app key are required.")
	_manual_disconnect = false
	_connecting = true
	_set_state("CONNECTING")
	var error := _socket.connect_to_url(websocket_url())
	if error != OK:
		_connecting = false
		var hosteday_error := HostedayError.new("WebSocket connect failed with code %d." % error)
		_report_error(hosteday_error)
		_schedule_reconnect()
		return hosteday_error
	var tree := Engine.get_main_loop() as SceneTree
	var deadline := Time.get_ticks_msec() + 15000
	while _connecting and Time.get_ticks_msec() < deadline:
		await tree.process_frame
		_process_socket()
	if is_connected:
		_reconnect_delay = MIN_RECONNECT_DELAY
		return null
	_connecting = false
	return last_error if last_error != null else HostedayError.new("Realtime connection timed out.")


func disconnect_realtime() -> void:
	_manual_disconnect = true
	_connecting = false
	for channel_name in channels:
		(channels[channel_name] as HostedayChannel).dispose()
		if is_connected:
			_send({
				"event": "pusher:unsubscribe",
				"data": {"channel": channel_name},
			})
	_socket.close(1000, "Client disconnect")
	_reset_connection()
	channels.clear()
	pending_subscriptions.clear()


func listen_public(channel_name: String) -> HostedayChannel:
	return _subscribe_channel(_normalize_channel(channel_name, "public"), HostedayChannel.ChannelType.PUBLIC)


func listen_private(channel_name: String) -> HostedayChannel:
	return _subscribe_channel(_normalize_channel(channel_name, "private"), HostedayChannel.ChannelType.PRIVATE)


func subscribe_presence(channel_name: String) -> HostedayChannel:
	return _subscribe_channel(_normalize_channel(channel_name, "presence"), HostedayChannel.ChannelType.PRESENCE)


func unsubscribe(channel_name: String) -> void:
	var found := ""
	for name in channels:
		if name == channel_name or _strip_prefix(name) == _strip_prefix(channel_name):
			found = name
			break
	if found.is_empty():
		return
	var channel: HostedayChannel = channels[found]
	channel.dispose()
	channels.erase(found)
	pending_subscriptions.erase(found)
	if is_connected:
		_send({
			"event": "pusher:unsubscribe",
			"data": {"channel": found},
		})


func publish_public_event(channel: String, event: String, payload: Dictionary) -> Variant:
	return await http.post_request("/api/realtime/events/public", {
		"channel": channel.strip_edges(),
		"event": event,
		"payload": payload,
	})


func publish_private_event(channel: String, event: String, payload: Dictionary) -> Variant:
	return await http.post_request("/api/realtime/events/private", {
		"channel": channel.strip_edges(),
		"event": event,
		"payload": payload,
	}, {"with_auth": true})


func publish_presence_event(channel: String, event: String, payload: Dictionary) -> Variant:
	return await http.post_request("/api/realtime/events/presence", {
		"channel": channel.strip_edges(),
		"event": event,
		"payload": payload,
	}, {"with_auth": true})


func refresh_authentication() -> void:
	if not is_connected:
		return
	for name in channels:
		var channel: HostedayChannel = channels[name]
		if channel.type != HostedayChannel.ChannelType.PUBLIC:
			channel.is_subscribed = false
			_subscribe_on_socket(channel)


func whisper(channel_name: String, event_name: String, payload: Dictionary) -> Variant:
	var channel: HostedayChannel = channels.get(channel_name)
	if channel == null or not channel.is_subscribed:
		return HostedayError.new("Whisper requires an active subscribed private/presence channel.", 409)
	var name := event_name.strip_edges()
	if name.is_empty():
		return HostedayError.new("Whisper event name is required.", 422)
	_send({
		"event": name if name.begins_with("client-") else "client-" + name,
		"channel": channel.name,
		"data": payload,
	})
	return null


func poll(delta: float) -> void:
	_last_activity += delta
	_last_ping += delta
	_process_socket()
	if not _manual_disconnect and not is_connected and _reconnect_at > 0.0 and Time.get_unix_time_from_system() >= _reconnect_at:
		_reconnect_at = 0.0
		connect_realtime()
	if is_connected and _pong_deadline > 0.0 and Time.get_unix_time_from_system() >= _pong_deadline:
		_report_error(HostedayError.new("Pusher pong timeout; reconnecting."))
		_socket.close(4200, "Pong timeout")
		_reset_connection()
		_schedule_reconnect()
	elif is_connected and _last_ping >= _activity_timeout:
		_send({"event": "pusher:ping", "data": {}})
		_last_ping = 0.0
		_pong_deadline = Time.get_unix_time_from_system() + PONG_TIMEOUT


func _process_socket() -> void:
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			while _socket.get_available_packet_count() > 0:
				_handle_raw_packet(_socket.get_packet())
		WebSocketPeer.STATE_CLOSED:
			if is_connected or _connecting:
				var close_code := _socket.get_close_code()
				_reset_connection()
				if not _manual_disconnect:
					_report_error(HostedayError.new("Realtime socket closed with code %d." % close_code))
					_schedule_reconnect()


func _handle_raw_packet(packet: PackedByteArray) -> void:
	_last_activity = 0.0
	_last_ping = 0.0
	var decoded: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if not decoded is Dictionary or str(decoded.get("event", "")).is_empty():
		return
	var raw_event := str(decoded.event)
	var event_name := _normalize_event_name(raw_event)
	var channel_name := str(decoded.get("channel", ""))
	var payload := _decode_payload(decoded.get("data", {}))
	if event_name == "pusher:connection_established":
		socket_id = str(payload.get("socket_id", ""))
		_activity_timeout = min(float(payload.get("activity_timeout", 120.0)), 120.0)
		_connecting = false
		is_connected = true
		_pong_deadline = 0.0
		_set_state("CONNECTED")
		_resubscribe()
		return
	if event_name == "pusher:pong":
		_pong_deadline = 0.0
		return
	if event_name == "pusher:ping":
		_send({"event": "pusher:pong", "data": {}})
		return
	if event_name == "pusher:error":
		_report_error(HostedayError.new(str(payload.get("message", "Pusher protocol error."))))
		return
	if channel_name.is_empty():
		return
	var channel: HostedayChannel = channels.get(channel_name)
	var realtime_event := HostedayRealtimeEvent.new(event_name, channel_name, payload, decoded)
	if channel != null:
		channel.dispatch(realtime_event)
		if event_name == "pusher:subscription_succeeded":
			_set_state("SUBSCRIBED")
	event_received.emit(channel_name, realtime_event)


func _subscribe_channel(name: String, type: HostedayChannel.ChannelType) -> HostedayChannel:
	var channel: HostedayChannel = channels.get(name)
	if channel != null:
		return channel
	channel = HostedayChannel.new(name, type, self)
	channels[name] = channel
	if is_connected:
		_subscribe_on_socket(channel)
	else:
		_pending(name)
	return channel


func _subscribe_on_socket(channel: HostedayChannel) -> void:
	if _subscribing.get(channel.name, false) or channel.is_subscribed:
		return
	_subscribing[channel.name] = true
	await _authorize_and_send(channel)
	_subscribing[channel.name] = false


func _authorize_and_send(channel: HostedayChannel) -> void:
	var data := {"channel": channel.name}
	if channel.type != HostedayChannel.ChannelType.PUBLIC:
		if auth.get_access_token().is_empty():
			_report_error(HostedayError.new("A user token is required for private channels.", 401))
			return
		_set_state("SUBSCRIBING")
		var response: Variant = await http.post_form("/api/broadcasting/auth-manual", {
			"socket_id": socket_id,
			"channel_name": channel.name,
		}, {"with_auth": true})
		if response is HostedayError:
			_report_error(response)
			return
		var auth_data: Variant = response.get("data", response)
		if not auth_data is Dictionary or str(auth_data.get("auth", "")).is_empty():
			_report_error(HostedayError.new("Broadcasting authorization response is invalid."))
			return
		data["auth"] = str(auth_data.auth)
		if auth_data.has("channel_data"):
			data["channel_data"] = auth_data.channel_data
	_send({"event": "pusher:subscribe", "data": data})


func _resubscribe() -> void:
	for name in channels:
		var channel: HostedayChannel = channels[name]
		channel.is_subscribed = false
		_subscribe_on_socket(channel)
	pending_subscriptions.clear()


func _send(payload: Dictionary) -> void:
	if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_socket.send_text(JSON.stringify(payload))
	_last_ping = 0.0


func _schedule_reconnect() -> void:
	if _manual_disconnect or _reconnect_at > 0.0:
		return
	_reconnect_at = Time.get_unix_time_from_system() + _reconnect_delay
	_reconnect_delay = min(_reconnect_delay * 2.0, MAX_RECONNECT_DELAY)
	_set_state("RECONNECTING")


func _reset_connection() -> void:
	is_connected = false
	_connecting = false
	socket_id = ""
	_pong_deadline = 0.0
	_set_state("DISCONNECTED")


func _report_error(error: HostedayError) -> void:
	last_error = error
	error_received.emit(error)
	push_warning(str(error))


func _set_state(value: String) -> void:
	if connection_state == value:
		return
	connection_state = value
	connection_state_changed.emit(value)


func _normalize_channel(channel: String, type: String) -> String:
	var clean := channel.strip_edges()
	if clean.is_empty():
		return ""
	if type == "private":
		return clean if clean.begins_with("private-") else "private-" + clean
	if type == "presence":
		return clean if clean.begins_with("presence-") else "presence-" + clean
	return clean


func _strip_prefix(channel: String) -> String:
	for prefix in ["private-", "presence-"]:
		if channel.begins_with(prefix):
			return channel.substr(prefix.length())
	return channel


func _normalize_event_name(event: String) -> String:
	if event.begins_with("pusher_internal:"):
		return "pusher:" + event.trim_prefix("pusher_internal:")
	return event.trim_prefix(".") if event.begins_with(".") else event


func _decode_payload(value: Variant) -> Dictionary:
	var parsed: Variant = value
	for _i in range(2):
		if parsed is String:
			parsed = JSON.parse_string(parsed)
		else:
			break
	return parsed if parsed is Dictionary else {"value": parsed}


func _pending(name: String) -> void:
	if not pending_subscriptions.has(name):
		pending_subscriptions.append(name)
