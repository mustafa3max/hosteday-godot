class_name ColorHuntHostedayService
extends RefCounted

signal auth_changed(user: Dictionary)
signal connection_changed(state: String)
signal announcement_received(payload: Dictionary)
signal presence_changed(members: Dictionary)

var config: ColorHuntConfig
var presence_channel: HostedayChannel
var announcement_channel: HostedayChannel
var _connected := false


func _init(settings: ColorHuntConfig) -> void:
	config = settings


func initialize(config_path: String = "res://hosteday_config.json") -> Variant:
	if Hosteday.is_initialized:
		return null
	var result: Variant = await Hosteday.initialize_app(config_path, null, false)
	if result is HostedayError:
		return result
	Hosteday.auth.auth_state_changed.connect(auth_changed.emit)
	Hosteday.realtime.connection_state_changed.connect(connection_changed.emit)
	announcement_channel = Hosteday.realtime.listen_public(config.hosteday_public_channel)
	announcement_channel.event_received.connect(_on_announcement)
	_connected = Hosteday.realtime.is_connected
	return null


func sign_in(email: String, password: String) -> Variant:
	return await Hosteday.auth.sign_in_with_email_and_password(email, password)


func register(name: String, email: String, password: String) -> Variant:
	return await Hosteday.auth.create_user_with_email_and_password(
		email,
		password,
		{"name": name},
	)


func forgot_password(email: String) -> Variant:
	return await Hosteday.auth.send_password_reset_email(email)


func connect_realtime() -> Variant:
	if not Hosteday.config.has_realtime() or Hosteday.realtime.is_connected:
		return null
	return await Hosteday.realtime.connect_realtime()


func current_user() -> Dictionary:
	return Hosteday.auth.current_user


func reload_user() -> Variant:
	return await Hosteday.auth.reload()


func update_user(name: String, email: String) -> Variant:
	return await Hosteday.auth.update_profile(name, email)


func update_avatar(bytes: PackedByteArray, extension: String) -> Variant:
	return await Hosteday.auth.update_avatar(bytes, extension)


func resend_email_verification() -> Variant:
	return await Hosteday.auth.send_email_verification()


func email_verification_status() -> Variant:
	return await Hosteday.auth.get_email_verification_status()


func request_current_user_password_reset() -> Variant:
	return await Hosteday.auth.send_current_user_password_reset_email()


func delete_account() -> Variant:
	return await Hosteday.auth.delete_user()


func join_presence(user_id: String) -> void:
	presence_channel = Hosteday.realtime.subscribe_presence(config.hosteday_presence_channel)
	presence_channel.members_changed.connect(presence_changed.emit)


func restore_session() -> bool:
	return not Hosteday.auth.current_user.is_empty() and not Hosteday.auth.get_access_token().is_empty()


func find_stats(user_id: String) -> Variant:
	if not Hosteday.features.is_database_management_enabled():
		return null
	return await Hosteday.client.index(
		config.hosteday_stats_resource,
		{
			"with_auth": true,
			"relation_field": "user_id",
			"relation_value": user_id,
		},
	)


func persist_stats(user_id: String, captures: int, previous: Dictionary = {}) -> Variant:
	var body := {
		"user_id": user_id,
		"captures": captures,
	}
	if previous.has("id"):
		return await Hosteday.client.update(
			config.hosteday_stats_resource,
			previous.id,
			body,
			{"with_auth": true},
		)
	return await Hosteday.client.create(
		config.hosteday_stats_resource,
		body,
		{"with_auth": true},
	)


func sign_out() -> Variant:
	return await Hosteday.auth.sign_out()


func friendly_error_key(error: Variant) -> String:
	if not error is HostedayError:
		return "request_failed"
	match error.status_code:
		401:
			return "session_expired"
		403:
			return "request_forbidden"
		404:
			return "resource_unavailable"
		422:
			return "validation_error"
		429:
			return "too_many_requests"
		0:
			return "network_error"
		_:
			return "server_error"


func _on_announcement(event: HostedayRealtimeEvent) -> void:
	announcement_received.emit(event.payload)
