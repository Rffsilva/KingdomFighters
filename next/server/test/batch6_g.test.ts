// Batch 6, bundle G: a player who has just gone down is building the floor and may be silent for a while; one who is silent later is dropped.
import { describe, it, expect } from "vitest";
import { WorldHost, DESCENT_TIMEOUT_TICKS, DESCENT_START_GRACE_TICKS, DESCENT_START_TIMEOUT_TICKS } from "../src/rooms/worldHost.js";

const sheet = (name: string) => JSON.stringify({ name, level: 5, deep_open: 0 });

function party() {
  const sent: [string, string][] = [];
  const kicked: string[] = [];
  const host = new WorldHost({ send: (p, _c, t) => { sent.push([p, t]); }, kick: (p) => { kicked.push(p); } } as any);
  host.hall = { x: 460, y: 610, w: 300, h: 230 };
  for (const p of ["a", "b"]) { host.peerJoined(p); host.message(p, "ctl", "H|" + sheet(p)); }
  // both stand in the gate hall (px 460..760, 610..840)
  host.message("a", "inp", "P|0|50000|70000|0|0"); host.message("b", "inp", "P|0|52000|72000|0|0");
  host.message("a", "ctl", "S|0|1|1|0|0");
  return { host, sent, kicked };
}

describe("batch 6 G: the room's silence rule", () => {
  it("a player building the floor is not dropped after the usual few seconds", () => {
    const { host, kicked } = party();
    expect(host.isDelving(0) || host.isDelving(1)).toBe(true);
    for (let i = 0; i < DESCENT_TIMEOUT_TICKS + 120; i++) { host.tickRoom(); host.message("a", "inp", "P|0|50000|70000|0|0"); }
    expect(kicked).toEqual([]);
    expect(host.count()).toBe(2);
  });

  it("but one still silent when the grace is over is dropped, and one who keeps talking is not", () => {
    const { host, kicked } = party();
    for (let i = 0; i < DESCENT_START_GRACE_TICKS + DESCENT_TIMEOUT_TICKS + 10; i++) { host.tickRoom(); host.message("a", "inp", "P|0|50000|70000|0|0"); }
    expect(kicked).toEqual(["b"]);
    expect(host.count()).toBe(1);
    expect(DESCENT_START_TIMEOUT_TICKS).toBeGreaterThan(DESCENT_TIMEOUT_TICKS);
  });
});
