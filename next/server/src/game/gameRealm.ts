// The Kingdom's rules on the Node server: the realm_* ops and the siege/attack/defence kits, a port of the realm half of
// scripts/server/server_state.gd on top of the ported KingdomState (next/src/runners/kingdom). Only the game bundle
// (main.game.ts) imports this, so the plain server stays small.
import * as G from "../../../src/gd/runtime";
import { loadKingdomRules, kingdomFromJson, kingdomToJson, type KingdomRules } from "../../../src/runners/kingdom";
import { CastleEffects } from "../../../src/sim/castle_effects";
import { FeastEffects } from "../../../src/sim/feast_effects";
import { CharacterSheet } from "../../../src/game/character_sheet";
import { AccountVault } from "../../../src/game/account_vault";
import { TradeConfig } from "../../../src/sim/trade_config";
import { fail, type Result } from "../kingdomBook.js";

/** A whole number from what a client sent; `fallback` when it is not a number (a text, NaN, a list): NaN must never reach a treasury or a vault. */
const whole = (v: unknown, fallback: number): number => { const n = Math.trunc(Number(v ?? fallback)); return Number.isFinite(n) ? n : fallback; };
import { cleanTrades } from "../vault.js";
import { REALM_OPS, type RealmContext, type RealmEngine } from "../realm.js";
import type { Doc, DocStore } from "../store.js";

type Who = (account: number) => string;

const plain = (v: any): any => G.toPlain(v);
const gd = (v: unknown): any => G.fromPlain(v);

export class GameRealm implements RealmEngine {
  readonly ops: ReadonlySet<string> = new Set(REALM_OPS);
  private rules: KingdomRules;
  private states = new Map<string, any>();
  private sieges = new Map<string, { threat: number; at: number }>();
  private workSeen = new Map<string, { yard: string; at: number }>();
  /** Documents of Kingdoms whose bank slots come from the tree (read per call). */
  constructor(private store: DocStore, dataRoot: string, private nameOf: Who, private clock: () => number, private memberRole: (code: string, id: number) => string, private vault: (id: number) => Doc, private grantTo: <T>(id: number, change: (v: Doc) => T) => T | null) {
    this.rules = loadKingdomRules(dataRoot);
  }

  private state(code: string): any {
    let s = this.states.get(code);
    if (!s) {
      s = kingdomFromJson(this.store.read(`realm_${code}`));
      this.states.set(code, s);
    }
    return s;
  }
  private save(code: string): void { this.store.write(`realm_${code}`, kingdomToJson(this.state(code)) as Doc); }
  forget(code: string): void { this.states.delete(code); }

  bankSlots(code: string): number {
    const s = this.state(code);
    return typeof s.bank_slots === "function" ? G.int(s.bank_slots(this.rules.tree)) : 0;
  }

  private ranks(code: string, id: number): any {
    if (code === "") return new G.GDDict();
    const s = this.state(code);
    const ranks = s.tree_ranks();
    const dish = s.fed_of(String(id));
    if (dish !== "") ranks.set(FeastEffects.KEY, String(dish));
    return ranks;
  }

  private tradeLevel(id: number, trade: string): number {
    const t = cleanTrades((this.vault(id).chest ?? {}).trades ?? {});
    return G.int(this.rules.trade.level_of(t[trade] ?? 0));
  }

  private addTradeXp(id: number, trade: string, xp: number): boolean {
    if (xp <= 0 || trade === "") return false;
    const before = this.tradeLevel(id, trade);
    this.grantTo(id, (v) => {
      const chest = (v.chest ??= {});
      const trades = cleanTrades(chest.trades ?? {});
      trades[trade] = (trades[trade] ?? 0) + xp;
      chest.trades = trades;
    });
    return this.tradeLevel(id, trade) > before;
  }

