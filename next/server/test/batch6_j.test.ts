// Batch 6, bundle J: a new member never takes the name of a member of that Kingdom (two plates reading "Ann" cannot be told apart).
import { describe, it, expect } from "vitest";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ServerState } from "../src/serverState.js";
import { SaveStore } from "../src/store.js";
import { DEFAULT_RULES } from "../src/rules.js";

const rules = { ...DEFAULT_RULES, password_rounds: 50 };

describe("batch 6 J: names in a Kingdom", () => {
  it("a guest from a friend link gets a free name when a member has it", async () => {
    const st = new ServerState(new SaveStore(mkdtempSync(join(tmpdir(), "kf-"))), rules);
    const ann: any = await st.handle({ op: "register", invite: st.ensureBootstrap(), email: "ann@example.com", name: "Ann", password: "secret-pass" });
    const home = ((await st.handle({ op: "create_kingdom", token: ann.token, name: "Home" })) as any).code;
    const link = ((await st.handle({ op: "friend_link", token: ann.token, kingdom: home })) as any).token;
    const guest = async (name: string, n: number) => (await st.handle({ op: "guest", invite: link, name, _from: `9.9.9.${n}` })) as any;
    expect((await guest("Ann", 1)).account.name).toBe("Ann 2");
    expect((await guest("ann", 2)).account.name).toBe("ann 3");
    expect((await guest("Gus", 3)).account.name).toBe("Gus");
    expect((await guest("Gus", 4)).account.name).toBe("Gus 2");
    const long = "x".repeat(rules.name_max);
    await guest(long, 5);
    const second = (await guest(long, 6)).account.name as string;
    expect(second.length).toBeLessThanOrEqual(rules.name_max);
    expect(second.endsWith(" 2")).toBe(true);
    const members: any = await st.handle({ op: "members", token: ann.token, kingdom: home });
    const names = members.members.map((m: any) => String(m.name).toLowerCase());
    expect(new Set(names).size).toBe(names.length);
  });
});
