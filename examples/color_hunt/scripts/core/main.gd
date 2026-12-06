extends Control

@onready var login: Control = $LoginPanel
@onready var register_panel: Control = $RegisterPanel
@onready var forgot_password_panel: Control = $ForgotPasswordPanel
@onready var profile_panel: Control = $ProfilePanel
@onready var arena: Node2D = $Arena
@onready var hud: CanvasLayer = $HUD
@onready var loading: Label = %LoadingLabel

var config: ColorHuntConfig
var localization := ColorHuntLocalization.new()
var hosteday_service: ColorHuntHostedayService
var session: ColorHuntSession
var adapter: ColorHuntGameServerAdapter
var local_preview := false
var capture_effect_scene := load("res://scenes/effects/capture_effect.tscn") as PackedScene


func _ready() -> void:
	ColorHuntTheme.apply(self)
	ColorHuntTheme.theme_changed.connect(_on_theme_changed)
	config = ColorHuntConfig.load()
	hosteday_service = ColorHuntHostedayService.new(config)
	login.login_requested.connect(_on_login_requested)
	login.local_preview_requested.connect(_on_local_preview)
	login.register_requested.connect(_show_register)
	login.forgot_password_requested.connect(_show_forgot_password)
	login.language_button.pressed.connect(_on_language_changed)
	register_panel.register_requested.connect(_on_register_requested)
	register_panel.back_requested.connect(_show_login)
	forgot_password_panel.reset_requested.connect(_on_forgot_password_requested)
	forgot_password_panel.back_requested.connect(_show_login)
	hud.language_pressed.connect(_on_language_changed)
	hud.logout_pressed.connect(_on_logout)
	hud.stats_pressed.connect(_show_profile)
	hud.navigation_resized.connect(_on_navigation_resized)
	profile_panel.signed_out.connect(_return_after_account_close)
	profile_panel.account_deleted.connect(_return_after_account_close)
	localization.locale_changed.connect(func(_locale): _refresh_translation())
	_refresh_translation()
	arena.visible = false
	_on_navigation_resized(hud.navigation_height())
	hud.visible = false
	loading.visible = false
	register_panel.visible = false
	forgot_password_panel.visible = false
	profile_panel.visible = false
	session = null
	adapter = null
	_try_restore_session()


func _try_restore_session() -> void:
	if OS.has_environment("COLOR_HUNT_SKIP_RESTORE"):
		return
	if not FileAccess.file_exists("res://hosteday_config.json"):
		return
	var result: Variant = await hosteday_service.initialize()
	if result is HostedayError or not hosteday_service.restore_session():
		return
	var refreshed: Variant = await hosteday_service.reload_user()
	if refreshed is HostedayError:
		if refreshed.status_code == 401:
			await hosteday_service.sign_out()
			return
		_handle_session_error(refreshed)
	await _start_arena(false)


func _on_login_requested(email: String, password: String) -> void:
	login.set_busy(true, "connecting")
	if not FileAccess.file_exists("res://hosteday_config.json"):
		login.show_error("config_missing")
		return
	var initialized: Variant = await hosteday_service.initialize()
	if initialized is HostedayError:
		login.show_error("config_invalid")
		return
	var result: Variant = await hosteday_service.sign_in(email, password)
	if result is HostedayError:
		login.show_error("auth_failed")
		_handle_session_error(result)
		return
	await _start_arena(false)


func _on_register_requested(name: String, email: String, password: String) -> void:
	if not _has_config():
		register_panel.show_error("config_missing")
		return
	var initialized: Variant = await hosteday_service.initialize()
	if initialized is HostedayError:
		register_panel.show_error("config_invalid")
		return
	var result: Variant = await hosteday_service.register(name, email, password)
	if result is HostedayError:
		register_panel.show_error(hosteday_service.friendly_error_key(result))
		return
	register_panel.reset()
	await _start_arena(false)


func _on_forgot_password_requested(email: String) -> void:
	if not _has_config():
		forgot_password_panel.show_error("config_missing")
		return
	var initialized: Variant = await hosteday_service.initialize()
	if initialized is HostedayError:
		forgot_password_panel.show_error("config_invalid")
		return
	var result: Variant = await hosteday_service.forgot_password(email)
	if result is HostedayError:
		forgot_password_panel.show_error(hosteday_service.friendly_error_key(result))
		return
	forgot_password_panel.show_success()


func _on_local_preview() -> void:
	await _start_arena(true)