  private view(code: string, ctx: RealmContext): Result {
    const id = ctx.account.id as number;
    return {
      ok: true, realm: plain(this.state(code).to_dict()), member: String(id), admin: ctx.isAdmin,
      name: "", trades: cleanTrades((this.vault(id).chest ?? {}).trades ?? {}),
    };
  }

  private payShift(ctx: RealmContext, state: any, now: number, stop: boolean): Doc {
    const id = ctx.account.id as number;
    const shift = state.shift_of(String(id));
    if (G.int(shift.$size()) === 0) return {};
    const yard = String(shift.get("yard"));
    const trade = String(this.rules.trade.trade_of(yard));
    const r = this.rules;
    const paid = state.shift_settle(String(id), now, this.tradeLevel(id, trade), r.castle, r.kingdom, r.trade, String(ctx.account.name), stop);
    if (G.int(paid.$size()) === 0) return {};
    paid.set("level_up", this.addTradeXp(id, trade, G.int(paid.get("xp"))));
    paid.set("yard", yard);
    return plain(paid);
  }

  op(name: string, op: Doc, ctx: RealmContext): Result {
    const code = ctx.code;
    const id = ctx.account.id as number;
    const who = String(ctx.account.name);
    const r = this.rules;
    const state = this.state(code);
    const now = ctx.now;
    const view = () => this.view(code, ctx);
    switch (name) {
      case "realm_give": {
        const amount = whole(op.amount, 0);
        if (amount <= 0) return fail("invalid");
        if (Math.trunc(Number((ctx.vault(id).chest ?? {}).gold ?? 0)) < amount) return fail("no_gold");
        ctx.grant(id, (v) => { v.chest.gold = Math.trunc(Number(v.chest.gold ?? 0)) - amount; });
        state.give(who, amount, now, r.kingdom);
        break;
      }
      case "realm_renown": {
        const amount = whole(op.amount, 0);
        if (amount <= 0) return fail("invalid");
        state.add_renown(amount, r.kingdom);
        state.tally_renown(String(id), who, Math.min(amount, G.int(r.kingdom.report_cap)), now, r.trade);
        break;
      }
      case "realm_work": return this.work(code, ctx, state, op);
      case "realm_shift": return this.shift(code, ctx, state, op);
      case "realm_temper_use":
        if (!state.use_tempered()) return fail("none");
        break;
      case "realm_deed":
        // A member's deed for the castle to show (a boss, a god, a Depth): the name is the account's, never the client's.
        if (!state.note_deed(who, String(op.kind ?? ""), String(op.what ?? ""), now, r.kingdom)) return fail("invalid");
        break;
      case "realm_eat":
        if (state.eat(String(id)) !== "") return fail("no_feast");
        break;
      case "realm_tree_buy": {
        const why = state.tree_buy(String(op.passive ?? ""));
        if (why !== "") return fail(why);
        break;
      }
      case "realm_tree_refund":
        if (!ctx.isAdmin) return fail("not_admin");
        state.tree_refund();
        break;
      case "realm_tree_recommend":
        if (!ctx.isAdmin) return fail("not_admin");
        state.tree_recommend();
        break;
      case "realm_claim": {
        const kind = whole(op.kind, -1);
        if (!state.claim(String(id), kind, r.kingdom)) return fail("no_reward");
        ctx.grant(id, (v) => {
          const jewels: number[] = Array.isArray(v.chest.jewels) ? v.chest.jewels : [];
          while (jewels.length <= kind) jewels.push(0);
          jewels[kind] = Math.trunc(Number(jewels[kind])) + 1;
          v.chest.jewels = jewels;
        });
        break;
      }
      case "realm_hire": {
        const problem = state.hire(who, String(op.kind ?? ""), whole(op.count, 0), now, r.kingdom, r.battle, r.castle, this.ranks(code, id));
        if (problem !== "") return fail(problem);
        break;
      }
      case "realm_build":
        if (state.order_castle(who, String(op.building ?? ""), now, r.kingdom, r.castle) !== "") return fail("cannot_build");
        break;
      case "realm_order_cancel":
        if (!ctx.isAdmin) return fail("not_admin");
        if (state.order_cancel(whole(op.index, -1), now, r.castle) !== "") return fail("invalid");
        break;
      case "realm_estate_build":
        if (state.estate_build(who, whole(op.plot, -1), String(op.building ?? ""), now, r.kingdom, r.castle) !== "") return fail("cannot_build");
        break;
      case "realm_estate_clear": {
        if (!ctx.isAdmin) return fail("not_admin");
        const why = state.estate_clear(whole(op.plot, -1), now, r.castle);
        if (why !== "") return fail(why);
        break;
      }
      case "realm_swap": {
        const why = state.swap(String(op.from ?? ""), String(op.to ?? ""), whole(op.times, 1), now, r.castle);
        if (why !== "") return fail(why);
        break;
      }
      case "realm_swear": {
        const sheet = CharacterSheet.from_code(String(op.code ?? ""), AccountVault.rules());
        if (sheet == null) return fail("invalid");
        if (op.refresh === true) {
          if (!state.refresh_sworn(String(id), String(op.code))) return fail("not_sworn");
        } else {
          const oath = state.swear(String(id), String(op.code), sheet.level, r.castle);
          if (oath !== "") return fail(oath);
        }
        break;
      }
      case "realm_unswear":
        if (!state.unswear(String(id), String(op.code ?? ""))) return fail("invalid");
        break;
      case "realm_cart": {
        const cart = op.cart;
        if (!cart || typeof cart !== "object" || Array.isArray(cart) || Object.keys(cart).length === 0) return fail("invalid");
        const stored = state.add_cart(who, r.castle.clamp_cart(gd(cart)), whole(op.depth, 0), now, r.castle);
        this.save(code);
        return { ...view(), stored: plain(stored) };
      }
      case "realm_map": {
        state.realm_settle(now, r.realm);
        this.save(code);
        return { ...view(), map: plain(state.map.to_dict()) };
      }
      case "realm_collect": {
        const gold = state.realm_collect(who, now, r.realm, r.kingdom);
        this.save(code);
        return { ...view(), gold };
      }
      case "realm_attack": {
        const land = whole(op.territory, -1);
        const why = state.realm_begin_attack(land, now, r.realm);
        this.save(code);
        if (why !== "") return fail(why);
        const kit = r.realm.defender_kit(land).$duplicate();
        kit.set("kits", state.use_kits());
        this.save(code);
        return { ...view(), kit: plain(kit), territory: land };
      }
      case "realm_settle_attack": {
        const done = this.settleAttack(code, id, op.won === true, (op.lost ?? {}) as Doc);
        if (!done.ok) return done;
        return { ...view(), paid: done.paid, won: done.won };
      }
      case "realm_upgrade": {
        const reason = state.realm_upgrade(whole(op.territory, -1), String(op.track ?? ""), who, now, r.realm, r.kingdom, r.castle);
        this.save(code);
        return { ...view(), reason };
      }
      case "realm_govern":
      case "realm_ungovern": {
        const seat = whole(op.territory, -1);
        const reason = name === "realm_govern"
          ? state.realm_govern(seat, String(id), String(op.code ?? ""), now, r.realm, r.castle)
          : state.realm_ungovern(seat, String(id), now, r.realm, r.castle);
        this.save(code);
        return { ...view(), reason };
      }
      case "realm_defend": {
        const kit = state.realm_begin_defence(now, r.realm, r.castle);
        this.save(code);
        if (G.int(kit.$size()) === 0) return fail("no_raid");
        return { ...view(), kit: plain(kit) };
      }
      case "realm_settle_defence": {
        const fought = this.settleDefence(code, id, op.won === true, (op.lost ?? {}) as Doc);
        if (!fought.ok) return fought;
        return { ...view(), paid: fought.paid, won: fought.won };
      }
      case "realm_siege": {
        const threat = whole(op.threat, 0);
        if (threat < 1 || threat > Math.min(G.int(state.siege_open), G.int(r.battle.max_threat))) return fail("locked");
        this.sieges.set(`${code}|${id}`, { threat, at: now });
        if (G.int(state.use_kits()) > 0) this.save(code);
        break;
      }
      case "realm_battle": {
        const key = `${code}|${id}`;
        const begun = this.sieges.get(key);
        if (!begun) return fail("no_siege");
        const won = op.won === true;
        if (won && now - begun.at < G.int(r.battle.min_real_seconds)) return fail("too_fast");
        this.sieges.delete(key);
        const paid = state.apply_battle(gd({ won, threat: begun.threat, lost: op.lost ?? {} }), who, now, r.kingdom, r.battle, this.ranks(code, id));
        this.save(code);
        return { ...view(), paid: plain(paid) };
      }
    }
    if (name === "realm_get") state.settle(now, r.castle);
    this.save(code);
    return view();
  }

