class_name HostedayAuth
extends RefCounted

signal auth_state_changed(user: Dictionary)
signal user_changed(user: Dictionary)
signal id_token_changed(token: String)

var config: HostedayConfig
var http: HostedayHttpClient
var storage: HostedayAuthStorage
var current_user: Dictionary = {}
var current_session: HostedaySession


func _init(p_config: HostedayConfig, p_http: HostedayHttpClient, p_storage: HostedayAuthStorage) -> void:
	config = p_config
	http = p_http
	storage = p_storage


func initialize() -> Variant:
	var raw: Variant = storage.read(HostedayFileAuthStorage.SESSION_KEY)
	if raw == null:
		return null
	var decoded: Variant = JSON.parse_string(str(raw))
	if not decoded is Dictionary or str(decoded.get("access_token", decoded.get("token", ""))).is_empty():
		storage.remove(HostedayFileAuthStorage.SESSION_KEY)
		return null
	current_session = HostedaySession.from_dictionary(decoded)
	current_user = current_session.user
	_emit_session()
	return current_session


func sign_in_with_email_and_password(email: String, password: String) -> Variant:
	if email.strip_edges().is_empty() or password.is_empty():
		return HostedayError.new("Email and password are required.", 422)
	return await _authenticate("/api/auth/login", {
		"email": email.strip_edges(),
		"password": password,
	})


func create_user_with_email_and_password(email: String, password: String, additional_data: Dictionary = {}) -> Variant:
	if email.strip_edges().is_empty() or password.is_empty():
		return HostedayError.new("Email and password are required.", 422)
	var body := additional_data.duplicate(true)
	body["email"] = email.strip_edges()
	body["password"] = password
	body["password_confirmation"] = password
	return await _authenticate("/api/auth/register", body)


func sign_out() -> Variant:
	var error: Variant = null
	if current_session != null and not current_session.access_token.is_empty():
		error = await http.post_request("/api/logout", null, {"with_auth": true})
	_clear_session()
	return error


func reload() -> Variant:
	var response: Variant = await http.get_request("/api/user", {"with_auth": true})
	if response is HostedayError:
		return response
	var user: Variant = _extract_user(response)
	if not user is Dictionary:
		return HostedayError.new("The user response is invalid.")
	current_user = user
	current_session.user = user
	_persist()
	user_changed.emit(current_user)
	return current_user


func update_profile(name: String, email: String = "") -> Variant:
	var clean_name := name.strip_edges()
	var clean_email := email.strip_edges()
	if clean_name.is_empty() and clean_email.is_empty():
		return HostedayError.new("At least one profile field is required.", 422)
	var body := {}
	if not clean_name.is_empty():
		body["name"] = clean_name
	if not clean_email.is_empty():
		body["email"] = clean_email
	var response: Variant = await http.put_request("/api/user", body, {"with_auth": true})
	if response is HostedayError:
		return response
	return await reload()


func update_avatar(bytes: PackedByteArray, extension: String) -> Variant:
	var clean := extension.strip_edges().trim_prefix(".").to_lower()
	if not clean in ["jpg", "jpeg", "png", "webp"]:
		return HostedayError.new("Unsupported avatar extension.", 422)
	var response: Variant = await http.post_request("/api/user/avatar", {
		"bytes": Marshalls.raw_to_base64(bytes),
		"extension": clean,
	}, {"with_auth": true})
	if response is HostedayError:
		return response
	return await reload()


func delete_user() -> Variant:
	var response: Variant = await http.delete_request("/api/user", null, {"with_auth": true})
	if not response is HostedayError:
		_clear_session()
	return response


func send_password_reset_email(email: String) -> Variant:
	return await http.post_request("/api/auth/forgot-password", {"email": email.strip_edges()})


func send_current_user_password_reset_email() -> Variant:
	return await http.post_request("/api/user/password-reset-email", null, {"with_auth": true})


func send_email_verification() -> Variant:
	var response: Variant = await http.post_request(
		"/api/user/email/verification-notification",
		null,
		{"with_auth": true},
	)
	if response is HostedayError and response.status_code == 404:
		return await http.post_request(
			"/api/email/verification-notification",
			null,
			{"with_auth": true},
		)
	return response


func get_email_verification_status() -> Variant:
	return await http.get_request("/api/user/email/verification-status", {"with_auth": true})


func get_access_token() -> String:
	return current_session.access_token if current_session != null else ""


func _authenticate(path: String, body: Dictionary) -> Variant:
	var response: Variant = await http.post_request(path, body)
	if response is HostedayError:
		return response
	var data: Variant = response.get("data", response)
	var token := str(data.get("token", response.get("token", ""))) if data is Dictionary else ""
	var user: Variant = data.get("user", {}) if data is Dictionary else {}
	if token.is_empty() or not user is Dictionary:
		return HostedayError.new("The authentication response is invalid.")
	current_session = HostedaySession.new(token, user)
	current_user = user
	_persist()
	_emit_session()
	return current_session


func _extract_user(response: Dictionary) -> Variant:
	var data: Variant = response.get("data", response)
	if data is Dictionary and data.has("user"):
		return data.user
	return data


func _persist() -> void:
	storage.write(
		HostedayFileAuthStorage.SESSION_KEY,
		JSON.stringify(current_session.to_dictionary()),
	)


func _clear_session() -> void:
	current_session = null
	current_user = {}
	storage.remove(HostedayFileAuthStorage.SESSION_KEY)
	auth_state_changed.emit({})
	user_changed.emit({})
	id_token_changed.emit("")


func _emit_session() -> void:
	auth_state_changed.emit(current_user)
	user_changed.emit(current_user)
	id_token_changed.emit(current_session.access_token)
