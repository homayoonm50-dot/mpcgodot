# MPC Godot Bridge

A small, authenticated WebSocket relay for connecting a Godot Android editor plugin to a compatible remote MCP client.

## Current status

- [x] GitHub repository access verified
- [x] Upstream Godot Android plugin inspected
- [ ] Relay deployed
- [ ] Godot plugin outbound connection implemented
- [ ] End-to-end MCP client test completed

This repository is a bridge project, not a Godot game. The upstream plugin currently exposes JSON-RPC over a local WebSocket at `ws://127.0.0.1:8766`. A cloud relay cannot connect inward to an Android phone, so the Android plugin must open an authenticated outbound WebSocket connection to the relay.

## Architecture

```
Compatible MCP client
       |
       | WSS /client (client token)
       v
  Cloud relay (this repo)
       ^
       | WSS /device (device token)
       |
Godot Android editor plugin
       |
       +-- MCP dispatcher -> Godot editor tools
```

The relay forwards WebSocket frames only. It does not execute Godot code and does not translate between unrelated MCP transports.

## Relay deployment

Deploy the `relay/` folder as a Node.js web service on a host that supports persistent WebSockets.

Set these environment variables in the host dashboard:

- `DEVICE_TOKEN`: long random secret used only by the Godot phone plugin
- `CLIENT_TOKEN`: a different long random secret used by the MCP client
- `PORT`: supplied automatically by most hosts

Do not commit either token to GitHub or paste them into chat.

After deployment:

- Health check: `https://YOUR-HOST/health`
- Godot device socket: `wss://YOUR-HOST/device`
- MCP client socket: `wss://YOUR-HOST/client`

The current relay accepts one connected device and one connected client at a time. It rejects unauthenticated WebSocket upgrades and limits message size.

## Important compatibility note

A WebSocket JSON-RPC tunnel is not automatically a standard remote MCP endpoint. The upstream Godot plugin uses a small custom WebSocket transport. A client must support that transport or an additional MCP transport adapter must be built.

The GitHub connector can edit this repository, but it does not provide ChatGPT with a live connection to the relay or Godot. End-to-end access from ChatGPT depends on a supported remote MCP client/connector being available in the user's ChatGPT environment.

## Upstream plugin

The Android editor plugin being adapted is:
https://github.com/GeorgeMee/godot-mcp-android

Its documented local WebSocket endpoint is `ws://127.0.0.1:8766`.
