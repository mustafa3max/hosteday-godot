extends PanelContainer

signal signed_out()
signal account_deleted()

@onready var title: Label = %Title
@onready var avatar: TextureRect = %Avatar
@onready var name_input: LineEdit = %Name
@onready var email_input: LineEdit = %Email
@onready var verification_label: Label = %VerificationStatus
@onready var update_button: Button = %UpdateButton
@onready var avatar_button: Button = %AvatarButton
@onready var verify_button: Button = %VerifyButton
@onready var reset_button: Button = %ResetButton
@onready var logout_button: Button = %LogoutButton
@onready var delete_button: Button = %DeleteButton
@onready var close_button: Button = %CloseButton
@onready var status: Label = %Status
@onready var file_dialog: FileDialog = %FileDialog
@onready var confirmation: ConfirmationDialog = %DeleteConfirmation

var service
var localization: ColorHuntLocalization
var busy := false
var _avatar_request: HTTPRequest


func _ready() -> void:
	update_button.pressed.connect(_update_profile)
	avatar_button.pressed.connect(func(): file_dialog.popup_centered_ratio(0.6))
	verify_button.pressed.connect(_resend_verification)
	reset_button.pressed.connect(_request_password_reset)
	logout_button.pressed.connect(_logout)
	delete_button.pressed.connect(_confirm_delete)
	close_button.pressed.connect(func(): visible = false)
	file_dialog.file_selected.connect(_upload_avatar)
	confirmation.confirmed.connect(_delete_account)


func attach(p_service, p_localization: ColorHuntLocalization) -> void:
	service = p_service
	localization = p_localization
	refresh_translations()
	_fill_user(service.current_user())
	await refresh_user()
	await refresh_verification()


func refresh_translations() -> void:
	title.text = tr("profile")
	name_input.placeholder_text = tr("name")
	email_input.placeholder_text = tr("email")
	update_button.text = tr("update_profile")
	avatar_button.text = tr("change_avatar")
	verify_button.text = tr("resend_verification")
	reset_button.text = tr("request_password_reset")
	logout_button.text = tr("logout")
	delete_button.text = tr("delete_account")
	close_button.text = tr("close")
	confirmation.title = tr("confirm_delete_account")
	confirmation.dialog_text = tr("delete_account_warning")
	confirmation.ok_button_text = tr("delete_account")
	confirmation.cancel_button_text = tr("cancel")
	file_dialog.title = tr("change_avatar")
	if localization != null:
		localization.apply_direction(self)
		ColorHuntTheme.apply(self)
		_set_verification_label(service.current_user().get("email_verified", false))


func refresh_user() -> Variant:
	if service == null:
		return HostedayError.new("Profile service is unavailable.")
	_set_busy(true)
	var result: Variant = await service.reload_user()
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return result
	_fill_user(result)
	return result


func refresh_verification() -> Variant:
	var result: Variant = await service.email_verification_status()
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return result
	var data: Variant = result.get("data", {})
	_set_verification_label(bool(data.get("verified", false)) if data is Dictionary else false)
	return result


func _fill_user(user: Dictionary) -> void:
	name_input.text = str(user.get("name", ""))
	email_input.text = str(user.get("email", ""))
	_set_verification_label(bool(user.get("email_verified", false)))
	_load_avatar(str(user.get("avatar", user.get("avatar_url", ""))))


func _set_verification_label(verified: bool) -> void:
	verification_label.text = tr("email_verified" if verified else "email_unverified")
	verification_label.modulate = Color("#22C55E") if verified else Color("#F59E0B")
	verify_button.visible = not verified


func _update_profile() -> void:
	if busy:
		return
	var clean_name := name_input.text.strip_edges()
	var clean_email := email_input.text.strip_edges()
	if clean_name.length() < 3:
		_show_error("invalid_name")
		return
	if not clean_email.contains("@") or not clean_email.contains("."):
		_show_error("invalid_email")
		return
	_set_busy(true)
	var result: Variant = await service.update_user(clean_name, clean_email)
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return
	_fill_user(result)
	_set_status("profile_updated")


func _upload_avatar(path: String) -> void:
	if busy:
		return
	var extension := path.get_extension().to_lower()
	if not extension in ["jpg", "jpeg", "png", "webp"]:
		_show_error("avatar_type_invalid")
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty() or bytes.size() > 5 * 1024 * 1024:
		_show_error("avatar_size_invalid")
		return
	_set_busy(true)
	var result: Variant = await service.update_avatar(bytes, extension)
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return
	_fill_user(result)
	_set_status("avatar_updated")


func _resend_verification() -> void:
	if busy:
		return
	_set_busy(true)
	var result: Variant = await service.resend_email_verification()
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return
	_set_status("verification_email_sent")


func _request_password_reset() -> void:
	if busy:
		return
	_set_busy(true)
	var result: Variant = await service.request_current_user_password_reset()
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return
	_set_status("reset_email_sent")


func _logout() -> void:
	if busy:
		return
	_set_busy(true)
	var result: Variant = await service.sign_out()
	_set_busy(false)
	signed_out.emit()


func _confirm_delete() -> void:
	confirmation.popup_centered()


func _delete_account() -> void:
	if busy:
		return
	_set_busy(true)
	var result: Variant = await service.delete_account()
	_set_busy(false)
	if result is HostedayError:
		_show_error(service.friendly_error_key(result))
		return
	account_deleted.emit()


func _load_avatar(url: String) -> void:
	avatar.texture = null
	if url.is_empty():
		return
	if _avatar_request != null:
		_avatar_request.cancel_request()
		_avatar_request.queue_free()
	_avatar_request = HTTPRequest.new()
	add_child(_avatar_request)
	_avatar_request.request_completed.connect(_on_avatar_downloaded, CONNECT_ONE_SHOT)
	var extension := url.get_extension().to_lower().split("?", false, 1)[0]
	_avatar_request.set_meta("extension", extension)
	_avatar_request.request(url)


func _on_avatar_downloaded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var extension := str(_avatar_request.get_meta("extension")) if _avatar_request != null else ""
	_avatar_request.queue_free()
	_avatar_request = null
	if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
		return
	var image := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	match extension:
		"png":
			error = image.load_png_from_buffer(body)
		"jpg", "jpeg":
			error = image.load_jpg_from_buffer(body)
		"webp":
			error = image.load_webp_from_buffer(body)
	if error == OK:
		avatar.texture = ImageTexture.create_from_image(image)


func _set_busy(value: bool) -> void:
	busy = value
	for button in [
		update_button,
		avatar_button,
		verify_button,
		reset_button,
		logout_button,
		delete_button,
		close_button,
	]:
		button.disabled = value
	status.text = tr("processing") if value else ""


func _set_status(key: String) -> void:
	status.text = tr(key)


func _show_error(key: String) -> void:
	status.text = tr(key)
	if key == "session_expired":
		signed_out.emit()
