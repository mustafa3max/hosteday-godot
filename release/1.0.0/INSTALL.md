# HosteDay Godot SDK 1.0.0

## Install from ZIP

1. Extract the archive into the root of a Godot 4 project.
2. Confirm that the path is `res://addons/hosteday/`.
3. Enable **HosteDay Godot SDK** in **Project > Project Settings > Plugins**.
4. Add public settings to `res://hosteday_config.json`.
5. Re-import the project if requested by Godot.

## Runtime requirements

- Godot 4.7.1 is the verified version.
- No external runtime packages are required.
- HTTPS is required for production Web deployments.

## First use

```gdscript
var result = await Hosteday.initialize_app()
```

Do not place service credentials in the Godot project. The `project_api_key`
identifies the HosteDay project but is not a secret.
