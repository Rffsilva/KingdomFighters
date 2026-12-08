// A key tapped and released between two frames must still count as one press (found by Project Hal: on a busy machine
// Escape opened no pause menu, because the poll only compared held keys).
import { describe, expect, it, vi } from "vitest";
import { Input } from "../../src/client/input";

function harness() {
  const on: Record<string, (e: any) => void> = {};
  const target = { addEventListener: (name: string, fn: (e: any) => void) => { on[name] = fn; } } as unknown as Window;
  vi.stubGlobal("navigator", { getGamepads: () => [] });
  const input = new Input(target);
  const key = (name: "keydown" | "keyup", code: string) => on[name]({ code, repeat: false, preventDefault() {} });
  return { input, key };
}

describe("a quick tap", () => {
  it("counts once when the key goes down and up before the next frame", () => {
    const { input, key } = harness();
    input.poll();
    key("keydown", "Escape"); key("keyup", "Escape");
    expect(input.poll().pressed.menu).toBe(true);
    expect(input.poll().pressed.menu).toBe(false);
  });
  it("counts once when the key is still held at the next frame", () => {
    const { input, key } = harness();
    input.poll();
    key("keydown", "KeyJ");
    expect(input.poll().pressed.normal).toBe(true);
    expect(input.poll().pressed.normal).toBe(false);
    key("keyup", "KeyJ");
    expect(input.poll().pressed.normal).toBe(false);
  });
  it("is not kept while a menu holds the input", () => {
    const { input, key } = harness();
    input.enabled = false;
    key("keydown", "Escape"); key("keyup", "Escape");
    input.poll();
    input.enabled = true;
    expect(input.poll().pressed.menu).toBe(false);
  });
});
