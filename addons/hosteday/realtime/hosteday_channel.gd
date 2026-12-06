class_name HostedayChannel
extends RefCounted

signal event_received(event: HostedayRealtimeEvent)
signal subscribed()
signal member_added(member: Dictionary)
signal member_removed(member: Dictionary)
signal members_changed(members: Dictionary)

enum ChannelType { PUBLIC, PRIVATE, PRESENCE }

var name := ""
var type := ChannelType.PUBLIC
var is_subscribed := false
var members: Dictionary = {}
var _client: WeakRef


func _init(p_name: String, p_type: ChannelType, p_client: HostedayRealtimeClient) -> void:
	name = p_name
	type = p_type
	_client = weakref(p_client)


func dispatch(event: HostedayRealtimeEvent) -> void:
	event_received.emit(event)
	if event.name == "pusher:subscription_succeeded":
		is_subscribed = true
		subscribed.emit()
	if type != ChannelType.PRESENCE:
		return
	var presence: Variant = event.payload.get("presence", event.payload)
	if event.name == "pusher:subscription_succeeded":
		members = presence.get("hash", {}) if presence is Dictionary else {}
		members_changed.emit(members.duplicate(true))
	elif event.name == "pusher:member_added":
		var id := str(event.payload.get("user_id", event.payload.get("id", "")))
		if not id.is_empty():
			members[id] = event.payload.get("info", {})
			member_added.emit(event.payload)
			members_changed.emit(members.duplicate(true))
	elif event.name == "pusher:member_removed":
		var id := str(event.payload.get("user_id", event.payload.get("id", "")))
		members.erase(id)
		member_removed.emit(event.payload)
		members_changed.emit(members.duplicate(true))


func whisper(event_name: String, payload: Dictionary) -> Variant:
	var client: Variant = _client.get_ref()
	if client == null:
		return HostedayError.new("Realtime client has been released.")
	return client.whisper(name, event_name, payload)


func dispose() -> void:
	is_subscribed = false
	members.clear()
