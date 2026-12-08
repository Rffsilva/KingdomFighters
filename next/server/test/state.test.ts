import { describe, it, expect, beforeEach } from "vitest";
import { mkdtempSync, cpSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ServerState } from "../src/serverState.js";
import { SaveStore } from "../src/store.js";
import { DEFAULT_RULES } from "../src/rules.js";
import * as Pw from "../src/passwords.js";

const rules = { ...DEFAULT_RULES, password_rounds: 50 };
const fresh = () => new ServerState(new SaveStore(mkdtempSync(join(tmpdir(), "kf-"))), rules);

async function owner(st: ServerState) {
  const boot = st.ensureBootstrap();
  return (await st.handle({ op: "register", invite: boot, email: "Ann@Example.com", name: "Ann", password: "secret-pass" })) as any;
}

describe("passwords", () => {
  it("checks a record and refuses a wrong secret", () => {
    const r = Pw.make("hello world", 20);
    expect(Pw.check("hello world", r)).toBe(true);
    expect(Pw.check("hello World", r)).toBe(false);
    expect(Pw.check("x", undefined)).toBe(false);
  });
  it("reads the accounts the Godot server saved (same salted HMAC chain)", async () => {
    const dir = mkdtempSync(join(tmpdir(), "kf-"));
    cpSync(join(__dirname, "fixtures/godot_data"), dir, { recursive: true });
    const st = new ServerState(new SaveStore(dir), rules);
    const ok = (await st.handle({ op: "login", email: " ANN@example.com", password: "secret-pass" })) as any;
    expect(ok.ok).toBe(true);
    expect(ok.account).toMatchObject({ id: 1, name: "Ann", owner: true });
    expect(((await st.handle({ op: "login", email: "ann@example.com", password: "secret-pas2" })) as any).error).toBe("bad_login");
    // the session the Godot server opened still works
    const token = [...st.accounts.sessions.keys()][0];
    expect(((await st.handle({ op: "resume", token })) as any).ok).toBe(true);
  });
});

describe("accounts", () => {
  let st: ServerState;
  beforeEach(() => {
    st = fresh();
  });

  it("makes the first account from the bootstrap link, once", async () => {
    const a = await owner(st);
    expect(a.ok).toBe(true);
    expect(a.account.owner).toBe(true);
    expect(a.recovery_key).toMatch(/^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$/);
    expect(st.ensureBootstrap()).toBe("");
    const again = (await st.handle({ op: "register", invite: "nope", email: "b@b.com", name: "B", password: "password1" })) as any;
    expect(again.error).toBe("not_invited");
  });

  it("validates email, name, password and duplicates", async () => {
    const boot = st.ensureBootstrap();
    const reg = (o: any) => st.handle({ op: "register", invite: boot, email: "a@b.co", name: "N", password: "password1", ...o }) as Promise<any>;
    expect((await reg({ email: "nope" })).error).toBe("bad_email");
    expect((await reg({ name: "  " })).error).toBe("invalid_name");
    expect((await reg({ password: "short" })).error).toBe("weak_password");
    expect((await reg({})).ok).toBe(true);
  });

  it("locks an email after too many wrong passwords", async () => {
    await owner(st);
    for (let i = 0; i < DEFAULT_RULES.login_tries; i++) await st.handle({ op: "login", email: "ann@example.com", password: "bad-password" });
    const r = (await st.handle({ op: "login", email: "ann@example.com", password: "secret-pass" })) as any;
    expect(r.error).toBe("locked");
  });

  it("recovers with the key and spends it", async () => {
    const a = await owner(st);
    const r = (await st.handle({ op: "recover", email: "ann@example.com", key: a.recovery_key.toLowerCase(), password: "new-password" })) as any;
    expect(r.ok).toBe(true);
    expect(r.recovery_key).not.toBe(a.recovery_key);
    expect(((await st.handle({ op: "login", email: "ann@example.com", password: "new-password" })) as any).ok).toBe(true);
    expect(((await st.handle({ op: "recover", email: "ann@example.com", key: a.recovery_key, password: "other-pass1" })) as any).error).toBe("bad_recovery");
    // the old sign-in ended
    expect(((await st.handle({ op: "resume", token: a.token })) as any).error).toBe("bad_token");
  });

  it("saves and reloads accounts and Kingdoms", async () => {
    const a = await owner(st);
    await st.handle({ op: "create_kingdom", token: a.token, name: "Old Realm" });
    const again = new ServerState(st.store, rules);
    const k = (await again.handle({ op: "kingdoms", token: a.token })) as any;
    expect(k.kingdoms).toHaveLength(1);
    expect(k.kingdoms[0]).toMatchObject({ name: "Old Realm", role: "admin", owner: true, members: 1 });
  });
});

