extends PanelContainer

signal register_requested(name: String, email: String, password: String)
signal back_requested()

@onready var title: Label = %Title
@onready var name_input: LineEdit = %Name
@onready var email_input: LineEdit = %Email
@onready var password_input: LineEdit = %Password
@onready var confirm_input: LineEdit = %ConfirmPassword
@onready var submit_button: Button = %SubmitButton
@onready var back_button: Button = %BackButton
@onready var status: Label = %Status
@onready var logo: TextureRect = %Logo
var busy := false


func _ready() -> void:
	submit_button.pressed.connect(_submit)
	back_button.pressed.connect(back_requested.emit)


func refresh_translations(localization: ColorHuntLocalization) -> void:
	title.text = tr("create_account")
	name_input.placeholder_text = tr("name")
	email_input.placeholder_text = tr("email")
	password_input.placeholder_text = tr("password")
	confirm_input.placeholder_text = tr("confirm_password")
	submit_button.text = tr("create_account")
	back_button.text = tr("back")
	localization.apply_direction(self)
	ColorHuntTheme.apply(self)
	logo.tooltip_text = tr("hosteday_platform")


func set_busy(value: bool) -> void:
	busy = value
	submit_button.disabled = value
	back_button.disabled = value
	status.text = tr("processing") if value else ""


func show_error(key: String, detail: String = "") -> void:
	set_busy(false)
	status.text = tr(key)
	if not detail.is_empty():
		status.text += "\n" + detail


func show_success(key: String) -> void:
	set_busy(false)
	status.text = tr(key)


func reset() -> void:
	name_input.clear()
	email_input.clear()
	password_input.clear()
	confirm_input.clear()
	status.text = ""


func _submit() -> void:
	if busy:
		return
	if name_input.text.strip_edges().length() < 3:
		show_error("invalid_name")
		return
	if not _valid_email(email_input.text):
		show_error("invalid_email")
		return
	if password_input.text.length() < 4:
		show_error("invalid_password")
		return
	if password_input.text != confirm_input.text:
		show_error("password_mismatch")
		return
	set_busy(true)
	register_requested.emit(
		name_input.text.strip_edges(),
		email_input.text.strip_edges(),
		password_input.text,
	)


func _valid_email(value: String) -> bool:
	var clean := value.strip_edges()
	return clean.contains("@") and clean.contains(".") and clean.length() <= 255
