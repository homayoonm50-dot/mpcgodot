const http = require("node:http");
const { timingSafeEqual } = require("node:crypto");
const WebSocket = require("ws");

const PORT = Number(process.env.PORT || 3000);
const DEVICE_TOKEN = process.env.DEVICE_TOKEN || "";
const CLIENT_TOKEN = process.env.CLIENT_TOKEN || "";
const MAX_PAYLOAD = 1024 * 1024;

function tokenMatches(provided, expected) {
  if (!provided || !expected) return false;
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

const server = http.createServer((req, res) => {
  if (req.url === "/health") {
    const body = JSON.stringify({
      ok: true,
      deviceConnected: Boolean(deviceSocket && deviceSocket.readyState === WebSocket.OPEN),
      clientConnected: Boolean(clientSocket && clientSocket.readyState === WebSocket.OPEN)
    });
    res.writeHead(200, { "content-type": "application/json", "cache-control": "no-store" });
    res.end(body);
    return;
  }

  res.writeHead(404, { "content-type": "application/json" });
  res.end(JSON.stringify({ error: "not_found" }));
});

const wss = new WebSocket.Server({ noServer: true, maxPayload: MAX_PAYLOAD });
let deviceSocket = null;
let clientSocket = null;

server.on("upgrade", (req, socket, head) => {
  const path = new URL(req.url, "http://localhost").pathname;
  const auth = req.headers.authorization || "";
  const supplied = auth.startsWith("Bearer ") ? auth.slice(7) : "";

  let role = null;
  if (path === "/device" && tokenMatches(supplied, DEVICE_TOKEN)) role = "device";
  if (path === "/client" && tokenMatches(supplied, CLIENT_TOKEN)) role = "client";

  if (!role) {
    socket.write("HTTP/1.1 401 Unauthorized\r\nConnection: close\r\n\r\n");
    socket.destroy();
    return;
  }

  wss.handleUpgrade(req, socket, head, (ws) => {
    ws.role = role;
    wss.emit("connection", ws, req);
  });
});

wss.on("connection", (ws) => {
  if (ws.role === "device") {
    if (deviceSocket && deviceSocket.readyState === WebSocket.OPEN) {
      deviceSocket.close(4001, "replaced_by_new_device");
    }
    deviceSocket = ws;
  } else {
    if (clientSocket && clientSocket.readyState === WebSocket.OPEN) {
      clientSocket.close(4001, "replaced_by_new_client");
    }
    clientSocket = ws;
  }

  ws.on("message", (data, isBinary) => {
    if (isBinary) {
      ws.close(1003, "text_jsonrpc_only");
      return;
    }

    const peer = ws.role === "device" ? clientSocket : deviceSocket;
    if (!peer || peer.readyState !== WebSocket.OPEN) {
      ws.send(JSON.stringify({
        jsonrpc: "2.0",
        method: "bridge/status",
        params: { peer: "offline" }
      }));
      return;
    }

    peer.send(data, { binary: false });
  });

  ws.on("close", () => {
    if (ws.role === "device" && deviceSocket === ws) {
      deviceSocket = null;
      if (clientSocket && clientSocket.readyState === WebSocket.OPEN) {
        clientSocket.close(1011, "godot_device_disconnected");
      }
    }
    if (ws.role === "client" && clientSocket === ws) {
      clientSocket = null;
    }
  });

  ws.on("error", () => {
    // Connection errors are handled by the close event; do not log credentials or payloads.
  });
});

server.listen(PORT, "0.0.0.0", () => {
  console.log("MPC Godot relay listening on port " + PORT);
});

server.on("error", (error) => {
  console.error("HTTP server error:", error.message);
  process.exitCode = 1;
});