describe("Kingdoms and invites", () => {
  it("invites, joins, kicks, roles, leaving, deleting", async () => {
    const st = fresh();
    const a: any = await owner(st);
    const k: any = await st.handle({ op: "create_kingdom", token: a.token, name: "Realm" });
    const inv: any = await st.handle({ op: "make_invite", token: a.token, kingdom: k.code });
    expect(inv.token).toMatch(/^[A-Z2-9]{8}$/);
    // a Kingdom invite also makes an account that joins it
    const b: any = await st.handle({ op: "register", invite: inv.token.slice(0, 4) + "-" + inv.token.slice(4).toLowerCase(), email: "bob@x.io", name: "Bob", password: "password1" });
    expect(b.ok).toBe(true);
    expect(b.kingdom).toBe(k.code);
    expect(((await st.handle({ op: "join", token: b.token, invite: inv.token })) as any).error).toBe("bad_invite"); // used up
    const members: any = await st.handle({ op: "members", token: a.token, kingdom: k.code });
    expect(members.members.map((m: any) => [m.name, m.role])).toEqual([["Ann", "admin"], ["Bob", "player"]]);
    expect(((await st.handle({ op: "kick", token: b.token, kingdom: k.code, account: 1 })) as any).error).toBe("forbidden");
    expect(((await st.handle({ op: "set_role", token: a.token, kingdom: k.code, account: 2, role: "admin" })) as any).ok).toBe(true);
    const events: [string, number][] = [];
    st.on("membership_ended", (c: string, id: number) => events.push([c, id]));
    expect(((await st.handle({ op: "leave", token: b.token, kingdom: k.code })) as any).ok).toBe(true);
    expect(events).toEqual([[k.code, 2]]);
    expect(((await st.handle({ op: "delete_kingdom", token: b.token, kingdom: k.code })) as any).error).toBe("forbidden");
    expect(((await st.handle({ op: "delete_kingdom", token: a.token, kingdom: k.code })) as any).ok).toBe(true);
  });

  it("only the server owner makes access invites", async () => {
    const st = fresh();
    const a: any = await owner(st);
    const acc: any = await st.handle({ op: "make_access", token: a.token });
    const b: any = await st.handle({ op: "register", invite: acc.token, email: "bob@x.io", name: "Bob", password: "password1" });
    expect(b.ok).toBe(true);
    expect(((await st.handle({ op: "make_access", token: b.token })) as any).error).toBe("forbidden");
    expect(((await st.handle({ op: "invite_info", invite: acc.token })) as any).valid).toBe(false);
  });
});

