extends SceneTree


func _initialize() -> void:
	OS.set_environment("COLOR_HUNT_SKIP_RESTORE", "1")
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://scenes/bootstrap/main.tscn") as PackedScene
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	await main._on_local_preview()
	for _i in range(6):
		await process_frame

	var authority := main.adapter as ColorHuntLocalGameAuthority
	var arena = main.arena
	arena.camera.position_smoothing_enabled = false
	await _reset_player(authority, main, arena)
	var player: ColorHuntEntityState = main.session.current_player()
	if player == null:
		_fail("No local player")
		return
	var start := player.position
	arena.camera.global_position = player.position + Vector2(arena.camera_safe_x_offset, 0)
	await process_frame
	var start_camera: Vector2 = arena.camera.global_position
	var destination: Vector2 = _player_screen(arena, player.id) + Vector2(100, 0)
	_send_mouse(destination)
	for _i in range(8):
		await process_frame

	if main.session.latest_direction().x <= 0.2:
		_fail("Mouse event did not produce rightward direction (motions=%d accepted=%d blocked=%s target=%s direction=%s)" % [
			arena.mouse_motion_count,
			arena.accepted_mouse_count,
			arena.blocked_mouse_control,
			arena.mouse_reader.target_world_position,
			main.session.latest_direction(),
		])
		return

	await _reset_player(authority, main, arena)
	_send_mouse(_player_screen(arena, main.session.player_id) + Vector2(-100, 0))
	for _i in range(15):
		await process_frame
	if main.session.latest_direction().x >= -0.2:
		_fail("Mouse event did not change leftward direction (target=%s direction=%s)" % [
			arena.mouse_reader.target_world_position,
			main.session.latest_direction(),
		])
		return

	await _reset_player(authority, main, arena)
	_send_mouse(_player_screen(arena, main.session.player_id) + Vector2(0, -100))
	for _i in range(15):
		await process_frame
	if main.session.latest_direction().y >= -0.2:
		_fail("Mouse event did not move upward (accepted=%d blocked=%s target=%s direction=%s)" % [
			arena.accepted_mouse_count,
			arena.blocked_mouse_control,
			arena.mouse_reader.target_world_position,
			main.session.latest_direction(),
		])
		return

	await _reset_player(authority, main, arena)
	_send_mouse(_player_screen(arena, main.session.player_id) + Vector2(0, 100))
	for _i in range(15):
		await process_frame
	if main.session.latest_direction().y <= 0.2:
		_fail("Mouse event did not move downward")
		return

	var previous_target: Vector2 = arena.mouse_reader.target_world_position
	_send_mouse(Vector2(400, 30))
	await process_frame
	if arena.mouse_reader.target_world_position.distance_to(previous_target) > 1.0:
		_fail("Top navigation changed mouse movement target")
		return

	await _reset_player(authority, main, arena)
	var current_player: ColorHuntEntityState = main.session.current_player()
	arena.camera.global_position = current_player.position + Vector2(arena.camera_safe_x_offset, 0)
	await process_frame
	_send_mouse(_player_screen(arena, main.session.player_id))
	for _i in range(30):
		await physics_frame
	if not main.session.latest_direction().is_zero_approx():
		_fail("Player did not stop inside mouse deadzone (accepted=%d blocked=%s distance=%s target=%s direction=%s)" % [
			arena.accepted_mouse_count,
			arena.blocked_mouse_control,
			main.session.current_player().position.distance_to(arena.mouse_reader.target_world_position),
			arena.mouse_reader.target_world_position,
			main.session.latest_direction(),
		])
		return

	for _i in range(30):
		await physics_frame
	arena.camera.position_smoothing_enabled = true
	var final_player: ColorHuntEntityState = main.session.current_player()
	final_player.position += Vector2(220, 0)
	authority._publish()
	for _i in range(20):
		await process_frame
	if final_player == null or final_player.position == start:
		_fail("Player did not move after mouse events")
		return
	if arena.camera.global_position.distance_to(start_camera) < 0.5:
		_fail("Camera did not follow player movement")
		return

	print("PASS: graphical mouse movement, four directions, deadzone, camera follow, and navbar guard")
	quit(0)


func _send_mouse(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	Input.parse_input_event(event)


func _player_screen(arena, player_id: String) -> Vector2:
	var visual: Node2D = arena.visual_nodes.get(player_id)
	return visual.get_screen_transform() * Vector2.ZERO if visual != null else Vector2.ZERO


func _reset_player(authority: ColorHuntLocalGameAuthority, main, arena) -> void:
	var entity: ColorHuntEntityState = authority.world.entities[main.session.player_id]
	entity.position = authority.config.arena_size * 0.5
	entity.protection_until = 0.0
	arena.mouse_reader.clear()
	arena.smoothed_input = Vector2.ZERO
	authority._publish()
	await process_frame
	var visual: Node2D = arena.visual_nodes.get(main.session.player_id)
	if visual != null:
		visual.position = entity.position
	arena.camera.global_position = entity.position + Vector2(arena.camera_safe_x_offset, 0)
	await process_frame


func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
