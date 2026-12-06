@tool
extends EditorPlugin

const AUTOLOAD_NAME := "Hosteday"
const AUTOLOAD_PATH := "res://addons/hosteday/hosteday.gd"


func _enter_tree() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _exit_tree() -> void:
	# Keep the runtime facade registered when the editor closes. Removing it here
	# made the add-on appear installed but unavailable when the project ran.
	pass
