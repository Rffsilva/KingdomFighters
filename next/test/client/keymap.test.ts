import { describe, expect, it } from "vitest";
import { DEFAULT_KEYS, keyLabel, keyOverrides, mergeKeys, rebindKeys } from "../../src/client/keymap";
import { Input } from "../../src/client/input";
import { SETTINGS_KEY, SettingsStore } from "../../src/ui/views/settings";

const mem = (): Storage => { const m = new Map<string, string>(); return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v), removeItem: (k: string) => void m.delete(k), clear: () => m.clear(), key: () => null, length: 0 } as Storage; };

describe("key rebinding", () => {
  it("binds a free key", () => {
    const r = rebindKeys(DEFAULT_KEYS, "normal", "KeyZ");
    expect(r.keys.normal).toEqual(["KeyZ"]);
    expect(r.swapped).toBe("");
  });
  it("swaps with the action that had the key", () => {
    const r = rebindKeys(DEFAULT_KEYS, "normal", "KeyK"); // K was Unique
    expect(r.keys.normal).toEqual(["KeyK"]);
    expect(r.keys.unique).toEqual(["KeyJ"]);
    expect(r.swapped).toBe("unique");
  });
  it("saves only the differences, with the settings, and the legends follow", () => {
    const st = mem();
    const a = new SettingsStore(st);
    a.set("keys", keyOverrides(rebindKeys(DEFAULT_KEYS, "dodge", "ShiftLeft").keys));
    expect(JSON.parse(st.getItem(SETTINGS_KEY)!).keys).toEqual({ dodge: ["ShiftLeft"] });
    const b = new SettingsStore(st);
    const input = new Input({ addEventListener() {} } as any);
    input.device = "keyboard";
    input.setBindings(b.values.keys);
    expect(input.legend("dodge")).toBe("Shift");
    expect(input.legend("normal")).toBe("J");
    b.set("keys", {}); // Defaults
    input.setBindings(b.values.keys);
    expect(input.legend("dodge")).toBe("Space");
  });
  it("ignores garbage in a saved map", () => {
    expect(mergeKeys({ normal: 5, unique: [], dodge: ["KeyB"], nope: ["KeyX"] })).toEqual({ ...DEFAULT_KEYS, dodge: ["KeyB"] });
    expect(keyLabel("ArrowUp")).toBe("Up");
  });
});
