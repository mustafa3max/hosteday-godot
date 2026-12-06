class_name HostedayNativeNotificationAdapter
extends HostedayPlatformNotificationAdapter

var singleton_name := "HosteDayNotifications"
var singleton: Object


func _init(name: String = "") -> void:
	if not name.is_empty():
		singleton_name = name


func initialize() -> Variant:
	if Engine.has_singleton(singleton_name):
		singleton = Engine.get_singleton(singleton_name)
		if singleton.has_method("initialize"):
			singleton.call("initialize")
		return null
	return HostedayError.new(
		"No %s native plugin was found. Supply a platform adapter with a real FCM token." % singleton_name,
		501,
	)


func get_token() -> String:
	return str(singleton.call("get_token")) if singleton != null and singleton.has_method("get_token") else ""


func subscribe_topic(topic: String) -> Variant:
	if singleton != null and singleton.has_method("subscribe_topic"):
		return singleton.call("subscribe_topic", topic)
	return HostedayError.new("The native notification adapter cannot subscribe to topics.", 501)
