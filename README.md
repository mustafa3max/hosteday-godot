# HosteDay Godot SDK

Official Godot 4 addon for HosteDay authentication, REST CRUD, Laravel
Reverb/Pusher v7 Realtime, jobs, storage, connectivity, features, and device
token synchronization.

## Requirements

- Godot 4.7.1 verified; compatibility with other Godot versions is not claimed
  until tested.
- HTTPS for production and all Web deployments
- A HosteDay `hosteday_config.json`

## Installation

Copy `addons/hosteday` into a Godot project and enable the HosteDay plugin.
The plugin registers `Hosteday` as an Autoload. It can also be added manually.

## Initialization

```gdscript
func _ready() -> void:
    var result = await Hosteday.initialize_app()
    if result is HostedayError:
        push_error(str(result))
        return
```

Custom configuration:

```gdscript
await Hosteday.initialize_app("res://config/hosteday_config.json")
```

## CRUD

```gdscript
var page = await Hosteday.client.index("notes", {
    "page": 1,
    "per_page": 20,
    "search": "launch",
})
var note = await Hosteday.client.create("notes", {"data": "Ready"})
note = await Hosteday.client.update("notes", note.id, {"data": "Done"})
await Hosteday.client.delete("notes", note.id)
```

## Authentication and Realtime

```gdscript
await Hosteday.auth.sign_in_with_email_and_password(email, password)
await Hosteday.auth.create_user_with_email_and_password(email, password, {"name": name})
await Hosteday.auth.send_password_reset_email(email)
await Hosteday.auth.reload()
await Hosteday.auth.get_email_verification_status()
await Hosteday.auth.update_profile(name, email)
await Hosteday.auth.send_email_verification()
await Hosteday.auth.send_current_user_password_reset_email()
await Hosteday.auth.update_avatar(bytes, "png")
await Hosteday.auth.sign_out()
await Hosteday.auth.delete_user()

var channel = Hosteday.realtime.listen_private("user.%s" % Hosteday.auth.current_user.id)
channel.event_received.connect(func(event):
    print(event.name, event.payload)
)

var presence = Hosteday.realtime.subscribe_presence("auction.1")
presence.members_changed.connect(func(members): print(members.size()))
await presence.whisper("bid", {"amount": 120})
```

## Notifications

Client applications may synchronize a real device token. Sending notifications
requires `X-Hosteday-Service-Token`; never expose that token in a client build.

Android and iOS require a native FCM/APNs bridge exposing the
`HosteDayNotifications` singleton contract. Web expects a
`HosteDayFirebase` JavaScript adapter. Windows and Linux have no built-in FCM
transport, so a provider adapter is required; absent one, the SDK still supports
Realtime and local application notifications.

## Platform status

| Platform | HTTP/Auth/CRUD/Realtime | Push adapter |
|---|---|---|
| Windows | Source-compatible | External provider required |
| Linux | Tested headless | External provider required |
| macOS | Source-compatible | Native bridge required |
| Android | Source-compatible | Native FCM bridge required |
| iOS | Source-compatible | Native FCM/APNs bridge required |
| Web | Source-compatible | Firebase JavaScript/Service Worker bridge required |

Source-compatible means implemented in the shared Godot core, not that an
exported binary has passed platform verification. See `docs/verification.md`.

## Security

`project_api_key` is sent as `X-Api-Token` and identifies the project. It is
extractable from client builds and must not be treated as a secret. Use a BFF
when the browser or game must access an actual secret.

`user://` persists session data but is not encrypted by Godot. Provide
`HostedayAuthStorage` backed by platform secure storage when encryption is
required.

## Tests

```bash
godot --headless --path .
```

With the local HTTP fixture:

```bash
python3 tests/fixture_server.py &
HOSTEDAY_TEST_BASE_URL=http://127.0.0.1:18765 godot --headless --path .
```

## Official example

[Color Hunt](examples/color_hunt/README.md) is a 2D HosteDay example with
Authentication, Realtime Presence/public events, authoritative game-server
adapters, bots, Arabic/English localization, and a fully documented local
preview. The local preview is explicitly not secure multiplayer.

## Release artifacts

End-user installation artifacts are prepared under `release/<version>/`.
They contain only `addons/hosteday/`, with the addon's README, LICENSE, and icon.
The repository tests, development project, and Color Hunt example remain outside
the runtime ZIP.
