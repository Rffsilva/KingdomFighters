import { describe, expect, it } from "vitest";
import { KingdomBook } from "../src/kingdomBook.js";
import { DEFAULT_RULES } from "../src/rules.js";

describe("batch 4 E: a removed member and the friend link", () => {
  const make = () => {
    const b = new KingdomBook({ ...DEFAULT_RULES });
    const code = (b.create(1, "Hold") as any).code as string;
    b.members(code);
    const link = (b.friendLink(code, 1) as any).token as string;
    expect(b.redeem(link, 2).ok).toBe(true);
    return { b, code, link };
  };
  it("refuses a kicked member at the friend link, takes them back with an admin's invite", () => {
    const { b, code, link } = make();
    expect(b.kick(code, 1, 2).ok).toBe(true);
    expect(b.redeem(link, 2)).toMatchObject({ ok: false, error: "removed" });
    expect(b.roleOf(code, 2)).toBe("");
    const inv = (b.makeInvite(code, 1) as any).token as string;
    expect(b.redeem(inv, 2).ok).toBe(true);
    expect(b.roleOf(code, 2)).toBe("player");
    // off the list: the link works again if they are removed no more
    b.leave(code, 2);
    expect(b.redeem(link, 2).ok).toBe(true);
  });
  it("keeps the list through a save and reads an old file without it", () => {
    const { b, code, link } = make();
    b.kick(code, 1, 2);
    const again = new KingdomBook({ ...DEFAULT_RULES });
    again.loadDict(JSON.parse(JSON.stringify(b.toDict())));
    expect(again.redeem(link, 2)).toMatchObject({ ok: false, error: "removed" });
    const old: any = JSON.parse(JSON.stringify(b.toDict()));
    for (const k of old.kingdoms) delete k.removed;
    const fresh = new KingdomBook({ ...DEFAULT_RULES });
    fresh.loadDict(old);
    expect(fresh.redeem(link, 2).ok).toBe(true);
  });
});
