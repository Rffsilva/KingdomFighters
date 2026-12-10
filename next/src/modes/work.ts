// Hands-on trade work at the courtyard's yards (Trades, docs/design/trades.md): a port of scripts/game/work_mode.gd (the stroke cycle,
// the clean window) and the device half of scripts/game/trade_desk.gd (strokes batched and paid by KingdomState.work_stroke into the
// saved account's realm and trade XP). View side: never touches the combat sim except as a Combo press for the swing.
import * as G from "../gd/runtime";
import { TradeConfig } from "../sim/trade_config";
import type { AccountChest } from "../sim/account_chest";

export const STROKE_TICKS = 120, WINDOW_OPEN = 84, WINDOW_CLOSE = 108, FLOAT_TICKS = 110, MISS_TICKS = 14;
export const LOCAL_MEMBER = "me";
let _c: any, _k: any, _t: any;
const castle = () => (_c ??= G.res("res://data/kingdom/castle_config.tres"));
const kingdom = () => (_k ??= G.res("res://data/kingdom/kingdom_config.tres"));
const trade_ = () => (_t ??= G.res("res://data/kingdom/trade_config.tres"));

export interface Paid { goods: number; seconds: number; renown: number; xp: number; level_up: boolean; good: string; strokes: number; food: number; gold: number; kits: number; steel: number; feasts: number }
export interface Preview { good: string; per_stroke: number; per_minute: number; [k: string]: any }

/** The yards the desk knows: the layout's work spots and the hearth. */
export const isYard = (id: string): boolean => !!trade_().has_yard(id);

/** The device's trade desk over the saved chest (`chest.realm` is the Kingdom, `chest.trades` the family's trade XP). */
export class TradeDeskLocal {
  clock: () => number = () => Math.floor(Date.now() / 1000);
  onPaid: (yard: string, r: Paid) => void = () => {};
  /** Every paid batch as worked (yard, strokes, clean strokes): the shared castle tells the Online Kingdom (shared_kingdom.ts). */
  onFlush: (yard: string, strokes: number, clean: number) => void = () => {};
  private batch = { yard: "", strokes: 0, clean: 0, since: 0 };
  constructor(public chest: AccountChest, private save: () => void = () => {}) {}

  /** The dish the cook picked for the next pot ("" for the pot's own); the page keeps it between visits (`picked`). */
  picked = "";
  /** The dishes in order, `open` for the cook's level now (TradeDesk.dishes). */
  dishes(): { id: string; name: string; kind: string; percent: number; level: number; open: boolean }[] {
    const t = trade_(), cook = this.level(TradeConfig.COOK);
    return [...TradeConfig.DISHES].map((d: any) => ({ id: String(d), name: String(t.dish_name(d)), kind: String(t.dish_kind(d)), percent: Number(t.dish_percent(d)), level: Number(t.dish_level(d)), open: t.dish_level(d) <= cook }));
  }
  /** The dish the next pot is cooked as: the pick when it is open, a pot already stirred keeps its own. */
  dish(): string {
    const state = this.chest.realm;
    if (Number(state.pot.get("filled") ?? 0) > 0 || this.picked === "" || trade_().dish_level(this.picked) > this.level(TradeConfig.COOK)) return String(state.pot_dish(trade_()));
    return this.picked;
  }
  /** The next dish the cook may pick (one pick a pot). Returns the line to say. */
  cycleDish(): string {
    if (Number(this.chest.realm.pot.get("filled") ?? 0) > 0) return "The pot on the fire keeps its dish.";
    const open = this.dishes().filter((d) => d.open);
    if (!open.length) return "";
    const at = open.findIndex((d) => d.id === this.dish());
    this.picked = open[(at + 1) % open.length].id;
    return `Dish: ${trade_().dish_name(this.picked)}`;
  }
  private xp(trade: string): number { return Number(this.chest.trades.get(trade) ?? 0); }
  level(trade: string): number { return Number(trade_().level_of(this.xp(trade))); }
  progress(trade: string): [number, number] { const p = trade_().progress(this.xp(trade)); return [p.x, p.y]; }
  trade(yard: string): string { return String(trade_().trade_of(yard)); }
  name(yard: string): string { return yard === "hearth" ? "The hearth" : String(trade_().name_of(yard)); }

