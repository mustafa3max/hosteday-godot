class_name HostedayRealtimeEvent
extends RefCounted

var name := ""
var channel_name := ""
var payload: Dictionary = {}
var raw: Variant


func _init(
		p_name: String,
		p_channel_name: String,
		p_payload: Dictionary,
		p_raw: Variant = null,
		) -> void:
	name = p_name
	channel_name = p_channel_name
	payload = p_payload
	raw = p_raw
