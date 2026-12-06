// Battles as a client Mode: a siege on three lanes. The Kingdom's army (and sworn fighters) hold the gate of the castle at the north end of a long field, waves
// come from the south, and the player leads a lane and gives orders (R cycles Push, Hold, Fall back). BattleRunner runs the siege; this mode lays the field
// (lanes, forecourt, walls, gate) and the HUD. Spoils and the Kingdom's losses are the Kingdom's job and not paid here.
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
import { presetStats, visibleSnapshot } from "./mode_kit";
import { hashCell } from "./world_paint";

const U = CombatSim.UNITS_PER_PX;
const ORDERS = ["", "Push", "Hold", "Fall back"];
const k255 = (v: number) => Math.round(Math.min(1, v / 0.72) * 255);
const tint = (r: number, g: number, b: number, m = 1) => (Math.min(255, Math.round(k255(r) * m)) << 16) | (Math.min(255, Math.round(k255(g) * m)) << 8) | Math.min(255, Math.round(k255(b) * m));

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
  }

  onInput(inp: any): void {
    if (inp.pressed.order) this.pendingOrder = 1;
    if (inp.pressed.interact) this.pendingUse = true;
  }

  step(input: SimInput): void {
    if (this.run.is_over()) {
      if (!this.settled) { this.settle(); this.showResult(); }
      this.endTicks++;
      if (this.pendingUse && this.endTicks > 60) this.restart();
      this.pendingUse = false; this.pendingOrder = 0;
      return;
    }
    this.pendingUse = false;
    if (this.pendingOrder) { this.order = this.order % 3 + 1; input.order = this.order; this.say(`Order: ${ORDERS[this.order]}`); this.pendingOrder = 0; }
    this.run.step();
    this.sim.step(this.sim.fighters.map((_: any, i: number) => (i === 0 ? input : new SimInput())));
    for (const e of this.run.events) {
      const t = String(e.get("type"));
      if (t === "kill") this.killXp += this.killXpOf(String(e.get("rank")), Number(this.run.recipes.get(e.get("fighter")).get("level")));
      else if (t === "wave") this.say(`Wave ${e.get("wave") + 1}`);
      else if (t === "won") this.say("The siege is broken! P: again");
      else if (t === "lost") this.say(e.get("reason") === "gate" ? "The gate has fallen. P: again" : "Every defender has fallen. P: again");
      else if (t === "final_push") this.say("The final push! The gate is under pressure");
    }
    if (this.run.is_over() && !this.settled) { this.settle(); this.showResult(); }
    if (this.bannerTicks > 0) this.bannerTicks--;
  }

  private showResult(): void {
    const r = this.run, won = !!r.won;
    const lines = [`${String(r.race_id).replace(/^./, (c: string) => c.toUpperCase())}, level ${r.enemy_level}, ${r.kills} kills`, won ? "The gate held." : r.lost_reason === "gate" ? "The gate fell." : "Every defender fell.", ...this.resultLines];
    this.result.show(won ? "The siege is broken" : "The siege is lost", won, lines, [
      { label: "Fight again", run: () => this.restart() },
      ...(this.opts.onLeave ? [{ label: "Back", run: () => this.opts.onLeave!() }] : []),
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
    if (r.won) return "The siege is broken! P: play again";
    if (r.lost) return "The gate has fallen. P: play again";
    if (this.bannerTicks > 0) return this.banner;
    return `Order: ${ORDERS[this.order]} (R)   Kills ${r.kills}`;
  }

  private makeArea(config: any): void {
    const b = this.battle, hx = b.field_half_x_px, hy = b.field_half_y_px, gateY = b.gate_y_px;
    const laneXs = Array.from({ length: b.lanes }, (_, l) => this.run.lane_x(l));
    const walls = (config.walls as any[]).map((r) => ({ x: r.position.x, y: r.position.y, w: r.size.x, h: r.size.y, height: 70 }));
    const textures = ["moss", "mud"].flatMap((k) => Array.from({ length: k === "moss" ? 8 : 8 }, (_, i) => `terrain/ground_${k}_${i}`)).concat(["terrain/floor_cobble_0", "terrain/floor_cobble_1", "terrain/floor_cobble_2", "terrain/floor_cobble_3"]);
    this.area = {
      key: `battle:${b.field_half_x_px}`, halfWidth: hx + 420, halfHeight: hy + 200, theme: "plain", ambient: 0.9, floorTiles: [], floorTint: 0xffffff, walls, groundTextures: textures,
      ground: {
        cell: 64,
        at: (cx: number, cy: number) => {
          const x = (cx + 0.5) * 64, y = (cy + 0.5) * 64, h = hashCell(cx, cy);
          if (x < -hx || x > hx || y < -hy || y > hy) return { tex: "terrain/ground_moss_0", tint: 0x0b0d08 };
          const v = 0.92 + ((h >>> 8) % 100) / 100 * 0.16;
          if (y < gateY + 360 && y > gateY - 40) return { tex: `terrain/floor_cobble_${(h >>> 16) % 4}`, tint: tint(0.34, 0.31, 0.27, v) };
          const road = laneXs.some((lx: number) => Math.abs(x - lx) < 70);
          if (road) return { tex: `terrain/ground_mud_${(h >>> 16) % 8}`, tint: tint(0.34, 0.27, 0.2, v) };
          return { tex: `terrain/ground_moss_${(h >>> 16) % 8}`, tint: tint(0.27, 0.34, 0.21, v) };
        },
      },
    };
  }

  snapshot(): Snapshot {
    const b = this.battle, gy = b.gate_y_px;
    const props: any[] = [];
    let id = 1;
    props.push({ id: id++, x: 0, y: (gy + 30) * 100, texture: "terrain/prop_gate_arch", tint: 0xbfb6a8, scale: 1.3, shadow: true, anchor: [0.5, 0.95] });
    // The portcullis hangs in the arch while the gate holds; the more it is battered, the darker and lower it is, and at zero it is torn away.
    const left = Math.max(0, Math.min(1, Number(this.run.gate_milli) / Math.max(1, Number(this.run.gate_max) * 1000)));
    if (left > 0) props.push({ id: id++, x: 0, y: (gy + 31) * 100, texture: "terrain/prop_portcullis", tint: left > 0.5 ? 0xffffff : left > 0.25 ? 0xd8a080 : 0xb06040, scale: 1.7, shadow: false, anchor: [0.5, 0.95] });
    for (const dx of [-b.wall_gate_gap_px - 90, b.wall_gate_gap_px + 90]) props.push({ id: id++, x: dx * 100, y: (gy + 30) * 100, texture: "terrain/prop_torch", scale: 1.3, shadow: true, anchor: [0.5, 0.95], light: { radius: 240, color: 0xffa840, intensity: 1 } });
    for (let l = 0; l < b.lanes; l++) { const lx = this.run.lane_x(l); props.push({ id: id++, x: lx * 100, y: (b.spawn_y_px + 160) * 100, texture: "terrain/prop_war_drum", scale: 0.9, shadow: true, anchor: [0.5, 0.9] }); props.push({ id: id++, x: (lx + 90) * 100, y: (b.spawn_y_px + 200) * 100, texture: "terrain/prop_torch", scale: 1, shadow: true, anchor: [0.5, 0.95], light: { radius: 200, color: 0xff6030, intensity: 0.8 } }); }
    this.hooks.props = props;
    let s = visibleSnapshot(this.builder.build(this.sim), this.sim, 0, 3000);
    s = { ...s, zoom: 0.85, fighters: s.fighters.filter((f) => f.id !== this.run.gate) };
    if (s.hud) s = { ...s, hud: { ...s.hud, party: s.hud.party?.filter((m) => m.name !== "The Gate" && m.maxHp !== this.run.gate_max), boss: { name: "The Gate", hp: Math.ceil(this.run.gate_milli / 1000), maxHp: this.run.gate_max, poise: 0 } } };
    return s;
  }

  playerShield(): boolean { return !!this.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.sim.fighters[0].pos; return [p.x / U, p.y / U]; }
  leave(): void { this.opts.onLeave?.(); }
}