  /** What a stroke at `yard` pays now, as {good, per_stroke, per_minute} for the plain goods yards; the other yards' own plate line is `plate`. */
  preview(yard: string): Preview {
    const trade = this.trade(yard), state = this.chest.realm, mult = trade_().multiplier(this.level(trade), 0);
    const good = String(trade_().good_of(yard));
    if (yard === "hearth") return { good: "food", per_stroke: 0, per_minute: 0, hearth: true, pot: Math.trunc(Number(state.pot.get("filled") ?? 0) * 100 / trade_().pot_full()) };
    if (yard === TradeConfig.STALL) {
      const towns = state.market_towns(), perHour = Math.trunc((trade_().merchant_base_per_hour + trade_().merchant_per_town_per_hour * towns) * mult / 100);
      return { good: "", per_stroke: 0, per_minute: Math.trunc(perHour / 60), per_hour: perHour, gold: true, towns };
    }
    if (yard === TradeConfig.BENCH) return { good: "", per_stroke: 0, per_minute: 0, bench: true, pct: Math.trunc(state.bench_fill * 100 / trade_().kit_full()), kits: state.siege_kits, cap: trade_().siege_kit_cap };
    if (yard === TradeConfig.FORGE) return { good: "", per_stroke: 0, per_minute: 0, forge: true, pct: Math.trunc(state.forge_fill * 100 / trade_().temper_full()), kits: state.tempered, cap: trade_().tempered_cap };
    let micro = good !== "" ? Number(trade_().good_micro(good, state.yard_level(yard, trade_()), castle())) : Number(trade_().seconds_micro());
    micro = Math.trunc(micro * mult / 100);
    return { idle: good === "" && state.orders.length === 0, good, per_stroke: Math.trunc(micro / 1000000), per_minute: Math.trunc(micro * Math.trunc(60 / Math.max(trade_().stroke_seconds, 1)) / 1000000), per_hour: Math.trunc(micro * Number(trade_().strokes_per_hour()) / 1000000) };
  }

  /** One line for the plate: what this yard pays. */
  plate(yard: string): string {
    const p = this.preview(yard);
    const lv = `${this.trade(yard).replace("_", " ")} ${this.level(this.trade(yard))}`;
    let pay = "";
    if (p.hearth) pay = `pot ${p.pot}%, ${trade_().dish_name(this.dish())}`;
    else if (p.gold) pay = p.per_minute > 0 ? `about ${p.per_minute} gold a minute (${p.towns} ${p.towns === 1 ? "town" : "towns"})` : `about ${p.per_hour} gold an hour (${p.towns} ${p.towns === 1 ? "town" : "towns"})`;
    else if (p.bench) pay = `siege kit ${p.pct}% (${p.kits}/${p.cap} kits)`;
    else if (p.forge) pay = `tempered steel ${p.pct}% (${p.kits}/${p.cap} bars)`;
    else if (p.good === "") pay = p.idle ? "no order is being built" : "takes time off the order";
    else pay = p.per_minute > 0 ? `about ${p.per_minute.toLocaleString("en-US")} ${p.good} a minute` : `about ${p.per_hour.toLocaleString("en-US")} ${p.good} an hour`;
    return `${this.name(yard)}  -  ${lv}  -  ${pay}`;
  }

  stroke(yard: string, clean: boolean): void {
    if (!trade_().has_yard(yard)) return;
    if (this.batch.strokes > 0 && this.batch.yard !== yard) this.flush();
    const now = this.clock();
    if (this.batch.strokes === 0) this.batch = { yard, strokes: 0, clean: 0, since: now };
    this.batch.strokes++; if (clean) this.batch.clean++;
    // A clock set back (since is in the future) pays now too: the report would otherwise wait for the clock to catch up.
    if (now < this.batch.since || now - this.batch.since >= trade_().report_seconds) this.flush();
  }

  /** Pays the batched strokes now (work stopped, or a report is due) and saves. */
  flush(): void {
    const b = this.batch;
    if (b.strokes <= 0) return;
    this.batch = { yard: "", strokes: 0, clean: 0, since: 0 };
    const trade = this.trade(b.yard), xp0 = this.xp(trade), at = this.clock();
    if (b.yard === "hearth" && this.picked !== "") this.chest.realm.pick_dish(this.picked, trade_().level_of(xp0), "You", trade_());
    const res = this.chest.realm.work_stroke(LOCAL_MEMBER, b.yard, b.strokes, b.clean, trade_().level_of(xp0), 0, at, castle(), kingdom(), trade_(), "You");
    this.chest.trades.set(trade, xp0 + Number(res.get("xp") ?? 0));
    const n = (k: string) => Number(res.get(k) ?? 0);
    this.save();
    this.onFlush(b.yard, b.strokes, b.clean);
    this.onPaid(b.yard, { goods: n("goods"), seconds: n("seconds"), renown: n("renown"), xp: n("xp"), level_up: trade_().level_of(xp0 + n("xp")) > trade_().level_of(xp0),
      good: String(res.get("good") ?? ""), strokes: b.strokes, food: n("food"), gold: n("gold"), kits: n("kits"), steel: n("steel"), feasts: n("feasts") });
  }
}

