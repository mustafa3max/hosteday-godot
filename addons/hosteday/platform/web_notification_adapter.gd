class_name HostedayWebNotificationAdapter
extends HostedayPlatformNotificationAdapter

var js_namespace := "HosteDayFirebase"


func initialize() -> Variant:
	if not OS.has_feature("web"):
		return HostedayError.new("Web notification adapter is only available on Web.")
	return JavaScriptBridge.eval(
		"typeof %s !== 'undefined' && %s.initialize ? %s.initialize() : false" % [js_namespace, js_namespace, js_namespace],
		true,
	)


func get_token() -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval(
		"(typeof %s !== 'undefined' && %s.getToken) ? (%s.getToken() || '') : ''" % [js_namespace, js_namespace, js_namespace],
		true,
	))


func subscribe_topic(topic: String) -> Variant:
	if not OS.has_feature("web"):
		return HostedayError.new("Web notification adapter is only available on Web.")
	return JavaScriptBridge.eval(
		"(%s && %s.subscribeTopic) ? %s.subscribeTopic(%s) : null" % [
			js_namespace,
			js_namespace,
			js_namespace,
			JSON.stringify(topic),
		],
		true,
	)
