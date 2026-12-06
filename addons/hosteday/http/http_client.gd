class_name HostedayHttpClient
extends Node

var config: HostedayConfig
var token_provider: Callable
var timeout_seconds := 30.0
var _requests: Array[HTTPRequest] = []
var _disposed := false


func _init(p_config: HostedayConfig, p_token_provider: Callable = Callable()) -> void:
	config = p_config
	token_provider = p_token_provider


func get_request(path: String, options: Dictionary = {}) -> Variant:
	return await request(HTTPClient.METHOD_GET, path, null, options)


func post_request(path: String, body: Variant = null, options: Dictionary = {}) -> Variant:
	return await request(HTTPClient.METHOD_POST, path, body, options)


func put_request(path: String, body: Variant = null, options: Dictionary = {}) -> Variant:
	return await request(HTTPClient.METHOD_PUT, path, body, options)


func patch_request(path: String, body: Variant = null, options: Dictionary = {}) -> Variant:
	return await request(HTTPClient.METHOD_PATCH, path, body, options)


func delete_request(path: String, body: Variant = null, options: Dictionary = {}) -> Variant:
	return await request(HTTPClient.METHOD_DELETE, path, body, options)


func post_form(path: String, form: Dictionary, options: Dictionary = {}) -> Variant:
	var merged := options.duplicate(true)
	merged["content_type"] = "application/x-www-form-urlencoded"
	merged["raw_body"] = _encode_form(form)
	return await request(HTTPClient.METHOD_POST, path, null, merged)


func request(method: int, path: String, body: Variant = null, options: Dictionary = {}) -> Variant:
	if _disposed:
		return HostedayError.new("HosteDay HTTP client is disposed.")
	var url := config.urls.api(path)
	if url.is_empty():
		return HostedayError.new("Invalid HosteDay API URL.")
	var query: Dictionary = options.get("query", {})
	if not query.is_empty():
		var encoded := _encode_query(query)
		url += ("&" if url.contains("?") else "?") + encoded
	var headers: PackedStringArray = ["Accept: application/json"]
	var custom_headers: Dictionary = options.get("headers", {})
	for key in custom_headers:
		headers.append("%s: %s" % [key, custom_headers[key]])
	if not config.project_api_key.is_empty():
		headers.append("%s: %s" % [config.api_token_header, config.project_api_key])
	if options.get("with_auth", false):
		var token := _get_token()
		if token.is_empty():
			return HostedayError.new("Authentication token is required.", 401)
		headers.append("Authorization: Bearer %s" % token)
	var content_type := str(options.get("content_type", "application/json"))
	var raw_body := PackedByteArray()
	if options.has("raw_body"):
		var supplied: Variant = options.raw_body
		raw_body = supplied.to_utf8_buffer() if supplied is String else supplied
	elif body != null:
		raw_body = JSON.stringify(body).to_utf8_buffer()
	if not raw_body.is_empty():
		headers.append("Content-Type: " + content_type)
	var request_node := HTTPRequest.new()
	request_node.timeout = float(options.get("timeout", timeout_seconds))
	add_child(request_node)
	_requests.append(request_node)
	var request_id := request_node.request(url, headers, method, raw_body.get_string_from_utf8() if not raw_body.is_empty() else "")
	if request_id != OK:
		_remove_request(request_node)
		return HostedayError.new("Failed to start HosteDay HTTP request.")
	var result: Array = await request_node.request_completed
	_remove_request(request_node)
	return _read_result(result)


func dispose() -> void:
	_disposed = true
	token_provider = Callable()
	for request_node in _requests.duplicate():
		request_node.cancel_request()
		_remove_request(request_node)


func _read_result(result: Array) -> Variant:
	var result_code := int(result[0])
	var response_code := int(result[1])
	var body := (result[3] as PackedByteArray).get_string_from_utf8()
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return HostedayError.new("HosteDay HTTP request failed with transport result %d." % result_code, 0)
	var parsed: Variant = {} if body.is_empty() else JSON.parse_string(body)
	if parsed == null:
		return HostedayError.new("HosteDay returned invalid JSON.", response_code, {}, {}, null)
	var dictionary: Dictionary = parsed if parsed is Dictionary else {"data": parsed}
	if response_code < 200 or response_code >= 300 or dictionary.get("success") == false:
		var errors: Dictionary = dictionary.get("errors", {}) if dictionary.get("errors") is Dictionary else {}
		return HostedayError.new(
			str(dictionary.get("message", dictionary.get("error", "HTTP %d request failed." % response_code))),
			response_code,
			errors,
			dictionary,
		)
	return dictionary


func _get_token() -> String:
	if token_provider.is_null() or not token_provider.is_valid():
		return ""
	var value: Variant = token_provider.call()
	return str(value) if value != null else ""


func _remove_request(node: HTTPRequest) -> void:
	_requests.erase(node)
	node.queue_free()


func _encode_query(query: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in query:
		var value: Variant = query[key]
		if value is Array:
			for item in value:
				parts.append("%s[]=%s" % [str(key).uri_encode(), str(item).uri_encode()])
		else:
			parts.append("%s=%s" % [str(key).uri_encode(), str(value).uri_encode()])
	return "&".join(parts)


func _encode_form(form: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in form:
		parts.append("%s=%s" % [str(key).uri_encode(), str(form[key]).uri_encode()])
	return "&".join(parts)
