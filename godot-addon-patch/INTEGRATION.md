# Integration instructions

Target upstream repository: https://github.com/GeorgeMee/godot-mcp-android

## 1. Copy the bridge script

Copy `bridge_client.gd` into:

`res://addons/godot_mcp_android/scripts/server/bridge_client.gd`

## 2. Add the bridge to plugin.gd

Add this preload beside the existing server preloads:

```gdscript
const MCPCloudBridge := preload("res://addons/godot_mcp_android/scripts/server/bridge_client.gd")
```

Add a member:

```gdscript
var _cloud_bridge: MCPCloudBridge
```

In `_enter_tree()`, after the local servers have been started, create and start the bridge:

```gdscript
_cloud_bridge = MCPCloudBridge.new(get_editor_interface())
var bridge_error := _cloud_bridge.start()
if bridge_error != OK:
    push_warning("Cloud bridge is not connected/configured.")
```

In `_process(delta)`, add:

```gdscript
if _cloud_bridge != null:
    _cloud_bridge.poll(delta)
```

In `_exit_tree()`, before clearing the bridge:

```gdscript
if _cloud_bridge != null:
    _cloud_bridge.stop()
    _cloud_bridge = null
```

## 3. Save the relay settings once

Call this from a temporary editor action or a small setup UI:

```gdscript
_cloud_bridge.save_config(
    "wss://YOUR-HOST/device",
    "YOUR_DEVICE_TOKEN"
)
```

Do not hard-code the real token in a script or commit it. A proper settings UI should use password masking and save through `save_config()`.

The device token is stored in `user://godot_mcp_bridge.cfg`, outside the project repository.

## 4. Test

1. Deploy the relay and set different `DEVICE_TOKEN` and `CLIENT_TOKEN` values.
2. Configure the Godot plugin with the relay's `wss://.../device` URL and the device token.
3. Start the Godot editor and check the relay `/health` endpoint for `deviceConnected: true`.
4. Connect a compatible WebSocket MCP client to `wss://YOUR-HOST/client` with the client token.
5. Send `{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}` and confirm a tools array is returned.

## Important compatibility and test status

Godot 4.x `WebSocketPeer.connect_to_url()` accepts the URL and TLS options. Custom handshake headers are set through the `handshake_headers` property before connecting; they are not arguments to `connect_to_url()`.

This patch has not been run inside Godot 4.7.2 on Android. The relay currently forwards raw text WebSocket frames; the remote MCP client must support this custom WebSocket JSON-RPC transport, or a separate transport adapter must be added. It is not yet a standard MCP Streamable HTTP endpoint.