export type WorkEvent = { kind: "stroke"; clean: boolean; yard: string } | { kind: "clean" } | { kind: "stopped" };

/** One work session at a yard, stepped once a tick (work_mode.gd). */
export class WorkSession {
  active = false; yard = ""; tick = 0; clean = false; strokes = 0; cleanStrokes = 0; miss = 0;
  /** The press that missed came after the bright band closed ("too late"), not before it opened ("too early"). */
  late = false;
  floats: { text: string; age: number }[] = [];
  constructor(public desk: TradeDeskLocal) { desk.onPaid = (y, r) => this.paid(y, r); }

  start(yard: string): boolean {
    if (this.active || !isYard(yard)) return false;
    Object.assign(this, { yard, active: true, tick: 0, clean: false, strokes: 0, cleanStrokes: 0, miss: 0 });
    return true;
  }
  stop(): void { if (!this.active) return; this.active = false; this.tick = 0; this.clean = false; this.desk.flush(); }
  inWindow(): boolean { return this.active && this.tick >= WINDOW_OPEN && this.tick < WINDOW_CLOSE; }

  step(press: boolean, moving: boolean, dodge: boolean, away = false): WorkEvent[] {
    const out: WorkEvent[] = [];
    if (this.miss > 0) this.miss--;
    for (const f of this.floats) f.age++;
    this.floats = this.floats.filter((f) => f.age < FLOAT_TICKS);
    if (!this.active) return out;
    if (moving || dodge || away) { this.stop(); out.push({ kind: "stopped" }); return out; }
    if (press) {
      if (this.inWindow()) { if (!this.clean) { this.clean = true; out.push({ kind: "clean" }); } } else { this.miss = MISS_TICKS; this.late = this.tick >= WINDOW_CLOSE; }
    }
    if (++this.tick >= STROKE_TICKS) {
      out.push({ kind: "stroke", clean: this.clean, yard: this.yard });
      this.desk.stroke(this.yard, this.clean);
      this.strokes++; if (this.clean) this.cleanStrokes++;
      this.tick = 0; this.clean = false;
    }
    return out;
  }

  private paid(_yard: string, r: Paid): void {
    const bits: string[] = [];
    if (r.goods > 0) bits.push(`+${r.goods} ${r.good}`);
    if (r.gold > 0) bits.push(`+${r.gold} gold`);
    if (r.seconds > 0) bits.push(`-${r.seconds}s off the order`);
    if (r.kits > 0) bits.push(`+${r.kits} siege ${r.kits === 1 ? "kit" : "kits"}`);
    if (r.steel > 0) bits.push(`+${r.steel} tempered steel`);
    if (r.feasts > 0) bits.push("a feast is set");
    if (r.xp > 0) bits.push(`+${r.xp} xp`);
    if (r.level_up) bits.push("LEVEL UP");
    if (bits.length) this.floats.push({ text: bits.join("  "), age: 0 });
  }

  /** The hint line while working: the stroke ring as text and the last pay. */
  hint(): string {
    const n = 12, fill = Math.round(this.tick / STROKE_TICKS * n), w0 = Math.round(WINDOW_OPEN / STROKE_TICKS * n), w1 = Math.round(WINDOW_CLOSE / STROKE_TICKS * n);
    let bar = "";
    for (let i = 0; i < n; i++) bar += i < fill ? (i >= w0 && i < w1 ? "◆" : "■") : (i >= w0 && i < w1 ? "◇" : "□");
    const press = this.clean ? "clean!" : this.miss > 0 ? (this.late ? "too late" : "too early") : this.inWindow() ? "PRESS NOW" : "press when the ◇ comes";
    // The plate (yard, level, what is made) is the box at the fighter (courtyard_work_view.ts): saying it here too drew it twice.
    return `${bar}  ${press}${this.floats.length ? "   " + this.floats[this.floats.length - 1].text : ""}`;
  }
}
