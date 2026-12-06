extends Node2D

var config: ColorHuntConfig
var entity: ColorHuntEntityState
var is_target := false
var is_local := false
var pulse := 0.0
var visual_target := Vector2.ZERO
var previous_captures := -1
var capture_flash := 0.0
var was_protected := false
var respawn_flash := 0.0
var movement_trail := 0.0


func _ready() -> void:
	set_process(true)


func update_entity(
		value: ColorHuntEntityState,
		p_target: bool,
		p_config: ColorHuntConfig,
		p_local: bool = false,
		) -> void:
	entity = value
	is_target = p_target
	is_local = p_local
	config = p_config
	visual_target = entity.position
	if position == Vector2.ZERO:
		position = visual_target
	var protected := entity.protection_until > Time.get_unix_time_from_system()
	if protected and not was_protected:
		respawn_flash = 1.0
	was_protected = protected
	if previous_captures >= 0 and entity.captures > previous_captures and is_local:
		capture_flash = 1.0
	previous_captures = entity.captures
	queue_redraw()


func _process(delta: float) -> void:
	pulse += delta
	position = position.lerp(visual_target, 1.0 - exp(-delta * 18.0))
	movement_trail = move_toward(
		movement_trail,
		1.0 if position.distance_to(visual_target) > 2.0 else 0.0,
		delta * 6.0,
	)
	capture_flash = maxf(0.0, capture_flash - delta * 1.7)
	respawn_flash = maxf(0.0, respawn_flash - delta * 1.3)
	if (is_target or is_local or movement_trail > 0.0 or capture_flash > 0.0 or respawn_flash > 0.0) and pulse > 0.03:
		pulse = 0.0
		queue_redraw()


func _draw() -> void:
	if entity == null or config == null:
		return
	var radius := config.player_radius
	draw_circle(Vector2(3, 5), radius + 1, Color(0, 0, 0, 0.28))
	draw_circle(Vector2.ZERO, radius, config.color_for(entity.body_color))
	draw_arc(
		Vector2.ZERO,
		radius - 2,
		0,
		TAU,
		32,
		Color.WHITE,
		2.0,
		true,
	)
	if is_local:
		var accent := ColorHuntTheme.color("accent")
		draw_circle(Vector2(0, radius + 4), radius * 0.85, Color(accent, 0.12 + movement_trail * 0.08))
		draw_arc(Vector2.ZERO, radius + 8, 0, TAU, 48, accent, 5.0, true)
		draw_arc(Vector2.ZERO, radius + 14 + movement_trail * 3.0, 0, TAU, 48, Color(accent, 0.35), 2.0, true)
		draw_polygon(
			[
				Vector2(0, -radius - 18),
				Vector2(-8, -radius - 32),
				Vector2(8, -radius - 32),
			],
			[accent, accent, accent],
		)
		_draw_label(tr("you"), Vector2(0, -radius - 46), accent)
		if movement_trail > 0.0:
			draw_circle(Vector2(0, radius + 5), radius * (0.7 + movement_trail * 0.15), Color(accent, 0.08))
	var protected := entity.protection_until > Time.get_unix_time_from_system()
	if protected:
		draw_arc(
			Vector2.ZERO,
			radius + 10,
			0,
			TAU,
			40,
			Color(0.7, 0.9, 1.0, 0.9),
			4.0,
			true,
		)
		if is_local:
			var protection_ratio := clampf((entity.protection_until - Time.get_unix_time_from_system()) / 3.0, 0.0, 1.0)
			draw_arc(Vector2.ZERO, radius + 18, -PI * 0.5, -PI * 0.5 + TAU * protection_ratio, 40, ColorHuntTheme.color("accent"), 3.0, true)
	if is_target:
		var scale_pulse := 1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.08
		draw_arc(
			Vector2.ZERO,
			(radius + 8) * scale_pulse,
			0,
			TAU,
			40,
			Color.WHITE,
			4.0,
			true,
		)
	if capture_flash > 0.0:
		draw_arc(
			Vector2.ZERO,
			radius + 20 + (1.0 - capture_flash) * 45.0,
			0,
			TAU,
			48,
			Color(ColorHuntTheme.color("accent"), capture_flash),
			5.0,
			true,
		)
	if respawn_flash > 0.0:
		draw_circle(
			Vector2.ZERO,
			radius + 10 + (1.0 - respawn_flash) * 50.0,
			Color(1, 1, 1, respawn_flash * 0.16),
		)


func _draw_label(text: String, center: Vector2, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var font_size := 16
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	draw_string(
		font,
		center - Vector2(width * 0.5, 0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		width,
		font_size,
		color,
	)
