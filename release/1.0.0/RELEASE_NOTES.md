# HosteDay Godot SDK 1.0.0

Initial stable candidate for the official HosteDay Godot addon.

## Included

- Authentication, profile, avatar, password reset, and email verification.
- REST CRUD, safe URL resolution, filters, pagination, and structured errors.
- Laravel Reverb/Pusher v7 public, private, and presence channels.
- Heartbeat, reconnect, auto-resubscribe, and client events.
- Jobs, Storage, Connectivity, Features, and notification device synchronization.
- Web and native platform notification adapter contracts.
- A runnable Color Hunt repository example.

## Compatibility

- Verified with Godot 4.7.1 on Linux.
- Android, iOS, macOS, Windows, Web, and other Godot versions require their own
  exported/runner verification before being advertised as tested.

## Installation

Extract `hosteday-godot-1.0.0.zip` into the root of a Godot project and enable
the **HosteDay Godot SDK** plugin.

## Security

`project_api_key` is an extractable project identifier, not a secret. Never
bundle HosteDay service tokens or FCM service-account credentials.
