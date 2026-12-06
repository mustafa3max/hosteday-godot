class_name HostedayFeatures
extends RefCounted

var values: Dictionary


func _init(config: HostedayConfig) -> void:
	values = config.features.duplicate(true)


func is_realtime_enabled() -> bool:
	return bool(values.get("realtime_websockets", true))


func is_notifications_enabled() -> bool:
	return bool(values.get("push_notifications", true))


func is_database_management_enabled() -> bool:
	return bool(values.get("database_management", true))


func is_enabled(name: String) -> bool:
	return bool(values.get(name, false))
