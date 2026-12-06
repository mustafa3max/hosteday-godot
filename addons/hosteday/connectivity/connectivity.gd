class_name HostedayConnectivity
extends Node

signal connectivity_changed(online: bool)

var http: HostedayHttpClient
var is_online := false
var _active := false
var _checking := false
var _elapsed := 0.0


func _init(p_http: HostedayHttpClient) -> void:
	http = p_http


func start() -> void:
	_active = true
	_elapsed = 4.0


func stop() -> void:
	_active = false


func check_now() -> bool:
	if _checking:
		return is_online
	_checking = true
	var result: Variant = await http.get_request("/health", {"timeout": 3.0})
	_checking = false
	_set_online(not result is HostedayError or result.status_code > 0)
	return is_online


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= 4.0:
		_elapsed = 0.0
		check_now()


func dispose() -> void:
	_active = false


func _set_online(value: bool) -> void:
	if value == is_online:
		return
	is_online = value
	connectivity_changed.emit(value)
