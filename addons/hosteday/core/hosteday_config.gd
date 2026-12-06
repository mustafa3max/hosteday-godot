class_name HostedayConfig
extends RefCounted

var project_domain := ""
var api_base_url := ""
var project_api_key := ""
var api_token_header := "X-Api-Token"
var realtime_app_key := ""
var realtime_host := ""
var realtime_scheme := "wss"
var realtime_port := 443
var features := {
	"push_notifications": true,
	"realtime_websockets": true,
	"database_management": true,
}
var jobs_enabled := true
var notifications_enabled := true
var firebase: Dictionary = {}
var urls: HostedayUrlResolver


static func from_file(path: String = "res://hosteday_config.json") -> HostedayConfig:
	if not FileAccess.file_exists(path):
		push_error("Missing HosteDay configuration at %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_error("HosteDay configuration must be a JSON object.")
		return null
	return from_dictionary(parsed)


static func from_dictionary(raw: Dictionary) -> HostedayConfig:
	var config := HostedayConfig.new()
	config.project_domain = str(raw.get("project_domain", raw.get("domain", ""))).strip_edges()
	config.api_base_url = str(raw.get("api_base_url", raw.get("base_url", ""))).strip_edges()
	config.project_api_key = str(raw.get("project_api_key", raw.get("api_token", ""))).strip_edges()
	config.api_token_header = str(raw.get("api_token_header", "X-Api-Token")).strip_edges()
	config.realtime_app_key = str(raw.get("realtime_app_key", raw.get("pusher_key", raw.get("ws_key", "")))).strip_edges()
	config.realtime_host = str(raw.get("realtime_host", raw.get("ws_host", ""))).strip_edges()
	config.realtime_scheme = str(raw.get("realtime_scheme", raw.get("ws_scheme", "wss"))).to_lower()
	config.realtime_port = int(raw.get("realtime_port", raw.get("ws_port", 443 if config.realtime_scheme == "wss" else 80)))
	config.jobs_enabled = bool(raw.get("jobs_enabled", raw.get("jobs", true)))
	config.notifications_enabled = bool(raw.get("notifications_enabled", raw.get("push_notifications", true)))
	if raw.get("features") is Dictionary:
		config.features.merge(raw.features, true)
	for key in [
		"firebase_api_key",
		"firebase_app_id",
		"firebase_messaging_sender_id",
		"firebase_project_id",
		"firebase_vapid_key",
		"firebase_auth_domain",
		"firebase_storage_bucket",
		"firebase_measurement_id",
	]:
		if raw.has(key):
			config.firebase[key] = raw[key]
	if (
		(config.project_domain.is_empty() and config.api_base_url.is_empty())
		or config.project_domain.begins_with("your-project.")
		or config.project_domain.contains("<")
		or config.project_domain.contains(">")
	):
		push_error("project_domain or api_base_url is required.")
		return null
	if not config.realtime_scheme in ["ws", "wss"]:
		push_error("realtime_scheme must be ws or wss.")
		return null
	if config.realtime_port < 1 or config.realtime_port > 65535:
		push_error("realtime_port is invalid.")
		return null
	config.urls = HostedayUrlResolver.new(config.project_domain, config.api_base_url)
	return config


func has_realtime() -> bool:
	return not realtime_host.is_empty() and not realtime_app_key.is_empty()
