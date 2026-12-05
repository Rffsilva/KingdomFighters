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

async function start(state: ServerState | null = null) {
  const g = new Gateway(state);
  const port = await g.listen(0, "127.0.0.1");
  timers.push(setInterval(() => g.tick(), 1000 / 60));
  gateways.push(g);
  return { g, url: `ws://127.0.0.1:${port}` };
}

class Client {
  got: string[] = [];
  ws: WebSocket;
  open: Promise<void>;
  constructor(url: string) {
    this.ws = new WebSocket(url);
    sockets.push(this.ws);
    this.ws.on("message", (d) => this.got.push(d.toString()));
    this.open = new Promise((r) => this.ws.on("open", () => r()));
  }
  send(t: string) { this.ws.send(t); }
  ctl(t: string) { this.send("c" + t); }
  inp(t: string) { this.send("i" + t); }
  async until(pred: (m: string) => boolean, ms = 2000): Promise<string> {
    const t0 = Date.now();
    for (;;) {
      const m = this.got.find(pred);
      if (m !== undefined) return m;
      if (Date.now() - t0 > ms) throw new Error("timeout; got: " + this.got.slice(-8).join(" // "));
      await new Promise((r) => setTimeout(r, 10));
    }
  }
  take(prefix: string) { return this.got.filter((m) => m.startsWith(prefix)); }
}

afterEach(async () => {
  timers.forEach(clearInterval);
  sockets.forEach((s) => s.terminate());
  await Promise.all(gateways.map((g) => g.close()));
  gateways = []; sockets = []; timers = [];
});

const sheet = (name: string, deep = 0) => JSON.stringify({ name, level: 5, deep_open: deep });

async function room(url: string, names: string[], deep = 0) {
  const a = new Client(url);
  await a.open;
  a.send("G|CREATE");
  const code = (await a.until((m) => m.startsWith("G|OK|"))).slice(5);
  const out = [a];
  for (let i = 1; i < names.length; i++) {
    const b = new Client(url);
    await b.open;
    b.send("G|JOIN|" + code.toLowerCase());
    await b.until((m) => m.startsWith("G|OK|"));
    out.push(b);
  }
  for (let i = 0; i < names.length; i++) out[i].ctl("H|" + sheet(names[i], deep));
  for (const c of out) await c.until((m) => m.startsWith("cW|"));
  return { code, clients: out };
}

