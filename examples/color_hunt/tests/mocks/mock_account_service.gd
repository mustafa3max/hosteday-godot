class_name ColorHuntMockAccountService
extends RefCounted

var user := {
	"id": "mock-user",
	"name": "Mock User",
	"email": "mock@example.invalid",
	"email_verified": false,
	"avatar": "",
}
var status_response := {"success": true, "data": {"verified": false}}
var fail_profile := false


func reload_user() -> Variant:
	if fail_profile:
		return HostedayError.new("Expired", 401)
	return user


func update_user(name: String, email: String) -> Variant:
	user.name = name
	user.email = email
	return user


func email_verification_status() -> Variant:
	return status_response


func resend_email_verification() -> Variant:
	return {"success": true}


func request_current_user_password_reset() -> Variant:
	return {"success": true}


func sign_out() -> Variant:
	return null


func delete_account() -> Variant:
	return {"success": true}


func update_avatar(_bytes: PackedByteArray, _extension: String) -> Variant:
	return user


func current_user() -> Dictionary:
	return user


func restore_session() -> bool:
	return true


func friendly_error_key(_error: Variant) -> String:
	return "request_failed"
