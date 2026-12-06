class_name HostedayJobsClient
extends RefCounted

var config: HostedayConfig
var http: HostedayHttpClient
var _disposed := false


func _init(p_config: HostedayConfig, p_http: HostedayHttpClient) -> void:
	config = p_config
	http = p_http


func dispatch(name: String, payload: Dictionary = {}, delay_seconds: int = 0) -> Variant:
	if _disposed:
		return HostedayError.new("HosteDay Jobs client is disposed.")
	if not config.jobs_enabled:
		return HostedayError.new("Background jobs are disabled.", 403)
	return await http.post_request("/api/jobs", {
		"job": name.strip_edges(),
		"payload": payload,
		"delay_seconds": max(0, delay_seconds),
	}, {"with_auth": true})


func get_status(job_id: String) -> Variant:
	if job_id.strip_edges().is_empty():
		return HostedayError.new("A job ID is required.", 422)
	return await http.get_request("/api/jobs/" + job_id.uri_encode(), {"with_auth": true})


func list_jobs(options: Dictionary = {}) -> Variant:
	var query: Dictionary = {}
	for key in ["page", "per_page", "status"]:
		if options.has(key):
			query[key] = options[key]
	return await http.get_request("/api/jobs", {
		"with_auth": options.get("with_auth", true),
		"query": query,
	})


func dispose() -> void:
	_disposed = true
