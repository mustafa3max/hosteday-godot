extends Node

signal initialized()
signal disposed()

var config: HostedayConfig
var client: HostedayClient
var auth: HostedayAuth
var realtime
var notifications
var jobs
var storage
var connectivity
var features
var is_initialized := false
var is_initializing := false
var _initialization_failed := false


func initialize_app(
		config_path: String = "res://hosteday_config.json",
		auth_storage: HostedayAuthStorage = null,
		connect_realtime: bool = true,
		) -> Variant:
	if is_initialized:
		return HostedayError.new("HosteDay is already initialized. Call dispose() first.")
	if is_initializing:
		while is_initializing:
			await get_tree().process_frame
		return client if is_initialized else HostedayError.new("Concurrent HosteDay initialization failed.")
	is_initializing = true
	_initialization_failed = false
	var loaded := HostedayConfig.from_file(config_path)
	if loaded == null:
		is_initializing = false
		return HostedayError.new("HosteDay configuration is invalid.")
	config = loaded
	client = HostedayClient.new(config, auth_storage)
	add_child(client)
	_wire_services()
	var client_result: Variant = client.initialize()
	if client_result is HostedayError:
		await dispose()
		_initialization_failed = true
		is_initializing = false
		return client_result
	auth = client.auth
	await notifications.initialize()
	connectivity.start()
	if connect_realtime and bool(config.features.get("realtime_websockets", true)) and config.has_realtime():
		var realtime_result: Variant = await realtime.connect_realtime()
		if realtime_result is HostedayError:
			push_warning(str(realtime_result))
	is_initialized = true
	is_initializing = false
	initialized.emit()
	return client


func dispose() -> Variant:
	if not is_initialized and client == null:
		return null
	is_initialized = false
	if realtime != null:
		realtime.disconnect_realtime()
	if connectivity != null:
		connectivity.dispose()
	if notifications != null:
		notifications.dispose()
	if jobs != null:
		jobs.dispose()
	if storage != null:
		storage.dispose()
	if client != null:
		client.dispose()
		client.queue_free()
	client = null
	auth = null
	realtime = null
	notifications = null
	jobs = null
	storage = null
	connectivity = null
	features = null
	config = null
	await get_tree().process_frame
	disposed.emit()
	return null


func require_initialized() -> void:
	if not is_initialized:
		push_error("HosteDay must be initialized before services are used.")


func _wire_services() -> void:
	features = HostedayFeatures.new(config)
	client.features = features
	realtime = HostedayRealtimeClient.new(config, client.http, client.auth)
	client.realtime = realtime
	notifications = HostedayNotificationClient.new(config, client.http, client.auth)
	client.notifications = notifications
	client.auth.auth_state_changed.connect(_on_auth_state_changed)
	jobs = HostedayJobsClient.new(config, client.http)
	client.jobs = jobs
	storage = HostedayStorageClient.new(config, client.http)
	client.storage = storage
	connectivity = HostedayConnectivity.new(client.http)
	add_child(connectivity)
	client.connectivity = connectivity


func _process(delta: float) -> void:
	if realtime != null:
		realtime.poll(delta)


func _on_auth_state_changed(user: Dictionary) -> void:
	if user.is_empty():
		notifications.unregister_device_token({"logout_only": true})
		if realtime != null:
			realtime.disconnect_realtime()
	elif notifications.current_token.is_empty() == false:
		notifications.sync_device_token(
			notifications.current_token,
			{"device_id": notifications.device_id},
		)
	if realtime != null:
		realtime.refresh_authentication()
