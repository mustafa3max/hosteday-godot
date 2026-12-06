class_name HostedayNotificationClient
extends RefCounted

signal token_changed(token: String)
signal notification_received(payload: Dictionary)
signal notification_opened(payload: Dictionary)

var config: HostedayConfig
var http: HostedayHttpClient
var auth: HostedayAuth
var adapter: HostedayPlatformNotificationAdapter
var current_token := ""
var device_id := ""
var _disposed := false


func _init(
		p_config: HostedayConfig,
		p_http: HostedayHttpClient,
		p_auth: HostedayAuth,
		p_adapter: HostedayPlatformNotificationAdapter = null,
		) -> void:
	config = p_config
	http = p_http
	auth = p_auth
	adapter = p_adapter


func initialize() -> Variant:
	if not config.notifications_enabled or not bool(config.features.get("push_notifications", true)):
		return null
	if adapter == null:
		if OS.has_feature("web"):
			adapter = HostedayWebNotificationAdapter.new()
		elif OS.has_feature("mobile"):
			adapter = HostedayNativeNotificationAdapter.new()
		else:
			return HostedayError.new(
				"FCM does not provide a built-in desktop transport. Configure a native provider adapter; core device sync remains available.",
				501,
			)
	var result: Variant = adapter.initialize()
	if result is HostedayError:
		return result
	adapter.token_changed.connect(_on_adapter_token_changed)
	adapter.notification_received.connect(notification_received.emit)
	adapter.notification_opened.connect(notification_opened.emit)
	return await sync_device_token(adapter.get_token()) if not adapter.get_token().is_empty() else null


func sync_device_token(token: String, options: Dictionary = {}) -> Variant:
	if _disposed:
		return HostedayError.new("HosteDay Notifications client is disposed.")
	var clean := token.strip_edges()
	if clean.is_empty():
		return null
	var body := {
		"device_token": clean,
		"token": clean,
		"device_type": options.get("device_type", _platform_name()),
		"device_name": options.get("device_name", OS.get_name()),
	}
	if options.get("device_id", device_id) != "":
		body["device_id"] = options.get("device_id", device_id)
		device_id = str(body.device_id)
	var response: Variant = await http.post_request(
		"/api/notifications/devices/register",
		body,
		{"with_auth": auth.get_access_token().is_empty() == false},
	)
	if response is HostedayError and response.status_code == 404:
		response = await http.post_request(
			"/api/device-tokens",
			body,
			{"with_auth": auth.get_access_token().is_empty() == false},
		)
	if not response is HostedayError:
		current_token = clean
		token_changed.emit(clean)
	return response


func unregister_device_token(options: Dictionary = {}) -> Variant:
	if current_token.is_empty():
		return null
	var body := {
		"device_token": current_token,
		"token": current_token,
		"action": options.get("action", "unlink"),
		"logout_only": options.get("logout_only", false),
	}
	if not device_id.is_empty():
		body["device_id"] = device_id
	var response: Variant = await http.post_request(
		"/api/notifications/devices/unregister",
		body,
		{"with_auth": auth.get_access_token().is_empty() == false},
	)
	if response is HostedayError and response.status_code == 404:
		response = await http.post_request(
			"/api/device-tokens",
			body,
			{"with_auth": auth.get_access_token().is_empty() == false},
		)
	if not response is HostedayError:
		current_token = ""
		token_changed.emit("")
	return response


func get_registered_devices() -> Variant:
	return await http.get_request("/api/notifications/devices", {"with_auth": true})


func send_notification(
		title: String,
		body: String,
		service_token: String,
		options: Dictionary = {},
		) -> Variant:
	if service_token.strip_edges().is_empty():
		return HostedayError.new("A HosteDay service token is required to send notifications.", 403)
	var payload := {
		"title": title,
		"body": body,
		"data": options.get("data", {}),
	}
	for key in ["recipient_user_id", "user_id", "device_token", "token"]:
		if options.has(key):
			payload[key] = options[key]
	return await http.post_request("/api/notifications/send", payload, {
		"headers": {"X-Hosteday-Service-Token": service_token},
	})


func dispose() -> void:
	_disposed = true
	if adapter != null:
		adapter.dispose()


func _on_adapter_token_changed(value: String) -> void:
	sync_device_token(value)


func _platform_name() -> String:
	if OS.has_feature("web"):
		return "web"
	return OS.get_name().to_lower()
