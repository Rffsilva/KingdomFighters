import { sfx } from "../../client/sfx";
// The keep's stations as view-models over the saved Kingdom (`chest.realm`, KingdomState): the throne (level, Renown, treasury and its
// ledger, the level reward), the Great Tree (27 passives, points), the estate (six plots of outbuildings) and the roll of sworn fighters.
// Mirrors scripts/game/throne_menu.gd, great_tree.gd, castle_table.gd (estate half) and roll_menu.gd. Plain data out, no DOM.
import type { Game } from "./game";
import { CastleConfig } from "../../sim/castle_config";
import { PassiveTreeConfig } from "../../sim/passive_tree_config";
import { KingdomState } from "../../sim/kingdom_state";
import { bankData } from "./npcs";

/** The kind of a ledger entry (gift, spend, order, else income). */
export const ledgerKind = (e: { get(k: string): any }): string => { const k = String(e.get("kind") ?? ""); return ["gift", "spend", "order"].includes(k) ? k : "income"; };

/** One ledger entry as a line (kingdom_bank.gd ledger_line). */
export function ledgerLine(e: { get(k: string): any }): string {
  const kind = String(e.get("kind") ?? ""), who = e.get("who") || "Someone", amount = Number(e.get("amount") ?? 0).toLocaleString("en-US"), what = e.get("what");
  if (kind === "gift") return `${who} gave ${amount} gold.`;
  if (kind === "spend") return `${who} spent ${amount} gold on ${what || "the Kingdom"}.`;
  if (kind === "order") return `${what || "The crew finished"}.`;
  return `${amount} gold came in from ${what || "the Kingdom's holdings"}.`;
}

/** A passive's value as written: "+15%" or "20 s" (great_tree.gd amount_text). */
export function amountText(unit: string, n: number, plus = false): string {
  if (unit === "seconds") return `${n} s`;
  if (unit === "slots") return `+${n}`;
  return `${plus ? "+" : ""}${n}%`;
}

export interface ThroneView {
  name: string; level: number; renown: number; progress: number; need: number;
  treasury: number; purse: number; gifts: number[]; ledger: string[]; /** each ledger line's kind: gift, spend, order or income */ ledgerKinds: string[];
  goods: { food: number; timber: number; stone: number };
  reward: { level: number; kinds: { kind: number; name: string }[] };
  give(n: number): string; claim(kind: number): string;
}
export function throneData(g: Game): ThroneView {
  const k = () => g.kingdom, cfg = g.kingdomConfig, bank = bankData(g);
  return {
    get name() { return "Your Kingdom"; },
    get level() { return Number(k().level(cfg)); },
    get renown() { return Number(k().renown); },
    get progress() { return Number(k().progress(cfg)); },
    get need() { return Number(cfg.renown_to_next(k().level(cfg))); },
    get treasury() { return Number(k().treasury); },
    get purse() { return Number(g.chest.gold); },
    gifts: [...cfg.gift_sizes].map(Number),
    get ledger() { return [...k().ledger].reverse().map(ledgerLine); },
    get ledgerKinds() { return [...k().ledger].reverse().map((e: any) => ledgerKind(e)); },
    get goods() { k().settle(g.clock(), g.castleConfig); return { food: k().goods_of("food"), timber: k().goods_of("timber"), stone: k().goods_of("stone") }; },
    get reward() { return bank.reward(); },
    give: (n) => bank.give(n) || "",
    claim: (kind) => bank.claim(kind) || "",
  };
}

export interface PassiveView { id: string; name: string; text: string; rank: number; max: number; value: string; per: string; status: "" | "locked" | "max" | "points"; need: string }
export interface BranchView { id: string; name: string; mode: string; color: string; passives: PassiveView[] }
export interface TreeView {
  open: boolean; points: number; total: number; spent: number; branches: BranchView[]; gate: number; perLevel: number;
  buy(id: string): string; recommend(): string; refund(): string;
}
const treeCfg = (g: Game): any => (g.kingdom.constructor as typeof KingdomState).TREE;

