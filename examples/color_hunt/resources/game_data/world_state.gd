class_name ColorHuntWorldState
extends RefCounted

var version := 0
var server_time := 0.0
var entities: Dictionary = {}


func to_dictionary() -> Dictionary:
	var values: Array[Dictionary] = []
	var ordered_ids: Array = entities.keys()
	ordered_ids.sort()
	for id in ordered_ids:
		values.append((entities[id] as ColorHuntEntityState).to_dictionary())
	return {
		"version": version,
		"server_time": server_time,
		"entities": values,
	}


static func from_dictionary(value: Dictionary) -> ColorHuntWorldState:
	var state := ColorHuntWorldState.new()
	state.version = int(value.get("version", 0))
	state.server_time = float(value.get("server_time", Time.get_unix_time_from_system()))
	var entities: Variant = value.get("entities", [])
	if entities is Array:
		for item in entities:
			if item is Dictionary:
				var entity := ColorHuntEntityState.from_dictionary(item)
				if not entity.id.is_empty():
					state.entities[entity.id] = entity
	return state
