import { describe, expect, it, afterEach } from "vitest";
import { WebSocket } from "ws";
import { Gateway } from "../server/src/gateway";
import { WsHubTransport, type WsLike } from "../netcode/src/wsHubTransport";
import { HubTransportAdapter, PeerMeshAdapter } from "../src/net/adapters";
import { WorldLink } from "../src/game/world_link";

let gws: Gateway[] = [];
let timers: NodeJS.Timeout[] = [];
afterEach(async () => { timers.forEach(clearInterval); timers = []; await Promise.all(gws.map((g) => g.close())); gws = []; });
const wsf = (u: string) => new WebSocket(u) as unknown as WsLike;

describe("adapters under the ported WorldLink", () => {
  it("a guest WorldLink enters a room on the Node gateway and gets its id", async () => {
    const g = new Gateway(null);
    const port = await g.listen(0, "127.0.0.1");
    gws.push(g);
    timers.push(setInterval(() => g.tick(), 1000 / 60));
    const url = `ws://127.0.0.1:${port}`;
    const maker = new HubTransportAdapter(new WsHubTransport(url, wsf));
    const code = await new Promise<string>((res, rej) => { maker.connected.$connect(() => res(maker.room_code)); maker.failed.$connect(rej); maker.host(); });
    const hub = new HubTransportAdapter(new WsHubTransport(url, wsf));
    await new Promise<void>((res, rej) => { hub.connected.$connect(res); hub.failed.$connect(rej); hub.join(code); });
    // The link is made once the room is open, as the games do: its hello goes out at once.
    const sheet = { to_code: () => "{}" };
    const link: any = new WorldLink(hub, false, sheet, null);
    const mesh = PeerMeshAdapter.create(() => { throw new Error("no links in this test"); });
    link.use_mesh(mesh);
    for (let i = 0; i < 100 && link.my_id < 0; i++) await new Promise((r) => setTimeout(r, 20));
    expect(link.my_id).toBeGreaterThanOrEqual(0);
    link.close?.();
    maker.close();
  });
});
