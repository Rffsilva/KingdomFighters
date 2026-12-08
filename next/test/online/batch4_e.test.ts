import { describe, expect, it } from "vitest";
import { switchAccount, OWNER_KEY, awayKey } from "../../src/online/vault_sync";
import { SAVE_KEY } from "../../src/client/roster";

const mem = (): Record<string, string> => {
  const m: Record<string, string> = {};
  (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } };
  return m;
};

describe("batch 4 E: another account on the same browser", () => {
  it("puts the first account's roster away and brings it back", () => {
    const m = mem();
    m[SAVE_KEY] = "A-roster";
    expect(switchAccount("1")).toBe(false); // never synced: a first meeting keeps the roster
    expect(m[SAVE_KEY]).toBe("A-roster");
    expect(switchAccount("2")).toBe(true);
    expect(m[SAVE_KEY]).toBeUndefined();
    expect(m[awayKey("1")]).toBe("A-roster");
    m[SAVE_KEY] = "B-roster";
    expect(switchAccount("1")).toBe(true);
    expect(m[SAVE_KEY]).toBe("A-roster");
    expect(m[awayKey("2")]).toBe("B-roster");
    expect(m[OWNER_KEY]).toBe("1");
    expect(switchAccount("1")).toBe(false);
  });
});