  private work(code: string, ctx: RealmContext, state: any, op: Doc): Result {
    const id = ctx.account.id as number;
    const t = this.rules.trade;
    const r = this.rules;
    const yard = String(op.yard ?? "");
    if (!t.has_yard(yard)) return fail("invalid");
    const now = ctx.now;
    const key = `${code}|${id}`;
    const seen = this.workSeen.get(key);
    const since = Math.min(Math.max(now - (seen?.at ?? now - G.int(t.report_seconds)), 0), G.int(t.max_report_seconds));
    const strokes = Math.min(Math.max(whole(op.strokes, 0), 0), since * G.int(t.max_strokes_per_second));
    let others = 0;
    for (const [other, s] of this.workSeen) {
      if (other.startsWith(code + "|") && other !== key && s.yard === yard && now - s.at <= G.int(t.party_window_seconds)) others += 1;
    }
    const shiftPaid = this.payShift(ctx, state, now, true);
    const trade = String(t.trade_of(yard));
    let paid: Doc = { goods: 0, good: "", seconds: 0, renown: 0, xp: 0, strokes: 0, level_up: false };
    if (yard === TradeConfig.HEARTH && String(op.dish ?? "") !== "") state.pick_dish(String(op.dish), this.tradeLevel(id, trade), String(ctx.account.name), t);
    if (strokes > 0) {
      this.workSeen.set(key, { yard, at: now });
      const p = state.work_stroke(String(id), yard, strokes, whole(op.clean, 0), this.tradeLevel(id, trade), others, now, r.castle, r.kingdom, t, String(ctx.account.name));
      p.set("level_up", this.addTradeXp(id, trade, G.int(p.get("xp"))));
      paid = plain(p);
    }
    this.save(code);
    return { ...this.view(code, ctx), paid, others, shift: shiftPaid };
  }

