# Integration

The complete replacement files and Android installation steps are in [INSTALL.md](INSTALL.md).

The integration uses Godot 4.x `WebSocketPeer.handshake_headers` to attach the Bearer device token before calling `connect_to_url()`. The Godot editor polls the socket and forwards JSON-RPC requests to the existing MCP dispatcher.

Runtime compatibility on Godot 4.7.2 Android remains unverified.