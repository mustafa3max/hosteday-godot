extends Node

var failures: Array[String] = []
var checks := 0


func _ready() -> void:
	OS.set_environment("COLOR_HUNT_SKIP_RESTORE", "1")
	test_new_player_and_colors()
	test_capture_respawn_and_protection()
	test_duplicate_capture()
	test_target_reroute()
	test_bot_rebalance_and_limit()
	test_boundaries_and_bot_decisions()
	test_snapshot_restore()
	test_remote_protocol()
	test_remote_reconnect()
	test_mouse_input()
	test_local_visual_identity()
	test_leaderboard_cache()
	test_theme_branding()
	test_responsive_navigation()
	test_localization()
	test_main_scene()
	await test_account_scenes()
	await test_local_preview_session()
	test_invalid_example_configuration()
	await get_tree().process_frame
	if failures.is_empty():
		print("PASS: Color Hunt (%d checks)" % checks)
		get_tree().quit(0)
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
		get_tree().quit(1)


func expect(value: bool, name: String) -> void:
	checks += 1
	if value:
		print("PASS: " + name)
	else:
		failures.append(name)


func _authority() -> ColorHuntLocalGameAuthority:
	var config := ColorHuntConfig.load()
	var authority := ColorHuntLocalGameAuthority.new(config)
	authority.initialize()
	return authority


func test_new_player_and_colors() -> void:
	var authority := _authority()
	var joined := authority.join_player("player-1", "Player")
	expect(not joined.is_empty(), "new player joins")
	expect(authority.world.entities.size() == authority.config.target_population, "bots fill target population")
	var player: ColorHuntEntityState = authority.world.entities["player-1"]
	expect(player.body_color != player.target_color, "body and target colors differ")
	expect(authority.rules.target_is_available(player, authority.world.entities), "target color exists")
	for id in authority.world.entities:
		var entity: ColorHuntEntityState = authority.world.entities[id]
		expect(entity.target_color != entity.body_color, "all target colors differ")
		expect(authority.rules.target_is_available(entity, authority.world.entities), "all targets exist")


func test_capture_respawn_and_protection() -> void:
	var authority := _authority()
	authority.join_player("a-hunter", "Hunter")
	authority.join_player("captured", "Captured")
	var hunter: ColorHuntEntityState = authority.world.entities["a-hunter"]
	var captured: ColorHuntEntityState = authority.world.entities["captured"]
	hunter.protection_until = 0.0
	captured.protection_until = 0.0
	hunter.target_color = captured.body_color
	var old_position := captured.position
	hunter.last_input_sequence = 7
	authority.request_capture_for_test(hunter.id, captured.id)
	expect(hunter.captures == 1, "authoritative capture increments score")
	expect(captured.position.distance_to(hunter.position) >= authority.config.safe_respawn_distance, "captured player respawns safely")
	expect(captured.position != old_position, "captured player changes position")
	expect(captured.protection_until - Time.get_unix_time_from_system() > 2.8, "respawn protection lasts three seconds")
	expect(authority.rules.target_is_available(captured, authority.world.entities), "captured player receives valid target")
	var before := hunter.captures
	authority.request_capture_for_test(hunter.id, captured.id)
	expect(hunter.captures == before, "protected capture is rejected")


func test_duplicate_capture() -> void:
	var authority := _authority()
	authority.join_player("a-hunter", "Hunter")
	authority.join_player("captured", "Captured")
	var hunter: ColorHuntEntityState = authority.world.entities["a-hunter"]
	var captured: ColorHuntEntityState = authority.world.entities["captured"]
	hunter.protection_until = 0.0
	captured.protection_until = 0.0
	hunter.target_color = captured.body_color
	hunter.last_input_sequence = 44
	var event_id := "a-hunter:captured:44"
	authority.processed_events[event_id] = true
	authority.request_capture_for_test(hunter.id, captured.id)
	expect(hunter.captures == 0, "duplicate capture event is ignored")


