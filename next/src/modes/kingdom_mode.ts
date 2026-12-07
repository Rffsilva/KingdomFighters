// The Kingdom as one client Mode: the courtyard (walk the castle, use the spots) and the dungeon descents (six dungeons of three floors,
// the Deep) on the Shell. The character and the chest are saved in the browser (local first, src/client/local_save.ts): the game pays
// XP, gold and loot here. Spots open the menu screens (src/ui/screens) over the scene; the Gatekeeper's Descent chooser starts a floor.
import { doorHref } from "../client/back";
import * as G from "../gd/runtime";
import { AccountVault } from "../game/account_vault";
import { DeepRules } from "../game/deep_rules";
import { DungeonRun } from "../game/dungeon_run";
import { AccountChest } from "../sim/account_chest";
import { ChestRoller } from "../sim/chest_roller";
import type { SimInput } from "../sim/sim_input";
import type { ClientInput, Snapshot } from "../client/contract";
import { loadSave, newSheet, writeSave, type Save } from "../client/local_save";
import type { Mode, Shell } from "../client/shell";
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";
import { screensFor } from "../ui";
import { Game } from "../ui/views/game";
import { Courtyard, type Spot } from "./courtyard";
import { DungeonScene } from "./dungeon";
import { QuestBook } from "../game/quest_book";
import { questLogScreen } from "./quest_log";
import { markTour, questContext, tourStopOf } from "./progress_store";
import { itemName } from "./rewards";
import { isYard, TradeDeskLocal, WorkSession } from "./work";

export interface RunSummary { xp: number; levels: number; gold: number; items: string[]; first: boolean; theme: string; floor: number; deep: number }

/** What the chest pays when a floor is cleared and the character opens it: XP to the sheet, gold and gear to the chest, the clear recorded. */
export function payChest(save: Save, d: Pick<DungeonScene, "run" | "runner" | "sim">, seat = 0): RunSummary {
  const run = d.run, runner = d.runner, sheet = save.sheet;
  runner.open_chest(seat, true);
  const xp = runner.xp_of(seat);
  const cfg = G.res("res://data/loot/chest_config.tres"), pool = G.res("res://data/loot/gear_pool.tres");
  const inTime = !!runner.cleared_in_time();
  const levels = sheet.gain_xp(xp, AccountVault.rules(), G.res("res://data/xp_config.tres"));
  let first = false;
  if (run.depth > 0) first = !!DeepRules.record(sheet, run.depth, inTime).get("first");
  else first = !!run.record_clear(sheet);
  const loot = ChestRoller.roll(cfg, pool, run.level, run.monster_level, sheet.archetype, run.seed_value, seat, !!runner.boss_room_cleared(), sheet.fighter_stats(),
    run.theme.fighters_guarding(run.level), runner.boss_unit_id(), 0, [], new G.GDDict(), false, run.depth, first, new G.GDDict());
  const result = save.chest.receive(loot, cfg);
  const pickedGold = Number(d.sim.gold ?? 0);
  save.chest.gold += pickedGold;
  const items = (loot.gear ?? []).map(itemName);
  return { xp, levels, gold: Number(result.get("gold") ?? 0) + pickedGold, items, first, theme: String(run.theme.name), floor: run.floor_number(), deep: run.depth };
}

/** Spots that are doors to the other modes' pages (the site root): the Open World gate, the Survive door, the Marshal's battles, the Pit Marshal's duels. */
export const DOORS: Record<string, string> = { open_world: "world.html", arena: "survivor.html", marshal: "battles.html", duel_pit: "training.html?mode=duel", online: "online.html" };

/** The courtyard stop -> the menu that opens there (the same menus as hub.html, on the shared save). */
const SCREENS: Record<string, (s: ReturnType<typeof screensFor>) => Screen> = {
  armory: (s) => s.armory(), book: (s) => s.skillBook(), blacksmith: (s) => s.blacksmith(), gambler: (s) => s.gambler(), kingdom_bank: (s) => s.bank(),
  trainer: (s) => s.trainer(), weapon_master: (s) => s.weaponMaster(), throne: (s) => s.castle(), table: (s) => s.castle(), tree: (s) => s.castle(), roll: (s) => s.castle(),
  helper: (s) => s.info(), wardrobe: (s) => s.creator(),
};

