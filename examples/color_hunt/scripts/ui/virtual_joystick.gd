extends Control

signal direction_changed(direction: Vector2)

var pointer_index := -1
var current_direction := Vector2.ZERO
var center := Vector2.ZERO
var maximum_radius := 52.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			pointer_index = event.index
			_update_direction(event.position)
		elif event.index == pointer_index:
			_reset()
	elif event is InputEventScreenDrag and event.index == pointer_index:
		_update_direction(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pointer_index = 0
			_update_direction(event.position)
		else:
			_reset()
	elif event is InputEventMouseMotion and pointer_index == 0:
		_update_direction(event.position)


func _draw() -> void:
	center = size * 0.5
	maximum_radius = minf(size.x, size.y) * 0.38
	draw_circle(center, maximum_radius, Color(1, 1, 1, 0.08))
	draw_circle(center, maximum_radius, Color(1, 1, 1, 0.28), false, 3.0)
	draw_circle(center + current_direction * maximum_radius, 24, Color(1, 1, 1, 0.65))


func _update_direction(position: Vector2) -> void:
	current_direction = (position - center).limit_length(maximum_radius) / maximum_radius
	direction_changed.emit(current_direction)
	queue_redraw()


func _reset() -> void:
	pointer_index = -1
	current_direction = Vector2.ZERO
	direction_changed.emit(current_direction)
	queue_redraw()