func test_target_reroute() -> void:
	var authority := _authority()
	authority.join_player("reroute-player", "Reroute")
	var player: ColorHuntEntityState = authority.world.entities["reroute-player"]
	var old_target := player.target_color
	for id in authority.world.entities.keys():
		if id == player.id:
			continue
		var entity: ColorHuntEntityState = authority.world.entities[id]
		if entity.body_color == old_target and not entity.is_bot:
			entity.is_bot = true
	authority._rebalance_bots()
	var removed_ids: Array[String] = []
	for id in authority.world.entities:
		var entity: ColorHuntEntityState = authority.world.entities[id]
		if entity.id != player.id and entity.body_color == old_target:
			removed_ids.append(entity.id)
	for removed_id in removed_ids:
		authority.world.entities.erase(removed_id)
	authority.rules.reroute_stale_targets(authority.world.entities)
	expect(authority.rules.target_is_available(player, authority.world.entities), "target is rerouted when its color disappears")


func test_bot_rebalance_and_limit() -> void:
	var authority := _authority()
	var initial_bots := _bot_count(authority)
	authority.join_player("human-1", "One")
	expect(_bot_count(authority) == initial_bots - 1, "real player replaces a bot")
	for index in range(1, 20):
		authority.join_player("human-%d" % index, "Human")
	expect(authority.world.entities.size() <= authority.config.max_entities, "entity maximum is enforced")
	var wanted_bots := maxi(0, authority.config.target_population - 19)
	expect(_bot_count(authority) == wanted_bots, "bots are removed as humans join")


func test_boundaries_and_bot_decisions() -> void:
	var authority := _authority()
	authority.join_player("edge-player", "Edge")
	var player: ColorHuntEntityState = authority.world.entities["edge-player"]
	player.position = Vector2(authority.config.player_radius, authority.config.player_radius)
	player.protection_until = 0.0
	authority.send_input(Vector2(-1, -1), 1)
	authority._tick(1.0 / float(authority.config.tick_rate))
	expect(player.position.x >= authority.config.player_radius, "left arena boundary")
	expect(player.position.y >= authority.config.player_radius, "top arena boundary")
	var bot: ColorHuntEntityState
	for id in authority.world.entities:
		if authority.world.entities[id].is_bot:
			bot = authority.world.entities[id]
			break
	bot.protection_until = 0.0
	var direction := authority.bot_controller.decide(bot, authority.world.entities)
	expect(direction.length() <= 1.001, "bot direction is normalized")
	expect(bot.ai_state in ["SearchingTarget", "ChasingTarget", "Escaping"], "bot uses a defined AI state")


func test_snapshot_restore() -> void:
	var authority := _authority()
	authority.join_player("restore-player", "Restore")
	var snapshot := authority.get_world_snapshot()
	var restored := ColorHuntWorldState.from_dictionary(snapshot)
	expect(restored.entities.size() == authority.world.entities.size(), "world snapshot restores entity count")
	var original: ColorHuntEntityState = authority.world.entities["restore-player"]
	var copy: ColorHuntEntityState = restored.entities["restore-player"]
	expect(copy.position == original.position and copy.target_color == original.target_color, "player state restores")


func test_remote_protocol() -> void:
	var adapter := ColorHuntRemoteAuthorityAdapter.new("ws://127.0.0.1:1")
	var received := {"value": {}}
	adapter.state_received.connect(func(snapshot): received["value"] = snapshot)
	adapter._handle_packet(JSON.stringify({
		"version": 1,
		"type": "snapshot",
		"snapshot": {
			"version": 2,
			"server_time": 1.0,
			"entities": [],
		},
	}).to_utf8_buffer())
	expect(int(received.value.get("version", 0)) == 2, "authoritative snapshot protocol parses")
	adapter._handle_packet(JSON.stringify({
		"version": 99,
		"type": "snapshot",
		"snapshot": {"version": 10},
	}).to_utf8_buffer())
	expect(int(received.value.get("version", 0)) == 2, "protocol version rejects newer incompatible messages")


func test_remote_reconnect() -> void:
	var adapter := ColorHuntRemoteAuthorityAdapter.new("ws://127.0.0.1:1")
	adapter._schedule_reconnect()
	expect(adapter.reconnect_at > 0.0, "remote adapter schedules reconnect")
	expect(adapter.reconnect_delay >= 2.0 and adapter.reconnect_delay <= 30.0, "reconnect uses bounded backoff")


