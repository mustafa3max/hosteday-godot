extends Node2D

var age := 0.0
var duration := 0.8


func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= duration:
		queue_free()


func _draw() -> void:
	var ratio := clampf(age / duration, 0.0, 1.0)
	draw_arc(
		Vector2.ZERO,
		20.0 + ratio * 100.0,
		0.0,
		TAU,
		48,
		Color(1.0, 1.0, 1.0, 1.0 - ratio),
		6.0,
		true,
	)
