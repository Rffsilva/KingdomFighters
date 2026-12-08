// Battles as a client Mode: a siege on three lanes. The Kingdom's army (and sworn fighters) hold the gate of the castle at the north end of a long field, waves
// come from the south, and the player leads a lane and gives orders (R cycles Push, Hold, Fall back). BattleRunner runs the siege; this mode lays the field
// (lanes, forecourt, walls, gate) and the HUD. Spoils and the Kingdom's losses are the Kingdom's job and not paid here.
import { BattleSounds } from "./mode_sounds";
import { spaceOpen } from "../client/sound_space";
import { saveKingdom } from "./kingdom_store";
import { ResultOverlay } from "./result_overlay";
import type { Save } from "../client/local_save";
import { ChestRoller } from "../sim/chest_roller";
import { XpRules } from "../sim/xp_rules";
import { gearPool, heroStats, line, lootConfig, nothing, payLoot, payXp, store } from "./rewards";
import * as G from "../gd/runtime";
import type { Mode } from "../client/shell";
import type { Snapshot } from "../client/contract";
import { SnapshotBuilder, type ViewHooks } from "../view/snapshot";
import { CombatSim } from "../sim/combat_sim";
import { SimInput } from "../sim/sim_input";
import { BattleRunner } from "../sim/battle_runner";
import { monsterLook } from "./monster_look";
import { backLabel, presetStats, touchButton, visibleSnapshot } from "./mode_kit";
import { battleArea, battleProps, battleView } from "./battle_view";

const U = CombatSim.UNITS_PER_PX;
const ORDERS = ["", "Push", "Hold", "Fall back"];

export interface BattleOptions {
  save?: Save;
  /** The Kingdom that lends its army and is settled when the siege ends (saved after). */
  kingdom?: any;
  preset?: string; level?: number; seed?: number; threat?: number; race?: string;
  army?: Record<string, number>;
  onLeave?: () => void;
}

export class BattleMode implements Mode {
  title = "Battle";
  music = "siege";
  ambience = "siege";
  readonly space = spaceOpen();
  private sounds = new BattleSounds();
  sim: any;
  run: any;
  battle: any = G.res("res://data/battles/battle_config.tres");
  private builder: SnapshotBuilder;
  private hooks: ViewHooks;
  private banner = "";
  private bannerTicks = 0;
  private order = 0;
  private pendingOrder = 0;
  private pendingUse = false;
  private endTicks = 0;
  private killXp = 0;
  private settled = false;
  private result = new ResultOverlay();
  private resultLines: string[] = [];
  private seed = 1;
  private area!: any;
  private orderButton: { remove(): void } | null = null;
  /** The key or button of an action on the device in use ("R"); set by the page. Empty on a phone, which has an Order button. */
  legend: (action: string) => string = () => "R";
  readonly log: string[] = [];

  constructor(private opts: BattleOptions = {}) {
    this.hooks = { player: 0, look: monsterLook, area: () => this.area, hint: () => this.hint() };
    this.builder = new SnapshotBuilder(this.hooks);
  }

  restart(): void {
    const seed = this.seed = this.opts.seed ?? (Date.now() & 0x3fffffff);
    this.killXp = 0;
    this.settled = false;
    this.result.hide();
    this.resultLines = [];
    const threat = this.opts.threat ?? 1;
    const b = this.battle;
    const config = BattleRunner.sim_config(G.res("res://data/sim_config.tres"), b);
    this.sim = new CombatSim(config, seed);
    this.sim.cache_stats = true;
    const hero = this.opts.save ? heroStats(this.opts.save) : presetStats(this.opts.preset ?? "barbarian_war_hammer", this.opts.level ?? 20);
    hero.refill_on_ko = false;
    const slot = this.sim.add_fighter(hero, new G.V2i(0, 0), 2);
    const kArmy = this.opts.kingdom && this.opts.kingdom.army_total() > 0 ? G.toPlain(this.opts.kingdom.army) : undefined;
    const army = G.fromPlain(this.opts.army ?? kArmy ?? { grunt: 18, archer: 6, champion: 6, elite: 2 });
    this.run = new BattleRunner(b, this.sim, seed, threat, army, [slot], this.opts.race ?? "");
    this.makeArea(config);
    this.order = this.run.orders?.[0] ?? b.default_order;
    this.endTicks = 0;
    this.say(`Defend the gate: ${String(this.run.race_id).replace(/^./, (c) => c.toUpperCase())}, level ${this.run.enemy_level}`);
    this.builder = new SnapshotBuilder(this.hooks);
    this.sounds = new BattleSounds();
    this.sounds.start();
    this.orderButton ??= touchButton("Order", () => { this.pendingOrder = 1; });
  }

  onInput(inp: any): void {
    if (inp.pressed.order) this.pendingOrder = 1;
    if (inp.pressed.interact) this.pendingUse = true;
  }