const DUNGEON_TRACKS = new Set(["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost", "hall", "scrapmoor"]);

export class KingdomMode implements Mode {
  title = "Kingdom";
  /** The courtyard's tune, a dungeon's own (its theme id, else the battle track), as the Godot game plays them. */
  get music(): string {
    if (this.scene instanceof DungeonScene) return DUNGEON_TRACKS.has(this.scene.themeId) ? this.scene.themeId : "battle";
    return "courtyard";
  }
  private scene: Courtyard | DungeonScene | null = null;
  private save: Save;
  private menuGame: Game | null = null;
  private cast: Record<string, any>;
  /** The newest input of the player, kept by the page (the Shell hands Modes only the SimInput). */
  lastInput: ClientInput | null = null;
  private edge = 0;
  summary: RunSummary | null = null;
  private freeze = 0;
  private questTicks = 0;
  /** Lines for the page to show for a while (a quest finished and paid). */
  toasts: string[] = [];
  private work: WorkSession | null = null;
  private workAt: { x: number; y: number } | null = null;

  constructor(private shell: Shell, cast: Record<string, any>, private entry: { theme?: number; floor?: number; deep?: number; seed?: number; at?: string } = {}, save?: Save) {
    this.cast = cast;
    this.save = save ?? loadSave() ?? { sheet: newSheet("barbarian", 1), chest: new AccountChest() };
  }

  get character(): any { return this.save.sheet; }

  private preset(): any {
    const cat = G.res("res://data/training_catalog.tres");
    return this.save.sheet.to_preset(cat.presets, G.res("res://data/fighters/player.tres"));
  }

  restart(): void {
    const e = this.entry;
    this.entry = {};
    if (e.deep !== undefined) this.enterDeep(e.deep, e.seed);
    else if (e.theme !== undefined) this.enterDungeon(e.theme, e.floor ?? 1, e.seed);
    else this.enterCourtyard(e.at ? this.spotPoint(e.at) : undefined);
  }

  /** A spot's id ("gatekeeper", "armory"...) as a point just in front of it, in px. */
  private spotPoint(id: string): { x: number; y: number } | undefined {
    const layout = G.res("res://data/kingdom/courtyard.tres");
    for (const s of layout.spots()) if (String(s.get("id")) === id) { const r = s.get("area"); return { x: r.position.x + Math.trunc(r.size.x / 2), y: r.position.y + r.size.y - 4 }; }
    return undefined;
  }

  private members(): any[] { return [G.dict([["name", String(this.save.sheet.name)], ["level", this.save.sheet.level]])]; }

  enterCourtyard(at?: { x: number; y: number }): void {
    this.summary = null;
    this.scene = new Courtyard(this.preset(), this.cast, at, Number(this.save.chest.gold ?? 0));
    this.freeze = 20;
    void this.shell.prepare();
  }

  enterDungeon(theme: number, floor: number, seed?: number): void {
    const t = DungeonRun.THEMES[theme];
    const run = new DungeonRun(t, t.level_of_floor(floor), seed ?? DungeonRun.random_seed(), this.members(), 0);
    this.scene = new DungeonScene(run, this.preset());
    this.summary = null;
    this.shell.menu.closeAll();
    this.freeze = 20;
    void this.shell.prepare();
  }

  enterDeep(depth: number, seed?: number): void {
    const run = DungeonRun.deep(depth, seed ?? DungeonRun.random_seed(), this.members());
    this.scene = new DungeonScene(run, this.preset());
    this.summary = null;
    this.shell.menu.closeAll();
    this.freeze = 20;
    void this.shell.prepare();
  }

