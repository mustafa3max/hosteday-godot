class_name HostedayError
extends RefCounted

var message: String
var status_code: int
var validation_errors: Dictionary
var response: Dictionary
var cause: Variant


func _init(
		p_message: String,
		p_status_code: int = 0,
		p_validation_errors: Dictionary = {},
		p_response: Dictionary = {},
		p_cause: Variant = null,
		) -> void:
	message = p_message
	status_code = p_status_code
	validation_errors = p_validation_errors
	response = p_response
	cause = p_cause


func _to_string() -> String:
	if status_code > 0:
		return "HostedayError(%d): %s" % [status_code, message]
	return "HostedayError: %s" % message
