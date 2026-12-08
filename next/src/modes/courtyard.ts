// The Kingdom courtyard as a sim scene: the character walks the castle on the combat sim (walls and fences are SimConfig.walls, so
// walking feels like a fight), NPCs stand at their spots, and the spot under the character's feet becomes a hint. Mirrors
// scripts/game/courtyard.gd's make_sim (walls, walk speed +25 %, the layout's bounds); only walking reaches the sim.
import { setGrowthLevels } from "../client/courtyard_growth";
import * as G from "../gd/runtime";
import { CombatSim } from "../sim/combat_sim";
import { SimInput } from "../sim/sim_input";
import { SnapshotBuilder } from "../view/snapshot";
import type { AreaView, Snapshot } from "../client/contract";
import { courtyardArea, courtyardNpcs, courtyardProps, extraProps, facadeProps, yardProps, facingTo, spotLabels, type NpcSpot } from "../client/courtyard_view";
import { lookOf } from "../client/look";
import { isSpotParked, parkedSign } from "./parked";
import { tableProps } from "../client/castle_growth";
import { npcLife } from "../client/npc_motion";

export interface Spot { id: string; name: string; area: { x: number; y: number; w: number; h: number } }

const WALK_SPEED_INCREASE_PERCENT = 25;

export class Courtyard {
  readonly layout = G.res("res://data/kingdom/courtyard.tres");
  readonly sim: CombatSim;
  private builder: SnapshotBuilder;
  private area: AreaView;
  private npcs: ReturnType<typeof courtyardNpcs>;
  private props = courtyardProps(this.layout);
  hint = "";
  gold = 0;
  /** The shared castle's signs (docs/design/shared-castle.md): props after the castle's own, and the members at work as figures. */
  private baseProps = 0;
  /** The great table's pieces at the Kingdom's building levels (client/castle_growth.ts). */
  private growth: Snapshot["props"] = [];
  private signProps: Snapshot["props"] = [];
  private workers: Snapshot["fighters"] = [];
  /** The friends of the Online room as figures and name plates (modes/courtyard_room.ts); null while the courtyard is solo. */
  friends: (() => { fighters: Snapshot["fighters"]; props: Snapshot["props"] }) | null = null;

  /** `preset` is the character's FighterStats (sheet.to_preset(...)); `at` a spawn point in px (default: the gatehouse). */
  constructor(preset: any, cast: Record<string, any>, at?: { x: number; y: number }, gold = 0) {
    const config = G.res("res://data/sim_config.tres").$duplicate();
    config.walls = this.layout.walls();
    config.walk_speed_increase_percent = WALK_SPEED_INCREASE_PERCENT;
    config.walk_speed_exempt = [this.layout.pen]; // the pen keeps fight speed
    config.arena_half_width = this.layout.half_width();
    config.arena_half_height = this.layout.half_height();
    this.sim = new CombatSim(config, 12345);
    const from = at ? new G.V2i(at.x, at.y) : this.layout.spawn;
    this.sim.add_fighter(preset, from, 2);
    // The sim needs a second fighter to run (the Godot courtyard keeps a training dummy in the pen); in the pen it is the practice dummy.
    const dummy = G.res("res://data/fighters/dummy.tres").$duplicate();
    dummy.ai_attack_interval = 0; // standing still: the pen is for trying the character's own moves
    dummy.refill_on_ko = true;
    this.sim.add_fighter(dummy, this.layout.dummy_spot, 3);
    this.gold = gold;
    this.npcs = courtyardNpcs(this.layout, cast);
    const area = courtyardArea(this.layout, this.npcs.fighters.map((f) => ({ x: f.x / 100, y: f.y / 100 })));
    area.labels = [...(area.labels ?? []), ...spotLabels(this.layout)];
    this.area = area;
    const yards = yardProps(this.layout);
    area.patches = [...(area.patches ?? []), ...yards.patches];
    this.props = [...this.props, ...facadeProps(area).props, ...extraProps(this.layout), ...yards.props];
    this.baseProps = this.props.length;
    this.builder = new SnapshotBuilder({
      player: 0, look: lookOf, area: () => this.area, props: this.props, hint: () => this.hint, gold: () => this.gold,
    });
  }

  step(input: SimInput, swing = false): void {
    // Out of the pen only walking reaches the sim; inside it, everything (Courtyard.filter_input).
    const f = this.feet();
    const inPen = this.layout.in_pen(new G.V2i(f.x, f.y));
    const walk = new SimInput();
    walk.move_dir = input.move_dir;
    walk.normal = swing; // a work stroke: the fighter swings as it lands
    this.sim.step([inPen ? input : walk, new SimInput()]);
    this.hint = "";
    const s = this.spot();
    if (s) this.hint = `Press interact: ${s.name}`;
    else this.hint = this.closedSign();
  }

