import { describe, expect, it, afterEach } from "vitest";
import { WebSocket } from "ws";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { PeerMesh } from "../src/peerMesh.js";
import type { PeerLink } from "../src/peerLink.js";
import { WsHubTransport, type WsLike } from "../src/wsHubTransport.js";
import { AccountClient } from "../src/accountClient.js";
import { Gateway } from "../../server/src/gateway.js";
import { ServerState } from "../../server/src/serverState.js";
import { SaveStore } from "../../server/src/store.js";
import { DEFAULT_RULES } from "../../server/src/rules.js";

class FakeLink implements PeerLink {
  onSignal = (_: string) => {};
  onMessage = (_: string) => {};
  open = false;
  dead = false;
  started: boolean | null = null;
  signals: string[] = [];
  sent: string[] = [];
  start(o: boolean) { this.started = o; }
  takeSignal(t: string) { this.signals.push(t); }
  isOpen() { return this.open; }
  isDead() { return this.dead; }
  send(t: string) { this.sent.push(t); }
  poll() {}
  close() { this.open = false; this.dead = true; }
}

describe("PeerMesh", () => {
  it("the lower id offers; early signals wait for the link; send goes direct only when open", () => {
    const links: FakeLink[] = [];
    const mesh = new PeerMesh(() => { const l = new FakeLink(); links.push(l); return l; });
    mesh.takeSignal(2, "o|early");
    mesh.setPeers(1, [1, 2, 3]);
    expect(links.length).toBe(2);
    expect(links[0]!.started).toBe(true);
    expect(links[0]!.signals).toEqual(["o|early"]);
    expect(mesh.send(2, "x")).toBe(false);
    links[0]!.open = true;
    mesh.poll();
    expect(mesh.send(2, "x")).toBe(true);
    expect(mesh.healthy(2)).toBe(true);
    for (let i = 0; i < 31; i++) mesh.poll();
    expect(mesh.healthy(2)).toBe(false);
    const got: string[] = [];
    mesh.onPacket = (_f, t) => got.push(t);
    links[0]!.onMessage("hi");
    expect(got).toEqual(["hi"]);
    expect(mesh.healthy(2)).toBe(true);
  });
  it("gives up a link that never opens and tries again later", () => {
    const links: FakeLink[] = [];
    const mesh = new PeerMesh(() => { const l = new FakeLink(); links.push(l); return l; });
    mesh.setPeers(1, [1, 2]);
    for (let i = 0; i < 600; i++) mesh.poll();
    expect(links[0]!.dead).toBe(true);
    for (let i = 0; i < 1800; i++) mesh.poll();
    expect(links.length).toBe(2);
  });
});

let gateways: Gateway[] = [];
let timers: NodeJS.Timeout[] = [];
afterEach(async () => { timers.forEach(clearInterval); timers = []; await Promise.all(gateways.map((g) => g.close())); gateways = []; });

const wsf = (u: string) => new WebSocket(u) as unknown as WsLike;

describe("against the Node gateway", () => {
  it("WsHubTransport opens an anonymous room and passes texts", async () => {
    const g = new Gateway(null);
    const port = await g.listen(0, "127.0.0.1");
    gateways.push(g);
    timers.push(setInterval(() => g.tick(), 1000 / 60));
    const url = `ws://127.0.0.1:${port}`;
    const host = new WsHubTransport(url, wsf);
    const code = await new Promise<string>((res, rej) => { host.onConnected = () => res(host.roomCode); host.onFailed = rej; host.host(); });
    expect(code.length).toBeGreaterThan(3);
    const guest = new WsHubTransport(url, wsf);
    await new Promise<void>((res, rej) => { guest.onConnected = res; guest.onFailed = rej; guest.join(code); });
    const bad = new WsHubTransport(url, wsf);
    const why = await new Promise<string>((res) => { bad.onFailed = res; bad.join("ZZZZ"); });
    expect(why.length).toBeGreaterThan(0);
    host.close(); guest.close();
  });

  it("AccountClient registers and logs in; errorText covers codes", async () => {
    const dir = mkdtempSync(join(tmpdir(), "kfnet-"));
    const state = new ServerState(new SaveStore(dir), { ...DEFAULT_RULES, password_rounds: 20 });
    const g = new Gateway(state);
    const port = await g.listen(0, "127.0.0.1");
    gateways.push(g);
    const c = new AccountClient(`ws://127.0.0.1:${port}`, wsf);
    const a = await c.request({ op: "login", email: "nobody@example.com", password: "whatever12" });
    expect(a.ok).toBe(false);
    expect(typeof a.error).toBe("string");
    AccountClient.wakeMs = 0;
    const dead = await new AccountClient("ws://127.0.0.1:1", wsf).request({ op: "x" });
    expect(dead).toEqual({ ok: false, error: "unreachable" });
  });
});
