extends Control

var players: Array = []
var local_id := ""
var config: ColorHuntConfig
var signature := ""
var rebuild_count := 0


func set_players(values: Array, p_local_id: String, p_config: ColorHuntConfig) -> void:
	local_id = p_local_id
	config = p_config
	values.sort_custom(func(a, b): return int(a.captures) > int(b.captures))
	players = values.slice(0, mini(values.size(), 6))
	var next_signature := ""
	for player in players:
		next_signature += "%s:%d:%d;" % [player.id, player.captures, player.body_color]
	if next_signature != signature:
		signature = next_signature
		rebuild_count += 1
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var surface := ColorHuntTheme.color("surface")
	var border := ColorHuntTheme.color("border")
	var text := ColorHuntTheme.color("text_main")
	var muted := ColorHuntTheme.color("text_muted")
	draw_rect(Rect2(Vector2.ZERO, size), Color(surface, 0.94), true)
	draw_rect(Rect2(Vector2.ZERO, size), border, false, 1.5)
	var font := ThemeDB.fallback_font
	var y := 28.0
	draw_string(
		font,
		Vector2(18, y),
		tr("leaderboard"),
		HORIZONTAL_ALIGNMENT_LEFT,
		size.x - 36,
		19,
		text,
	)
	y += 28.0
	for index in players.size():
		var player: ColorHuntEntityState = players[index]
		var row_rect := Rect2(8, y - 19, size.x - 16, 34)
		if player.id == local_id:
			draw_rect(row_rect, Color(ColorHuntTheme.color("accent"), 0.16), true)
		draw_circle(Vector2(26, y - 2), 8, config.color_for(player.body_color) if config != null else muted)
		var name := player.display_name
		if player.is_bot:
			name = "%s %s" % [tr("bot"), player.id.trim_prefix("bot_")]
		draw_string(
			font,
			Vector2(44, y + 4),
			"%d. %s" % [index + 1, name],
			HORIZONTAL_ALIGNMENT_LEFT,
			size.x - 105,
			15,
			text,
		)
		draw_string(
			font,
			Vector2(size.x - 62, y + 4),
			str(player.captures),
			HORIZONTAL_ALIGNMENT_RIGHT,
			44,
			16,
			muted,
		)
		y += 37.0