describe("cloud save", () => {
  it("keeps the vault by revision and refuses a stale one", async () => {
    const st = fresh();
    const a: any = await owner(st);
    const empty: any = await st.handle({ op: "vault_get", token: a.token });
    expect(empty.rev).toBe(0);
    expect(empty.roster.slots).toHaveLength(5);
    const roster = { slots: [{ name: " Hero ", level: 99, stats: [1, 2, 3] }, { name: "" }, null, null, null, null, null] };
    const put: any = await st.handle({ op: "vault_put", token: a.token, rev: 0, roster, chest: { gold: 77, trades: { cook: 5, junk: 9 } }, settings: { auto_flags: 99, evil: 1 } });
    expect(put).toMatchObject({ ok: true, rev: 1 });
    const got: any = await st.handle({ op: "vault_get", token: a.token });
    expect(got.roster.slots[0]).toMatchObject({ name: "Hero", level: 30 });
    expect(got.roster.slots[1]).toBeNull();
    expect(got.roster.slots).toHaveLength(5);
    expect(got.chest).toMatchObject({ gold: 77, trades: { cook: 5 } });
    expect(got.settings).toEqual({ auto_flags: 15 });
    const stale: any = await st.handle({ op: "vault_put", token: a.token, rev: 0, roster, chest: {} });
    expect(stale).toMatchObject({ ok: false, error: "stale", rev: 1 });
    expect(st.store.read(`vault_1_before`).rev).toBe(0);
    // the settings' progress only grows
    await st.handle({ op: "vault_put", token: a.token, rev: 1, settings: { progress: { lessons: ["b", "a"] } } });
    await st.handle({ op: "vault_put", token: a.token, rev: 2, settings: { progress: { lessons: ["c"] } } });
    expect(((await st.handle({ op: "vault_get", token: a.token })) as any).settings.progress.lessons).toEqual(["a", "b", "c"]);
  });

  it("keeps a solo run in progress", async () => {
    const st = fresh();
    const a: any = await owner(st);
    expect(((await st.handle({ op: "run_put", token: a.token, kind: "dungeon", text: "game text" })) as any).ok).toBe(true);
    expect(((await st.handle({ op: "run_get", token: a.token })) as any).runs).toEqual({ dungeon: "game text", survivor: "" });
    expect(((await st.handle({ op: "run_put", token: a.token, kind: "bogus", text: "x" })) as any).error).toBe("invalid_run");
    await st.handle({ op: "run_put", token: a.token, kind: "dungeon", text: "" });
    expect(((await st.handle({ op: "run_get", token: a.token })) as any).runs.dungeon).toBe("");
  });

  it("moves a piece between the Armory and the Kingdom bank only if it is really there", async () => {
    const st = fresh();
    const a: any = await owner(st);
    const k: any = await st.handle({ op: "create_kingdom", token: a.token, name: "Realm" });
    const piece = { id: "helm", tier: 2, attrs: { a: 1, b: 2 } };
    await st.handle({ op: "vault_put", token: a.token, rev: 0, chest: { pieces: [piece] } });
    const put: any = await st.handle({ op: "bank_put", token: a.token, kingdom: k.code, piece: { tier: 2, attrs: { b: 2, a: 1 }, id: "helm" } });
    expect(put.pieces).toHaveLength(1);
    expect(((await st.handle({ op: "bank_put", token: a.token, kingdom: k.code, piece })) as any).error).toBe("not_found");
    expect(((await st.handle({ op: "vault_get", token: a.token })) as any).chest.pieces).toEqual([]);
    const take: any = await st.handle({ op: "bank_take", token: a.token, kingdom: k.code, piece });
    expect(take.pieces).toEqual([]);
    expect(((await st.handle({ op: "vault_get", token: a.token })) as any).chest.pieces).toEqual([piece]);
    // a deleted Kingdom's bank goes to its owner
    await st.handle({ op: "bank_put", token: a.token, kingdom: k.code, piece });
    await st.handle({ op: "delete_kingdom", token: a.token, kingdom: k.code });
    expect(((await st.handle({ op: "vault_get", token: a.token })) as any).chest.pieces).toEqual([piece]);
  });

  it("answers realm ops as unavailable until the Kingdom rules are wired, and unknown ops as unknown", async () => {
    const st = fresh();
    const a: any = await owner(st);
    const k: any = await st.handle({ op: "create_kingdom", token: a.token, name: "Realm" });
    expect(((await st.handle({ op: "realm_get", token: a.token, kingdom: k.code })) as any).error).toBe("unavailable");
    expect(((await st.handle({ op: "realm_get", token: a.token, kingdom: "ZZZZZ" })) as any).error).toBe("forbidden");
    expect(((await st.handle({ op: "nonsense", token: a.token })) as any).error).toBe("unknown_op");
    expect(((await st.handle({ op: "kingdoms", token: "bad" })) as any).error).toBe("bad_token");
  });

  it("takes feedback, bounded, owner reads it", async () => {
    const st = fresh();
    const a: any = await owner(st);
    expect(((await st.handle({ op: "send_feedback", token: a.token, text: "  " })) as any).error).toBe("empty");
    expect(((await st.handle({ op: "send_feedback", token: a.token, text: "great", where: "tutorial" })) as any).ok).toBe(true);
    expect(((await st.handle({ op: "feedback_list", token: a.token })) as any).notes[0]).toMatchObject({ name: "Ann", text: "great", where: "tutorial" });
  });
});