/** Whether the Great Tree shows: the Kingdom has a point waiting, or a character of the family reached the tree's level (30). */
export function treeOpen(g: Game, characters: any[]): boolean {
  const cfg = treeCfg(g);
  return Number(g.kingdom.tree_points(cfg)) > 0 || characters.some((c) => c && Number(c.level) >= Number(cfg.open_level));
}
export function problemText(why: string, id: string, cfg: any): string {
  if (why === "points") return `No point is waiting. Every Kingdom level earns ${cfg.points_per_kingdom_level}.`;
  if (why === "locked") return `Needs ${cfg.gate_ranks} ranks in ${String(cfg.passive(cfg.above(id)).get("name"))} first.`;
  if (why === "max") return "It is at its highest rank.";
  return why ? "That can't be bought." : "";
}
export function treeData(g: Game, characters: () => any[] = () => []): TreeView {
  const cfg = treeCfg(g), k = () => g.kingdom;
  const view = (id: string): PassiveView => {
    const p = cfg.passive(id), rank = Number(k().tree_rank(id)), why = String(k().tree_problem(id, cfg)), unit = String(p.get("unit"));
    return { id, name: String(p.get("name")), text: String(p.get("text")), rank, max: PassiveTreeConfig.MAX_RANK, value: rank > 0 ? amountText(unit, rank * Number(cfg.per_rank(id)), true) : "",
      per: amountText(unit, Number(p.get("per_rank"))), status: (why === "locked" || why === "max" || why === "points" ? why : "") as PassiveView["status"], need: problemText(why, id, cfg) };
  };
  return {
    get open() { return treeOpen(g, characters()); },
    get points() { return Number(k().tree_points(cfg)); },
    get total() { return Number(k().tree_points_total(cfg)); },
    get spent() { return Number(k().tree_spent()); },
    gate: Number(cfg.gate_ranks), perLevel: Number(cfg.points_per_kingdom_level),
    get branches() { return [...cfg.branch_ids()].map((b: string) => ({ id: b, name: String(cfg.branch(b).get("name")), mode: String(cfg.branch(b).get("mode")), color: String(cfg.branch(b).get("color")), passives: [...cfg.passives_of(b)].map(view) })); },
    buy(id) { const why = String(k().tree_buy(id, cfg)); if (why === "") g.save(); return problemText(why, id, cfg); },
    recommend() { if (Number(k().tree_points(cfg)) <= 0) return "No point is waiting."; k().tree_recommend(cfg); g.save(); return ""; },
    refund() { if (Number(k().tree_spent()) === 0) return "There is nothing to take back."; k().tree_refund(); g.save(); return "Every point is back."; },
  };
}

