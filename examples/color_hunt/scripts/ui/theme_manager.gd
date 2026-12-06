extends Node

signal theme_changed(name: String, palette: Dictionary)

const STORAGE_PATH := "user://.color_hunt_theme.json"

const DARK := {
	"primary": "#18181b",
	"secondary": "#27272a",
	"surface": "#1f1f22",
	"surface_muted": "#303034",
	"border": "#3f3f46",
	"accent": "#34d399",
	"accent_strong": "#10b981",
	"text_accent": "#18181b",
	"text_main": "#f4f4f5",
	"text_muted": "#d4d4d8",
	"scrollbar_thumb": "#52525b",
}

const LIGHT := {
	"primary": "#e7e7e8",
	"secondary": "#f1f3f6",
	"surface": "#f4f5f8",
	"surface_muted": "#e8ebf0",
	"border": "#c6c6c6",
	"accent": "#0dbd86",
	"accent_strong": "#059669",
	"text_accent": "#111827",
	"text_main": "#171a20",
	"text_muted": "#596273",
	"scrollbar_thumb": "#94a3b8",
}

var current_name := "dark"
var palette: Dictionary = DARK.duplicate()
var game_theme: Theme


func _ready() -> void:
	_restore()


func toggle() -> void:
	set_theme("light" if current_name == "dark" else "dark")


func set_theme(name: String) -> void:
	current_name = "light" if name == "light" else "dark"
	palette = (LIGHT if current_name == "light" else DARK).duplicate()
	_build_theme()
	_persist()
	theme_changed.emit(current_name, palette)


func color(key: String) -> Color:
	return Color.from_string(str(palette.get(key, "#000000")), Color.BLACK)


func apply(root: Control) -> void:
	if game_theme == null:
		_build_theme()
	root.theme = game_theme
	root.add_theme_color_override("font_color", color("text_main"))


func _build_theme() -> void:
	game_theme = Theme.new()
	var panel := _style("surface", "border", 16, 1)
	var muted_panel := _style("surface_muted", "border", 12, 1)
	game_theme.set_stylebox("panel", "Panel", panel)
	game_theme.set_stylebox("panel", "PanelContainer", panel)
	game_theme.set_stylebox("normal", "LineEdit", muted_panel)
	game_theme.set_stylebox("focus", "LineEdit", _style("surface_muted", "accent", 12, 2))
	game_theme.set_stylebox("read_only", "LineEdit", muted_panel)
	game_theme.set_stylebox("normal", "Button", _style("secondary", "border", 10, 1))
	game_theme.set_stylebox("hover", "Button", _style("accent_strong", "accent_strong", 10, 0))
	game_theme.set_stylebox("pressed", "Button", _style("accent", "accent_strong", 10, 0))
	game_theme.set_stylebox("focus", "Button", _style("secondary", "accent", 10, 2))
	game_theme.set_stylebox("disabled", "Button", _style("surface_muted", "border", 10, 1))
	game_theme.set_color("font_color", "Button", color("text_main"))
	game_theme.set_color("font_hover_color", "Button", color("text_accent"))
	game_theme.set_color("font_pressed_color", "Button", color("text_accent"))
	game_theme.set_color("font_focus_color", "Button", color("text_main"))
	game_theme.set_color("font_disabled_color", "Button", color("text_muted"))
	game_theme.set_color("font_color", "Label", color("text_main"))
	game_theme.set_color("font_color", "LineEdit", color("text_main"))
	game_theme.set_color("font_placeholder_color", "LineEdit", color("text_muted"))
	game_theme.set_color("font_readonly_color", "LineEdit", color("text_muted"))
	game_theme.set_stylebox("panel", "AcceptDialog", panel)
	game_theme.set_stylebox("panel", "ConfirmationDialog", panel)
	game_theme.set_stylebox("panel", "FileDialog", panel)
	game_theme.set_stylebox("scroll", "VScrollBar", _style("surface_muted", "surface_muted", 8, 0))
	game_theme.set_stylebox("scroll", "HScrollBar", _style("surface_muted", "surface_muted", 8, 0))
	game_theme.set_stylebox("grabber", "VScrollBar", _style("scrollbar_thumb", "scrollbar_thumb", 8, 0))
	game_theme.set_stylebox("grabber", "HScrollBar", _style("scrollbar_thumb", "scrollbar_thumb", 8, 0))
	get_tree().root.theme = game_theme
	_apply_background()


func _style(background: String, border: String, radius: int, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color(background)
	style.border_color = color(border)
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _restore() -> void:
	var value := "dark"
	if FileAccess.file_exists(STORAGE_PATH):
		var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORAGE_PATH))
		if decoded is Dictionary:
			value = str(decoded.get("theme", "dark"))
	set_theme(value)


func _persist() -> void:
	var file := FileAccess.open(STORAGE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"theme": current_name}))


func _apply_background() -> void:
	RenderingServer.set_default_clear_color(color("primary"))