  step(input: SimInput): void {
    if (this.run.is_over()) {
      if (!this.settled) { this.settle(); this.showResult(); }
      this.endTicks++;
      if (this.pendingUse && this.endTicks > 60 && !this.result.press() && !this.result.answered) this.restart();
      this.pendingUse = false; this.pendingOrder = 0;
      return;
    }
    this.pendingUse = false;
    if (this.pendingOrder) { this.order = this.order % 3 + 1; input.order = this.order; this.sounds.order(this.order); this.say(`Order: ${ORDERS[this.order]}`); this.pendingOrder = 0; }
    this.run.step();
    this.sim.step(this.sim.fighters.map((_: any, i: number) => (i === 0 ? input : new SimInput())));
    for (const e of this.run.events) {
      const t = String(e.get("type"));
      this.sounds.read(t);
      if (t === "kill") this.killXp += this.killXpOf(String(e.get("rank")), Number(this.run.recipes.get(e.get("fighter")).get("level")));
      else if (t === "wave") this.say(`Wave ${e.get("wave") + 1}`);
      else if (t === "won") this.say("The siege is broken! Press interact to fight again");
      else if (t === "lost") this.say(e.get("reason") === "gate" ? "The gate has fallen. Press interact to fight again" : "Every defender has fallen. Press interact to fight again");
      else if (t === "final_push") this.say("The final push! The gate is under pressure");
    }
    this.sounds.gate(Number(this.run.gate_milli), Number(this.run.gate_max));
    if (this.run.is_over() && !this.settled) { this.settle(); this.showResult(); }
    if (this.bannerTicks > 0) this.bannerTicks--;
  }

  private showResult(): void {
    const r = this.run, won = !!r.won;
    this.sounds.end(won, r.lost_reason === "gate");
    const lines = [`${String(r.race_id).replace(/^./, (c: string) => c.toUpperCase())}, level ${r.enemy_level}, ${r.kills} kills`, won ? "The gate held." : r.lost_reason === "gate" ? "The gate fell." : "Every defender fell.", ...this.resultLines];
    this.result.show(won ? "The siege is broken" : "The siege is lost", won, lines, [
      { label: "Fight again", run: () => this.restart() },
      ...(this.opts.onLeave ? [{ label: backLabel(), run: () => this.opts.onLeave!() }] : []),
    ]);
  }

  /** The Kingdom answers the siege: soldiers lost (some come back on a win), spoils and Renown on a win, repairs on a loss (KingdomState.apply_battle). */
  private settleKingdom(): void {
    const k = this.opts.kingdom;
    if (!k) return;
    const r = this.run.result();
    const paid = k.apply_battle(r, String(this.opts.save?.sheet.name ?? "Hero"), Math.floor(Date.now() / 1000), G.res("res://data/kingdom/kingdom_config.tres"), this.battle, k.tree_ranks());
    saveKingdom(k);
    const lost = Array.from(paid.get("lost").keys()).reduce((n: number, c: any) => n + Number(paid.get("lost").get(c)), 0);
    const bits = [lost ? `${lost} soldiers lost` : "", paid.get("spoils") ? `+${paid.get("spoils")} spoils to the treasury` : "", paid.get("renown") ? `+${paid.get("renown")} Renown` : "", paid.get("repair") ? `${paid.get("repair")} gold for repairs` : ""].filter(Boolean);
    this.say("Kingdom: " + (bits.join(", ") || "nothing changed"));
    this.resultLines.push("Kingdom: " + (bits.join(", ") || "nothing changed"));
  }

  /** The XP a kill gives this character (battle.gd kill_xp_of). */
  private killXpOf(rank: string, level: number): number {
    const xc = G.res("res://data/xp_config.tres");
    const poolRank = rank === "archer" ? "grunt" : rank === "warlord" ? "fighter" : rank;
    const pool = XpRules.kill_pool(xc, poolRank, level, false, rank === "warlord");
    return XpRules.kill_xp(xc, pool, level, this.opts.save ? this.opts.save.sheet.level : (this.opts.level ?? 20), 1, this.battle.kill_xp_bonus_percent);
  }

  /** The siege is over: the kills' XP, and when it was won a chest, into the save (battle.gd finish; the Kingdom's settling is not here). */
  private settle(): void {
    this.settled = true;
    const save = this.opts.save;
    if (!save) { this.settleKingdom(); return; }
    const run = this.run, sheet = save.sheet, p = nothing();
    let xp = this.killXp;
    if (run.won) {
      const depth = this.battle.chest_depth_of(run.threat);
      const loot = ChestRoller.roll(lootConfig(), gearPool(), depth, run.enemy_level, sheet.archetype, this.seed, 0, true, sheet.fighter_stats(), 1, "", 0, [], new G.GDDict(), false, 0, false, new G.GDDict(), this.battle.chest_bonus());
      const got = payLoot(save, loot);
      p.gold += got.gold; p.items = got.items;
      xp += XpRules.chest_xp(G.res("res://data/xp_config.tres"), run.enemy_level, depth, sheet.level, this.battle.kill_xp_bonus_percent);
    }
    p.xp = xp;
    p.levels = payXp(save, xp);
    store(save);
    this.say("Paid: " + (line(p) || "nothing"));
    this.resultLines.unshift("Paid: " + (line(p) || "nothing"));
    this.settleKingdom();
  }

  private say(t: string): void { this.banner = t; this.bannerTicks = 180; this.log.push(t); }

  private hint(): string | undefined {
    const r = this.run;
    if (r.won) return "The siege is broken! Press interact to fight again";
    if (r.lost) return "The gate has fallen. Press interact to fight again";
    if (this.bannerTicks > 0) return this.banner;
    const key = this.legend("order");
    return `Order: ${ORDERS[this.order]}${key ? ` (${key})` : ""}   Kills ${r.kills}`;
  }

  private makeArea(config: any): void { this.area = battleArea(this.battle, this.run, config); }

  snapshot(): Snapshot {
    this.hooks.props = battleProps(this.battle, this.run);
    return battleView(this.builder.build(this.sim), this.sim, this.run);
  }

  playerShield(): boolean { return !!this.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.sim.fighters[0].pos; return [p.x / U, p.y / U]; }
  leave(): void { this.orderButton?.remove(); this.orderButton = null; this.opts.onLeave?.(); }
}
