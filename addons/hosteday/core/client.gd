class_name HostedayClient
extends Node

var config: HostedayConfig
var auth_storage: HostedayAuthStorage
var http: HostedayHttpClient
var auth: HostedayAuth
var realtime
var notifications
var jobs
var storage
var connectivity
var features


func _init(p_config: HostedayConfig, p_auth_storage: HostedayAuthStorage = null) -> void:
	config = p_config
	auth_storage = p_auth_storage if p_auth_storage != null else HostedayFileAuthStorage.new()
	http = HostedayHttpClient.new(config, get_access_token)
	add_child(http)
	auth = HostedayAuth.new(config, http, auth_storage)


func initialize() -> Variant:
	var result: Variant = auth.initialize()
	return result if result is HostedayError else null


func index(resource: String, options: Dictionary = {}) -> Variant:
	var validation: Variant = _validate_query_options(options)
	if validation is HostedayError:
		return validation
	var request_options := _request_options(options)
	return HostedayResponseReader.read_index(await get_request(resource, request_options))


func show(resource: String, id: Variant, options: Dictionary = {}) -> Variant:
	var response: Variant = await get_request(
		config.urls.with_id(resource, id),
		_request_options(options),
	)
	return response if response is HostedayError else HostedayResponseReader.read_record(response)


func create(resource: String, body: Dictionary, options: Dictionary = {}) -> Variant:
	var request_options := _request_options(options, true)
	var response: Variant = await http.post_request(resource, body, request_options)
	return response if response is HostedayError else HostedayResponseReader.read_record(response)


func update(resource: String, id: Variant, body: Dictionary, options: Dictionary = {}) -> Variant:
	var request_options := _request_options(options, true)
	var response: Variant
	if options.get("partial", true):
		response = await http.patch_request(config.urls.with_id(resource, id), body, request_options)
		if response is HostedayError and response.status_code in [404, 405]:
			response = await http.put_request(config.urls.with_id(resource, id), body, request_options)
	else:
		response = await http.put_request(config.urls.with_id(resource, id), body, request_options)
	return response if response is HostedayError else HostedayResponseReader.read_record(response)


func delete(resource: String, id: Variant, options: Dictionary = {}) -> Variant:
	var response: Variant = await http.delete_request(
		config.urls.with_id(resource, id),
		options.get("body"),
		_request_options(options, true),
	)
	return response if response is HostedayError else HostedayResponseReader.read_delete(response)


func get_request(path: String, options: Dictionary = {}) -> Variant:
	return await http.get_request(path, options)


func storage_url(path: String) -> String:
	return config.urls.storage(path)


func get_access_token() -> String:
	return auth.get_access_token() if auth != null else ""


func dispose() -> void:
	http.dispose()
	auth = null
	realtime = null
	notifications = null
	jobs = null
	storage = null
	connectivity = null
	features = null


func _request_options(options: Dictionary, default_auth: bool = false) -> Dictionary:
	var result := options.duplicate(true)
	result["with_auth"] = options.get("with_auth", default_auth)
	var query: Dictionary = options.get("query", {}).duplicate(true)
	for key in ["page", "per_page", "search", "relation_field", "relation_value"]:
		if options.has(key):
			query[key] = options[key]
	if options.get("filters") is Dictionary:
		var filters: Dictionary = options.filters
		for field in filters:
			query["filters[%s]" % field] = filters[field]
	if not query.is_empty():
		result["query"] = query
	return result


func _validate_query_options(options: Dictionary) -> Variant:
	if not options.get("filters") is Dictionary:
		return null
	var filters: Dictionary = options.filters
	if filters.size() > 20:
		return HostedayError.new("A maximum of 20 filters is allowed.", 422)
	for field in filters:
		var value: Variant = filters[field]
		if not str(field).is_valid_identifier():
			return HostedayError.new("Invalid filter field.", 422)
		if value is Array and value.size() > 100:
			return HostedayError.new("A maximum of 100 values is allowed per filter.", 422)
	return null
