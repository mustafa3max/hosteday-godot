extends Control

signal login_requested(email: String, password: String)
signal local_preview_requested()
signal register_requested()
signal forgot_password_requested()

@onready var title: Label = %Title
@onready var email: LineEdit = %Email
@onready var password: LineEdit = %Password
@onready var login_button: Button = %LoginButton
@onready var preview_button: Button = %PreviewButton
@onready var status: Label = %Status
@onready var language_button: Button = %LanguageButton
@onready var register_button: Button = %RegisterButton
@onready var forgot_button: Button = %ForgotButton
@onready var logo: TextureRect = %Logo
@onready var background: ColorRect = $ColorRect


func _ready() -> void:
	login_button.pressed.connect(_on_login_pressed)
	preview_button.pressed.connect(local_preview_requested.emit)
	register_button.pressed.connect(register_requested.emit)
	forgot_button.pressed.connect(forgot_password_requested.emit)
	email.text_submitted.connect(func(_text): _on_login_pressed())
	password.text_submitted.connect(func(_text): _on_login_pressed())


func refresh_translations(localization: ColorHuntLocalization) -> void:
	title.text = tr("game_title")
	email.placeholder_text = tr("email")
	password.placeholder_text = tr("password")
	login_button.text = tr("login")
	preview_button.text = tr("local_preview")
	language_button.text = tr("arabic" if localization.locale == "en" else "english")
	register_button.text = tr("create_account")
	forgot_button.text = tr("forgot_password")
	localization.apply_direction(self)
	ColorHuntTheme.apply(self)
	background.color = ColorHuntTheme.color("primary")
	logo.tooltip_text = tr("hosteday_platform")


func set_busy(value: bool, message_key: String = "") -> void:
	login_button.disabled = value
	preview_button.disabled = value
	register_button.disabled = value
	forgot_button.disabled = value
	status.text = tr(message_key) if not message_key.is_empty() else ""


func show_error(message_key: String, detail: String = "") -> void:
	set_busy(false)
	status.text = tr(message_key)
	if not detail.is_empty():
		status.text += "\n" + detail


func _on_login_pressed() -> void:
	if email.text.strip_edges().is_empty():
		show_error("empty_email")
		return
	if password.text.is_empty():
		show_error("empty_password")
		return
	set_busy(true, "connecting")
	login_requested.emit(email.text.strip_edges(), password.text)
