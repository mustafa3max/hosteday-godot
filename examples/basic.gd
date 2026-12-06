extends Node


func _ready() -> void:
	var initialized: Variant = await Hosteday.initialize_app()
	if initialized is HostedayError:
		push_error(str(initialized))
		return
	var page: Variant = await Hosteday.client.index("notes", {"page": 1})
	if page is HostedayError:
		push_error(str(page))
		return
	print("Loaded ", page.items.size(), " HosteDay notes.")