describe("friend links and guests", () => {
  let st: ServerState;
  let ann: any;
  let home: string;
  beforeEach(async () => {
    st = fresh();
    ann = await owner(st);
    home = ((await st.handle({ op: "create_kingdom", token: ann.token, name: "Home" })) as any).code;
  });
  const link = async (token: string) => (await st.handle({ op: "friend_link", token, kingdom: home })) as any;

  it("gives a Kingdom one standing link that any member gets and that is not used up", async () => {
    const a = await link(ann.token);
    expect(a.ok).toBe(true);
    expect(a.token).toMatch(/^[A-Z2-9]{8}$/);
    expect((await link(ann.token)).token).toBe(a.token);
    const info: any = await st.handle({ op: "invite_info", invite: a.token });
    expect(info).toMatchObject({ valid: true, type: "kingdom", kingdom: home, kingdom_name: "Home", by_name: "Ann" });
    const bob: any = await st.handle({ op: "guest", invite: a.token, name: "Bob", _from: "1.1.1.1" });
    const cat: any = await st.handle({ op: "guest", invite: a.token, name: "Cat", _from: "1.1.1.2" });
    expect(bob).toMatchObject({ ok: true, kingdom: home, kingdom_name: "Home" });
    expect(bob.account).toMatchObject({ name: "Bob", guest: true, owner: false });
    expect(cat.ok).toBe(true);
    expect(st.kingdoms.roleOf(home, bob.account.id)).toBe("player");
    // a member who is not an admin shares the same link; a stranger gets none
    expect((await link(bob.token)).token).toBe(a.token);
    expect((await st.handle({ op: "friend_link", token: bob.token, kingdom: "NOPE1" }) as any).error).toBe("forbidden");
    // joining again with the link is fine and changes nothing
    expect(((await st.handle({ op: "join", token: bob.token, invite: a.token })) as any)).toMatchObject({ ok: true, kingdom: home });
    expect(st.kingdoms.kingdoms.get(home)!.members.size).toBe(3);
  });

  it("renews the link's days when shown, makes a new one after an admin ends it, and survives a restart", async () => {
    let now = 1_000_000;
    st.kingdoms.clock = () => now;
    const a = await link(ann.token);
    now += 20 * 86400;
    const b = await link(ann.token);
    expect(b.token).toBe(a.token);
    expect(b.expires).toBe(now + rules.friend_link_days * 86400);
    const back = new ServerState(st.store, rules);
    expect(back.kingdoms.invites.get(a.token)?.link).toBe(true);
    expect(((await st.handle({ op: "revoke_invite", token: ann.token, invite: a.token })) as any).ok).toBe(true);
    expect(((await st.handle({ op: "invite_info", invite: a.token })) as any).valid).toBe(false);
    expect((await link(ann.token)).token).not.toBe(a.token);
    now += 40 * 86400;
    expect(((await st.handle({ op: "guest", invite: (await link(ann.token)).token, name: "Late" })) as any).ok).toBe(true);
  });

  it("refuses a guest without a Kingdom link, a name or room, and past the day's limit for an address", async () => {
    const a = await link(ann.token);
    expect(((await st.handle({ op: "guest", invite: "nope", name: "X" })) as any).error).toBe("not_invited");
    const access: any = await st.handle({ op: "make_access", token: ann.token });
    expect(((await st.handle({ op: "guest", invite: access.token, name: "X" })) as any).error).toBe("not_invited");
    expect(((await st.handle({ op: "guest", invite: a.token, name: "  " })) as any).error).toBe("invalid_name");
    for (let i = 0; i < rules.guests_per_address; i++) expect(((await st.handle({ op: "guest", invite: a.token, name: "G" + i, _from: "9.9.9.9" })) as any).ok).toBe(true);
    expect(((await st.handle({ op: "guest", invite: a.token, name: "More", _from: "9.9.9.9" })) as any).error).toBe("limit");
    const small = new ServerState(new SaveStore(mkdtempSync(join(tmpdir(), "kf-"))), { ...rules, max_members: 1 });
    const o = await owner(small);
    const k = ((await small.handle({ op: "create_kingdom", token: o.token, name: "Tiny" })) as any).code;
    const l: any = await small.handle({ op: "friend_link", token: o.token, kingdom: k });
    expect(((await small.handle({ op: "guest", invite: l.token, name: "X" })) as any).error).toBe("full");
  });

  it("lets a guest keep the account with an email and a password", async () => {
    const a = await link(ann.token);
    const bob: any = await st.handle({ op: "guest", invite: a.token, name: "Bob" });
    expect(((await st.handle({ op: "login", email: "", password: "" })) as any).error).toBe("bad_login");
    expect(((await st.handle({ op: "change_password", token: bob.token, old: "", new: "password9" })) as any).error).toBe("bad_login");
    const claim = (o: any) => st.handle({ op: "claim", token: bob.token, email: "bob@x.io", password: "password1", ...o }) as Promise<any>;
    expect((await claim({ email: "nope" })).error).toBe("bad_email");
    expect((await claim({ email: "ann@example.com" })).error).toBe("email_taken");
    expect((await claim({ password: "short" })).error).toBe("weak_password");
    const kept = await claim({});
    expect(kept.ok).toBe(true);
    expect(kept.account.guest).toBe(false);
    expect(kept.recovery_key).toMatch(/^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$/);
    expect((await claim({})).error).toBe("invalid");
    // the sign-in the browser holds stays good, and the email signs in elsewhere, also after a restart
    expect(((await st.handle({ op: "resume", token: bob.token })) as any).ok).toBe(true);
    const back = new ServerState(st.store, rules);
    expect(((await back.handle({ op: "login", email: "bob@x.io", password: "password1" })) as any).account.name).toBe("Bob");
    expect(((await st.handle({ op: "claim", token: ann.token, email: "z@z.io", password: "password1" })) as any).error).toBe("invalid");
  });

  it("removes guests nobody can reach any more, and keeps the rest", async () => {
    let now = 1_000_000;
    st.setClock(() => now);
    const a = await link(ann.token);
    const gone: any = await st.handle({ op: "guest", invite: a.token, name: "Gone" });
    const stays: any = await st.handle({ op: "guest", invite: a.token, name: "Stays" });
    const kept: any = await st.handle({ op: "guest", invite: a.token, name: "Kept" });
    const lord: any = await st.handle({ op: "guest", invite: a.token, name: "Lord" });
    await st.handle({ op: "claim", token: kept.token, email: "kept@x.io", password: "password1" });
    await st.handle({ op: "create_kingdom", token: lord.token, name: "Guestland" });
    await st.handle({ op: "vault_put", token: gone.token, rev: 0, roster: [], chest: {} });
    expect(st.sweepGuests()).toBe(0);
    now += (rules.session_days - 1) * 86400;
    await st.handle({ op: "resume", token: stays.token }); // a visit renews the sign-in
    await st.handle({ op: "resume", token: ann.token });
    now += 2 * 86400;
    expect(st.sweepGuests()).toBe(1);
    const names = [...st.accounts.accounts.values()].map((x) => x.name).sort();
    expect(names).toEqual(["Ann", "Kept", "Lord", "Stays"]);
    expect(st.kingdoms.roleOf(home, gone.account.id)).toBe("");
    expect(st.kingdoms.kingdoms.get(home)!.members.size).toBe(4);
    // a guest who signed out is gone at the next sweep too
    await st.handle({ op: "logout", token: stays.token });
    expect(st.sweepGuests()).toBe(1);
    expect(((await new ServerState(st.store, rules).handle({ op: "login", email: "kept@x.io", password: "password1" })) as any).ok).toBe(true);
  });
});
