class_name ColorHuntConfig
extends RefCounted

const DEFAULT_PATH := "res://resources/configuration/game_settings.json"

var arena_size := Vector2(2400, 1600)
var max_entities := 50
var target_population := 12
var colors: Array[Dictionary] = []
var player_radius := 24.0
var capture_distance := 48.0
var move_speed := 280.0
var bot_speed := 220.0
var respawn_protection_seconds := 3.0
var safe_respawn_distance := 420.0
var tick_rate := 20
var hosteday_presence_channel := "color-hunt.arena.global"
var hosteday_public_channel := "color-hunt.announcements"
var hosteday_stats_resource := "color_hunt_stats"


static func load(path: String = DEFAULT_PATH) -> ColorHuntConfig:
	var config := ColorHuntConfig.new()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		return config
	var area: Variant = raw.get("arena_size", [2400, 1600])
	if area is Array and area.size() == 2:
		config.arena_size = Vector2(float(area[0]), float(area[1]))
	config.max_entities = maxi(2, int(raw.get("max_entities", config.max_entities)))
	config.target_population = clampi(
		int(raw.get("target_population", config.target_population)),
		2,
		config.max_entities,
	)
	var color_items: Variant = raw.get("colors", [])
	if color_items is Array:
		for item in color_items:
			if item is Dictionary and item.has("name") and item.has("hex"):
				config.colors.append({
					"name": str(item.name),
					"hex": str(item.hex),
				})
	config.player_radius = float(raw.get("player_radius", config.player_radius))
	config.capture_distance = float(raw.get("capture_distance", config.capture_distance))
	config.move_speed = float(raw.get("move_speed", config.move_speed))
	config.bot_speed = float(raw.get("bot_speed", config.bot_speed))
	config.respawn_protection_seconds = float(raw.get("respawn_protection_seconds", config.respawn_protection_seconds))
	config.safe_respawn_distance = float(raw.get("safe_respawn_distance", config.safe_respawn_distance))
	config.tick_rate = maxi(1, int(raw.get("tick_rate", config.tick_rate)))
	config.hosteday_presence_channel = str(raw.get("hosteday_presence_channel", config.hosteday_presence_channel))
	config.hosteday_public_channel = str(raw.get("hosteday_public_channel", config.hosteday_public_channel))
	config.hosteday_stats_resource = str(raw.get("hosteday_stats_resource", config.hosteday_stats_resource))
	return config


func color_for(index: int) -> Color:
	if colors.is_empty():
		return Color.WHITE
	return Color.from_string(str(colors[index % colors.size()].hex), Color.WHITE)


func color_name(index: int) -> String:
	if colors.is_empty():
		return ""
	return str(colors[index % colors.size()].name)
