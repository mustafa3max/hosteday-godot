class_name ColorHuntRules
extends RefCounted

var config: ColorHuntConfig
var random: RandomNumberGenerator


func _init(p_config: ColorHuntConfig, p_random: RandomNumberGenerator = null) -> void:
	config = p_config
	random = p_random if p_random != null else RandomNumberGenerator.new()
	if p_random == null:
		random.randomize()


func choose_body_color() -> int:
	return random.randi_range(0, config.colors.size() - 1)


func choose_valid_target(entity: ColorHuntEntityState, entities: Dictionary) -> int:
	var candidates: Array[int] = []
	for other_id in entities:
		var other: ColorHuntEntityState = entities[other_id]
		if other.id == entity.id:
			continue
		if other.body_color != entity.body_color and not candidates.has(other.body_color):
			candidates.append(other.body_color)
	if candidates.is_empty():
		return (entity.body_color + 1) % config.colors.size()
	return candidates[random.randi_range(0, candidates.size() - 1)]


func ensure_balanced_colors(entities: Dictionary) -> void:
	var ids := entities.keys()
	ids.sort()
	for index in ids.size():
		(entities[ids[index]] as ColorHuntEntityState).body_color = index % config.colors.size()
		(entities[ids[index]] as ColorHuntEntityState).target_color = (index + 1) % config.colors.size()


func target_is_available(entity: ColorHuntEntityState, entities: Dictionary) -> bool:
	for other_id in entities:
		var other: ColorHuntEntityState = entities[other_id]
		if other.id != entity.id and other.body_color == entity.target_color:
			return true
	return false


func reroute_stale_targets(entities: Dictionary) -> void:
	for id in entities:
		var entity: ColorHuntEntityState = entities[id]
		if entity.target_color == entity.body_color or not target_is_available(entity, entities):
			entity.target_color = choose_valid_target(entity, entities)
