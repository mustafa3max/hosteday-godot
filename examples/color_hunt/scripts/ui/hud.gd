extends CanvasLayer

signal settings_pressed()
signal stats_pressed()
signal language_pressed()
signal logout_pressed()
signal navigation_resized(height: float)

@onready var root: Control = $Root
@onready var top_bar: PanelContainer = %TopBar
@onready var right_rail: Control = %RightRail
@onready var own_swatch: ColorRect = %OwnSwatch
@onready var own_label: Label = %OwnLabel
@onready var target_swatch: ColorRect = %TargetSwatch
@onready var target_label: Label = %TargetLabel
@onready var captures_label: Label = %CapturesLabel
@onready var players_label: Label = %PlayersLabel
@onready var connection_label: Label = %ConnectionLabel
@onready var leaderboard: Control = %Leaderboard
@onready var local_notice: Label = %LocalNotice
@onready var joystick: Control = %VirtualJoystick
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var stats_panel: PanelContainer = %StatsPanel
@onready var target_arrow: Label = %TargetArrow
@onready var settings_button: Button = %SettingsButton
@onready var stats_button: Button = %StatsButton
@onready var language_button: Button = %LanguageButton
@onready var logout_button: Button = %LogoutButton
@onready var theme_button: Button = %ThemeButton

var session: ColorHuntSession
var localization: ColorHuntLocalization
var arena: Node2D
var local_mode := false


func _ready() -> void:
	joystick.direction_changed.connect(_on_direction_changed)
	settings_button.pressed.connect(settings_panel_show)
	stats_button.pressed.connect(stats_panel_show)
	language_button.pressed.connect(language_pressed.emit)
	logout_button.pressed.connect(logout_pressed.emit)
	theme_button.pressed.connect(ColorHuntTheme.toggle)
	ColorHuntTheme.theme_changed.connect(_on_theme_changed)
	_update_navigation_size()
	top_bar.resized.connect(_update_navigation_size)


func attach(
		p_session: ColorHuntSession,
		p_localization: ColorHuntLocalization,
		p_arena: Node2D,
		p_local_mode: bool,
		) -> void:
	session = p_session
	localization = p_localization
	arena = p_arena
	local_mode = p_local_mode
	session.target_changed.connect(_on_target_changed)
	session.captures_changed.connect(_on_captures_changed)
	session.connection_changed.connect(_on_connection_changed)
	session.world_changed.connect(_on_world_changed)
	refresh_translations()


func detach_session() -> void:
	if session == null:
		return
	if session.target_changed.is_connected(_on_target_changed):
		session.target_changed.disconnect(_on_target_changed)
	if session.connection_changed.is_connected(_on_connection_changed):
		session.connection_changed.disconnect(_on_connection_changed)
	if session.captures_changed.is_connected(_on_captures_changed):
		session.captures_changed.disconnect(_on_captures_changed)
	if session.world_changed.is_connected(_on_world_changed):
		session.world_changed.disconnect(_on_world_changed)
	session = null


func refresh_translations() -> void:
	localization.apply_direction(root)
	ColorHuntTheme.apply(root)
	settings_button.text = "⚙ " + tr("settings")
	stats_button.text = "● " + tr("profile")
	language_button.text = tr("arabic" if localization.locale == "en" else "english")
	logout_button.text = tr("logout")
	theme_button.text = tr("switch_to_light" if ColorHuntTheme.current_name == "dark" else "switch_to_dark")
	local_notice.text = tr("local_preview_notice")
	local_notice.visible = local_mode
	target_label.text = tr("target_color")
	joystick.visible = OS.has_feature("mobile")
	%TopBar.tooltip_text = tr("mouse_controls" if not joystick.visible else "touch_controls")
	var player := session.current_player() if session != null else null
	_on_target_changed(player.target_color if player != null else 0)
	_on_world_changed(session.world if session != null else ColorHuntWorldState.new())


func settings_panel_show() -> void:
	settings_panel.visible = not settings_panel.visible
	settings_pressed.emit()


func stats_panel_show() -> void:
	stats_panel.visible = not stats_panel.visible
	stats_pressed.emit()


func _process(_delta: float) -> void:
	_update_target_arrow()


func _on_direction_changed(direction: Vector2) -> void:
	if session != null:
		session.set_direction(direction)


func _on_target_changed(color_index: int) -> void:
	target_swatch.color = session.config.color_for(color_index)
	var player := session.current_player()
	if player != null:
		own_swatch.color = session.config.color_for(player.body_color)
		own_label.text = tr("your_color") + ": " + tr(
			localization.color_key(session.config.color_name(player.body_color))
		)
	target_label.text = tr("target_color") + ": " + tr(
		localization.color_key(session.config.color_name(color_index))
	)


func _on_captures_changed(value: int) -> void:
	captures_label.text = "%s: %d" % [tr("captures"), value]


func _on_connection_changed(connected: bool) -> void:
	connection_label.text = tr("connected" if connected else "reconnecting")
	connection_label.modulate = Color("#22C55E") if connected else Color("#F59E0B")


func _on_world_changed(world: ColorHuntWorldState) -> void:
	players_label.text = "%s: %d" % [tr("players"), world.entities.size()]
	var players: Array = world.entities.values()
	var stats := session.current_player()
	leaderboard.set_players(players, session.player_id, session.config)
	if stats != null:
		own_swatch.color = session.config.color_for(stats.body_color)
		own_label.text = tr("your_color") + ": " + tr(
			localization.color_key(session.config.color_name(stats.body_color))
		)
	%StatsText.text = "%s: %d" % [tr("captures"), stats.captures if stats != null else 0]


func _update_target_arrow() -> void:
	if session == null or arena == null:
		target_arrow.visible = false
		return
	var target := session.nearest_target()
	var player := session.current_player()
	if target == null or player == null:
		target_arrow.visible = false
		return
	var screen: Vector2 = arena.world_to_screen(target.position)
	var viewport_size := get_viewport().get_visible_rect().size
	var margin := 70.0
	var visible := Rect2(Vector2.ZERO, viewport_size).has_point(screen)
	target_arrow.visible = not visible
	if visible:
		return
	var clamped := Vector2(
		clampf(screen.x, margin, viewport_size.x - margin),
		clampf(screen.y, margin, viewport_size.y - margin),
	)
	target_arrow.global_position = clamped
	target_arrow.rotation = player.position.angle_to_point(target.position) - PI * 0.5
	target_arrow.modulate = session.config.color_for(target.body_color)


func _on_theme_changed(_name: String, _palette: Dictionary) -> void:
	ColorHuntTheme.apply(root)
	refresh_translations()


func navigation_height() -> float:
	return top_bar.size.y


func _update_navigation_size() -> void:
	var width := root.size.x
	var height := navigation_height_for(width, OS.has_feature("mobile"))
	right_rail.visible = width >= 760
	top_bar.offset_bottom = height
	navigation_resized.emit(height)


func navigation_height_for(width: float, mobile: bool) -> float:
	if mobile and width < 600:
		return 156.0
	if width < 900:
		return 124.0
	return 92.0
