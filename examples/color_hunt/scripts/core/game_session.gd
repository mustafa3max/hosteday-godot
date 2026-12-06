class_name ColorHuntSession
extends RefCounted

signal world_changed(world: ColorHuntWorldState)
signal target_changed(color_index: int)
signal captures_changed(value: int)
signal connection_changed(connected: bool)
signal capture_effect(hunter_id: String, captured_id: String)

var config: ColorHuntConfig
var adapter: ColorHuntGameServerAdapter
var player_id := ""
var display_name := ""
var world := ColorHuntWorldState.new()
var sequence := 0
var input_interval := 0.05
var _input_elapsed := 0.0
var _latest_direction := Vector2.ZERO
var _last_target := -1
var _last_captures := -1
var _stopped := false


func _init(settings: ColorHuntConfig, p_adapter: ColorHuntGameServerAdapter) -> void:
	config = settings
	adapter = p_adapter
	adapter.state_received.connect(_on_state)
	adapter.connected.connect(_on_adapter_connected)
	adapter.disconnected.connect(_on_adapter_disconnected)
	if adapter is ColorHuntLocalGameAuthority:
		adapter.capture_resolved.connect(capture_effect.emit)


func start(user_id: String, name: String) -> Variant:
	_stopped = false
	player_id = user_id
	display_name = name
	var result: Variant = await adapter.initialize()
	if result is HostedayError:
		return result
	adapter.player_id = player_id
	adapter.join_player(user_id, name)
	return null


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	if adapter.state_received.is_connected(_on_state):
		adapter.state_received.disconnect(_on_state)
	if adapter.connected.is_connected(_on_adapter_connected):
		adapter.connected.disconnect(_on_adapter_connected)
	if adapter.disconnected.is_connected(_on_adapter_disconnected):
		adapter.disconnected.disconnect(_on_adapter_disconnected)
	if adapter is ColorHuntLocalGameAuthority:
		if adapter.capture_resolved.is_connected(capture_effect.emit):
			adapter.capture_resolved.disconnect(capture_effect.emit)
	adapter.leave_player(player_id)
	adapter.dispose()


func set_direction(direction: Vector2) -> void:
	_latest_direction = direction.limit_length()


func latest_direction() -> Vector2:
	return _latest_direction


func tick(delta: float) -> void:
	adapter.poll(delta)
	_input_elapsed += delta
	if _input_elapsed >= input_interval:
		_input_elapsed = 0.0
		sequence += 1
		adapter.send_input(_latest_direction, sequence)


func current_player() -> ColorHuntEntityState:
	return world.entities.get(player_id)


func nearest_target() -> ColorHuntEntityState:
	var player := current_player()
	if player == null:
		return null
	var nearest: ColorHuntEntityState
	var distance := INF
	for id in world.entities:
		var entity: ColorHuntEntityState = world.entities[id]
		if entity.id == player.id or entity.body_color != player.target_color:
			continue
		var candidate := entity.position.distance_to(player.position)
		if candidate < distance:
			nearest = entity
			distance = candidate
	return nearest


func _on_state(snapshot: Dictionary) -> void:
	world = ColorHuntWorldState.from_dictionary(snapshot)
	var player := current_player()
	if player != null:
		if player.target_color != _last_target:
			_last_target = player.target_color
			target_changed.emit(player.target_color)
		if player.captures != _last_captures:
			_last_captures = player.captures
			captures_changed.emit(player.captures)
	world_changed.emit(world)


func _on_adapter_connected() -> void:
	connection_changed.emit(true)


func _on_adapter_disconnected() -> void:
	connection_changed.emit(false)
