class_name HostedayPlatformNotificationAdapter
extends RefCounted

signal token_changed(token: String)
signal notification_received(payload: Dictionary)
signal notification_opened(payload: Dictionary)


func initialize() -> Variant:
	return HostedayError.new("No platform notification adapter is configured.", 501)


func get_token() -> String:
	return ""


func subscribe_topic(_topic: String) -> Variant:
	return null


func dispose() -> void:
	pass
