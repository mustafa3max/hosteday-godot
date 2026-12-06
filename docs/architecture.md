# HosteDay Godot architecture

The addon uses a facade with independent services:

- `HostedayConfig`: validated JSON and public Compute Node settings.
- `HostedayClient`: CRUD and composition root.
- `HostedayHttpClient`: `HTTPRequest` transport and shared error reader.
- `HostedayAuth`: Sanctum session, profile, avatar, and signals.
- `HostedayRealtimeClient`: Pusher v7 WebSocket state machine.
- `HostedayNotificationClient`: real device tokens and service-scoped dispatch.
- `HostedayJobsClient`: `/api/jobs`.
- `HostedayStorageClient`: `/api/file/*` record ownership contract.

Platform-specific push behavior is isolated behind
`HostedayPlatformNotificationAdapter`. Core HTTP, auth, CRUD, Jobs, Storage, and
Realtime do not depend on a native plugin.

The SDK intentionally does not implement Private Encrypted Channels. The
backend has not published a compatible key and ciphertext contract.
