import { describe, it, expect } from "vitest";
import { mkdtempSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { ServerState } from "../src/serverState.js";
import { SaveStore } from "../src/store.js";
import { DEFAULT_RULES } from "../src/rules.js";
import { installData } from "../../src/gd/data";
import { CLASSES } from "../../src/sim/_registry";
import { GAME_CLASSES } from "../../src/game/_registry";
import { installGameExternals } from "../../src/game/externals";
import { createGameVaultCodec } from "../../src/game/vaultCodec";
import { GameRealm } from "../src/game/gameRealm.js";

const DATA = resolve(__dirname, "../../data");
const REPO = resolve(__dirname, "../../..");
const have = existsSync(join(DATA, "data/sim_config.tres.json"));

describe.skipIf(!have)("batch 4 D: the realm ops never take NaN", () => {
  it("a gift or Renown that is not a number is refused and leaves the treasury and the vault whole", async () => {
    const dir = mkdtempSync(join(tmpdir(), "kf-b4d-"));
    const st = new ServerState(new SaveStore(dir), { ...DEFAULT_RULES, password_rounds: 20 });
    installData(DATA, { ...CLASSES, ...GAME_CLASSES });
    installGameExternals((p) => {
      const f = join(REPO, p.replace(/^res:\/\//, ""));
      return existsSync(f) ? require("node:fs").readFileSync(f, "utf8") : null;
    });
    st.codec = createGameVaultCodec();
    st.realmEngine = new GameRealm(st.store, DATA, (id) => String(st.accounts.accounts.get(id)?.name ?? ""), () => st.now(),
      (c, id) => st.kingdoms.roleOf(c, id), (id) => st.vault(id), (id, ch) => st.grant(id, ch));
    const reg = (await st.handle({ op: "register", invite: st.ensureBootstrap(), email: "a@b.co", name: "Ann", password: "password1" })) as any;
    const made = (await st.handle({ op: "create_kingdom", token: reg.token, name: "Home" })) as any;
    const code = made.kingdom?.code ?? made.code;
    const ask = (op: any) => st.handle({ token: reg.token, kingdom: code, ...op }) as Promise<any>;
    st.grant(reg.account.id, (v: any) => { v.chest.gold = 100; });
    for (const amount of ["abc", {}, [], "NaN"]) expect((await ask({ op: "realm_give", amount })).error).toBe("invalid");
    expect(st.vault(reg.account.id).chest.gold).toBe(100);
    expect((await ask({ op: "realm_give", amount: 10 })).realm.treasury).toBe(10);
    const before = (await ask({ op: "realm_get" })).realm.renown;
    expect((await ask({ op: "realm_renown", amount: "abc" })).error).toBe("invalid");
    expect((await ask({ op: "realm_get" })).realm.renown).toBe(before);
  });
});
