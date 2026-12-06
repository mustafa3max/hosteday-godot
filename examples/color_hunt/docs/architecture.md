# Color Hunt architecture

```mermaid
flowchart LR
    UI[Godot UI] --> Session[ColorHuntSession]
    Session --> Adapter[GameServerAdapter]
    Adapter --> Local[LocalGameAuthority]
    Adapter --> Remote[RemoteAuthorityAdapter]
    Remote --> GS[Trusted Game Server]
    Session --> World[WorldState / Presentation]
    UI --> HosteDaySvc[HosteDay Integration Service]
    HosteDaySvc --> SDK[hosteday_godot]
    SDK --> Auth[HosteDay Auth]
    SDK --> Presence[Pusher Reverb Presence]
    SDK --> CRUD[HosteDay REST Stats]
    GS --> Presence
```

## Boundaries

- **Client presentation:** arena, camera, HUD, controls, effects.
- **Network state:** server snapshots and sequence numbers.
- **Game Authority:** movement acceptance, capture, respawn, protection, bots.
- **HosteDay platform:** identity, connectivity, public presence/announcements,
  and persistent stats.
- **Persistent data:** aggregate stats only. Positions remain in Game Server
  memory/state.

The client sends movement input. It never submits a successful capture message.

## Modules

- `scripts/gameplay`: target and capture rules.
- `scripts/world`: local authority and arena presentation.
- `scripts/bot`: bot decisions.
- `services/game_server`: adapter contract and remote protocol.
- `services/hosteday`: all direct HosteDay SDK access.
- `scripts/localization`: locale and layout direction.
