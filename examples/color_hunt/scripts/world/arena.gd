extends Node2D

signal direction_changed(direction: Vector2)

@export var config_path := ColorHuntConfig.DEFAULT_PATH

@onready var camera: Camera2D = $Camera2D
@onready var entities_layer: Node2D = $Entities

var config: ColorHuntConfig
var session: ColorHuntSession
var entity_scene := preload("res://scenes/player/entity.tscn")
var bot_scene := preload("res://scenes/bot/bot.tscn")
var visual_nodes: Dictionary = {}
var target_position := Vector2.ZERO
var input_vector := Vector2.ZERO
var mouse_reader := ColorHuntMouseInputReader.new()
var touch_direction := Vector2.ZERO
var using_touch := false
var smoothed_input := Vector2.ZERO
var input_enabled := true
var mouse_motion_count := 0
var accepted_mouse_count := 0
var blocked_mouse_control := ""
var camera_safe_x_offset := 150.0


func _ready() -> void:
	config = ColorHuntConfig.load(config_path)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(config.arena_size.x)
	camera.limit_bottom = int(config.arena_size.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	queue_redraw()
	ColorHuntTheme.theme_changed.connect(func(_name, _palette): queue_redraw())


func attach_session(p_session: ColorHuntSession) -> void:
	session = p_session
	session.world_changed.connect(_on_world_changed)
	input_enabled = true


func detach_session() -> void:
	if session != null and session.world_changed.is_connected(_on_world_changed):
		session.world_changed.disconnect(_on_world_changed)
	session = null
	for id in visual_nodes:
		visual_nodes[id].queue_free()
	visual_nodes.clear()


func _physics_process(delta: float) -> void:
	if session == null:
		return
	session.tick(delta)
	var desired := touch_direction if using_touch else mouse_reader.direction_for(
		session.current_player().position if session.current_player() != null else Vector2.ZERO
	)
	smoothed_input = smoothed_input.lerp(desired, 1.0 - exp(-delta * 14.0))
	input_vector = smoothed_input.normalized() if smoothed_input.length() > 0.12 else Vector2.ZERO
	session.set_direction(input_vector)
	var player := session.current_player()
	if player != null:
		camera.global_position = camera.global_position.lerp(
			player.position + Vector2(camera_safe_x_offset, 0),
			1.0 - exp(-delta * 8.0),
		)
		camera.zoom = camera.zoom.lerp(Vector2.ONE, 1.0 - exp(-delta * 4.0))
		var target := session.nearest_target()
		target_position = target.position if target != null else Vector2.ZERO
	direction_changed.emit(input_vector)


func set_touch_direction(value: Vector2) -> void:
	touch_direction = value.limit_length()
	using_touch = not touch_direction.is_zero_approx()
	if using_touch:
		mouse_reader.clear()


func _input(event: InputEvent) -> void:
	if OS.has_feature("mobile") or session == null or not input_enabled:
		return
	if not event is InputEventMouseMotion:
		return
	mouse_motion_count += 1
	var hovered := get_viewport().gui_get_hovered_control()
	if not mouse_reader.should_update_for(hovered):
		blocked_mouse_control = hovered.name if hovered != null else ""
		return
	blocked_mouse_control = ""
	accepted_mouse_count += 1
	var canvas_mouse: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
	var local_mouse: Vector2 = to_local(canvas_mouse)
	if local_mouse.y < 0.0:
		return
	using_touch = false
	mouse_reader.set_world_target(local_mouse, config.arena_size)


func _on_world_changed(world: ColorHuntWorldState) -> void:
	var current_ids := {}
	var player := session.current_player()
	for id in world.entities:
		var entity: ColorHuntEntityState = world.entities[id]
		current_ids[id] = true
		var visual: Node2D = visual_nodes.get(id)
		if visual == null:
			visual = (bot_scene if entity.is_bot else entity_scene).instantiate()
			entities_layer.add_child(visual)
			visual_nodes[id] = visual
		visual.update_entity(
			entity,
			player != null and entity.id != player.id and entity.body_color == player.target_color,
			config,
			player != null and entity.id == player.id,
		)
	for id in visual_nodes.keys():
		if not current_ids.has(id):
			visual_nodes[id].queue_free()
			visual_nodes.erase(id)
	queue_redraw()


func world_to_screen(point: Vector2) -> Vector2:
	return get_screen_transform() * point


func _draw() -> void:
	if config == null:
		return
	draw_rect(Rect2(Vector2.ZERO, config.arena_size), ColorHuntTheme.color("primary"), true)
	for x in range(0, int(config.arena_size.x), 80):
		draw_line(Vector2(x, 0), Vector2(x, config.arena_size.y), Color(ColorHuntTheme.color("text_main"), 0.035))
	for y in range(0, int(config.arena_size.y), 80):
		draw_line(Vector2(0, y), Vector2(config.arena_size.x, y), Color(ColorHuntTheme.color("text_main"), 0.035))
	draw_rect(Rect2(Vector2.ZERO, config.arena_size), ColorHuntTheme.color("border"), false, 8)
	var obstacles := ColorHuntObstacles.new()
	for obstacle in obstacles.circles:
		draw_circle(obstacle.position, float(obstacle.radius) + 6, ColorHuntTheme.color("border"))
		draw_circle(obstacle.position, float(obstacle.radius), ColorHuntTheme.color("surface_muted"))