func test_mouse_input() -> void:
	var reader := ColorHuntMouseInputReader.new()
	var transform := Transform2D(Vector2(2, 0), Vector2(0, 2), Vector2(100, 50))
	reader.set_from_screen(Vector2(300, 250), transform, Vector2(1000, 1000))
	expect(reader.target_world_position == Vector2(100, 100), "mouse screen position converts to camera world coordinates")
	expect(reader.direction_for(Vector2.ZERO).is_equal_approx(Vector2(0.70710677, 0.70710677)), "mouse direction is normalized")
	expect(reader.direction_for(reader.target_world_position + Vector2(5, 0)).is_zero_approx(), "mouse stops inside deadzone")
	var hovered_control := Control.new()
	expect(not reader.should_update_for(hovered_control), "UI blocks mouse movement input")
	expect(reader.should_update_for(null), "arena accepts mouse movement input")
	hovered_control.free()
	reader.set_from_screen(Vector2(0, 200), transform, Vector2(1000, 1000))
	expect(reader.direction_for(Vector2(100, 100)).x < 0.0, "mouse supports left movement")
	reader.set_from_screen(Vector2(100, 0), Transform2D.IDENTITY, Vector2(1000, 1000))
	expect(reader.direction_for(Vector2(100, 100)).y < 0.0, "mouse supports up movement")


func test_local_visual_identity() -> void:
	var visual_script := load("res://scripts/player/entity_visual.gd") as Script
	var visual: Node2D = visual_script.new()
	var config := ColorHuntConfig.load()
	var local := ColorHuntEntityState.new()
	local.id = "local"
	local.position = Vector2.ZERO
	local.body_color = 1
	visual.update_entity(local, false, config, true)
	expect(visual.is_local and not visual.is_target, "local player visual marker is local-only")
	local.protection_until = Time.get_unix_time_from_system() + 3.0
	visual.update_entity(local, false, config, true)
	expect(visual.respawn_flash > 0.0, "local respawn starts protection feedback")
	local.captures += 1
	visual.update_entity(local, false, config, true)
	expect(visual.capture_flash > 0.0, "local capture starts visual feedback")
	visual.update_entity(local, false, config, false)
	expect(not visual.is_local, "other players do not receive local marker")
	visual.free()


func test_leaderboard_cache() -> void:
	var panel := preload("res://scripts/ui/leaderboard_panel.gd").new()
	var config := ColorHuntConfig.load()
	var first := ColorHuntEntityState.new()
	first.id = "first"
	first.display_name = "First"
	first.captures = 5
	var values: Array = [first]
	panel.set_players(values, "first", config)
	var count := panel.rebuild_count
	panel.set_players(values.duplicate(), "first", config)
	expect(panel.rebuild_count == count, "leaderboard avoids redundant rebuilds")
	first.captures = 6
	panel.set_players(values, "first", config)
	expect(panel.rebuild_count == count + 1, "leaderboard redraws when data changes")
	panel.free()


func test_theme_branding() -> void:
	ColorHuntTheme.set_theme("dark")


func test_responsive_navigation() -> void:
	var scene := load("res://scenes/ui/hud.tscn") as PackedScene
	var hud := scene.instantiate()
	expect(hud.navigation_height_for(1280, false) == 92.0, "desktop top navigation height")
	expect(hud.navigation_height_for(800, false) == 124.0, "laptop top navigation wraps")
	expect(hud.navigation_height_for(420, true) == 156.0, "portrait mobile top navigation wraps")
	hud.free()
	expect(ColorHuntTheme.current_name == "dark" and ColorHuntTheme.color("accent") == Color("#34d399"), "dark theme is the default brand palette")
	expect(ColorHuntTheme.palette == ColorHuntTheme.DARK, "dark theme uses exact HosteDay tokens")
	ColorHuntTheme.set_theme("light")
	expect(ColorHuntTheme.color("accent") == Color("#0dbd86"), "light theme applies exact brand accent")
	expect(ColorHuntTheme.palette == ColorHuntTheme.LIGHT, "light theme uses exact HosteDay tokens")
	ColorHuntTheme._restore()
	expect(ColorHuntTheme.current_name == "light", "theme choice is persisted")
	expect(load("res://assets/branding/hosteday-logo.png") != null, "original HosteDay logo loads")
	ColorHuntTheme.set_theme("dark")


