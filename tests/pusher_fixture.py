import asyncio
import json
import websockets


async def handler(websocket):
    await websocket.send(json.dumps({
        "event": "pusher:connection_established",
        "data": json.dumps({
            "socket_id": "123.456",
            "activity_timeout": 120,
        }),
    }))
    while True:
        frame = json.loads(await websocket.recv())
        event = frame.get("event")
        if event == "pusher:ping":
            await websocket.send(json.dumps({"event": "pusher:pong", "data": {}}))
            continue
        if event == "pusher:subscribe":
            channel = frame["data"]["channel"]
            await websocket.send(json.dumps({
                "event": "pusher_internal:subscription_succeeded",
                "channel": channel,
                "data": json.dumps({
                    "presence": {
                        "count": 1,
                        "ids": ["1"],
                        "hash": {"1": {"name": "Fixture"}},
                    },
                } if channel.startswith("presence-") else {}),
            }))
            await websocket.send(json.dumps({
                "event": "FixtureEvent",
                "channel": channel,
                "data": json.dumps({"message": "ready"}),
            }))
            continue
        if event and event.startswith("client-"):
            await websocket.send(json.dumps({
                "event": event,
                "channel": frame["channel"],
                "data": frame["data"],
            }))


async def main():
    async with websockets.serve(handler, "127.0.0.1", 18766):
        await asyncio.Future()


asyncio.run(main())
