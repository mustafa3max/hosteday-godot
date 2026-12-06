class_name ColorHuntLocalGameAuthority
extends ColorHuntGameServerAdapter

signal capture_resolved(hunter_id: String, captured_id: String)

var config: ColorHuntConfig
var rules: ColorHuntRules
var obstacles := ColorHuntObstacles.new()
var bot_controller: ColorHuntBotController
var world := ColorHuntWorldState.new()
var input_queue: Array[Dictionary] = []
var processed_events: Dictionary = {}
var random := RandomNumberGenerator.new()
var accumulator := 0.0


func _init(settings: ColorHuntConfig = null) -> void:
	super("local")
	config = settings if settings != null else ColorHuntConfig.load()
	random.randomize()
	rules = ColorHuntRules.new(config, random)
	bot_controller = ColorHuntBotController.new(config, obstacles)


func initialize() -> Variant:
	_is_connected = true
	_rebalance_bots()
	connected.emit()
	state_received.emit(world.to_dictionary())
	return null


func join_player(user_id: String, display_name: String) -> Dictionary:
	var entity := world.entities.get(user_id) as ColorHuntEntityState
	if entity != null:
		entity.is_bot = false
		entity.display_name = display_name
		_rebalance_bots()
		return entity.to_dictionary()
	if world.entities.size() >= config.max_entities:
		return {}
	entity = _new_entity(user_id, display_name, false, world.entities.size())
	world.entities[user_id] = entity
	_rebalance_bots()
	rules.reroute_stale_targets(world.entities)
	_publish()
	return entity.to_dictionary()


func leave_player(user_id: String) -> void:
	world.entities.erase(user_id)
	_rebalance_bots()
	rules.reroute_stale_targets(world.entities)
	_publish()


func send_input(direction: Vector2, sequence: int) -> void:
	if player_id.is_empty() or direction.length_squared() > 1.0001:
		return
	input_queue.append({
		"id": player_id,
		"direction": direction.normalized(),
		"sequence": sequence,
		"received_at": sequence,
	})


func poll(delta: float) -> void:
	accumulator += delta
	var step := 1.0 / float(config.tick_rate)
	while accumulator >= step:
		_tick(step)
		accumulator -= step


func get_world_snapshot() -> Dictionary:
	return world.to_dictionary()


func _tick(delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	input_queue.sort_custom(func(a, b): return int(a.received_at) < int(b.received_at))
	for message in input_queue:
		var entity: ColorHuntEntityState = world.entities.get(message.id)
		if entity == null or int(message.sequence) <= entity.last_input_sequence:
			continue
		entity.last_input_sequence = int(message.sequence)
		entity.velocity = (message.direction as Vector2) * config.move_speed
	input_queue.clear()
	for id in world.entities:
		var entity: ColorHuntEntityState = world.entities[id]
		if entity.is_bot:
			entity.velocity = bot_controller.decide(entity, world.entities) * config.bot_speed
		var ai_at := entity.ai_state
		if now < entity.protection_until:
			ai_at = "Protected"
		entity.ai_state = ai_at
		entity.position = obstacles.move(
			entity.position,
			entity.velocity,
			delta,
			config.player_radius,
			config.arena_size,
		)
		if not entity.is_bot:
			entity.velocity = Vector2.ZERO
	_resolve_captures(now)
	rules.reroute_stale_targets(world.entities)
	world.version += 1
	world.server_time = now
	state_received.emit(world.to_dictionary())


func _resolve_captures(now: float) -> void:
	var entities: Array = world.entities.values()
	entities.sort_custom(func(a, b): return str(a.id) < str(b.id))
	for hunter_value in entities:
		var hunter: ColorHuntEntityState = hunter_value
		if hunter.protection_until > now:
			continue
		for captured_value in entities:
			var captured: ColorHuntEntityState = captured_value
			if hunter.id == captured.id:
				continue
			if captured.protection_until > now or hunter.target_color != captured.body_color:
				continue
			if hunter.position.distance_to(captured.position) > config.capture_distance:
				continue
			var event_id := "%s:%s:%d" % [hunter.id, captured.id, hunter.last_input_sequence]
			if processed_events.has(event_id):
				continue
			processed_events[event_id] = true
			hunter.captures += 1
			hunter.target_color = rules.choose_valid_target(hunter, world.entities)
			_respawn(captured, hunter.position)
			rules.reroute_stale_targets(world.entities)
			capture_resolved.emit(hunter.id, captured.id)
			break


func _respawn(entity: ColorHuntEntityState, hunter_position: Vector2) -> void:
	entity.body_color = rules.choose_body_color()
	entity.position = _safe_spawn(hunter_position)
	entity.target_color = rules.choose_valid_target(entity, world.entities)
	entity.protection_until = Time.get_unix_time_from_system() + config.respawn_protection_seconds
	entity.ai_state = "Respawning"


func safe_position_for_test() -> Vector2:
	return _safe_spawn(Vector2(-10000, -10000))


func request_capture_for_test(hunter_id: String, captured_id: String) -> bool:
	var hunter: ColorHuntEntityState = world.entities.get(hunter_id)
	var captured: ColorHuntEntityState = world.entities.get(captured_id)
	if hunter == null or captured == null:
		return false
	hunter.position = captured.position
	_resolve_captures(Time.get_unix_time_from_system())
	return true


func _rebalance_bots() -> void:
	var humans := 0
	for id in world.entities:
		if not (world.entities[id] as ColorHuntEntityState).is_bot:
			humans += 1
	var desired_bots := clampi(config.target_population - humans, 0, config.max_entities - humans)
	var bots: Array[ColorHuntEntityState] = []
	for id in world.entities:
		var entity: ColorHuntEntityState = world.entities[id]
		if entity.is_bot:
			bots.append(entity)
	while bots.size() > desired_bots:
		var removed: ColorHuntEntityState = bots.pop_back()
		world.entities.erase(removed.id)
	while bots.size() < desired_bots:
		var index := bots.size() + humans
		var bot: ColorHuntEntityState = _new_entity(
			"bot_%s" % str(index + 1),
			"bot_%s" % str(index + 1),
			true,
			index,
		)
		world.entities[bot.id] = bot
		bots.append(bot)
	rules.ensure_balanced_colors(world.entities)
	_publish()


func _new_entity(
		id: String,
		display_name: String,
		is_bot: bool,
		color_index: int,
		) -> ColorHuntEntityState:
	var entity := ColorHuntEntityState.new()
	entity.id = id
	entity.display_name = display_name
	entity.is_bot = is_bot
	entity.body_color = color_index % config.colors.size()
	entity.target_color = (color_index + 1) % config.colors.size()
	entity.position = _safe_spawn(Vector2.INF)
	entity.protection_until = Time.get_unix_time_from_system() + config.respawn_protection_seconds
	entity.ai_state = "Protected" if is_bot else "SearchingTarget"
	return entity


func _safe_spawn(away_from: Vector2) -> Vector2:
	for _attempt in range(80):
		var candidate := Vector2(
			random.randf_range(config.player_radius + 80.0, config.arena_size.x - config.player_radius - 80.0),
			random.randf_range(config.player_radius + 80.0, config.arena_size.y - config.player_radius - 80.0),
		)
		if candidate.distance_to(away_from) < config.safe_respawn_distance:
			continue
		if not obstacles.is_safe(candidate, config.player_radius):
			continue
		return candidate
	return config.arena_size * 0.5


func _publish() -> void:
	world.version += 1
	world.server_time = Time.get_unix_time_from_system()
	state_received.emit(world.to_dictionary())
