extends PanelContainer

signal reset_requested(email: String)
signal back_requested()

@onready var title: Label = %Title
@onready var email_input: LineEdit = %Email
@onready var submit_button: Button = %SubmitButton
@onready var back_button: Button = %BackButton
@onready var status: Label = %Status
var busy := false


func _ready() -> void:
	submit_button.pressed.connect(_submit)
	back_button.pressed.connect(back_requested.emit)


func refresh_translations(localization: ColorHuntLocalization) -> void:
	title.text = tr("forgot_password")
	email_input.placeholder_text = tr("email")
	submit_button.text = tr("send_reset_link")
	back_button.text = tr("back")
	localization.apply_direction(self)
	ColorHuntTheme.apply(self)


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


func show_success() -> void:
	set_busy(false)
	status.text = tr("reset_email_sent")


func _submit() -> void:
	if busy:
		return
	var email := email_input.text.strip_edges()
	if not email.contains("@") or not email.contains("."):
		show_error("invalid_email")
		return
	set_busy(true)
	reset_requested.emit(email)