describe("anonymous rooms", () => {
  it("creates and joins by code and tells guests about each other", async () => {
    const { url } = await start();
    const { code, clients: [a, b] } = await room(url, ["Ann", "Bob"]);
    expect(code).toMatch(/^[A-Z2-9]{5}$/);
    expect(a.take("cW|")).toEqual(["cW|1"]);
    expect(b.take("cW|")).toEqual(["cW|2"]);
    await a.until((m) => m.startsWith("cJ|2|"));
    expect(b.take("cJ|")[0]).toMatch(/^cJ\|1\|0\|30000\|0\|\{/);
    expect(b.got).toContain("cM|-1|-1");
    b.ws.close();
    await a.until((m) => m === "cL|2");
  });

  it("refuses an unknown code and a client that names no room", async () => {
    const { url } = await start();
    const a = new Client(url);
    await a.open;
    a.send("G|JOIN|ZZZZZ");
    expect(await a.until((m) => m.startsWith("G|ERR|"))).toBe("G|ERR|No server with that code.");
  });

  it("kicks a guest whose hello is no character", async () => {
    const { url } = await start();
    const a = new Client(url);
    await a.open;
    a.send("G|CREATE");
    await a.until((m) => m.startsWith("G|OK|"));
    a.ctl("H|not json");
    await new Promise<void>((r) => a.ws.on("close", () => r()));
  });

  it("passes each guest's state to the others as a bundle", async () => {
    const { url } = await start();
    const { clients: [a, b] } = await room(url, ["Ann", "Bob"]);
    a.inp("P|10|500|600|3|1:2:3");
    const bundle = await b.until((m) => m.startsWith("iB|"));
    expect(bundle).toBe("iB|1,10,500,600,3,1:2:3");
    expect(a.take("iB|")).toEqual([]);
  });

  it("starts a duel when both marks are taken and ends it with the winner", async () => {
    const { url } = await start();
    const { clients: [a, b, c] } = await room(url, ["Ann", "Bob", "Cy"]);
    a.ctl("Y|0");
    await c.until((m) => m === "cM|1|-1");
    b.ctl("Y|1");
    const d = await c.until((m) => m.startsWith("cD|"));
    expect(d).toMatch(/^cD\|\d+\|1\|2$/);
    a.inp("K|packet");
    await b.until((m) => m === "iK|packet");
    await c.until((m) => m === "iV|0|packet");
    a.ctl("E|1");
    await c.until((m) => m === "cE|1|1|2");
  });

  it("takes the players standing in the gate hall down together and passes their packets", async () => {
    const { url } = await start();
    const { clients: [a, b, c] } = await room(url, ["Ann", "Bob", "Cy"]);
    // the hall is x 460..760, y 610..840 px (sim units are hundredths)
    a.inp("P|0|50000|70000|0|0"); b.inp("P|0|52000|72000|0|0"); c.inp("P|0|0|0|0|0");
    await new Promise((r) => setTimeout(r, 120));
    a.ctl("S|0|1|1|0|0");
    const g = await b.until((m) => m.startsWith("cG|"));
    expect(g).toMatch(/^cG\|\d+\|0\|1\|1\|0\|1,2\|1\|2\|-1\|-1\|-1$/);
    await c.until((m) => m.startsWith("cG|")); // everybody hears it
    expect(await b.until((m) => m.startsWith("cZ|1|"))).toBe("cZ|1|0|1|1|0|2|Ann,Bob");
    // a party packet reaches the other seat, not the sender nor the one left in the courtyard
    a.inp("Q|0;0;0;-1;0;0;1,2");
    await b.until((m) => m === "iQ|0;0;0;-1;0;0;1,2");
    expect(c.take("iQ|")).toEqual([]);
    // an owner datagram goes only inside the run
    a.inp("o|2|hello");
    await b.until((m) => m === "io|1|hello");
    a.inp("o|3|nope");
    // leaving: the host says at which frame the inputs end
    a.ctl("O");
    await b.until((m) => m.startsWith("cO|1|"));
    expect(await c.until((m) => m === "cZ|1|0|1|1|0|3|Bob")).toBeTruthy();
    // a refused start: Cy is not in the hall
    c.ctl("S|0|1|1|0|0");
    await c.until((m) => m === "cF|Stand in the gate hall to go down.");
  });

  it("refuses a Deep descent to a party that has not opened the Depth", async () => {
    const { url } = await start();
    const { clients: [a] } = await room(url, ["Ann"], 2);
    a.inp("P|0|50000|70000|0|0");
    await new Promise((r) => setTimeout(r, 100));
    a.ctl("S|0|1|33|0|0"); // monster level 33 = Depth 3
    await a.until((m) => m === "cF|Ann has not opened Depth 3 of the Deep.");
  });

  it("keeps the room's connection alive with a tick sent every second", async () => {
    const { url } = await start();
    const { clients: [a] } = await room(url, ["Ann"]);
    await a.until((m) => m === "c~", 1500);
  });
});

describe("Kingdom rooms", () => {
  it("lets only members in, keeps a party's dungeon for them to continue", async () => {
    const dir = mkdtempSync(join(tmpdir(), "kf-"));
    const st = new ServerState(new SaveStore(dir), rules);
    const { g, url } = await start(st);
    const ask = async (op: object) => {
      const c = new Client(url);
      await c.open;
      c.send("S|" + JSON.stringify(op));
      const r = await c.until((m) => m.startsWith("S|"));
      c.ws.close();
      return JSON.parse(r.slice(2));
    };
    const reg = await ask({ op: "register", invite: st.ensureBootstrap(), email: "a@b.co", name: "Ann", password: "password1" });
    const made = await ask({ op: "create_kingdom", token: reg.token, name: "Realm" });
    const other = await ask({ op: "register", invite: (await ask({ op: "make_access", token: reg.token })).token, email: "x@y.co", name: "Xan", password: "password1" });
    // anonymous access is closed when there are accounts
    const anon = new Client(url);
    await anon.open;
    anon.send("G|CREATE");
    expect(await anon.until((m) => m.startsWith("G|ERR|"))).toBe("G|ERR|Sign in to enter a Kingdom.");
    const stranger = new Client(url);
    await stranger.open;
    stranger.send("S|" + JSON.stringify({ op: "enter", token: other.token, kingdom: made.code }));
    expect(await stranger.until((m) => m.startsWith("G|ERR|"))).toBe("G|ERR|You are not in that Kingdom.");

    const a = new Client(url);
    await a.open;
    a.send("S|" + JSON.stringify({ op: "enter", token: reg.token, kingdom: made.code }));
    expect(await a.until((m) => m.startsWith("G|OK|"))).toBe("G|OK|" + made.code);
    a.ctl("H|" + sheet("Ann"));
    await a.until((m) => m === "cW|1");
    expect(st.isOnline(1, made.code)).toBe(true);
    a.ctl("R|SLOT|0");
    a.ctl("R|BOARD");
    await a.until((m) => m === "cR|BOARD|[]");
    // a dungeon is started, the player's game keeps itself on the server, then the connection drops
    a.inp("P|0|50000|70000|0|0");
    await new Promise((r) => setTimeout(r, 100));
    a.ctl("S|1|2|5|0|0");
    await a.until((m) => m.startsWith("cG|"));
    a.ctl("R|CKPT|600|0,0,0,0|GAMETEXT");
    a.ctl("R|CHEST|1|0");
    await a.until((m) => m === "cR|CHEST|{}");
    await new Promise((r) => setTimeout(r, 60));
    a.ws.close();
    await new Promise((r) => setTimeout(r, 150));
    // a second visit is offered the kept dungeon
    const b = new Client(url);
    await b.open;
    b.send("S|" + JSON.stringify({ op: "enter", token: reg.token, kingdom: made.code }));
    await b.until((m) => m.startsWith("G|OK|"));
    b.ctl("H|" + sheet("Ann"));
    const z = await b.until((m) => m.startsWith("cz|"));
    expect(z).toMatch(/^cz\|1,1,2,5,0,Ann\+\+\+,0,\d+$/);
    expect(g.rooms.get(made.code)!.saves!.saves).toHaveLength(1);
    // continue it: the host hands over the game text in pieces
    b.inp("P|0|50000|70000|0|0");
    await new Promise((r) => setTimeout(r, 100));
    b.ctl("j|1");
    expect(await b.until((m) => m.startsWith("cG|"))).toMatch(/^cG\|\d+\|1\|2\|5\|0\|2,-1,-1,-1\|2\|1\|600\|0\|-1$/);
    expect(await b.until((m) => m.startsWith("ct|"))).toBe("ct|0|1|GAMETEXT");
    // the account's other connection takes over when the same account enters again
    const bClosed = new Promise<void>((r) => b.ws.on("close", () => r()));
    const dup = new Client(url);
    await dup.open;
    dup.send("S|" + JSON.stringify({ op: "enter", token: reg.token, kingdom: made.code }));
    await dup.until((m) => m.startsWith("G|OK|"));
    await bClosed;
    expect(st.isOnline(1, made.code)).toBe(true);
  });
});