  step(input: SimInput): void {
    const sc = this.scene!;
    const pressed = this.lastInput?.pressed;
    // One press is one use, even when the frame runs several ticks.
    const consume = () => { if (this.lastInput) this.lastInput.pressed.interact = false; };
    if (this.freeze > 0) this.freeze--;
    if (sc instanceof Courtyard && ++this.questTicks >= 120) { this.questTicks = 0; this.finishQuests(); }
    if (sc instanceof Courtyard) {
      if (sc.inPen()) { markTour("pen"); this.save.sheet.note_quest("visit_pen"); }
      const w = this.work;
      const spot0 = sc.spot();
      if (w?.active) {
        // Working: Interact is the clean press; moving, Dodge or leaving the yard stops it and pays.
        const press = !!pressed?.interact;
        consume();
        const ev = w.step(press, input.move_dir !== -1, !!input.dodge, spot0?.id !== w.yard);
        const stroke = ev.some((e) => e.kind === "stroke");
        sc.step(input, stroke);
        if (this.workAt) sc.hold(this.workAt);
        if (ev.some((e) => e.kind === "stopped")) w.desk.flush();
        sc.hint = w.active ? w.hint() : sc.hint;
        return;
      }
      sc.step(input);
      if (pressed?.interact && !this.freeze) {
        consume();
        if (spot0 && isYard(spot0.id)) {
          const desk = new TradeDeskLocal(this.save.chest, () => writeSave(this.save));
          this.work = new WorkSession(desk);
          this.work.start(spot0.id);
          this.workAt = sc.feet();
        } else if (spot0) this.useSpot(spot0, sc);
      }
      if (this.work && !this.work.active) { sc.hint = this.work.floats.length ? this.work.floats[this.work.floats.length - 1].text : sc.hint; this.work.step(false, false, false); }
    } else {
      sc.step(input);
      if (pressed?.interact && !this.freeze && sc.outcomeTicks > 30) {
        consume();
        if (sc.outcome === "cleared" && sc.atChest()) this.finish(sc);
        else if (sc.outcome === "fell") this.leaveDungeon();
      }
      if (pressed?.menu) { /* the shell opens the pause menu */ }
    }
  }

  private finish(sc: DungeonScene): void {
    this.summary = payChest(this.save, sc);
    writeSave(this.save);
    this.shell.menu.push(this.summaryScreen(this.summary));
    this.shell.input.enabled = false;
  }

  private leaveDungeon(): void {
    this.enterCourtyard({ x: 610, y: 740 });
  }

  /** What the cleared floor paid, shown over the scene; closing it returns to the courtyard's Descent hall. */
  private summaryScreen(s: RunSummary): Screen {
    const lines = [
      h("div.big", { style: { fontSize: "22px" } }, s.deep ? `The Deep, Depth ${s.deep}` : `${s.theme}, floor ${s.floor}`),
      h("div", null, `+${s.xp} XP`, s.levels > 0 ? `  (level up x${s.levels})` : ""),
      h("div", null, `+${s.gold} gold`),
      ...s.items.map((n) => h("div", null, "• ", n)),
      s.first ? h("div.muted", null, "First clear.") : null,
    ];
    return { title: "Floor cleared", el: h("div.col", null, ...lines, h("button.btn", { "data-f": true, onclick: () => { this.shell.menu.closeAll(); this.shell.input.enabled = true; this.leaveDungeon(); } }, "Back to the castle")), hints: [{ key: "A", label: "Continue" }], onBack: () => true };
  }

  private useSpot(spot: Spot, sc: Courtyard): void {
    markTour(tourStopOf(spot.id));
    this.save.sheet.note_quest(`visit_${tourStopOf(spot.id)}`);
    if (spot.id === "helper") this.save.sheet.note_quest("met_helper");
    const shell = this.shell;
    const open = (screen: Screen) => { shell.input.enabled = false; shell.menu.push(screen); };
    if (spot.id === "gatekeeper") return open(this.descent());
    const door = DOORS[spot.id];
    if (door) { writeSave(this.save); location.href = doorHref(door); return; }
    const make = SCREENS[spot.id];
    if (make) {
      const game = new Game(this.save.sheet);
      game.chest = this.save.chest;
      this.menuGame = game;
      return open(make(screensFor(game, shell.menu)));
    }
    void sc;
    open({ title: spot.name, el: h("div.col", null, h("p", null, `${spot.name} is not built in the new client yet.`)), hints: [{ key: "B", label: "Back" }] });
  }

