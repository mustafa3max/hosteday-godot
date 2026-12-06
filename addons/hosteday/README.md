# HosteDay Godot SDK

Official HosteDay SDK for Godot 4.

## Installation

Copy this directory so the installed path is:

```text
res://addons/hosteday/
```

Enable **HosteDay Godot SDK** in **Project > Project Settings > Plugins**.
The plugin registers the persistent `Hosteday` Autoload. You can also add the
Autoload manually with `res://addons/hosteday/hosteday.gd`. Disabling the plugin
does not silently remove the runtime facade from an existing project; remove
the Autoload manually if you intentionally uninstall the SDK.

## Quick start

Copy `res://addons/hosteday/hosteday_config.example.json` to
`res://hosteday_config.json`, then fill only the public project settings.

```gdscript
func _ready() -> void:
    var result = await Hosteday.initialize_app()
    if result is HostedayError:
        push_error(str(result))
        return

    var page = await Hosteday.client.index("notes", {
        "page": 1,
        "per_page": 20,
    })
```

## Compatibility

The SDK release 1.0.0 has been verified with Godot 4.7.1 on Linux. Other Godot
4 releases and exported platforms remain source-compatible candidates until
their own verification is completed.

## Documentation

Repository: https://github.com/mustafa3max/hosteday-godot

Documentation and examples are maintained in that repository.

## License

MIT. See [LICENSE](LICENSE).
