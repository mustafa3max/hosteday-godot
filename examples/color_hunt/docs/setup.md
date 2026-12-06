# Setup

## Local preview

No secrets are required:

```bash
godot --path examples/color_hunt
```

Choose **Local preview**. This exercises the complete local authority, bots,
capture, protection, UI, camera, and touch controls.

## HosteDay

Copy `hosteday_config.example.json` to `hosteday_config.json`. Use public
HosteDay values only. Do not commit the resulting file.

The SDK features used by Color Hunt are:

- Authentication and session restore.
- Pusher Presence for connection membership.
- Public channel announcements.
- Connectivity state.
- Database Management feature flag.
- CRUD for aggregate player stats.

FCM, Storage, and Jobs are not required by this game and are not artificially
enabled.

## Real multiplayer

Deploy a trusted Game Server implementing `docs/networking.md`, validate
HosteDay bearer tokens on the server, and set:

```bash
COLOR_HUNT_GAME_SERVER=wss://games.example.com/color-hunt
```

## Data schema

Optional stats table/resource:

```text
color_hunt_stats
```

Fields:

- `user_id`
- `captures`

Restrict each row to its owner on the Backend.
