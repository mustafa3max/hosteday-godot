class_name HostedayResponseReader
extends RefCounted


static func read_index(response: Dictionary) -> Variant:
	if response.get("success") == false:
		return _fail(response)
	var data: Variant = response.get("data")
	var page := HostedayPage.new()
	if data is Array:
		page.items = data
		page.per_page = max(1, data.size())
		page.total = data.size()
		return page
	if not data is Dictionary or not data.get("data") is Array:
		return _fail(response, "index.data must be an array or pagination object.")
	page.items = data.data
	page.current_page = int(data.get("current_page", 1))
	page.per_page = int(data.get("per_page", page.items.size()))
	page.next_page_url = data.get("next_page_url")
	page.previous_page_url = data.get("prev_page_url")
	page.from_index = data.get("from")
	page.to_index = data.get("to")
	page.total = data.get("total")
	page.last_page = data.get("last_page")
	return page


static func read_record(response: Dictionary) -> Variant:
	if response.get("success") == false:
		return _fail(response)
	var data: Variant = response.get("data")
	if data is Dictionary:
		return data
	if response.get("success") == null:
		return response
	return _fail(response, "Expected a record object.")


static func read_delete(response: Dictionary) -> Variant:
	if response.get("success") == false:
		return _fail(response)
	var result := {"deleted": true}
	if response.get("data") is Dictionary:
		result.merge(response.data, true)
	return result


static func _fail(response: Dictionary, detail: String = "") -> Variant:
	var validation: Dictionary = response.get("errors", {}) if response.get("errors") is Dictionary else {}
	var message := str(response.get("message", detail if not detail.is_empty() else "Invalid HosteDay response."))
	return HostedayError.new(message, int(response.get("status_code", 0)), validation, response)
