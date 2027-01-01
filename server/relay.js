// Pairs two players by a room code and passes their messages along.
// It knows nothing about the game: text messages are for the relay, binary
// ones go straight to the other player.
import { createServer } from "node:http";
import { randomInt } from "node:crypto";
import { fileURLToPath } from "node:url";
import { WebSocketServer } from "ws";

const LIMITS = {
  rooms: 500,
  socketsPerAddress: 12,
  messageBytes: 32 * 1024,
  messagesPerSecond: 300,
  bytesPerSecond: 512 * 1024,
  wrongCodesPerMinute: 10,
  lonelyRoomMs: 30 * 60 * 1000,
};

// Browsers always send an origin; the desktop builds don't.
function welcome(origin) {
  if (!origin) return true;
  try {
    const host = new URL(origin).hostname;
    return ["itch.io", "itch.zone", "itch.ovh"].some((d) => host === d || host.endsWith("." + d)) || ["localhost", "127.0.0.1"].includes(host);
  } catch {
    return false;
  }
}

export function startRelay(port = 8080, limits = {}) {
  const max = { ...LIMITS, ...limits };
  const rooms = new Map();
  const addresses = new Map();
  const wrong = new Map();

  const http = createServer((_, res) => res.writeHead(200, { "content-type": "text/plain" }).end("Two Tired relay\n"));
  const wss = new WebSocketServer({
    server: http,
    maxPayload: max.messageBytes,
    perMessageDeflate: false,
    verifyClient: ({ origin }) => welcome(origin),
  });

  const say = (socket, message) => socket?.readyState === 1 && socket.send(JSON.stringify(message));
  const refuse = (socket, why) => {
    say(socket, { t: "error", why });
    socket.close(1000);
  };

  function host(socket, version) {
    if (rooms.size >= max.rooms) return refuse(socket, "busy");
    let code;
    do code = String(randomInt(100000)).padStart(5, "0");
    while (rooms.has(code));
    const room = { code, version, host: socket, guest: null, lonelySince: Date.now() };
    rooms.set(code, room);
    socket.room = room;
    say(socket, { t: "room", code });
  }

  function join(socket, code, version) {
    if ((wrong.get(socket.address) ?? 0) >= max.wrongCodesPerMinute) return refuse(socket, "slow_down");
    const room = rooms.get(code);
    if (!room) {
      wrong.set(socket.address, (wrong.get(socket.address) ?? 0) + 1);
      return refuse(socket, "no_room");
    }
    if (room.guest) return refuse(socket, "full");
    if (room.version !== version) return refuse(socket, "version");
    room.guest = socket;
    socket.room = room;
    say(room.host, { t: "joined" });
    say(socket, { t: "joined" });
  }

  function leave(socket) {
    const room = socket.room;
    if (!room) return;
    socket.room = null;
    if (room.host === socket) {
      rooms.delete(room.code);
      if (room.guest) {
        room.guest.room = null;
        say(room.guest, { t: "left" });
        room.guest.close(1000);
      }
    } else {
      // The code keeps working, so a dropped guest can come back.
      room.guest = null;
      room.lonelySince = Date.now();
      say(room.host, { t: "left" });
    }
  }

  wss.on("connection", (socket, req) => {
    socket.address = req.headers["fly-client-ip"] ?? req.socket.remoteAddress;
    const open = (addresses.get(socket.address) ?? 0) + 1;
    addresses.set(socket.address, open);
    socket.alive = true;
    socket.messages = 0;
    socket.bytes = 0;
    socket.on("pong", () => (socket.alive = true));
    socket.on("error", () => {});
    socket.on("close", () => {
      leave(socket);
      const left = addresses.get(socket.address) - 1;
      if (left) addresses.set(socket.address, left);
      else addresses.delete(socket.address);
    });
    if (open > max.socketsPerAddress) return refuse(socket, "busy");

    socket.on("message", (data, binary) => {
      socket.messages += 1;
      socket.bytes += data.length;
      if (socket.messages > max.messagesPerSecond || socket.bytes > max.bytesPerSecond) return socket.close(1008);
      if (binary) {
        const room = socket.room;
        const other = room && (room.host === socket ? room.guest : room.host);
        if (other?.readyState === 1) other.send(data, { binary: true });
        return;
      }
      let message;
      try {
        message = JSON.parse(data);
      } catch {
        return socket.close(1008);
      }
      if (socket.room || !message || typeof message !== "object") return;
      if (message.t === "host") host(socket, message.v);
      else if (message.t === "join") join(socket, String(message.code), message.v);
    });
  });

  const every = (ms, what) => setInterval(what, ms).unref();
  const timers = [
    every(1000, () => wss.clients.forEach((s) => (s.messages = s.bytes = 0))),
    every(60_000, () => wrong.clear()),
    every(20_000, () => {
      for (const socket of wss.clients) {
        if (!socket.alive) socket.terminate();
        socket.alive = false;
        socket.ping();
      }
      for (const room of rooms.values())
        if (!room.guest && Date.now() - room.lonelySince > max.lonelyRoomMs) refuse(room.host, "idle");
    }),
  ];

  return new Promise((ready) => {
    http.listen(port, () =>
      ready({
        port: http.address().port,
        rooms,
        stop() {
          timers.forEach(clearInterval);
          wss.clients.forEach((s) => s.terminate());
          http.close();
        },
      }),
    );
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const relay = await startRelay(Number(process.env.PORT ?? 8080));
  console.log(`Relay on port ${relay.port}`);
  for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => process.exit(0));
}