  /** Sets what the castle shows of the Kingdom's state: the signs' props and the members at work (client/signs_view.ts). */
  setSigns(props: Snapshot["props"], figures: Snapshot["fighters"]): void {
    this.signProps = props;
    this.props.length = this.baseProps;
    this.props.push(...this.growth, ...props);
    this.workers = figures;
  }

  /** Sets the castle's levels (building id to level): the table in the hall shows each building at its look. */
  setGrowth(levels: Record<string, number>): void {
    setGrowthLevels(levels);
    const t = this.layout.table;
    this.growth = tableProps({ x: t.position.x, y: t.position.y, w: t.size.x, h: t.size.y }, levels);
    this.props.length = this.baseProps;
    this.props.push(...this.growth, ...this.signProps);
  }

  /** Holds the character where it stands (px) while it works: a swing's lunge is not allowed to carry it out of the yard. */
  hold(at: { x: number; y: number }): void { this.sim.fighters[0].pos = new G.V2i(at.x * 100, at.y * 100); }

  /** Whether the character stands in the training pen. */
  inPen(): boolean { const f = this.feet(); return !!this.layout.in_pen(new G.V2i(f.x, f.y)); }

  /** Feet in px. */
  feet(): { x: number; y: number } {
    const p = this.sim.fighters[0].pos;
    return { x: Math.trunc(p.x / 100), y: Math.trunc(p.y / 100) };
  }

  /** The place whose area holds the character's feet (the layout's spots), or null. */
  spot(): Spot | null {
    const f = this.feet();
    for (const s of this.layout.spots()) {
      if (isSpotParked(String(s.get("id")))) continue;
      const r = s.get("area");
      if (f.x >= r.position.x && f.x < r.position.x + r.size.x && f.y >= r.position.y && f.y < r.position.y + r.size.y) {
        return { id: String(s.get("id")), name: String(s.get("name")), area: { x: r.position.x, y: r.position.y, w: r.size.x, h: r.size.y } };
      }
    }
    return null;
  }

  /** The centre of a place's area in px (the Helper's hum is heard by the distance to it), or null. */
  spotCenter(id: string): { x: number; y: number } | null {
    for (const s of this.layout.spots()) if (String(s.get("id")) === id) { const r = s.get("area"); return { x: r.position.x + r.size.x / 2, y: r.position.y + r.size.y / 2 }; }
    return null;
  }

  /** The sign of a parked place under the feet ("The road is closed"), or "". */
  private closedSign(): string {
    const f = this.feet();
    for (const s of this.layout.spots()) {
      const sign = parkedSign(String(s.get("id")));
      if (!sign) continue;
      const r = s.get("area");
      if (f.x >= r.position.x && f.x < r.position.x + r.size.x && f.y >= r.position.y && f.y < r.position.y + r.size.y) return sign;
    }
    return "";
  }

  snapshot(): Snapshot {
    const s = this.builder.build(this.sim);
    const me = s.fighters[0];
    const tick = Number(this.sim.tick), lit = this.spot()?.id ?? "";
    const figures = this.npcs.fighters.map((f, i) => this.alive(f, this.npcs.ids[i], tick, me, lit));
    const fr = this.friends?.();
    return { ...s, fighters: [...s.fighters, ...figures, ...this.workers, ...(fr?.fighters ?? [])], props: fr ? [...s.props, ...fr.props] : s.props, hud: s.hud && { ...s.hud, boss: undefined, party: undefined, noCombat: !this.inPen() } };
  }

  /** One NPC with its life this tick (client/npc_motion.ts): breathing, pacing, its act as a swing, turning to the player when he is near. */
  private alive(f: Snapshot["fighters"][number], id: string, tick: number, me: { x: number; y: number }, litSpot: string): Snapshot["fighters"][number] {
    const home = this.homes.get(f.id) ?? { x: f.x / 100, y: f.y / 100 };
    this.homes.set(f.id, home);
    const life = npcLife(id, tick, home, { x: me.x / 100, y: me.y / 100 }, litSpot !== "" && this.npcs.spots.some((s) => s.id === litSpot && s.name === f.name));
    const swing = life.act > 0 && f.weapon ? { kind: "swing" as const, phase: life.act < 0.45 ? ("startup" as const) : life.act < 0.6 ? ("active" as const) : ("recovery" as const), t: life.act, phaseT: life.act, rung: 2 } : undefined;
    return { ...f, x: (home.x + life.dx) * 100, y: (home.y + life.dy) * 100, facing: life.facing, moving: life.moving, speed: life.moving ? 40 : 0, size: f.size * (1 + life.breath), action: swing };
  }
  private homes = new Map<number, { x: number; y: number }>();

  get spots(): NpcSpot[] { return this.npcs.spots; }
}
