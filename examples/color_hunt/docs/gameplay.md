# Gameplay

Color Hunt has no rounds in v1.

## Entities

Each player has:

- a body color;
- a different valid target color;
- a server-owned position;
- capture count;
- optional bot AI state;
- server-owned protection expiry.

## Capture

The client sends only normalized movement and a monotonically increasing input
sequence. The Game Authority checks distance and event order. The first valid
server-ordered capture wins. A successful capture:

1. increments the hunter score;
2. gives the hunter a valid new target;
3. gives the captured player a new body and target;
4. respawns the captured player safely away from the hunter;
5. protects the captured player for three seconds;
6. prevents the protected entity from hunting or being hunted.

The dedupe key uses hunter, captured player, and input sequence.

## Bots

The authority keeps the configured target population by replacing free slots
with bots. When real players join, bots are removed first. Bots chase the
nearest valid target, flee a predator, avoid obstacles, and do not bypass
protection or capture authority.
