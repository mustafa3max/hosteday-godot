class_name ColorHuntObstacles
extends RefCounted

var circles: Array[Dictionary] = [
	{"position": Vector2(620, 420), "radius": 84},
	{"position": Vector2(1060, 980), "radius": 96},
	{"position": Vector2(1740, 360), "radius": 72},
	{"position": Vector2(1760, 1180), "radius": 110},
	{"position": Vector2(1280, 760), "radius": 68},
]


func move(position: Vector2, velocity: Vector2, delta: float, entity_radius: float, bounds: Vector2) -> Vector2:
	var next := position + velocity * delta
	next.x = clampf(next.x, entity_radius, bounds.x - entity_radius)
	next.y = clampf(next.y, entity_radius, bounds.y - entity_radius)
	for obstacle in circles:
		var center: Vector2 = obstacle.position
		var minimum: float = float(obstacle.radius) + entity_radius
		var delta_vector := next - center
		if delta_vector.length() < minimum:
			next = center + delta_vector.normalized() * minimum
	return next


func is_safe(position: Vector2, entity_radius: float) -> bool:
	for obstacle in circles:
		if position.distance_to(obstacle.position) <= float(obstacle.radius) + entity_radius + 20.0:
			return false
	return true
