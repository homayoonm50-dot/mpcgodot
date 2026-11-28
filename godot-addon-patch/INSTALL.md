# Install the Godot Android cloud bridge patch

This patch adds a settings section to the existing Godot MCP Android dock and connects the editor to the authenticated cloud relay.

## Before copying

1. Deploy the relay from the repository's `render.yaml`.
2. Copy the Render service URL. The Godot device URL will be `wss://YOUR-SERVICE.onrender.com/device`.
3. In the Render service environment settings, reveal/copy the generated `DEVICE_TOKEN`. Keep it private.
4. Keep `CLIENT_TOKEN` separate. Never use the client token in Godot.

## Copy three files into the installed plugin

Use the file manager available in your Android environment, or Godot's file access if supported. Back up the originals first.

| This repository file | Replace/copy to the Godot project |
|---|---|
| `godot-addon-patch/bridge_client.gd` | `res://addons/godot_mcp_android/scripts/server/bridge_client.gd` |
| `godot-addon-patch/plugin.gd` | `res://addons/godot_mcp_android/plugin.gd` |
| `godot-addon-patch/mcp_updater_dock.gd` | `res://addons/godot_mcp_android/scripts/ui/mcp_updater_dock.gd` |

These are the complete replacement files for the upstream plugin version inspected while preparing this patch. If the upstream plugin has since changed, compare before overwriting.

Restart the Godot editor after copying.

## Configure inside Godot

1. Open the `Godot MCP` dock.
2. Find `Cloud Bridge (WSS)`.
3. Enter `wss://YOUR-SERVICE.onrender.com/device` in `Relay URL`.
4. Paste the Render `DEVICE_TOKEN` into `Device token`.
5. Tap `Save & Connect Cloud Bridge`.

The token is stored in Godot's `user://godot_mcp_bridge.cfg`, not in the project or GitHub repository.

## Verify the phone connection

Open:

`https://YOUR-SERVICE.onrender.com/health`

Expected response after Godot connects:

```json
{"ok":true,"deviceConnected":true,"clientConnected":false}
```

The client flag remains false until a compatible WebSocket JSON-RPC client connects using the separate `CLIENT_TOKEN`.

## Limitations

- This patch has not yet been executed in Godot 4.7.2 on Android. A real editor test is still required.
- The relay is a raw WebSocket JSON-RPC tunnel, not the standard MCP Streamable HTTP transport.
- GitHub access does not itself give ChatGPT a live connection to the relay. A compatible remote MCP client/connector is still required.
- Do not publish either token or expose the upstream plugin's unauthenticated localhost ports to the public internet.