  private shift(code: string, ctx: RealmContext, state: any, op: Doc): Result {
    const id = ctx.account.id as number;
    const t = this.rules.trade;
    const r = this.rules;
    const now = ctx.now;
    let paid: Doc = {};
    if (op.yard !== undefined && String(op.yard) !== "") {
      const yard = String(op.yard);
      if (!t.has_yard(yard)) return fail("invalid");
      paid = this.payShift(ctx, state, now, true);
      state.shift_start(String(id), yard, now, this.tradeLevel(id, String(t.trade_of(yard))), r.castle, r.kingdom, t, String(ctx.account.name));
    } else paid = this.payShift(ctx, state, now, op.stop === true);
    this.save(code);
    return { ...this.view(code, ctx), paid, shift: plain(state.shift_of(String(id))) };
  }

  // ---- kits and settling (what a siege, attack or defence starts from and ends with) ----

  private castleKit(code: string): Doc {
    const state = this.state(code);
    const r = this.rules;
    state.settle(this.clock(), r.castle);
    const codes: string[] = [];
    const members: string[] = [...state.sworn.keys()].map(String).sort();
    for (const m of members) for (const c of state.sworn_of(m)) codes.push(String(c));
    const kits = G.int(state.use_kits());
    if (kits > 0) this.save(code);
    return {
      army: plain(state.army.$duplicate()), gate: CastleEffects.gate_percent(state, r.castle),
      bonus: CastleEffects.soldier_level_bonus(state, r.castle), archers: CastleEffects.wall_archers(state, r.castle),
      sworn: codes, walls: state.building_level("walls"), tower: state.building_level("watchtower"), kits,
    };
  }

