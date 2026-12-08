// Batch 5, bundle C: the server and dead lines.
import { describe, it, expect, afterEach } from "vitest";
import { WebSocket } from "ws";
import { Gateway } from "../src/gateway.js";

let gateways: Gateway[] = [];
let sockets: WebSocket[] = [];
afterEach(async () => { sockets.forEach((s) => s.terminate()); await Promise.all(gateways.map((g) => g.close())); gateways = []; sockets = []; });

describe("batch 5 C: server", () => {
  it("a client that answers no ping is cut after one round, one that answers stays", async () => {
    const g = new Gateway(null);
    const port = await g.listen(0, "127.0.0.1");
    gateways.push(g);
    const url = `ws://127.0.0.1:${port}`;
    const dead = new WebSocket(url, { autoPong: false } as any), live = new WebSocket(url);
    sockets.push(dead, live);
    await Promise.all([dead, live].map((w) => new Promise<void>((r) => w.on("open", () => r()))));
    const closed = new Promise<void>((r) => dead.on("close", () => r()));
    expect(g.connections()).toBe(2);
    g.heartbeat();
    await new Promise((r) => setTimeout(r, 150)); // the pong of the live one comes back
    expect(g.connections()).toBe(2);
    g.heartbeat();
    await closed;
    await new Promise((r) => setTimeout(r, 50));
    expect(g.connections()).toBe(1);
    expect(live.readyState).toBe(WebSocket.OPEN);
  });
});
