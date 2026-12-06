# Controls and themes

## Desktop

`ColorHuntMouseInputReader` receives unhandled mouse-motion events and converts
the screen point through the inverse viewport canvas transform. The result is a
world-space target clamped to arena bounds. The adapter sends a normalized
movement direction, while the local authority still owns speed and movement.

The reader returns zero inside the stop radius, preventing jitter. Camera
movement does not change the conversion because the current viewport canvas
transform is applied on every mouse update. Events handled by Controls do not
reach the arena.

The full-screen `ColorHunt` root and HUD root use pass-through mouse filtering.
Only the top navigation, right rail, buttons, and dialogs consume pointer
events. This was the primary fix for the non-responsive mouse behavior.

## Layout

The Top Navigation Bar is a fixed HosteDay-themed region. Arena is shifted by
the emitted navigation height so no world pixels render behind the bar. The
right rail remains separate on wide screens and is hidden below 760 px. The
camera adds a safe horizontal offset on wide screens so the local player does
not sit behind the rail.

## Mobile

The virtual joystick remains the only movement source on mobile. It supplies a
normalized touch direction to the same session interface.

## Local player identity

Only the local entity receives:

- accent frame;
- ground glow;
- movement trail;
- direction marker;
- translated `YOU` label;
- local capture burst;
- local respawn/protection ring.

The target player receives the neutral target outline only.

## Theme

`ColorHuntTheme` is the only source for HosteDay UI palette values. Dark is the
default. Light and Dark use the exact approved tokens. The selected theme is
stored in `user://.color_hunt_theme.json`; changing it updates the root Godot
theme and queued custom drawing immediately.

Player colors are not read from the UI theme and remain the eight gameplay
colors.