func test_localization() -> void:
	TranslationServer.set_locale("en")
	expect(tr("game_title") == "Color Hunt", "English translation loads")
	TranslationServer.set_locale("ar")
	expect(tr("game_title") == "مطاردة الألوان", "Arabic translation loads")
	var localization := ColorHuntLocalization.new()
	localization.set_locale("ar")
	expect(localization.is_rtl(), "Arabic layout direction is RTL")
	expect(localization.color_key("Blue") == "color_blue", "localized color key is stable")


func test_main_scene() -> void:
	var scene := load("res://scenes/bootstrap/main.tscn") as PackedScene
	expect(scene != null, "main scene loads")
	var instance := scene.instantiate()
	add_child(instance)
	await get_tree().process_frame
	expect(instance.find_child("LoginPanel") != null, "login screen instantiates")
	expect(instance.find_child("Arena") != null, "arena scene instantiates")
	instance.queue_free()


func test_account_scenes() -> void:
	var login_scene := load("res://scenes/auth/login_panel.tscn") as PackedScene
	var register_scene := load("res://scenes/auth/register_panel.tscn") as PackedScene
	var forgot_scene := load("res://scenes/auth/forgot_password_panel.tscn") as PackedScene
	var profile_scene := load("res://scenes/ui/profile_panel.tscn") as PackedScene
	expect(login_scene != null and register_scene != null and forgot_scene != null and profile_scene != null, "account scenes load")

	var register: Control = register_scene.instantiate()
	add_child(register)
	register._submit()
	expect(register.status.text == tr("invalid_name"), "registration validates name")
	register.name_input.text = "Valid User"
	register.email_input.text = "invalid"
	register._submit()
	expect(register.status.text == tr("invalid_email"), "registration validates email")
	register.queue_free()

	var forgot: Control = forgot_scene.instantiate()
	add_child(forgot)
	forgot._submit()
	expect(forgot.status.text == tr("invalid_email"), "reset validates email")
	forgot.queue_free()

	var profile: Control = profile_scene.instantiate()
	add_child(profile)
	var mock := ColorHuntMockAccountService.new()
	await profile.attach(mock, ColorHuntLocalization.new())
	expect(profile.name_input.text == "Mock User", "profile loads user")
	expect(profile.verification_label.text == tr("email_unverified"), "profile loads verification state")
	profile.name_input.text = "Updated User"
	profile.email_input.text = "updated@example.invalid"
	await profile._update_profile()
	expect(mock.user.name == "Updated User", "profile updates through service")
	var expired := {"emitted": false}
	profile.signed_out.connect(func(): expired.emitted = true)
	profile._show_error("session_expired")
	expect(bool(expired.emitted), "expired session returns to authentication")
	profile.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func test_local_preview_session() -> void:
	var scene := load("res://scenes/bootstrap/main.tscn") as PackedScene
	var instance: Control = scene.instantiate()
	add_child(instance)
	await instance._on_local_preview()
	expect(instance.session != null and instance.local_preview, "local preview session starts")
	expect(instance.hud.visible and instance.arena.visible, "local preview enters arena UI")
	expect(instance.adapter is ColorHuntLocalGameAuthority, "local preview uses explicit local authority")
	expect(is_equal_approx(instance.arena.position.y, instance.hud.navigation_height()), "world begins below independent top navigation")
	instance.arena.set_touch_direction(Vector2(1, 0))
	expect(instance.session.latest_direction().is_equal_approx(Vector2.ZERO) or instance.arena.using_touch, "mobile joystick is isolated from mouse input")
	var active_session: ColorHuntSession = instance.session
	await instance._close_game_session(false)
	instance._on_capture_effect("local-player", "bot_1")
	instance._on_capture_persist("local-player", "bot_1")
	expect(instance.session == null and active_session._stopped, "capture callbacks are safe after teardown")
	await instance._on_logout()
	instance.queue_free()
	await get_tree().process_frame


func test_invalid_example_configuration() -> void:
	var config := HostedayConfig.from_dictionary({"project_domain": "your-project.hosteday.com"})
	expect(config == null, "example config is rejected before login")


func _bot_count(authority: ColorHuntLocalGameAuthority) -> int:
	var count := 0
	for id in authority.world.entities:
		if (authority.world.entities[id] as ColorHuntEntityState).is_bot:
			count += 1
	return count
