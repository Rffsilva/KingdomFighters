// Batch 6, bundle C: the room's rules.
import { describe, it, expect, afterEach } from "vitest";
import { WebSocket } from "ws";
import { Gateway } from "../src/gateway.js";

let gateways: Gateway[] = [];
let sockets: WebSocket[] = [];
let timers: NodeJS.Timeout[] = [];

async function start() {
  const g = new Gateway(null);
  const port = await g.listen(0, "127.0.0.1");
  timers.push(setInterval(() => g.tick(), 1000 / 60));
  gateways.push(g);
  return `ws://127.0.0.1:${port}`;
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
}

afterEach(async () => {
  timers.forEach(clearInterval);
  sockets.forEach((s) => s.terminate());
  await Promise.all(gateways.map((g) => g.close()));
  gateways = []; sockets = []; timers = [];
});

const sheet = (name: string) => JSON.stringify({ name, level: 5, deep_open: 0 });
const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function room(url: string, names: string[]) {
  const a = new Client(url);
  await a.open;
  a.send("G|CREATE");
  const code = (await a.until((m) => m.startsWith("G|OK|"))).slice(5);
  const out = [a];
  for (let i = 1; i < names.length; i++) {
    const b = new Client(url);
    await b.open;
    b.send("G|JOIN|" + code);
    await b.until((m) => m.startsWith("G|OK|"));
    out.push(b);
  }
  names.forEach((n, i) => out[i].ctl("H|" + sheet(n)));
  for (const c of out) await c.until((m) => m.startsWith("cW|"));
  return out;
}

describe("batch 6 C: the room", () => {
  it("a game state goes only to a player of the same run, never to a stranger", async () => {
    const [a, b, c] = await room(await start(), ["Ann", "Bob", "Cy"]);
    // Ann and Bob go down together (the hall); Cy stays in the courtyard
    a.inp("P|0|50000|70000|0|0"); b.inp("P|0|52000|72000|0|0"); c.inp("P|0|0|0|0|0");
    await wait(120);
    a.ctl("S|0|1|1|0|0");
    await b.until((m) => m.startsWith("cG|"));
    // Bob hands a state to Ann (seat mates: id 1), and tries Cy (id 3, not in the run)
    b.ctl("t|1|0|1|FOR_ANN");
    await a.until((m) => m === "ct|0|1|FOR_ANN");
    b.ctl("t|3|0|1|FOR_CY");
    await wait(200);
    expect(c.got.some((m) => m.startsWith("ct|"))).toBe(false);
  });

  it("a party out in the Open World does not stop another from going down a dungeon", async () => {
    const [a, b] = await room(await start(), ["Ann", "Bob"]);
    // Ann stands at the Open World gate (x -90..90, y 880..1040 px), Bob in the gate hall
    a.inp("P|0|0|96000|0|0"); b.inp("P|0|50000|70000|0|0");
    await wait(120);
    a.ctl("S|102|0|5|0|0");
    await a.until((m) => m.startsWith("cG|"));
    b.ctl("S|0|1|1|0|0");
    await b.until((m) => m.startsWith("cG|0|") || m.startsWith("cG|") && m.split("|")[2] === "0" || m.startsWith("cF|"));
    expect(b.got.filter((m) => m.startsWith("cF|"))).toEqual([]);
    expect(b.got.filter((m) => m.startsWith("cG|")).length).toBe(2);
  });
});