  /** The Gatekeeper: pick a dungeon and floor (unlocked ones), or the Deep. */
  private descent(): Screen {
    const sheet = this.save.sheet;
    const rows: HTMLElement[] = [];
    DungeonRun.THEMES.forEach((t: any, i: number) => {
      const open = DungeonRun.dungeon_open(sheet, i);
      const floors: HTMLElement[] = [];
      for (let f = 1; f <= t.floor_count(); f++) {
        const ok = DungeonRun.floor_open(sheet, i, f);
        floors.push(h("button.btn", { "data-f": true, disabled: ok ? null : true, onclick: () => this.enterDungeon(i, f) }, `Floor ${f}`));
      }
      rows.push(h("div.row", { style: { alignItems: "center", gap: "12px" } }, h("b", { style: { width: "190px" } }, String(t.name), open ? "" : "  (locked)"), ...floors));
    });
    if (DeepRules.unlocked(sheet)) {
      const top = DeepRules.open_depth(sheet);
      const buttons: HTMLElement[] = [];
      for (let d = 1; d <= top; d++) buttons.push(h("button.btn", { "data-f": true, onclick: () => this.enterDeep(d) }, `Depth ${d}`));
      rows.push(h("div.row", { style: { alignItems: "center", gap: "12px", flexWrap: "wrap" } }, h("b", { style: { width: "190px" } }, "The Deep"), ...buttons));
    }
    return { title: "The Descent", el: h("div.col", null, ...rows), hints: [{ key: "A", label: "Descend" }, { key: "B", label: "Back" }] };
  }

  pauseEntries(): { label: string; screen: () => Screen }[] {
    const out = [] as { label: string; screen: () => Screen }[];
    if (this.scene instanceof DungeonScene) out.push({ label: "Leave the dungeon", screen: () => ({ title: "Leave", el: h("div.col", null, h("button.btn", { "data-f": true, onclick: () => { this.shell.menu.closeAll(); this.leaveDungeon(); } }, "Back to the castle (no reward)")), hints: [{ key: "B", label: "Back" }] }) });
    out.push({ label: "Quests", screen: () => questLogScreen(this.save, () => writeSave(this.save)) });
    out.push({ label: "New character", screen: () => this.newCharacter() });
    return out;
  }

  private newCharacter(): Screen {
    const kinds = ["barbarian", "wizard", "ranger", "cleric", "gladiator", "crusader", "druid", "assassin", "scholar", "monk"];
    const level = Number(new URLSearchParams(location.search).get("level") ?? 1);
    return { title: "New character", el: h("div.row", { style: { flexWrap: "wrap", gap: "10px" } }, ...kinds.map((k) => h("button.btn", { "data-f": true, onclick: () => {
      this.save = { sheet: newSheet(k, level, k[0].toUpperCase() + k.slice(1)), chest: this.save.chest };
      writeSave(this.save);
      this.shell.menu.closeAll();
      this.enterCourtyard();
    } }, k))), hints: [{ key: "A", label: "Start over as" }, { key: "B", label: "Back" }] };
  }

  onResume(): void {
    this.shell.input.enabled = true;
    const g = this.menuGame; // a menu may have replaced the character (New family) or changed gear
    if (g) { this.save = { sheet: g.sheet, chest: g.chest }; writeSave(this.save); this.menuGame = null; }
    // Gear, Skills or the family may have changed: the courtyard is made again where the character stands.
    if (this.scene instanceof Courtyard) this.enterCourtyard(this.scene.feet());
  }
  /** Quests whose goal is met are done and paid (QuestBook.refresh: the chain in order, then the side quests taken). */
  private finishQuests(): void {
    try {
      const done = [...QuestBook.refresh(this.save.sheet, questContext(this.save.chest))];
      if (!done.length) return;
      for (const q of done) this.toasts.push(`Quest done: ${q.title}  (${q.reward_text()})`);
      writeSave(this.save);
    } catch (e) { console.warn("quests", e); }
  }

  /** The tracked quest as two lines for the note at the top (QuestBook.tracker_lines; the tutorial and tour progress are not read here, so those goals show 0). */
  tracker(): string[] {
    if (this.scene instanceof DungeonScene) return ["", ""]; // the quest note is the courtyard's: a dungeon floor shows its own hint
    try {
      const ctx = questContext(this.save.chest);
      const t = QuestBook.tracker_lines(this.save.sheet, ctx);
      return [String(t[0] ?? ""), String(t[1] ?? "")];
    } catch { return ["", ""]; }
  }

  /** The dungeon's minimap data (null in the courtyard). */
  minimap() { return this.scene instanceof DungeonScene ? this.scene.minimap() : null; }
  snapshot(): Snapshot { return this.scene!.snapshot(); }
  playerShield(): boolean { return !!this.scene!.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.scene!.sim.fighters[0].pos; return [p.x / 100, p.y / 100]; }
}
