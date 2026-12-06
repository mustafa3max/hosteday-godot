class_name HostedayPage
extends RefCounted

var items: Array = []
var current_page := 1
var per_page := 15
var next_page_url: Variant = null
var previous_page_url: Variant = null
var from_index: Variant = null
var to_index: Variant = null
var total: Variant = null
var last_page: Variant = null


func has_next_page() -> bool:
	return next_page_url != null


func has_previous_page() -> bool:
	return previous_page_url != null
