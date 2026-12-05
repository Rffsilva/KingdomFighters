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

describe.skipIf(!have)("the game's realm and vault codec on the Node server", () => {
  it("runs the Kingdom ops: give, build, work, map, and keeps them across a restart", async () => {
    const dir = mkdtempSync(join(tmpdir(), "kf-realm-"));
    const mk = () => {
      const st = new ServerState(new SaveStore(dir), { ...DEFAULT_RULES, password_rounds: 20 });
      installData(DATA, { ...CLASSES, ...GAME_CLASSES });
      installGameExternals((p) => {
        const f = join(REPO, p.replace(/^res:\/\//, ""));
        return existsSync(f) ? require("node:fs").readFileSync(f, "utf8") : null;
      });
      st.codec = createGameVaultCodec();
      st.realmEngine = new GameRealm(st.store, DATA, (id) => String(st.accounts.accounts.get(id)?.name ?? ""), () => st.now(),
        (c, id) => st.kingdoms.roleOf(c, id), (id) => st.vault(id), (id, ch) => st.grant(id, ch));
      return st;
    };
    let st = mk();
    const boot = st.ensureBootstrap();
    const reg = (await st.handle({ op: "register", invite: boot, email: "a@b.co", name: "Ann", password: "password1" })) as any;
    expect(reg.ok).toBe(true);
    const made = (await st.handle({ op: "create_kingdom", token: reg.token, name: "Home" })) as any;
    expect(made.ok).toBe(true);
    const code = made.kingdom?.code ?? made.code;
    const ask = (op: any) => st.handle({ token: reg.token, kingdom: code, ...op }) as Promise<any>;
    const got = await ask({ op: "realm_get" });
    expect(got.ok).toBe(true);
    expect(got.realm.treasury ?? 0).toBe(0);
    expect((await ask({ op: "realm_give", amount: 5 })).error).toBe("no_gold");
    st.grant(reg.account.id, (v: any) => { v.chest.gold = 100; });
    const gave = await ask({ op: "realm_give", amount: 40 });
    expect(gave.ok).toBe(true);
    expect(gave.realm.treasury).toBe(40);
    expect(st.vault(reg.account.id).chest.gold).toBe(60);
    const yards = Object.keys((await ask({ op: "realm_get" })).realm ?? {});
    expect(yards.length).toBeGreaterThan(3);
    expect((await ask({ op: "realm_renown", amount: 50 })).ok).toBe(true);
    expect((await ask({ op: "realm_map" })).map).toBeTruthy();
    expect((await ask({ op: "realm_build", building: "nonsense" })).error).toBe("cannot_build");
    expect((await ask({ op: "realm_work", yard: "nope" })).error).toBe("invalid");
    expect((await ask({ op: "realm_siege", threat: 9 })).error).toBe("locked");
    expect((await ask({ op: "realm_settle_attack", won: true })).error).toBe("no_attack");
    expect((await ask({ op: "realm_defend" })).error).toBe("no_raid");
    const renown = (await ask({ op: "realm_get" })).realm.renown;
    expect(renown).toBeGreaterThan(0);
    // a restart reads the saved Kingdom
    st = mk();
    const l = (await st.handle({ op: "login", email: "a@b.co", password: "password1" })) as any;
    const again = (await st.handle({ token: l.token, kingdom: code, op: "realm_get" })) as any;
    expect(again.realm.renown).toBe(renown);
    // the exact vault codec cleans a roster
    const v = (await st.handle({ op: "vault_get", token: l.token })) as any;
    expect(v.ok).toBe(true);
  });
});
