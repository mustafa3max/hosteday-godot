# Color Hunt

Color Hunt is a professional HosteDay Godot 4 example. It demonstrates a
top-down 2D arena, authenticated sessions, Realtime presence, authoritative
state separation, bots, persistence, connectivity, and localization.

The included local authority is intentionally labelled **local preview**. It is
not secure multiplayer. A separate Game Server implementing the documented
WebSocket v1 contract is required for trusted multiplayer. A screenshot is not
bundled because verification used Godot's headless renderer.

## Features

- Eight-color, target-chasing gameplay.
- Continuous arena with capture, respawn, and three-second protection.
- Authoritative client-input protocol.
- Deterministic bot balancing and target reassignment.
- WASD/arrow movement and virtual touch joystick.
- Camera follow, target highlighting, off-screen target direction.
- Mouse-to-move desktop control with world-coordinate conversion and stop radius.
- Virtual joystick retained for mobile.
- HosteDay Dark/Light themes with persistent selection and original branding.
- Local-player-only frame, glow, movement trail, direction marker, and translated
  `YOU` label.
- Arabic RTL and English LTR interface.
- HosteDay Authentication, Presence, public announcements, connectivity,
  feature flags, and optional stats CRUD.
- Login, account creation, password-reset email, and restored sessions.
- Profile editing, avatar upload, verification status/resend, logout, and
  explicitly confirmed account deletion.

## Requirements

- Godot 4.7 or a compatible Godot 4.x release.
- A HosteDay project config for authenticated mode.
- A Game Server for real multiplayer.

## Open and run

Open:

```text
examples/color_hunt/project.godot
```

The example's `addons/hosteday` path is a repository-local symbolic link to the
single SDK source at `../../addons/hosteday`, so changes are not duplicated. If a
distribution cannot preserve symbolic links:

- Linux/macOS: run `tool/setup-sdk-link.sh`.
- Windows: run `tool/setup-sdk-link.cmd` to create a junction.

Both commands link to the repository's single SDK source and do not copy files.
On a Windows checkout where Git materialized the symlink as a small text file,
the setup command converts only that recognized link file into a directory
junction. It refuses unrelated existing files.

Run `Local preview` to test the complete authoritative rules locally without
network credentials. The preview is a single-process simulation and must not be
presented as multiplayer security.

For authenticated HosteDay mode:

1. Copy `hosteday_config.example.json` to `hosteday_config.json`.
2. Fill the public project domain, `X-Api-Token`, and public Realtime values.
3. Set `COLOR_HUNT_GAME_SERVER` to the trusted Game Server WebSocket URL.
4. Run the project.
5. Sign in through `/api/auth/login`.

Account screens also use `/api/auth/register`,
`/api/auth/forgot-password`, and the documented `/api/user/*` endpoints.
The current `hosteday_config.json` is reused when present and must remain private
and uncommitted.

The project API key identifies the project but is not secret. Never put an FCM
service token, Game Server signing key, or HosteDay Service Token in the Godot
project.

## HosteDay integration

`services/hosteday/hosteday_game_service.gd` is the only layer that accesses
`Hosteday`. It restores sessions, signs in/out, registers accounts, resets
password email requests, manages profile/avatar/email verification, joins the
arena Presence channel, receives public announcements, and writes optional
stats through CRUD.

Movement is not stored in the database and is never sent through CRUD. The Game
Authority handles position, capture, spawn protection, and bot state.

## Game Server

Set:

```bash
COLOR_HUNT_GAME_SERVER=wss://games.example.com/color-hunt
```

The required protocol is documented in [networking.md](docs/networking.md).
No trusted Color Hunt Game Server was available in the current workspace, so a
remote adapter and local authority are provided. Real multiplayer cannot be
claimed until a server passes the protocol integration tests.

## Tests

```bash
godot --headless --path . --editor --quit
godot --headless --path . tests/test_runner.tscn
python3 tests/verify_localization.py
```

On Desktop, moving the mouse inside the arena sets a world-space target. The
player moves toward it at the same server-controlled speed, stopping inside the
deadzone. UI controls consume pointer input and therefore do not steer the
player. On mobile, the virtual joystick owns movement input.

Dark theme is the initial theme. Use Settings to switch instantly between the
HosteDay Dark and Light palettes; the choice is persisted in `user://`.

The gameplay layout now uses a fixed full-width top navigation bar and places
the world below it. The leaderboard occupies a separate right rail on wide
screens and hides on narrow layouts.

## Localization

Edit `localization/translations.csv` in Microsoft Excel or LibreOffice Calc and
save as UTF-8 CSV. See [localization.md](docs/localization.md).

## Documentation

- [Architecture](docs/architecture.md)
- [Gameplay](docs/gameplay.md)
- [Networking](docs/networking.md)
- [Setup](docs/setup.md)
- [Localization](docs/localization.md)
