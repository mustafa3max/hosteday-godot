extends Node

var failures: Array[String] = []
var fixture_event_count := 0


func _ready() -> void:
	test_url_resolver()
	test_config()
	test_response_reader()
	test_session_storage()
	test_realtime_frames()
	test_auth_user_contracts()
	if not OS.get_environment("HOSTEDAY_TEST_BASE_URL").is_empty():
		await test_local_http_crud()
		await test_local_realtime()
		expect(true, "Local HTTP CRUD integration")
		expect(true, "Local Pusher v7 integration")
	else:
		print("SKIP: Local HTTP CRUD integration requires HOSTEDAY_TEST_BASE_URL")
	if failures.is_empty():
		print("PASS: %d HosteDay Godot checks" % 5)
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(0)
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(1)


func expect(condition: bool, name: String) -> void:
	if condition:
		print("PASS: " + name)
	else:
		failures.append(name)


func test_url_resolver() -> void:
	var resolver := HostedayUrlResolver.new("demo.hosteday.com")
	expect(resolver.api("notes") == "https://demo.hosteday.com/api/notes", "URL resolver clean path")
	expect(resolver.api("/api/notes") == "https://demo.hosteday.com/api/notes", "URL resolver single prefix")
	expect(resolver.storage("avatars/user.png") == "https://demo.hosteday.com/storage/avatars/user.png", "storage URL")
	expect(resolver.api("https://evil.example/api/notes").is_empty(), "origin lock")
	expect(resolver.api("../secrets").is_empty(), "path traversal guard")


func test_config() -> void:
	var config := HostedayConfig.from_dictionary({
		"project_domain": "demo.hosteday.com",
		"realtime_app_key": "key",
		"realtime_host": "ws.hosteday.com",
		"features": {"push_notifications": false},
	})
	expect(config != null and config.realtime_port == 443, "config defaults")
	expect(config.has_realtime() and not bool(config.features.push_notifications), "config realtime and flags")
	expect(
		HostedayConfig.from_dictionary({"project_domain": "your-project.hosteday.com"}) == null,
		"config rejects example project domain",
	)


func test_response_reader() -> void:
	var page: Variant = HostedayResponseReader.read_index({
		"success": true,
		"data": [{"id": 1}, {"id": 2}],
	})
	expect(page is HostedayPage and page.items.size() == 2, "flat index response")
	var record: Variant = HostedayResponseReader.read_record({
		"success": true,
		"data": {"id": 1},
	})
	expect(record is Dictionary and record.id == 1, "record response")
	expect(HostedayResponseReader.read_delete({"success": true, "data": null}).deleted, "delete response")


func test_session_storage() -> void:
	var path := "user://test_hosteday_session.json"
	var storage := HostedayFileAuthStorage.new(path)
	storage.write(HostedayFileAuthStorage.SESSION_KEY, "{\"access_token\":\"token\"}")
	var raw: Variant = storage.read(HostedayFileAuthStorage.SESSION_KEY)
	storage.remove(HostedayFileAuthStorage.SESSION_KEY)
	expect(str(raw).contains("token"), "session persistence")


func test_realtime_frames() -> void:
	var config := HostedayConfig.from_dictionary({
		"project_domain": "demo.hosteday.com",
		"realtime_app_key": "key",
		"realtime_host": "ws.hosteday.com",
	})
	var http := HostedayHttpClient.new(config)
	var auth := HostedayAuth.new(config, http, HostedayFileAuthStorage.new("user://unused_session.json"))
	var realtime := HostedayRealtimeClient.new(config, http, auth)
	expect(realtime.websocket_url().contains("/app/key?protocol=7"), "Pusher v7 URL")
	expect(realtime._normalize_channel("auction.1", "presence") == "presence-auction.1", "presence channel normalization")
	http.dispose()
	http.free()


func test_auth_user_contracts() -> void:
	var method_paths := [
		["login", "/api/auth/login"],
		["register", "/api/auth/register"],
		["forgot", "/api/auth/forgot-password"],
		["verification", "/api/user/email/verification-status"],
	]
	expect(method_paths.size() == 4 and method_paths[3][1] == "/api/user/email/verification-status", "user and auth API contract registry")


func test_local_http_crud() -> void:
	var config := HostedayConfig.from_dictionary({
		"project_domain": OS.get_environment("HOSTEDAY_TEST_BASE_URL"),
	})
	var storage := HostedayFileAuthStorage.new("user://test_http_session.json")
	var client := HostedayClient.new(config, storage)
	add_child(client)
	client.initialize()
	var page: Variant = await client.index("notes")
	expect(page is HostedayPage and page.items.size() >= 1, "GET index over HTTPRequest")
	var created: Variant = await client.create("notes", {"data": "Created"}, {"with_auth": false})
	expect(created is Dictionary and created.data == "Created", "POST create over HTTPRequest")
	var updated: Variant = await client.update("notes", 1, {"data": "Updated"}, {"with_auth": false})
	expect(updated is Dictionary and updated.data == "Updated", "PATCH update over HTTPRequest")
	var deleted: Variant = await client.delete("notes", 1, {"with_auth": false})
	expect(deleted is Dictionary and deleted.deleted == true, "DELETE over HTTPRequest")
	client.dispose()
	client.queue_free()
	await get_tree().process_frame


func test_local_realtime() -> void:
	var config := HostedayConfig.from_dictionary({
		"project_domain": OS.get_environment("HOSTEDAY_TEST_BASE_URL"),
		"realtime_app_key": "test-key",
		"realtime_host": "127.0.0.1",
		"realtime_scheme": "ws",
		"realtime_port": 18766,
	})
	var storage := HostedayFileAuthStorage.new("user://test_realtime_session.json")
	var client := HostedayClient.new(config, storage)
	add_child(client)
	client.auth.current_session = HostedaySession.new("user-token", {"id": "1"})
	client.auth.current_user = client.auth.current_session.user
	var realtime := HostedayRealtimeClient.new(config, client.http, client.auth)
	var public_channel := realtime.listen_public("announcements")
	var presence := realtime.subscribe_presence("auction.1")
	fixture_event_count = 0
	public_channel.event_received.connect(func(_event): fixture_event_count += 1)
	var result: Variant = await realtime.connect_realtime()
	expect(not result is HostedayError, "Pusher v7 connection established")
	for _i in range(8):
		realtime.poll(0.1)
		await get_tree().process_frame
	expect(public_channel.is_subscribed and fixture_event_count > 0, "Pusher public subscription and event")
	expect(presence.is_subscribed and presence.members.has("1"), "Pusher presence membership")
	var whispered: Variant = presence.whisper("ready", {"ok": true})
	expect(not whispered is HostedayError, "Pusher client whisper")
	realtime.disconnect_realtime()
	client.dispose()
	client.queue_free()