func _start_arena(use_local: bool) -> void:
	_teardown_gameplay()
	local_preview = use_local
	loading.visible = true
	loading.text = tr("loading_arena")
	login.visible = false
	var user := _demo_user() if use_local else hosteday_service.current_user()
	var game_server_url := ""
	if OS.has_environment("COLOR_HUNT_GAME_SERVER"):
		game_server_url = OS.get_environment("COLOR_HUNT_GAME_SERVER")
	if not use_local and game_server_url.is_empty():
		loading.visible = true
		loading.text = tr("game_server_unconfigured")
		login.visible = true
		login.set_busy(false)
		register_panel.visible = false
		forgot_password_panel.visible = false
		profile_panel.visible = false
		return
	adapter = ColorHuntNetworkAdapterFactory.create(
		config,
		"" if use_local else game_server_url,
	)
	if adapter is ColorHuntRemoteAuthorityAdapter:
		(adapter as ColorHuntRemoteAuthorityAdapter).access_token = Hosteday.auth.get_access_token()
		var realtime_result: Variant = await hosteday_service.connect_realtime()
		if realtime_result is HostedayError:
			loading.visible = true
			loading.text = tr("reconnecting")
	adapter.error_received.connect(_on_adapter_error)
	session = ColorHuntSession.new(config, adapter)
	var started: Variant = await session.start(
		str(user.get("id", "")),
		str(user.get("name", user.get("email", "player"))),
	)
	if started is HostedayError:
		loading.text = tr("game_server_unconfigured")
		login.visible = true
		adapter.error_received.disconnect(_on_adapter_error)
		session.stop()
		session = null
		adapter = null
		return
	session.capture_effect.connect(_on_capture_effect)
	session.capture_effect.connect(_on_capture_persist)
	arena.attach_session(session)
	hud.attach(session, localization, arena, use_local)
	arena.visible = true
	hud.visible = true
	loading.visible = false
	if not use_local and hosteday_service != null:
		hosteday_service.join_presence(str(user.id))
		hosteday_service.connection_changed.connect(_on_hosteday_connection_changed)

func _show_register() -> void:
	login.visible = false
	register_panel.visible = true
	forgot_password_panel.visible = false
	register_panel.refresh_translations(localization)

func _show_forgot_password() -> void:
	login.visible = false
	register_panel.visible = false
	forgot_password_panel.visible = true
	forgot_password_panel.refresh_translations(localization)


func _show_login() -> void:
	login.visible = true
	register_panel.visible = false
	forgot_password_panel.visible = false
	login.set_busy(false)


func _show_profile() -> void:
	if local_preview or not hosteday_service.restore_session():
		return
	profile_panel.visible = true
	await profile_panel.attach(hosteday_service, localization)


func _on_logout() -> void:
	var should_sign_out := not local_preview
	await _close_game_session(should_sign_out)


func _return_after_account_close() -> void:
	await _close_game_session(false)


func _close_game_session(should_sign_out: bool) -> void:
	_teardown_gameplay()
	if should_sign_out:
		await hosteday_service.sign_out()
	arena.visible = false
	hud.visible = false
	login.visible = true
	login.set_busy(false)


func _teardown_gameplay() -> void:
	var old_session := session
	var old_adapter := adapter
	session = null
	adapter = null
	arena.detach_session()
	hud.detach_session()
	if old_session != null:
		if old_session.capture_effect.is_connected(_on_capture_effect):
			old_session.capture_effect.disconnect(_on_capture_effect)
		if old_session.capture_effect.is_connected(_on_capture_persist):
			old_session.capture_effect.disconnect(_on_capture_persist)
		old_session.stop()
	elif old_adapter != null:
		old_adapter.dispose()


func _on_language_changed() -> void:
	localization.toggle()


func _refresh_translation() -> void:
	loading.text = tr("loading_arena")
	login.refresh_translations(localization)
	if register_panel.visible:
		register_panel.refresh_translations(localization)
	if forgot_password_panel.visible:
		forgot_password_panel.refresh_translations(localization)
	if profile_panel.visible:
		profile_panel.refresh_translations()
	if hud.visible:
		hud.refresh_translations()
	localization.apply_direction(self)


func _on_navigation_resized(height: float) -> void:
	arena.position.y = height
	arena.camera_safe_x_offset = 150.0 if get_viewport_rect().size.x >= 760 else 0.0
	arena.queue_redraw()


func _on_theme_changed(_name: String, _palette: Dictionary) -> void:
	ColorHuntTheme.apply(self)
	_refresh_translation()


func _on_adapter_error(key: String) -> void:
	loading.visible = true
	loading.text = tr(key if key in [
		"game_server_unconfigured",
		"game_server_connection_failed",
		"game_server_protocol_error",
		"game_server_error",
	] else "game_server_error")


func _on_hosteday_connection_changed(state: String) -> void:
	loading.visible = state in ["CONNECTING", "RECONNECTING"]
	if loading.visible:
		loading.text = tr("reconnecting")


func _on_capture_effect(hunter_id: String, captured_id: String) -> void:
	if session == null or session.world == null:
		return
	var hunter: ColorHuntEntityState = session.world.entities.get(hunter_id)
	if hunter == null:
		return
	if capture_effect_scene != null:
		var effect: Node2D = capture_effect_scene.instantiate()
		arena.add_child(effect)
		effect.global_position = hunter.position


func _on_capture_persist(hunter_id: String, _captured_id: String) -> void:
	if session == null:
		return
	if local_preview or hunter_id != session.player_id:
		return
	var player := session.current_player()
	if player == null:
		return
	_persist_player_stats(player)


func _persist_player_stats(player: ColorHuntEntityState) -> void:
	var existing: Variant = await hosteday_service.find_stats(session.player_id)
	if existing is HostedayError:
		if existing.status_code == 401:
			await _on_logout()
		return
	var previous := {}
	if existing is HostedayPage and not existing.items.is_empty():
		previous = existing.items[0]
	var saved: Variant = await hosteday_service.persist_stats(session.player_id, player.captures, previous)
	if saved is HostedayError and saved.status_code == 401:
		await _on_logout()


func _demo_user() -> Dictionary:
	return {
		"id": "local-player",
		"name": tr("preview_player"),
	}


func _has_config() -> bool:
	return FileAccess.file_exists("res://hosteday_config.json")


func _handle_session_error(error: HostedayError) -> void:
	if error.status_code == 401:
		_show_login()
