# MPC Godot Bridge

A small authenticated WebSocket relay and Godot Android editor patch.

## Repository layout

- `relay/`: Node.js WebSocket relay.
- `godot-addon-patch/`: outbound Godot bridge client and complete replacement plugin/dock scripts.
- `render.yaml`: Render Blueprint for deploying the relay.

## Architecture

```
Compatible MCP WebSocket client
       | WSS /client + CLIENT_TOKEN
       v
  Cloud relay
       ^
       | WSS /device + DEVICE_TOKEN
       |
Godot Android editor plugin
       |
       +-- Existing MCP dispatcher -> Godot editor tools
```

The Android editor initiates the outbound connection. The relay never tries to connect inward to the phone.

## Deploy

Use Render's Blueprint flow with this GitHub repository and the root `render.yaml`. Render generates separate `DEVICE_TOKEN` and `CLIENT_TOKEN` values. Keep them secret.

- Health: `https://YOUR-SERVICE/health`
- Godot device socket: `wss://YOUR-SERVICE/device`
- Compatible MCP client socket: `wss://YOUR-SERVICE/client`

## Godot integration

Follow [the install guide](godot-addon-patch/INSTALL.md). The patch adds a Cloud Bridge section to the existing Godot MCP dock. It stores the device token in `user://godot_mcp_bridge.cfg`, outside the project repository.

## Status

- [x] GitHub repository access verified
- [x] Relay source and Render blueprint committed
- [x] Godot outbound bridge client written
- [x] Complete plugin/dock integration patch written
- [ ] Relay deployed
- [ ] Patch installed in Godot 4.7.2 Android
- [ ] Device connection verified
- [ ] End-to-end MCP client verified

## Important compatibility note

This is a custom raw WebSocket JSON-RPC transport. It is not the standard MCP Streamable HTTP endpoint. The remote client must explicitly support this WebSocket transport or a separate adapter must be implemented.

The code has not yet been run inside Godot 4.7.2 on Android. Do not treat source review as a successful runtime test.
