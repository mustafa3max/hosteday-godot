class_name HostedayStorageClient
extends RefCounted

var config: HostedayConfig
var http: HostedayHttpClient
var _disposed := false


func _init(p_config: HostedayConfig, p_http: HostedayHttpClient) -> void:
	config = p_config
	http = p_http


func upload(
		bytes: PackedByteArray,
		table_name: String,
		row_id: Variant,
		column_name: String,
		extension: String,
		) -> Variant:
	if _disposed:
		return HostedayError.new("HosteDay Storage client is disposed.")
	if bytes.size() > 10 * 1024 * 1024:
		return HostedayError.new("The file may not be larger than 10 MiB.", 422)
	return await http.post_request("/api/file/upload", {
		"table_name": table_name,
		"row_id": row_id,
		"column_name": column_name,
		"extension": extension.trim_prefix(".").to_lower(),
		"data_file": Marshalls.raw_to_base64(bytes),
	}, {"with_auth": true, "timeout": 60.0})


func delete_file(file_id: Variant, index: int) -> Variant:
	return await http.delete_request("/api/file/delete", {
		"id": file_id,
		"index": index,
	}, {"with_auth": true})


func url(path: String) -> String:
	return config.urls.storage(path)


func download(path: String, target_path: String) -> Variant:
	var source := url(path)
	if source.is_empty():
		return HostedayError.new("A valid storage path is required.")
	var request := HTTPRequest.new()
	request.download_file = ProjectSettings.globalize_path(target_path)
	http.add_child(request)
	var error := request.request(source)
	if error != OK:
		request.queue_free()
		return HostedayError.new("Could not start file download.")
	var result: Array = await request.request_completed
	request.queue_free()
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS or int(result[1]) < 200 or int(result[1]) >= 300:
		return HostedayError.new("Storage download failed.", int(result[1]))
	return target_path


func dispose() -> void:
	_disposed = true
