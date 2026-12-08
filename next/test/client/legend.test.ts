import { describe, expect, it } from "vitest";
import { glyph, isPlaystationId, notePad, padGlyph, PAD_NAME } from "../../src/client/legend";
import { Input, sayButtons } from "../../src/client/input";
import { slotLegends } from "../../src/client/shell";

describe("pad glyphs", () => {
  it("detects PlayStation pads by their id", () => {
    expect(isPlaystationId("054c-09cc-Wireless Controller")).toBe(true);
    expect(isPlaystationId("Sony Interactive Entertainment DualSense")).toBe(true);
    expect(isPlaystationId("Xbox 360 Controller (STANDARD GAMEPAD Vendor: 045e Product: 028e)")).toBe(false);
  });
  it("maps Xbox names to PlayStation names", () => {
    const want = { A: "Cross", B: "Circle", X: "Square", Y: "Triangle", LB: "L1", RB: "R1", LT: "L2", RT: "R2" };
    for (const [x, p] of Object.entries(want)) { expect(padGlyph(x, true)).toBe(p); expect(padGlyph(x, false)).toBe(x); }
  });
  it("the HUD slots and hints follow the pad in use", () => {
    const input = new Input({ addEventListener() {} } as any);
    input.device = "gamepad";
    notePad("Xbox pad");
    expect(input.legend("normal")).toBe("X");
    expect(input.legend("special_3")).toBe("LT");
    notePad("054c-0ce6-DualSense Wireless Controller");
    expect(input.legend("normal")).toBe("Square");
    expect(input.legend("super")).toBe("R2");
    const slots = slotLegends({ combo: { key: "J" }, dodge: { key: "Space" }, s1: { key: "Q" } }, input);
    expect([slots.combo.key, slots.dodge.key, slots.s1.key]).toEqual(["Square", "Circle", "L1"]);
    expect(sayButtons("Press interact: Armory", "gamepad", input.legend("interact"))).toBe("Press Cross: Armory");
    expect(glyph("Start")).toBe("Options");
    expect(Object.keys(PAD_NAME)).toContain("interact");
    notePad("Xbox pad");
    input.device = "keyboard";
    expect(input.legend("normal")).toBe("J");
    expect(input.legend("move")).toBe("WASD");
  });
});