  siegeKit(code: string, threat: number): Result {
    const state = this.state(code);
    if (threat < 1 || threat > Math.min(G.int(state.siege_open), G.int(this.rules.battle.max_threat))) return fail("locked");
    return { ok: true, kit: this.castleKit(code) };
  }

  attackKit(code: string, territory: number): Result {
    const state = this.state(code);
    const why = state.realm_begin_attack(territory, this.clock(), this.rules.realm);
    this.save(code);
    if (why !== "") return fail(why);
    const kit = this.castleKit(code);
    kit.mode = "attack";
    kit.defender = plain(this.rules.realm.defender_kit(territory));
    return { ok: true, kit, threat: G.int(this.rules.realm.threat_of(territory)) };
  }

  defenceKit(code: string): Result {
    const state = this.state(code);
    const outpost = state.realm_begin_defence(this.clock(), this.rules.realm, this.rules.castle);
    this.save(code);
    if (G.int(outpost.$size()) === 0) return fail("no_raid");
    const kit = this.castleKit(code);
    kit.kits = G.int(outpost.get("kits", 0));
    kit.outpost = plain(outpost);
    return { ok: true, kit, threat: G.int(outpost.get("threat", 1)) };
  }

  settleSiege(code: string, account: number, threat: number, begunAt: number, won: boolean, lost: Doc): Result {
    const state = this.state(code);
    const r = this.rules;
    const now = this.clock();
    const counted = won && now - begunAt >= G.int(r.battle.min_real_seconds);
    const paid = state.apply_battle(gd({ won: counted, threat, lost }), this.nameOf(account), now, r.kingdom, r.battle, this.ranks(code, account));
    this.save(code);
    return { ok: true, paid: plain(paid), won: counted };
  }

  settleAttack(code: string, account: number, won: boolean, lost: Doc): Result {
    const state = this.state(code);
    const r = this.rules;
    if (G.int(state.map.attacking) < 0) return fail("no_attack");
    const now = this.clock();
    const fought = won && now - G.int(state.map.attack_at) >= G.int(r.battle.min_real_seconds);
    const settled = state.realm_settle_attack(fought, gd(lost && typeof lost === "object" ? lost : {}), this.nameOf(account), now, r.realm, r.kingdom, r.battle, this.ranks(code, account));
    this.save(code);
    return { ok: true, paid: plain(settled), won: fought };
  }

  settleDefence(code: string, account: number, won: boolean, lost: Doc): Result {
    const state = this.state(code);
    const r = this.rules;
    const now = this.clock();
    state.realm_settle(now, r.realm, r.castle);
    const raid = state.map.raid;
    if (G.int(raid.$size()) === 0 || G.int(raid.get("begun_at")) < 0) {
      this.save(code);
      return fail("no_defence");
    }
    const fought = won && now - G.int(raid.get("begun_at")) >= G.int(r.battle.min_real_seconds);
    const paid = state.realm_settle_defence(fought, gd(lost && typeof lost === "object" ? lost : {}), this.nameOf(account), now, r.realm, r.kingdom, r.battle, r.castle, this.ranks(code, account));
    this.save(code);
    if (G.int(paid.$size()) === 0) return fail("no_defence");
    return { ok: true, paid: plain(paid), won: fought };
  }
}