export interface PlotView { index: number; id: string; name: string; icon: string; level: number; max: number; opensAt: number; building: boolean }
export interface OutbuildingView { id: string; name: string; icon: string; taken: boolean; effect: string }
export interface EstateView {
  keep: number; plots: PlotView[]; outbuildings: OutbuildingView[];
  detail(plot: number, pick: string): { title: string; now: string; next: string; cost: { gold: number; timber: number; stone: number } | null; secs: number; problem: string; action: string; canClear: boolean };
  build(plot: number, id: string): string; clear(plot: number): string;
}
/** What outbuilding `id` gives at `level`, as a short line (castle_table.gd out_effect_text, plain). */
export function outEffectText(id: string, level: number, castle: any): string {
  if (level <= 0) return "Nothing yet.";
  const pct = Number(castle.out_percent_per_level(id)) * level;
  if (id === "market") return `Swaps goods at level ${level} rates.`;
  return `+${pct}%`;
}
export function estateData(g: Game): EstateView {
  const k = () => g.kingdom, cfg = g.castleConfig, kc = g.kingdomConfig;
  const settle = () => k().settle(g.clock(), cfg);
  return {
    get keep() { settle(); return Number(k().keep_level()); },
    get plots() {
      settle();
      const scaffolds = new Set<number>(k().orders.filter((o: any) => String(o.get("kind")) === "estate").map((o: any) => Number(o.get("plot"))));
      return Array.from({ length: Number(cfg.plots()) }, (_, i) => {
        const here = k().estate_at(i), id = String(here.get("id") ?? "");
        return { index: i, id, name: id ? String(cfg.out_name(id)) : "", icon: id ? `castle/${id}` : "", level: Number(here.get("level") ?? 0), max: CastleConfig.MAX_OUT_LEVEL, opensAt: k().keep_level() >= cfg.plot_needs(i) ? 0 : Number(cfg.plot_needs(i)), building: scaffolds.has(i) };
      });
    },
    get outbuildings() { return [...CastleConfig.OUTBUILDINGS].map((id: string) => ({ id, name: String(cfg.out_name(id)), icon: `castle/${id}`, taken: k().estate_plot_of(id) >= 0, effect: outEffectText(id, 1, cfg) })); },
    detail(plot, pick) {
      settle();
      if (k().keep_level() < cfg.plot_needs(plot)) return { title: `Plot ${plot + 1}`, now: "", next: "", cost: null, secs: 0, problem: `Opens at Keep ${cfg.plot_needs(plot)}.`, action: "", canClear: false };
      const here = k().estate_at(plot), empty = here.$is_empty();
      const id = empty ? pick : String(here.get("id")), level = Number(here.get("level") ?? 0), queued = empty ? 0 : Number(k().queued_levels("estate", id, plot));
      const target = level + queued + 1, max = level + queued >= CastleConfig.MAX_OUT_LEVEL;
      const why = id ? String(k().estate_problem(plot, id, cfg, kc)) : "Pick a building.";
      const c = max || !id ? null : k().order_cost("estate", id, target, cfg);
      return { title: id ? `${cfg.out_name(id)}  ${level} / ${CastleConfig.MAX_OUT_LEVEL}` : `Plot ${plot + 1}`, now: id ? outEffectText(id, level, cfg) : "", next: max || !id ? "" : outEffectText(id, target, cfg),
        cost: c ? { gold: Number(c.get("gold")), timber: Number(c.get("timber")), stone: Number(c.get("stone")) } : null, secs: c ? Number(k().order_seconds(k().order_base("estate", target, cfg), cfg)) : 0,
        problem: max ? (queued ? "Its last level is ordered." : "It is at its highest level.") : why, action: empty ? "Build" : "Upgrade", canClear: !empty && queued === 0 };
    },
    build(plot, id) { const why = String(k().estate_build(g.who, plot, id, g.clock(), kc, cfg)); if (why === "") { g.sheet?.bump_quest?.("orders_placed"); g.save(); sfx("castle_build_wood"); } else sfx("ui_error", 0.6); return why; },
    clear(plot) { const why = String(k().estate_clear(plot, g.clock(), cfg)); if (why === "") { g.save(); sfx("castle_goods"); } return why === "empty" ? "The plot is empty." : why === "busy" ? "An order is running there." : why; },
  };
}

export interface RollRow { name: string; level: number; archetype: string; sworn: boolean; canSwear: boolean; line: string }
export interface RollView { limit: number; minLevel: number; count: number; rows: RollRow[]; toggle(name: string): string }
/** The roll of sworn fighters: the family's characters as tiles; a level 10 fighter can be sworn in, two at most. `sheets` are the family's saved characters. */
export function rollData(g: Game, sheets: () => any[]): RollView {
  const k = () => g.kingdom, cfg = g.castleConfig;
  const codeOf = (name: string): string => { for (const c of k().sworn_of(g.who)) if (KingdomState.code_name(String(c)) === name) return String(c); return ""; };
  return {
    limit: Number(cfg.sworn_limit), minLevel: Number(cfg.sworn_min_level),
    get count() { return k().sworn_of(g.who).length; },
    get rows() {
      return sheets().filter(Boolean).map((c: any) => {
        const sworn = codeOf(String(c.name)) !== "", level = Number(c.level), can = level >= Number(cfg.sworn_min_level);
        return { name: String(c.name), level, archetype: String(c.archetype), sworn, canSwear: can || sworn,
          line: sworn ? "Sworn in. Press to take off the roll" : can ? "Press to swear in" : `Reach level ${cfg.sworn_min_level} to swear in` };
      });
    },
    toggle(name) {
      const c = sheets().find((s: any) => s && String(s.name) === name);
      if (!c) return "No such fighter.";
      const old = codeOf(name);
      if (old) { k().unswear(g.who, old); g.save(); return `${name} is off the roll.`; }
      if (Number(c.level) < Number(cfg.sworn_min_level)) return `A fighter must reach level ${cfg.sworn_min_level} to be sworn in.`;
      if (k().sworn_of(g.who).length >= Number(cfg.sworn_limit)) return `You have sworn in ${cfg.sworn_limit} fighters already.`;
      const why = String(k().swear(g.who, c.to_code(), Number(c.level), cfg));
      if (why !== "") { sfx("ui_error", 0.6); return "That fighter can't be sworn in."; }
      g.save();
      sfx("castle_oath");
      return `${name} is sworn in.`;
    },
  };
}
