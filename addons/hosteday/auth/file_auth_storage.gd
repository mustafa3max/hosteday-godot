class_name HostedayFileAuthStorage
extends HostedayAuthStorage

const SESSION_KEY := "hosteday.auth.session"

var path := "user://.hosteday_session.json"


func _init(storage_path: String = "user://.hosteday_session.json") -> void:
	path = storage_path


func read(key: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	var values: Variant = JSON.parse_string(file.get_as_text())
	if values is Dictionary:
		return values.get(key)
	return null


func write(key: String, value: String) -> bool:
	var values := {}
	if FileAccess.file_exists(path):
		var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if existing is Dictionary:
			values = existing
	values[key] = value
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(values))
	return true


func remove(key: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var values: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not values is Dictionary:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	values.erase(key)
	if values.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(values))
