class_name ColorHuntLocalization
extends RefCounted

signal locale_changed(locale: String)

var locale := "en"
var supported_locales := ["en", "ar"]


func set_locale(value: String) -> void:
	locale = value if value in supported_locales else "en"
	TranslationServer.set_locale(locale)
	locale_changed.emit(locale)


func toggle() -> String:
	set_locale("ar" if locale == "en" else "en")
	return locale


func is_rtl() -> bool:
	return locale == "ar"


func apply_direction(root: Control) -> void:
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl() else Control.LAYOUT_DIRECTION_LTR


func color_key(color_name: String) -> String:
	return "color_" + color_name.to_lower()
