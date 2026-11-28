# Godot Android plugin integration patch

This folder contains an outbound cloud bridge client for the upstream Godot MCP Android editor plugin.

## Files

- `bridge_client.gd`: opens an authenticated outbound WSS connection to the relay and routes JSON-RPC requests to the existing MCP dispatcher.
- `INTEGRATION.md`: exact integration points.

## Security

The device token is saved in `user://godot_mcp_bridge.cfg`, outside the project repository. Do not commit this file, share its contents, or reuse the client token as the device token.

The relay URL must use `wss://`. Do not expose the plugin's local unauthenticated ports directly to the public internet.

## Compatibility

This patch has not yet been run inside Godot 4.7.2 on Android. Verify the WebSocketPeer.connect_to_url signature and TLS behavior in the target editor build before relying on it.
