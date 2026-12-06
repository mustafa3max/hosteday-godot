class_name HostedaySession
extends RefCounted

var access_token := ""
var user: Dictionary = {}


func _init(p_access_token: String = "", p_user: Dictionary = {}) -> void:
	access_token = p_access_token
	user = p_user


func to_dictionary() -> Dictionary:
	return {"access_token": access_token, "user": user}


static func from_dictionary(value: Dictionary) -> HostedaySession:
	var token := str(value.get("access_token", value.get("token", "")))
	var user_value: Variant = value.get("user", {})
	return HostedaySession.new(token, user_value if user_value is Dictionary else {})
