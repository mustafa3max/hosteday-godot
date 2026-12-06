class_name ColorHuntBotController
extends RefCounted

var config: ColorHuntConfig
var obstacles: ColorHuntObstacles


func _init(p_config: ColorHuntConfig, p_obstacles: ColorHuntObstacles) -> void:
	config = p_config
	obstacles = p_obstacles


func decide(bot: ColorHuntEntityState, entities: Dictionary) -> Vector2:
	if bot.protection_until > Time.get_unix_time_from_system():
		bot.ai_state = "Protected"
		return Vector2.ZERO
	var target := _nearest_with_color(bot, bot.target_color, entities)
	var predator := _nearest_hunting_color(bot, bot.body_color, entities)
	if predator != null and predator.position.distance_to(bot.position) < 260.0:
		bot.ai_state = "Escaping"
		return _escape_vector(bot, predator.position)
	if target != null:
		bot.ai_state = "ChasingTarget"
		return (target.position - bot.position).normalized()
	bot.ai_state = "SearchingTarget"
	return Vector2.from_angle(
		hash(bot.id + str(Time.get_ticks_msec() / 1000)) * 0.001
	)


func _nearest_with_color(
		bot: ColorHuntEntityState,
		color: int,
		entities: Dictionary,
		) -> ColorHuntEntityState:
	var best: ColorHuntEntityState
	var best_distance := INF
	for id in entities:
		var entity: ColorHuntEntityState = entities[id]
		if entity.id == bot.id or entity.body_color != color:
			continue
		var distance := entity.position.distance_to(bot.position)
		if distance < best_distance:
			best = entity
			best_distance = distance
	return best


func _nearest_hunting_color(
		bot: ColorHuntEntityState,
		body_color: int,
		entities: Dictionary,
		) -> ColorHuntEntityState:
	var best: ColorHuntEntityState
	var best_distance := INF
	for id in entities:
		var entity: ColorHuntEntityState = entities[id]
		if entity.id == bot.id or entity.target_color != body_color:
			continue
		var distance := entity.position.distance_to(bot.position)
		if distance < best_distance:
			best = entity
			best_distance = distance
	return best


func _escape_vector(bot: ColorHuntEntityState, predator_position: Vector2) -> Vector2:
	var away := (bot.position - predator_position).normalized()
	var candidates := [away, away.rotated(0.75), away.rotated(-0.75)]
	for candidate in candidates:
		var next: Vector2 = bot.position + candidate * 80.0
		if obstacles.is_safe(next, config.player_radius):
			return candidate
	return -away
