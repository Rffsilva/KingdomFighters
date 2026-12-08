import { afterEach, describe, expect, it } from "vitest";
import { GameAudio, MUSIC_KEEP, musicLevel, trimTracks, wakeOnPress } from "../../src/client/audio";

/** A window that only keeps listeners, and an AudioContext that only keeps the state and the gain schedule. */
class Param { value = 1; events: [string, number, number][] = [];
  cancelScheduledValues() { this.events = []; } setValueAtTime(v: number, t: number) { this.events.push(["set", v, t]); this.value = v; } linearRampToValueAtTime(v: number, t: number) { this.events.push(["ramp", v, t]); } }
class Node { gain = new Param(); connect(n: any) { return n; } }
let resumes = 0;
class FakeCtx { state = "suspended"; currentTime = 0; destination = new Node(); createGain() { return new Node(); } createBuffer() { return {}; }
  resume() { resumes++; return Promise.resolve(); } suspend() { return Promise.resolve(); } close() { return Promise.resolve(); } }
class FakeWindow { listeners = new Map<string, { fn: () => void; capture: boolean }[]>(); AudioContext = FakeCtx;
  addEventListener(k: string, fn: () => void, o?: any) { const l = this.listeners.get(k) ?? []; l.push({ fn, capture: !!o?.capture }); this.listeners.set(k, l); }
  removeEventListener(k: string, fn: () => void) { this.listeners.set(k, (this.listeners.get(k) ?? []).filter((x) => x.fn !== fn)); }
  fire(k: string) { for (const l of [...(this.listeners.get(k) ?? [])]) l.fn(); } }

afterEach(() => { delete (globalThis as any).window; resumes = 0; });
const install = () => { const w = new FakeWindow(); (globalThis as any).window = w; return w; };

describe("batch 5 C: sound", () => {
  it("every kind of press wakes the sound, and a press after it fell asleep again wakes it once more (iPhone)", () => {
    const w = install();
    const a = new GameAudio();
    let first = 0;
    wakeOnPress(a, () => first++);
    w.fire("touchend");
    expect(resumes).toBe(1);
    expect(first).toBe(1);
    (a as any).ctx.state = "interrupted"; // a call took the sound away
    w.fire("click");
    expect(resumes).toBe(2);
    expect(first).toBe(1);
    for (const k of ["keydown", "pointerdown", "pointerup", "touchend", "click"]) expect(w.listeners.get(k)?.length).toBe(1);
  });
  it("a closed sound is not woken by a late press", () => {
    const w = install();
    const a = new GameAudio();
    wakeOnPress(a);
    a.close();
    w.fire("click");
    expect(resumes).toBe(0);
  });
  it("a second duck inside the first comes back to the resting music level, not to the ducked one", () => {
    install();
    const a = new GameAudio();
    a.unlock();
    const bus = (a as any).musicBus.gain as Param;
    a.duckMusic(1);
    bus.value = 0.01; // the first duck is under way: the gain reads low
    a.duckMusic(1);
    const back = bus.events.filter((e) => e[0] === "ramp").pop()!;
    expect(back[1]).toBeCloseTo(musicLevel(a.volumes.music));
  });
  it("only a few decoded tracks stay in memory, never the one playing", () => {
    const cache = new Map<string, number>();
    for (let i = 0; i < 20; i++) { trimTracks(cache, `t${i}`, i, "t0"); trimTracks(cache, `t${i}_fight`, i, "t0"); }
    expect(cache.size).toBeLessThanOrEqual(MUSIC_KEEP + 1);
    expect(cache.has("t0")).toBe(true);
    expect(cache.has("t19")).toBe(true);
  });
});

describe("batch 5 C: a browser with no sound", () => {
  it("a press does not throw when there is no AudioContext, or it cannot be made", () => {
    const w = install(); (w as any).AudioContext = undefined;
    const a = new GameAudio();
    wakeOnPress(a);
    expect(() => w.fire("keydown")).not.toThrow();
    (w as any).AudioContext = class { constructor() { throw new Error("too many contexts"); } };
    expect(() => w.fire("click")).not.toThrow();
    expect(a.running).toBe(false);
  });
});

import { newSheet } from "../../src/client/local_save";
import { AccountChest } from "../../src/sim/account_chest";
import { bankKills, settle } from "../../src/online/results";
import { haveData, setup } from "../game/setup";

(haveData ? describe : describe.skip)("batch 5 C: an Online dungeon keeps the XP of the kills", () => {
  if (haveData) setup();
  const game = (xp: number, opened = false): any => ({ runner: { finished: false, failed: true, chest_opened: [opened], xp_of: () => xp } });
  const save = () => ({ sheet: newSheet("barbarian", 5), chest: new AccountChest() });
  it("a fall pays the kills once and says so", () => {
    const s = save(), banked = { xp: 0 };
    const before = Number(s.sheet.xp);
    const out = settle("dungeon", game(40), 0, s, 2, null, banked)!;
    expect(out.won).toBe(false);
    expect(out.lines[0]).toMatch(/\+40 XP.*kept/);
    expect(Number(s.sheet.xp) - before).toBe(40);
    // asked again (leaving after the fall, a tab hidden): nothing more is paid
    expect(bankKills(game(40), s, 0, banked)).toEqual({ xp: 0, levels: 0 });
    expect(Number(s.sheet.xp) - before).toBe(40);
  });
  it("kills banked on the way are not paid again by the chest, and a fall with no kills says nothing was lost", () => {
    const s = save();
    expect(settle("dungeon", game(0), 0, s, 2, null, { xp: 0 })!.lines).toEqual(["Nothing was lost but the run."]);
    const banked = { xp: 0 };
    expect(bankKills(game(25), s, 0, banked).xp).toBe(25);
    expect(banked.xp).toBe(25);
    expect(bankKills(game(30), s, 0, banked).xp).toBe(5); // only the new kills
    expect(bankKills(game(99, true), s, 0, banked).xp).toBe(0); // the chest is open: it paid them
  });
});
