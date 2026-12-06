import { describe, expect, it } from "vitest";
import { SettingsStore } from "../src/ui/views/settings";

describe("settings", () => {
  it("saves and reloads values, clamps sliders", () => {
    const mem: Record<string, string> = {};
    const st = { getItem: (k: string) => mem[k] ?? null, setItem: (k: string, v: string) => void (mem[k] = v) } as unknown as Storage;
    const a = new SettingsStore(st);
    let seen = 0; a.onChange = () => seen++;
    a.set("music", 5 as any); a.set("bigText", true);
    expect(a.values.music).toBe(1); expect(seen).toBe(2);
    const b = new SettingsStore(st);
    expect(b.values.bigText).toBe(true);
  });
});
