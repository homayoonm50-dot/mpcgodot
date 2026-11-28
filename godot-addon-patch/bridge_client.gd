@tool
class_name MCPCloudBridge
extends RefCounted

## Outbound authenticated WebSocket client for the MPC Godot cloud relay.
## Store configuration in user://godot_mcp_bridge.cfg, never in the Git repository.

const CONFIG_PATH := "user://godot_mcp_bridge.cfg"
const MCPDispatcher := preload("res://addons/godot_mcp_android/scripts/protocol/mcp_dispatcher.gd")

var relay_url := ""
var device_token := ""

var _socket := WebSocketPeer.new()
var _dispatcher: MCPDispatcher
var _retry_after := 0.0
var _retry_delay := 2.0
var _enabled := false


func _init(editor_interface: EditorInterface) -> void:
	_dispatcher = MCPDispatcher.new(editor_interface)


func load_config() -> Error:
	var config := ConfigFile.new()
	var err := config.load(CONFIG_PATH)
	if err != OK:
		return err

	relay_url = String(config.get_value("bridge", "relay_url", "")).strip_edges()
	device_token = String(config.get_value("bridge", "device_token", "")).strip_edges()

	if relay_url.is_empty() or device_token.is_empty():
		return ERR_INVALID_DATA
	if not relay_url.begins_with("wss://"):
		return ERR_INVALID_PARAMETER
	return OK


func save_config(new_relay_url: String, new_device_token: String) -> Error:
	var url := new_relay_url.strip_edges()
	var token := new_device_token.strip_edges()
	if not url.begins_with("wss://") or token.length() < 24:
		return ERR_INVALID_PARAMETER

	var config := ConfigFile.new()
	config.set_value("bridge", "relay_url", url)
	config.set_value("bridge", "device_token", token)
	return config.save(CONFIG_PATH)


func start() -> Error:
	var err := load_config()
	if err != OK:
		push_warning("MPC Godot cloud bridge is not configured: %s" % error_string(err))
		return err

	_enabled = true
	_retry_after = 0.0
	_retry_delay = 2.0
	return _connect()


func stop() -> void:
	_enabled = false
	if _socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_socket.close(1000, "plugin_stopped")


func poll(delta: float) -> void:
	if not _enabled:
		return

	_socket.poll()
	var state := _socket.get_ready_state()

	if state == WebSocketPeer.STATE_CLOSED:
		_retry_after -= delta
		if _retry_after <= 0.0:
			_connect()
		return

	if state == WebSocketPeer.STATE_OPEN:
		_retry_delay = 2.0
		while _socket.get_available_packet_count() > 0:
			var packet := _socket.get_packet()
			if _socket.was_string_packet():
				_handle_packet(packet.get_string_from_utf8())


func _connect() -> Error:
	_socket = WebSocketPeer.new()
	_socket.heartbeat_interval = 25.0
	_socket.handshake_headers = PackedStringArray([
		"Authorization: Bearer " + device_token
	])
	var err := _socket.connect_to_url(relay_url, TLSOptions.client())
	if err != OK:
		_schedule_retry()
		push_warning("MPC Godot cloud bridge connection failed: %s" % error_string(err))
		return err

	# If the handshake later fails, wait before trying again instead of retrying every editor frame.
	_retry_after = _retry_delay
	_retry_delay = minf(_retry_delay * 2.0, 30.0)
	return OK


func _handle_packet(message: String) -> void:
	var parsed = JSON.parse_string(message)
	if typeof(parsed) != TYPE_DICTIONARY:
		_send_error(null, -32700, "Invalid JSON object")
		return

	# Relay status notifications are not MCP tool requests.
	if String(parsed.get("method", "")) == "bridge/status":
		var params = parsed.get("params", {})
		if typeof(params) == TYPE_DICTIONARY and String(params.get("peer", "")) == "offline":
			print("MPC Godot cloud bridge: MCP client is offline.")
		return

	var response := _dispatcher.handle(parsed)
	_socket.send_text(JSON.stringify(response))


func _send_error(request_id, code: int, message: String) -> void:
	_socket.send_text(JSON.stringify({
		"jsonrpc": "2.0",
		"id": request_id,
		"error": {
			"code": code,
			"message": message
		}
	}))


func _schedule_retry() -> void:
	_retry_after = _retry_delay
	_retry_delay = minf(_retry_delay * 2.0, 30.0)
