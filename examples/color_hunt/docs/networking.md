# Networking contract

## Trust model

HosteDay authenticates the user. The Game Server must validate the bearer token
again through a trusted server-side HosteDay path before accepting a room join.
The client cannot decide captures or protection state.

## Transport

`ColorHuntRemoteAuthorityAdapter` uses a dedicated WebSocket to
`COLOR_HUNT_GAME_SERVER`. It is independent from the HosteDay Pusher connection.
Pusher Presence is used for connection discovery, never as authority.

TLS is mandatory outside local testing.

## Envelope

Every message is:

```json
{
  "version": 1,
  "type": "join",
  "..."
}
```

## Client → server

Join:

```json
{
  "version": 1,
  "type": "join",
  "access_token": "<user bearer token>",
  "player_id": "<hosteday user id>",
  "display_name": "<display name>"
}
```

The server must derive identity from the validated token and ignore a mismatched
`player_id`.

Movement:

```json
{
  "version": 1,
  "type": "input",
  "player_id": "<id>",
  "sequence": 42,
  "direction": [0.7, -0.7]
}
```

Validation:

- reject malformed vectors;
- cap speed on the server;
- accept newer sequence numbers only;
- rate limit;
- ignore stale input after reconnect.

Leave:

```json
{
  "version": 1,
  "type": "leave",
  "player_id": "<id>"
}
```

## Server → client

Join accepted:

```json
{"version": 1, "type": "joined"}
```

Snapshot:

```json
{
  "version": 1,
  "type": "snapshot",
  "snapshot": {
    "version": 200,
    "server_time": 1760000000,
    "entities": [
      {
        "id": "player-id",
        "display_name": "Player",
        "is_bot": false,
        "position": [100, 200],
        "velocity": [0, 0],
        "body_color": 2,
        "target_color": 5,
        "captures": 3,
        "protection_remaining": 1.5,
        "ai_state": "Protected",
        "last_input_sequence": 42
      }
    ]
  }
}
```

Error:

```json
{
  "version": 1,
  "type": "error",
  "code": "unauthorized"
}
```

## Reconnect

The adapter reconnects with bounded exponential backoff from 1 to 30 seconds.
After reconnect it must join again; the server sends a full snapshot. Clients do
not retain an old position as authoritative state.

## Whisper

HosteDay Whisper is not used for movement or capture in v1 because it is not an
authoritative Game Server channel. A future service may use a private trusted
subscriber, but that requires a separately tested server contract.
