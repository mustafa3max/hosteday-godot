class_name ColorHuntMouseInputReader
extends RefCounted

const STOP_DISTANCE := 42.0

var target_world_position := Vector2.ZERO
var has_target := false


func set_from_screen(
		screen_position: Vector2,
		canvas_transform: Transform2D,
		arena_bounds: Vector2,
		) -> void:
	target_world_position = canvas_transform.affine_inverse() * screen_position
	target_world_position.x = clampf(target_world_position.x, 0.0, arena_bounds.x)
	target_world_position.y = clampf(target_world_position.y, 0.0, arena_bounds.y)
	has_target = true


func set_world_target(world_position: Vector2, arena_bounds: Vector2) -> void:
	target_world_position.x = clampf(world_position.x, 0.0, arena_bounds.x)
	target_world_position.y = clampf(world_position.y, 0.0, arena_bounds.y)
	has_target = true


func direction_for(player_position: Vector2) -> Vector2:
	if not has_target:
		return Vector2.ZERO
	var offset := target_world_position - player_position
	if offset.length_squared() <= STOP_DISTANCE * STOP_DISTANCE:
		return Vector2.ZERO
	return offset.normalized()


func clear() -> void:
	has_target = false


func should_update_for(hovered_control: Control) -> bool:
	return hovered_control == null
