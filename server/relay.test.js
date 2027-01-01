import { test } from "node:test";
import assert from "node:assert/strict";
import WebSocket from "ws";
import { startRelay } from "./relay.js";

async function player(relay, hello, options) {
  const socket = new WebSocket(`ws://127.0.0.1:${relay.port}`, options);
  const inbox = [];
  const waiting = [];
  const put = (m) => (waiting.length ? waiting.shift()(m) : inbox.push(m));
  socket.on("message", (data, binary) => put(binary ? data : JSON.parse(data)));
  socket.on("close", () => put("closed"));
  await new Promise((ok, no) => socket.on("open", ok).on("error", no));
  if (hello) socket.send(JSON.stringify(hello));
  return { socket, next: () => (inbox.length ? Promise.resolve(inbox.shift()) : new Promise((r) => waiting.push(r))) };
}

async function withRelay(limits, run) {
  const relay = await startRelay(0, limits);
  try {
    await run(relay);
  } finally {
    relay.stop();
  }
}

async function pair(relay) {
  const host = await player(relay, { t: "host", v: 1 });
  const { code } = await host.next();
  const guest = await player(relay, { t: "join", code, v: 1 });
  assert.deepEqual([await host.next(), await guest.next()], [{ t: "joined" }, { t: "joined" }]);
  return { host, guest, code };
}

test("passes binary messages both ways", () =>
  withRelay({}, async (relay) => {
    const { host, guest, code } = await pair(relay);
    assert.match(code, /^\d{5}$/);
    host.socket.send(Buffer.from([1, 2]));
    assert.deepEqual([...(await guest.next())], [1, 2]);
    guest.socket.send(Buffer.from([3]));
    assert.deepEqual([...(await host.next())], [3]);
  }));

test("turns away wrong codes, third players and other versions", () =>
  withRelay({}, async (relay) => {
    const { code } = await pair(relay);
    assert.equal((await (await player(relay, { t: "join", code, v: 1 })).next()).why, "full");
    assert.equal((await (await player(relay, { t: "join", code: "nope", v: 1 })).next()).why, "no_room");
    const host = await player(relay, { t: "host", v: 1 });
    const other = (await host.next()).code;
    assert.equal((await (await player(relay, { t: "join", code: other, v: 2 })).next()).why, "version");
  }));

test("a guest can come back, and the room closes with its host", () =>
  withRelay({}, async (relay) => {
    const { host, guest, code } = await pair(relay);
    guest.socket.close();
    assert.deepEqual(await host.next(), { t: "left" });
    const again = await player(relay, { t: "join", code, v: 1 });
    assert.deepEqual(await again.next(), { t: "joined" });
    host.socket.close();
    assert.deepEqual(await again.next(), { t: "left" });
    assert.equal(relay.rooms.size, 0);
  }));

test("limits guessing and flooding", () =>
  withRelay({ wrongCodesPerMinute: 2, messagesPerSecond: 20 }, async (relay) => {
    const { host } = await pair(relay);
    for (const why of ["no_room", "no_room", "slow_down"])
      assert.equal((await (await player(relay, { t: "join", code: "x", v: 1 })).next()).why, why);
    for (let i = 0; i < 40; i++) host.socket.send(Buffer.from([0]));
    assert.equal(await host.next(), "closed");
  }));

test("only lets in the game's own pages", () =>
  withRelay({}, async (relay) => {
    await player(relay, null, { origin: "https://html-classic.itch.zone" });
    await assert.rejects(player(relay, null, { origin: "https://itch.zone.example.com" }));
  }));
