// Batch 3, bundle D: the server never throws on a bad or late message, a lost part of a vault, or a client that will not hang up.
import { describe, it, expect, afterEach } from "vitest";
import { WebSocket } from "ws";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { Gateway } from "../src/gateway.js";
import { ServerState } from "../src/serverState.js";
import { SaveStore } from "../src/store.js";
import { DEFAULT_RULES } from "../src/rules.js";

const rules = { ...DEFAULT_RULES, password_rounds: 20 };
let gateways: Gateway[] = [];
let sockets: WebSocket[] = [];
let timers: NodeJS.Timeout[] = [];
afterEach(async () => {
  timers.forEach(clearInterval); sockets.forEach((s) => s.terminate());
  await Promise.all(gateways.map((g) => g.close()));
  gateways = []; sockets = []; timers = [];
});

async function start(state: ServerState | null = null) {
  const g = new Gateway(state);
  const port = await g.listen(0, "127.0.0.1");
  timers.push(setInterval(() => g.tick(), 1000 / 60));
  gateways.push(g);
  return { g, url: `ws://127.0.0.1:${port}` };
}
function client(url: string) {
  const ws = new WebSocket(url); sockets.push(ws);
  const got: string[] = [];
  ws.on("message", (d) => got.push(d.toString()));
  const open = new Promise<void>((r) => ws.on("open", () => r()));
  const until = async (pred: (m: string) => boolean, ms = 2000) => {
    const t0 = Date.now();
    for (;;) { const m = got.find(pred); if (m !== undefined) return m; if (Date.now() - t0 > ms) throw new Error("timeout: " + got.join(" // ")); await new Promise((r) => setTimeout(r, 10)); }
  };
  return { ws, got, open, until, send: (t: string) => ws.send(t) };
}
const sheet = (name: string) => JSON.stringify({ name, level: 5 });

describe("batch 3 D: server", () => {
  it("a client that sends a request which is not an object gets an answer, not silence", async () => {
    const st = new ServerState(new SaveStore(mkdtempSync(join(tmpdir(), "kf-"))), rules);
    const { url } = await start(st);
    const c = client(url); await c.open;
    c.send("S|[1,2]");
    expect(JSON.parse((await c.until((m) => m.startsWith("S|"))).slice(2)).ok).toBe(false);
    const d = client(url); await d.open;
    d.send("S|{not json");
    expect(JSON.parse((await d.until((m) => m.startsWith("S|"))).slice(2)).error).toBe("invalid");
  });

  it("a message that throws inside a room does not stop the server", async () => {
    const { g, url } = await start();
    const a = client(url); await a.open; a.send("G|CREATE");
    const code = (await a.until((m) => m.startsWith("G|OK|"))).slice(5);
    a.send("cH|" + sheet("Ann")); await a.until((m) => m.startsWith("cW|"));
    const room = g.rooms.get(code)!;
    room.host.message = () => { throw new Error("boom"); };
    const quiet = console.error; console.error = () => {};
    try {
      a.send("cU|{}");
      await new Promise((r) => setTimeout(r, 100));
    } finally { console.error = quiet; }
    // the process is alive and the room still takes a new guest
    const b = client(url); await b.open; b.send("G|JOIN|" + code);
    await b.until((m) => m.startsWith("G|OK|"));
  });

  it("a room whose tick throws is closed and the other rooms go on", async () => {
    const { g, url } = await start();
    const a = client(url); await a.open; a.send("G|CREATE"); const codeA = (await a.until((m) => m.startsWith("G|OK|"))).slice(5);
    const b = client(url); await b.open; b.send("G|CREATE"); const codeB = (await b.until((m) => m.startsWith("G|OK|"))).slice(5);
    g.rooms.get(codeA)!.host.tickRoom = () => { throw new Error("broken room"); };
    const quiet = console.error; console.error = () => {};
    try { await new Promise((r) => setTimeout(r, 120)); } finally { console.error = quiet; }
    expect(g.rooms.has(codeA)).toBe(false);
    expect(g.rooms.has(codeB)).toBe(true);
  });

  it("a character update that is not a character is not passed on to the others", async () => {
    const { url } = await start();
    const a = client(url); await a.open; a.send("G|CREATE");
    const code = (await a.until((m) => m.startsWith("G|OK|"))).slice(5);
    const b = client(url); await b.open; b.send("G|JOIN|" + code); await b.until((m) => m.startsWith("G|OK|"));
    a.send("cH|" + sheet("Ann")); b.send("cH|" + sheet("Bob"));
    await a.until((m) => m.startsWith("cW|")); await b.until((m) => m.startsWith("cW|"));
    a.send("cU|this is not json");
    a.send("cU|" + sheet("Ann II"));
    await b.until((m) => m.startsWith("cU|") );
    const heard = b.got.filter((m) => m.startsWith("cU|"));
    expect(heard).toHaveLength(1);
    expect(heard[0]).toContain("Ann II");
  });

  it("closing waits no longer than a moment for a client that does not hang up", async () => {
    const { g, url } = await start();
    const a = client(url); await a.open;
    (a.ws as any)._receiver?.removeAllListeners?.(); // a client that never answers the closing handshake
    a.ws.pause();
    const t0 = Date.now();
    await g.close();
    gateways = gateways.filter((x) => x !== g);
    expect(Date.now() - t0).toBeLessThan(4000);
  });

  it("a saved vault that lost its chest is read with an empty one", () => {
    const store = new SaveStore(mkdtempSync(join(tmpdir(), "kf-")));
    store.write("vault_7", { rev: 3, roster: { slots: [null, null, null, null, null] } });
    const st = new ServerState(store, rules);
    const v = st.vault(7);
    expect(v.rev).toBe(3);
    expect(v.chest).toEqual({});
  });
});
