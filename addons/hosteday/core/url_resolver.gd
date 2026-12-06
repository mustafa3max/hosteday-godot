class_name HostedayUrlResolver
extends RefCounted

var host: String
var api_base_url: String
var api_origin: String


func _init(project_domain: String, api_base_url_override: String = "") -> void:
	host = _normalize_host(project_domain)
	api_base_url = _normalize_api_base(
		api_base_url_override if not api_base_url_override.is_empty() else host
	)
	api_origin = _origin(api_base_url)


func api(path: String) -> String:
	var input := path.strip_edges()
	if input.contains("#"):
		push_error("REST URLs cannot contain fragments.")
		return ""
	if not _validate_path(input):
		return ""

	var parsed := _split_url(input)
	if parsed.scheme:
		if parsed.origin != api_origin:
			push_error("REST URL origin does not match the configured API origin.")
			return ""

	var relative: String = parsed.path.trim_prefix("/").trim_prefix("api/").trim_prefix("api")
	var base := api_base_url.trim_suffix("/")
	var result: String = base + ("/" + relative.trim_prefix("/") if not relative.is_empty() else "")
	if not parsed.query.is_empty():
		result += "?" + parsed.query
	return result


func with_id(resource: String, id: Variant) -> String:
	var encoded: String = str(id).uri_encode()
	return api(resource).trim_suffix("/") + "/" + encoded


func storage(path: String) -> String:
	var input := path.strip_edges()
	var split := _split_url(input)
	if split.scheme:
		if split.scheme != "http" and split.scheme != "https":
			return ""
		return input
	if not _validate_path(input):
		return ""
	var relative: String = split.path.trim_prefix("/").trim_prefix("storage/")
	if relative.is_empty():
		return ""
	return host + "/storage/" + relative


func _normalize_host(value: String) -> String:
	var input := value.strip_edges()
	if input.is_empty():
		push_error("project_domain is required.")
		return ""
	if not input.contains("://"):
		input = "https://" + input
	var split := _split_url(input)
	if not split.scheme in ["http", "https"] or split.authority.is_empty():
		push_error("A valid HTTP(S) project domain is required.")
		return ""
	return split.origin


func _normalize_api_base(value: String) -> String:
	var input := value.strip_edges()
	if not input.contains("://"):
		input = "https://" + input
	var split := _split_url(input)
	var clean_path: String = split.path.trim_suffix("/")
	if clean_path.is_empty():
		clean_path = "/api"
	elif clean_path == "/api/":
		clean_path = "/api"
	return split.origin + clean_path


func _origin(value: String) -> String:
	return _split_url(value).origin


func _split_url(value: String) -> Dictionary:
	var scheme_end := value.find("://")
	if scheme_end < 0:
		var relative_query_at := value.find("?")
		var relative_path := value if relative_query_at < 0 else value.substr(0, relative_query_at)
		var relative_query := "" if relative_query_at < 0 else value.substr(relative_query_at + 1)
		return {
			"scheme": "",
			"authority": "",
			"origin": "",
			"path": relative_path,
			"query": relative_query,
		}
	var scheme := ""
	var rest := value
	scheme = value.substr(0, scheme_end).to_lower()
	rest = value.substr(scheme_end + 3)
	var slash := rest.find("/")
	var authority := rest if slash < 0 else rest.substr(0, slash)
	var path_and_query := "" if slash < 0 else rest.substr(slash)
	var query_at := path_and_query.find("?")
	var path := path_and_query if query_at < 0 else path_and_query.substr(0, query_at)
	var query := "" if query_at < 0 else path_and_query.substr(query_at + 1)
	return {
		"scheme": scheme,
		"authority": authority,
		"origin": (scheme + "://" + authority) if not scheme.is_empty() else "",
		"path": path,
		"query": query,
	}


func _validate_path(value: String) -> bool:
	var raw_path := value.split("?", false, 1)[0].split("#", false, 1)[0]
	for segment in raw_path.split("/"):
		var decoded := segment.uri_decode()
		if segment in [".", ".."] or decoded in [".", ".."] or decoded.contains("/") or segment.contains("\\") or decoded.contains("\\"):
			push_error("Path traversal is not supported.")
			return false
	return true
