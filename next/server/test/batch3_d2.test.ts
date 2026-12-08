// Batch 3, bundle D round 2: names with control characters, and a saved file that is cut off is kept, not written over unseen.
import { describe, it, expect } from "vitest";
import { mkdtempSync, writeFileSync, readdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ServerState } from "../src/serverState.js";
import { SaveStore } from "../src/store.js";
import { DEFAULT_RULES } from "../src/rules.js";

const rules = { ...DEFAULT_RULES, password_rounds: 20 };

describe("batch 3 D round 2: server", () => {
  it("a Kingdom or player name loses line breaks, tabs and direction marks", async () => {
    const st = new ServerState(new SaveStore(mkdtempSync(join(tmpdir(), "kf-"))), rules);
    const boot = st.ensureBootstrap();
    const r: any = await st.handle({ op: "register", invite: boot, email: "a@b.co", name: "An\r\n\tn‮X", password: "secret-pass" });
    expect(r.account.name).toBe("An n X");
    const k: any = await st.handle({ op: "create_kingdom", token: r.token, name: "  Home Land " });
    const list: any = await st.handle({ op: "kingdoms", token: r.token });
    expect(k.ok).toBe(true);
    expect(list.kingdoms[0].name).toBe("Home Land");
    expect(((await st.handle({ op: "create_kingdom", token: r.token, name: "\n\t‮" })) as any).error).toBe("invalid_name");
  });

  it("a saved file that is cut off is read as empty but a copy of it is kept", () => {
    const dir = mkdtempSync(join(tmpdir(), "kf-"));
    writeFileSync(join(dir, "accounts.json"), '{"accounts":[{"id":1,"na');
    const store = new SaveStore(dir);
    expect(store.read("accounts")).toEqual({});
    expect(store.read("accounts")).toEqual({});
    const kept = readdirSync(dir).filter((f) => f.startsWith("accounts.json.unreadable-"));
    expect(kept).toHaveLength(1);
  });
});
