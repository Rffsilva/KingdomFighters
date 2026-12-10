// The Kingdom as one client Mode: the courtyard (walk the castle, use the spots) and the dungeon descents (six dungeons of three floors,
import { titleUrl } from "../client/back";
// the Deep) on the Shell. The character and the chest are saved in the browser (local first, src/client/local_save.ts): the game pays
// XP, gold and loot here. Spots open the menu screens (src/ui/screens) over the scene; the Gatekeeper's Descent chooser starts a floor.
import { doorHref } from "../client/back";
import { sayButtons } from "../client/input";
import * as G from "../gd/runtime";
import { AccountVault } from "../game/account_vault";
import { DeepRules } from "../game/deep_rules";
import { DungeonRun } from "../game/dungeon_run";
import { AccountChest } from "../sim/account_chest";
import { KingdomState } from "../sim/kingdom_state";
import { ChestRoller } from "../sim/chest_roller";
import { XpRules } from "../sim/xp_rules";
import type { SimInput } from "../sim/sim_input";
import type { ClientInput, Snapshot } from "../client/contract";
import { loadRoster, loadSave, newSheet, writeSave, type Save } from "../client/local_save";
import type { Mode, Shell } from "../client/shell";
import { h, icon } from "../ui/dom";
import "../ui/review_b.css";
import { bossPortrait } from "../client/icons";
import type { Screen } from "../ui/stack";
import { screensFor } from "../ui";
import { Game } from "../ui/views/game";
import { Courtyard, type Spot } from "./courtyard";
import { DungeonScene } from "./dungeon";
import * as Quests from "./quests";
import { autoSpendOnLevel, archetypeName } from "./auto_spend";
import { helperScreen } from "../ui/screens/helper";
import { questLogScreen } from "./quest_log";
import { markTour, questContext, tourStopOf } from "./progress_store";
import { gearLines, itemName, WORN_MARK, xpGiven } from "./rewards";
import { dungeonPerks, settleFed, xpTenthsPay } from "./feast";
import { setTreeBoard } from "../client/courtyard_growth";
import { workView } from "../client/courtyard_work_view";
import { isYard, LOCAL_MEMBER, TradeDeskLocal, WorkSession } from "./work";
import { ResultOverlay } from "./result_overlay";
import { arrowAngle, courtyardTip, GuideOverlay, nextText, spotFor, takeTip } from "./guidance";
import { heldLand } from "./keep_pages";
import { timelineData, timelineScreen } from "./timeline_page";
import { treeOpen } from "../ui/views/keep";
import { castleSigns, signNear, type CastleSigns } from "./castle_signs";
import { reportDeed, SharedKingdom } from "./shared_kingdom";
import type { CourtyardRoom } from "./courtyard_room";
import { deedsScreen } from "./deeds_screen";
import { signViews, type Register } from "../client/signs_view";
import { sfx, tune } from "../client/sfx";
import { armoryWarning, lootTiles, markWorn, revealOf, type Reveal } from "./chest_reveal";
import { castleLevels } from "../client/castle_growth";
import { heard, LULLABY } from "../client/sound_score";
import { bedFor, chestOpened, workStroke } from "./mode_sounds";
import { TourDriver } from "./tour_driver";
import { FightNotes } from "./fight_notes";
import { askCombatCard, combatAskDue } from "./combat_ask";
import { tourEnv } from "./tour_env";
import { payTally } from "./skill_xp";
import { closedReason } from "./stop_reveal";
import { yardMap, type YardMapData } from "./courtyard_minimap";
import { isSpotParked } from "./parked";

export interface RunSummary { notes?: string[]; reveal?: Reveal; rarities?: number[]; xp: number; levels: number; gold: number; items: string[]; first: boolean; theme: string; floor: number; deep: number; inTime?: boolean; opened?: boolean }

/** The floor a new family's first character starts on: the Crypt's first floor, always the same map (a short walk to the first pack). */
export const FIRST_FIGHT = { theme: 0, floor: 1, seed: 20 };
/** Where "Try again" goes after a fall: the same floor (or Depth) of the same dungeon. */
export function retryTarget(run: any): { theme: number; floor: number; deep: number } {
  const deep = Number(run.depth ?? 0);
  return { theme: deep ? -1 : DungeonRun.THEMES.indexOf(run.theme), floor: deep ? 0 : Number(run.floor_number()), deep };
}
/** Ticks between two payments of the XP a run's kills earned. */
const BANK_TICKS = 30;

/** What the chest pays when a floor is cleared and the character opens it: XP to the sheet, gold and gear to the chest, the clear recorded. */
export function payChest(save: Save, d: Pick<DungeonScene, "run" | "runner" | "sim">, seat = 0, banked = 0): RunSummary {
  const run = d.run, runner = d.runner, sheet = save.sheet;
  runner.open_chest(seat, true);
  const xp = runner.xp_of(seat);
  const cfg = G.res("res://data/loot/chest_config.tres"), pool = G.res("res://data/loot/gear_pool.tres");
  const inTime = !!runner.cleared_in_time();
  // `banked` of it was already paid on the way (the kills, see KingdomMode.bankXp): only the rest is paid here.
  const levels = sheet.gain_xp(Math.max(0, xp - banked), AccountVault.rules(), G.res("res://data/xp_config.tres"), xpTenthsPay(save.chest));
  autoSpendOnLevel(sheet, Number(levels));
  let first = false;
  let opened = false;
  if (run.depth > 0) { const rec = DeepRules.record(sheet, run.depth, inTime); first = !!rec.get("first"); opened = !!rec.get("opened"); }
  else first = !!run.record_clear(sheet);
  const loot = ChestRoller.roll(cfg, pool, run.level, run.monster_level, sheet.archetype, run.seed_value, seat, !!runner.boss_room_cleared(), sheet.fighter_stats(),
    run.theme.fighters_guarding(run.level), runner.boss_unit_id(), 0, [], new G.GDDict(), false, run.depth, first, dungeonPerks(save.chest, run.depth > 0));
  const result = save.chest.receive(loot, cfg);
  const pickedGold = Number(d.sim.gold ?? 0);
  save.chest.gold += pickedGold;
  const reveal = revealOf(save, loot, cfg);
  const items = gearLines(save, [...(loot.gear ?? [])]); // a better piece is worn at once
  markWorn(reveal, items, WORN_MARK);
  return { reveal, rarities: [...(loot.gear ?? [])].map((g: any) => Number(g.rarity ?? 0)), xp: xpGiven(save, xp), levels, gold: Number(result.get("gold") ?? 0) + pickedGold, items, first, theme: String(run.theme.name), floor: run.floor_number(), deep: run.depth, inTime, opened };
}

/** Spots that are doors to the other modes' pages (the site root): the Open World gate, the Survive door, the Marshal's battles, the Pit Marshal's duels. */
export const DOORS: Record<string, string> = { open_world: "world.html", arena: "survivor.html", marshal: "battles.html", duel_pit: "training.html?mode=duel", online: "online.html", stands: "training.html?mode=duel", duel0: "training.html?mode=duel", duel1: "training.html?mode=duel" };

/** The courtyard stop -> the menu that opens there (the same menus as hub.html, on the shared save). */
const SCREENS: Record<string, (s: ReturnType<typeof screensFor>) => Screen> = {
  armory: (s) => s.armory(), book: (s) => s.skillBook(), blacksmith: (s) => s.blacksmith(), gambler: (s) => s.gambler(), kingdom_bank: (s) => s.bank(),
  trainer: (s) => s.trainer(), weapon_master: (s) => s.weaponMaster(), throne: (s) => s.castle("Throne"), table: (s) => s.castle("Buildings"), tree: (s) => s.castle("Tree"), roll: (s) => s.castle("Roll"),
  wardrobe: (s) => s.wardrobe(), open_world: (s) => s.worldDesk(),
};

/** What a dish adds to a run's pay, as the Godot table says it (courtyard.gd _dish_pay). */
export function dishPay(kind: unknown): string {
  switch (String(kind)) { case "gold": return "gold"; case "cart": return "goods in carts"; case "xp": return "XP"; case "renown": return "Renown"; }
  return "";
}

/** Ticks between two looks at the Kingdom for the courtyard's signs (a time on a sign's line may be this stale). */
const SIGN_TICKS = 120;

/** Whether a theme and floor from an address name a real dungeon floor (a wrong one starts in the courtyard, never on an error page). */
export function validFloor(theme: number, floor: number): boolean {
  const t = DungeonRun.THEMES[theme];
  return !!t && Number.isInteger(floor) && floor >= 1 && floor <= Number(t.floor_count());
}

/** The Kingdom's Great Tree ranks as a plain record (passive id to rank) for the hall's tapestry. */
function treeRanksPlain(k: any): Record<string, number> {
  const r = k.tree_ranks(), out: Record<string, number> = {};
  for (const id of r.keys()) out[String(id)] = Number(r.get(id));
  return out;
}

export class KingdomMode implements Mode {
  title = "Kingdom";
  /** The courtyard's tune, a dungeon's own (its theme id, else the battle track), as the Godot game plays them. */
  get music(): string {
    if (this.scene instanceof DungeonScene) return this.scene.sounds.track;
    return "courtyard";
  }
  /** The place's ambience bed: the dungeon theme's, the courtyard's own. */
  get ambience(): string { return this.scene instanceof DungeonScene ? bedFor(this.scene.themeId) : "courtyard"; }
  private scene: Courtyard | DungeonScene | null = null;
  /** The dish the cook picked at the hearth for the next pot (kept between visits). */
  private dishPick = "";
  save: Save;
  /** The Online Kingdom's room this courtyard walks in (set by kingdom_main when signed in to a Kingdom; null = the solo courtyard). */
  room: CourtyardRoom | null = null;
  private menuGame: Game | null = null;
  private cast: Record<string, any>;
  /** The hearth's dish picker for the page's own "Dish" button on a phone (the Special buttons are hidden outside the pen). */
  atHearth(): boolean { const sc = this.scene; return sc instanceof Courtyard && (this.work?.active ? this.work.yard === "hearth" : sc.spot()?.id === "hearth"); }
  /** The next dish the cook may pick for the next pot (Special 1 at the hearth, or the page's button). */
  pickDish(): void {
    if (!this.atHearth()) return;
    const w = this.work;
    const desk = w?.active ? w.desk : new TradeDeskLocal(this.save.chest);
    desk.picked = this.dishPick;
    const said = desk.cycleDish();
    this.dishPick = desk.picked;
    if (w?.active) w.desk.picked = this.dishPick;
    if (said) this.toasts.push(said);
  }
  /** The newest input of the player, kept by the page (the Shell hands Modes only the SimInput). */
  lastInput: ClientInput | null = null;
  private edge = 0;
  summary: RunSummary | null = null;
  private freeze = 0;
  private questTicks = 0;
  /** Lines for the page to show for a while (a quest finished and paid). */
  toasts: string[] = [];
  /** XP of this run already on the sheet, and the levels it gave (kills pay as they fall; the chest pays the rest). */
  private banked = 0;
  private runLevels = 0;
  private work: WorkSession | null = null;
  private workAt: { x: number; y: number } | null = null;
  private fallCard = new ResultOverlay();
  private guide = new GuideOverlay();
  /** The Kingdom tour and the first steps (tour_driver.ts), the closed signs of stops a new character has not earned (stop_reveal.ts). */
  private tour: TourDriver;
  private notes = new FightNotes();
  private guideTicks = 0;
  /** The shared castle (docs/design/shared-castle.md): the Online Kingdom when this browser is signed in (else the device's own shows),
   *  what the courtyard shows of it now, and where the page registers the signs' pictures. */
  shared: SharedKingdom | null = null;
  signs: CastleSigns | null = null;
  signRegister: Register = null;
  private signKey = "";
  private signTicks = 0;
  /** Unix seconds; the tests set it. */
  clock: () => number = () => Math.floor(Date.now() / 1000);

  constructor(private shell: Shell, cast: Record<string, any>, private entry: { theme?: number; floor?: number; deep?: number; seed?: number; at?: string; firstFight?: boolean } = {}, save?: Save) {
    this.cast = cast;
    this.save = save ?? loadSave() ?? { sheet: newSheet("barbarian", 1), chest: new AccountChest() };
    this.tour = new TourDriver(shell, tourEnv(() => this.save.sheet), (line) => this.toasts.push(line), () => this.shell.input.device === "touch" ? "Use" : this.shell.input.legend("interact") || "Interact");
    this.shared = SharedKingdom.fromBrowser();
    if (this.shared) { this.shared.onChange = () => { this.signTicks = SIGN_TICKS; }; void this.shared.start(); }
  }

  /** The Kingdom the castle shows: the Online one once the server has answered, else the device's. */
  kingdomShown(): any { return this.preview ?? this.shared?.realm ?? this.save.chest.realm; }
  private preview: any = null;
  private growthKey = "";
  private growthFor: Courtyard | null = null;
  /** Shows a Kingdom given as `realm_get` answers it instead of the saved one (the look book's shots and the tests); null goes back. */
  showKingdom(plain: unknown): void {
    this.preview = plain ? KingdomState.from_dict(G.fromPlain(plain)) : null;
    if (this.scene instanceof Courtyard) this.refreshSigns(this.scene, true);
  }

  /** Reads the Kingdom again and, when what it shows changed, hands the courtyard its signs and the members at work. */
  refreshSigns(sc: Courtyard, force = false): void {
    const online = !!this.shared?.realm;
    // The device's own Kingdom is brought up to the clock first: goods the farms made and orders that ran out while nobody opened the table are real, the signs must show them.
    const shown = this.kingdomShown();
    if (shown === this.save.chest.realm) { try { shown.settle(this.clock(), G.res("res://data/kingdom/castle_config.tres")); } catch { /* the signs show what there is */ } }
    const cs = castleSigns(this.kingdomShown(), sc.layout, this.clock(), online ? this.shared!.member : "me");
    this.signs = cs;
    const lv = castleLevels(this.kingdomShown()), lk = JSON.stringify(lv);
    if (force || lk !== this.growthKey || sc !== this.growthFor) { this.growthKey = lk; this.growthFor = sc; sc.setGrowth(lv); }
    { const g = new Game(this.save.sheet); g.chest = this.save.chest; setTreeBoard(treeOpen(g, loadRoster().slots) ? treeRanksPlain(this.kingdomShown()) : null); }
    if (!force && cs.key === this.signKey) return;
    this.signKey = cs.key;
    const v = signViews(cs, this.signRegister);
    sc.setSigns(v.props, v.figures);
  }

  get character(): any { return this.save.sheet; }

  private preset(): any {
    const cat = G.res("res://data/training_catalog.tres");
    return this.save.sheet.to_preset(cat.presets, G.res("res://data/fighters/player.tres"));
  }

  /** The page is closing or going to the background for good: strokes not yet paid and the kills' XP are written now, not lost. */
  onLeave(): void {
    // A menu may have replaced the character or changed gear on its own copy (see onResume): that is the one to write.
    if (this.menuGame) this.save = { sheet: this.menuGame.sheet, chest: this.menuGame.chest };
    this.work?.desk.flush();
    if (this.scene instanceof DungeonScene) this.bankXp(this.scene);
    writeSave(this.save);
  }

  /** In a dungeon the pause menu's Restart tries the floor again; the courtyard has nothing to start again. */
  restartLabel(): string | null { return this.scene instanceof DungeonScene ? "Try the floor again" : null; }

  restart(): void {
    // After the first start, Restart never throws the run away: a dungeon floor is tried again (the kills' XP is kept), the courtyard stays.
    if (this.scene instanceof DungeonScene) { this.retry(); return; }
    if (this.scene instanceof Courtyard) return;
    const e = this.entry;
    this.entry = {};
    if (e.firstFight) this.enterFirstFight();
    else if (e.deep !== undefined && e.deep >= 1 && e.deep <= Number(DeepRules.CONFIG.last_depth)) this.enterDeep(e.deep, e.seed);
    else if (e.theme !== undefined && validFloor(e.theme, e.floor ?? 1)) this.enterDungeon(e.theme, e.floor ?? 1, e.seed);
    else {
      this.enterCourtyard(e.at ? this.spotPoint(e.at) : undefined);
      // The Dungeons door of the launcher (?at=gatekeeper) lands at the Gatekeeper with the floor picker already open.
      if (e.at === "gatekeeper") { this.shell.input.enabled = false; this.shell.menu.push(this.descent()); }
    }
  }

  /** A spot's id ("gatekeeper", "armory"...) as a point just in front of it, in px. */
  private spotPoint(id: string): { x: number; y: number } | undefined {
    const layout = G.res("res://data/kingdom/courtyard.tres");
    for (const s of layout.spots()) if (String(s.get("id")) === id) { const r = s.get("area"); return { x: r.position.x + Math.trunc(r.size.x / 2), y: r.position.y + r.size.y - 4 }; }
    return undefined;
  }

  private members(): any[] { return [G.dict([["name", String(this.save.sheet.name)], ["level", this.save.sheet.level]])]; }

  enterCourtyard(at?: { x: number; y: number }): void {
    this.fallCard.hide(); this.fallShown = false;
    this.summary = null;
    if (settleFed(this.save.chest)) writeSave(this.save); // a feast read for the run just paid is used up
    this.scene = new Courtyard(this.preset(), this.cast, at, Number(this.save.chest.gold ?? 0));
    this.refreshSigns(this.scene, true);
    this.freeze = 20;
    void this.shell.prepare();
    this.tour.offer();
  }

  /** A new family's first minute: straight into the Crypt's first floor, with a line that says what to press; the courtyard comes after. */
  enterFirstFight(): void {
    this.enterDungeon(FIRST_FIGHT.theme, FIRST_FIGHT.floor, FIRST_FIGHT.seed);
    (this.scene as DungeonScene).coach = (kills) => this.coachLine(kills);
  }

  private coachLine(kills: number): string {
    const inp = this.shell.input, key = (a: string) => inp.legend(a as any);
    if (kills >= 8) return "";
    // The First fight lessons stay at the Helper: here the fight comes first, and the last line is the one rule that keeps a new player alive.
    if (kills >= 4) return "Red marks on the ground: walk out before they land";
    if (inp.device === "touch") return kills < 1 ? "Left thumb moves. The big button attacks" : "The arrow button is the Dodge. The small buttons are your Skills";
    const move = inp.device === "gamepad" ? "Left stick" : inp.legend("move");
    return kills < 1 ? `Move: ${move}    Attack: ${key("normal")}` : `Dodge: ${key("dodge")}    Skills: ${key("special_1")}  ${key("special_2")}  ${key("special_3")}`;
  }

  /** What the fighter did so far counts for their Skills (levels by use, Skill quests, new Skills): written into the sheet, said once. */
  private payTally(sc: DungeonScene): void {
    const p = payTally(sc.tally, this.save.sheet);
    if (!p.changed) return;
    for (const l of p.lines) { this.toasts.push(l); this.skillNotes.push(l); }
    if (p.lines.some((l) => l.startsWith("Learned"))) sfx("skill_learned");
    if (p.lines.length) writeSave(this.save);
  }
  private skillNotes: string[] = [];

  /** Pays the XP the run's kills earned since the last time (the sheet levels up on the way, and a fall or leaving keeps it). */
  private bankXp(sc: DungeonScene): void {
    this.payTally(sc);
    // Once the chest is open its XP is paid with it (payChest): paying the difference again would pay the chest twice.
    if (sc.runner.chest_opened[0]) return;
    const fresh = Number(sc.runner.xp_of(0)) - this.banked;
    if (fresh <= 0) return;
    this.banked += fresh;
    const levels = Number(this.save.sheet.gain_xp(fresh, AccountVault.rules(), G.res("res://data/xp_config.tres"), xpTenthsPay(this.save.chest)));
    const spent = autoSpendOnLevel(this.save.sheet, levels);
    if (spent > 0) this.toasts.push(`Auto-spend put ${spent} stat point${spent === 1 ? "" : "s"} on the ${archetypeName(this.save.sheet)} build.`);
    if (levels > 0) { this.runLevels += levels; sfx("jingle_levelup"); this.toasts.push(`Level up! Level ${this.save.sheet.level}`); writeSave(this.save); }
  }

  enterDungeon(theme: number, floor: number, seed?: number): void {
    const t = DungeonRun.THEMES[theme];
    if (!validFloor(theme, floor)) { this.toasts.push("That floor does not exist."); return; } // a mistyped or old address
    const run = new DungeonRun(t, t.level_of_floor(floor), seed ?? DungeonRun.random_seed(), this.members(), 0);
    this.scene = new DungeonScene(run, this.preset());
    this.banked = 0; this.runLevels = 0; this.skillNotes = [];
    this.summary = null;
    this.shell.menu.closeAll();
    this.freeze = 20;
    void this.shell.prepare();
  }

  enterDeep(depth: number, seed?: number): void {
    const run = DungeonRun.deep(depth, seed ?? DungeonRun.random_seed(), this.members());
    this.scene = new DungeonScene(run, this.preset());
    this.banked = 0; this.runLevels = 0; this.skillNotes = [];
    this.summary = null;
    this.shell.menu.closeAll();
    this.freeze = 20;
    void this.shell.prepare();
  }

  private penMarked = false; // the pen is told to the tour once per entry, not on every tick
  step(input: SimInput): void {
    const sc = this.scene!;
    const pressed = this.lastInput?.pressed;
    // One press is one use, even when the frame runs several ticks.
    const consume = () => { if (this.lastInput) this.lastInput.pressed.interact = false; };
    if (this.freeze > 0) this.freeze--;
    if (sc instanceof Courtyard && this.notes) this.notes.hide();
    if (sc instanceof Courtyard && ++this.questTicks >= 120) { this.questTicks = 0; this.finishQuests(); }
    if (sc instanceof Courtyard && ++this.signTicks >= SIGN_TICKS) { this.signTicks = 0; this.refreshSigns(sc); }
    if (sc instanceof Courtyard) {
      if (!sc.inPen()) this.penMarked = false;
      else if (!this.penMarked) { this.penMarked = true; markTour("pen"); this.save.sheet.note_quest("visit_pen"); }
      const w = this.work;
      workView.session = w; workView.at = w?.active || w?.floats.length ? this.workAt : null;
      const spot0 = sc.spot();
      // The hearth: Special 1 picks the next pot's dish (the cook's choice, as in the Godot courtyard); the pick is kept between visits.
      const hearth = w?.active ? w.yard === "hearth" : spot0?.id === "hearth";
      if (hearth && pressed?.special_1) { if (pressed) pressed.special_1 = false; this.pickDish(); }
      if (w?.active) {
        // Working: Interact is the clean press; moving, Dodge or leaving the yard stops it and pays.
        const press = !!pressed?.interact;
        consume();
        const ev = w.step(press, input.move_dir !== -1, !!input.dodge, spot0?.id !== w.yard);
        const stroke = ev.some((e) => e.kind === "stroke");
        for (const e of ev) if (e.kind === "stroke") workStroke(e.yard, e.clean);
        sc.step(input, stroke);
        if (this.workAt) sc.hold(this.workAt);
        // The friends of the room keep walking on this screen, and mine stays on theirs, while I work.
        this.room?.sync(sc);
        if (ev.some((e) => e.kind === "stopped")) w.desk.flush();
        sc.hint = w.active ? w.hint() : sc.hint;
        // The guide arrow and the tip keep their clock while working: a tip told at the yard ends after its six seconds, the arrow follows the quest.
        if (this.guideTicks < 0 || ++this.guideTicks >= 12) { this.guideTicks = 0; this.updateGuide(sc); }
        return;
      }
      sc.step(input);
      this.room?.sync(sc);
      // A stop a new character has not earned shows its closed sign (stop_reveal.ts); the Kingdom tour's cards come on arrival at a stop.
      const shut = spot0 ? closedReason(spot0.id, this.save.sheet) : "";
      if (shut) sc.hint = shut;
      if (!this.freeze) this.tour.tick(spot0?.id ?? null, sc.inPen());
      // The Helper hums the family's tune, whole: heard only close by (courtyard.gd LULLABY_PX, LULLABY_GAIN).
      const hc = sc.spotCenter("helper"), me = sc.feet();
      tune(LULLABY, hc ? 0.8 * heard(Math.hypot(me.x - hc.x, me.y - hc.y), 460) : 0);
      if (pressed?.interact && !this.freeze) {
        consume();
        if (spot0 && isYard(spot0.id)) {
          const desk = new TradeDeskLocal(this.save.chest, () => writeSave(this.save));
          // The same strokes are told to the Online Kingdom, so the friends see the store fill and who filled it.
          desk.onFlush = (yard, strokes, clean) => {
            void this.shared?.work(yard, strokes, clean); this.signTicks = SIGN_TICKS;
            // The quest log counts the swings, and a swing with a friend in the courtyard (docs/design/quests.md).
            const sheet = this.save.sheet;
            sheet.note_quest("work_strokes", Number(sheet.quest_flags.$get("work_strokes", 0)) + strokes);
            if (this.room?.friends()) sheet.note_quest("party_work");
          };
          desk.picked = this.dishPick;
          this.work = new WorkSession(desk);
          this.work.start(spot0.id);
          this.workAt = sc.feet();
        } else if (spot0) this.useSpot(spot0, sc);
        else if (this.signs && signNear(this.signs.signs, sc.feet())?.kind === "board") { this.shell.input.enabled = false; this.shell.menu.push(deedsScreen(this.signs, this.clock(), this.shared?.realm ? this.shared.name : "")); }
      }
      if (this.guideTicks < 0 || ++this.guideTicks >= 12) { this.guideTicks = 0; this.updateGuide(sc); }
      // Off the spots, the sign the character stands by says what it is and who made it so.
      if (spot0?.id === "hearth" && !w?.active) { const d = new TradeDeskLocal(this.save.chest); d.picked = this.dishPick; const change = this.shell.input.device === "touch" ? " (tap Dish to change)" : ` (${this.shell.input.legend("special_1") || "Special 1"} to change)`; sc.hint = `${sc.hint}   Dish: ${G.res("res://data/kingdom/trade_config.tres").dish_name(d.dish())}${change}`; }
      if (sc.hint === "" && this.signs) { const near = signNear(this.signs.signs, sc.feet()); if (near) sc.hint = `${near.title}: ${near.line}`; }
      // The last pay stays on the line for a while, but never over the prompt of a stop the player has walked to.
      if (this.work && !this.work.active) { if (sc.hint === "" && this.work.floats.length) sc.hint = this.work.floats[this.work.floats.length - 1].text; this.work.step(false, false, false); }
    } else {
      if (this.guideTicks >= 0) { this.guide.hide(); this.guideTicks = -1; }
      sc.step(input);
      this.notes.update(sc.tips, (a) => this.shell.input.legend(a as any), this.shell.input.device === "touch", !this.shell.menu.top);
      if (sc.sim.tick % BANK_TICKS === 0 && !sc.runner.chest_opened[0]) this.bankXp(sc);
      // A quest finished on the floor (a Skill's level, a clear) is paid on the floor, as the Godot dungeon does, not only in the castle.
      if (sc.sim.tick % 120 === 0 && !sc.outcome) this.finishQuests();
      if (pressed?.interact && !this.freeze && sc.outcomeTicks > 30) {
        consume();
        if (sc.outcome === "cleared" && sc.atChest()) this.finish(sc);
        else if (sc.outcome === "fell" && !this.fallCard.press()) this.retry();
      }
      if (this.scene === sc && sc.outcome === "fell" && sc.outcomeTicks > 30) this.showFallCard();
      if (pressed?.menu) { /* the shell opens the pause menu */ }
    }
  }

  private finish(sc: DungeonScene): void {
    // The chest pays once: a second press at it (the card was closed some other way) shows the same card again.
    if (this.summary) { this.shell.menu.push(this.summaryScreen(this.summary)); this.shell.input.enabled = false; return; }
    // The warning at the exit gate: a nearly full Armory sells what does not fit.
    if (!this.gateAsked && armoryWarning(this.shell.menu, this.save, G.res("res://data/loot/chest_config.tres"), () => { this.gateAsked = true; this.finish(sc); }, () => { this.shell.input.enabled = true; })) { this.shell.input.enabled = false; return; }
    this.gateAsked = false;
    this.bankXp(sc);
    this.summary = payChest(this.save, sc, 0, this.banked);
    if (this.summary.levels > 0) sfx("jingle_levelup");
    this.summary.levels += this.runLevels;
    this.summary.notes = [...this.skillNotes];
    chestOpened(this.summary.rarities ?? [], this.summary.gold > 0);
    // The deed for the castle's trophies: the floor's boss, or the Depth.
    const run = sc.run;
    if (run.depth > 0) reportDeed(this.save, "deep", `Depth ${run.depth}`, this.shared, this.clock());
    else if (sc.runner.boss_room_cleared()) {
      const boss = sc.sim.fighters.find((f: any) => f.stats.team !== sc.sim.fighters[0].stats.team && String(f.stats.unit?.resource_path ?? "").endsWith(`/${String(sc.runner.boss_unit_id())}.tres`));
      const name = String(boss?.stats.display_name || String(sc.runner.boss_unit_id()).replace(/_/g, " "));
      if (name) reportDeed(this.save, "boss", name, this.shared, this.clock());
    }
    writeSave(this.save);
    this.shell.menu.push(this.summaryScreen(this.summary));
    this.shell.input.enabled = false;
  }

  /** The fall's card: try the same floor again (a new attempt) or go back to the castle. Interact is "Try again". */
  private showFallCard(): void {
    if (this.fallShown) return;
    this.fallShown = true;
    const sc = this.scene as DungeonScene;
    this.payTally(sc); // the Skills' experience of the floor is in the card
    const lesson = this.lessonLine();
    this.fallCard.show("You fell", false, ["The XP of your kills is kept.", ...this.skillNotes, ...(lesson ? [lesson] : [])], [{ label: "Try again", run: () => this.retry() }, { label: "Back to the castle", run: () => this.leaveDungeon() }]);
    void sc;
  }
  private fallShown = false;
  private gateAsked = false;

  /** The run's one lesson for the end card ("" with Hints off or when nothing stands out): run_coach.ts. */
  private lessonLine(): string {
    const sc = this.scene;
    return sc instanceof DungeonScene && this.shell.settings.values.hints ? sc.lesson.lesson() : "";
  }

  /** Same floor, new attempt (the kills' XP is kept, as on leaving). */
  retry(): void {
    const sc = this.scene;
    if (!(sc instanceof DungeonScene)) return;
    const t = retryTarget(sc.run);
    this.bankXp(sc);
    writeSave(this.save);
    this.fallCard.hide(); this.fallShown = false;
    if (t.deep) this.enterDeep(t.deep);
    else this.enterDungeon(t.theme, t.floor, t.theme === FIRST_FIGHT.theme && t.floor === FIRST_FIGHT.floor && sc.coach ? FIRST_FIGHT.seed : undefined);
  }

  private leaveDungeon(): void {
    this.fallCard.hide(); this.fallShown = false;
    // A fall or leaving keeps the XP of the kills (the chest's is lost).
    if (this.scene instanceof DungeonScene && !this.scene.runner.chest_opened[0]) { this.bankXp(this.scene); writeSave(this.save); }
    this.enterCourtyard({ x: 610, y: 740 });
    // The Combat options are asked once, after the first run (combat_ask.ts).
    if (combatAskDue(true, Number(this.save.sheet.level), this.save.sheet.quests_done)) { this.shell.input.enabled = false; this.shell.menu.push(askCombatCard(this.shell.settings, () => { this.shell.menu.closeAll(); this.shell.input.enabled = true; })); }
  }

  /** What the cleared floor paid, shown over the scene; closing it returns to the courtyard's Descent hall. */
  private summaryScreen(s: RunSummary): Screen {
    const lines = [
      h("div.big", { style: { fontSize: "22px" } }, s.deep ? `The Deep, Depth ${s.deep}` : `${s.theme}, floor ${s.floor}`),
      ...(s.deep ? [h("div.muted", null, s.inTime ? `Cleared in time.${s.opened ? ` Depth ${s.deep + 1} is open.` : ""}` : "Cleared late: nothing new opens.")] : []),
      ...(s.xp > 0 || s.levels > 0 ? [h("div", null, `+${s.xp.toLocaleString("en-US")} XP`, s.levels > 0 ? `  (level up x${s.levels})` : "")] : []),
      h("div", null, `+${s.gold.toLocaleString("en-US")} gold`),
      ...(s.reveal && (s.reveal.pieces.length || s.reveal.jewels.length || s.reveal.goods.length) ? [lootTiles(s.reveal)] : s.items.map((n) => n.endsWith(WORN_MARK)
        ? h("div", null, "• ", n.slice(0, -WORN_MARK.length), h("span", { style: { color: "#7ae08a", marginLeft: "8px" } }, "now worn"))
        : h("div", null, "• ", n))),
      s.first ? h("div.muted", null, "First clear.") : null,
      ...(s.notes ?? []).map((n) => h("div", { "data-skill-note": true }, n)),
      this.lessonLine() ? h("div.muted", { "data-lesson": true, style: { marginTop: "6px" } }, "Lesson: ", this.lessonLine()) : null,
    ];
    // The next floor of the same dungeon, when the clear opened it: one press keeps the fight going, the castle is the other door.
    const sc = this.scene instanceof DungeonScene ? this.scene : null;
    const theme = sc && !s.deep ? DungeonRun.THEMES.indexOf(sc.run.theme) : -1;
    const next = theme >= 0 && s.floor < Number(sc!.run.theme.floor_count()) && DungeonRun.floor_open(this.save.sheet, theme, s.floor + 1) ? s.floor + 1 : 0;
    const close = () => { this.shell.menu.closeAll(); this.shell.input.enabled = true; };
    const castle = h("button.btn", { "data-f": true, onclick: () => { close(); this.leaveDungeon(); } }, "Back to the castle");
    // The Deep goes on the same way: the next Depth, once this clear has opened it.
    const nextDepth = s.deep && s.deep < Number(DeepRules.CONFIG.last_depth) && s.deep + 1 <= Number(DeepRules.open_depth(this.save.sheet)) ? s.deep + 1 : 0;
    const deeper = next ? h("button.btn", { "data-f": true, onclick: () => { close(); this.enterDungeon(theme, next); } }, `Go deeper: floor ${next}`)
      : nextDepth ? h("button.btn", { "data-f": true, onclick: () => { close(); this.enterDeep(nextDepth); } }, `Go deeper: Depth ${nextDepth}`) : null;
    // A first clear is shown the castle first (it has just opened up); after that the next floor is the first button.
    const buttons = s.first || !deeper ? [castle, deeper] : [deeper, castle];
    // The card opens on its first button (a loot tile took the focus first, and A on a tile did nothing).
    (buttons.find((b) => b) as HTMLElement).setAttribute("data-go", "1");
    // The buttons stay at the foot of the card: on a phone held sideways the loot is taller than the screen and they were below the fold.
    const foot = h("div.col", { style: { position: "sticky", bottom: "-10px", background: "var(--void)", padding: "8px 0 4px", marginTop: "4px", zIndex: "1" } }, ...buttons);
    return { title: "Floor cleared", el: h("div.col", null, ...lines, foot), focus: "[data-go]", hints: [{ key: "A", label: "Continue" }], modal: true };
  }

  private useSpot(spot: Spot, sc: Courtyard): void {
    const shut = closedReason(spot.id, this.save.sheet);
    if (shut) { this.toasts.push(shut); return; }
    markTour(tourStopOf(spot.id));
    this.save.sheet.note_quest(`visit_${tourStopOf(spot.id)}`);
    if (spot.id === "helper") this.save.sheet.note_quest("met_helper");
    if (spot.id === "book") {
      sfx("book_open");
      // The lectern was visited: the guide arrow stops sending the player back to it for every new Skill (the Godot book clears the same flag).
      const flags = this.save.sheet.quest_flags;
      if (Number(flags.$get("book_new", 0)) > 0 || Number(flags.$get("book_seen", 0)) === 0) { flags.$erase("book_new"); flags.set("book_seen", 1); writeSave(this.save); }
    }
    const shell = this.shell;
    const open = (screen: Screen) => { shell.input.enabled = false; shell.menu.push(screen); };
    if (spot.id === "gatekeeper") return open(this.descent());
    const door = DOORS[spot.id];
    if (door && spot.id !== "open_world") { writeSave(this.save); location.href = doorHref(door); return; }
    if (spot.id === "tree") {
      const g = new Game(this.save.sheet);
      g.chest = this.save.chest;
      if (!treeOpen(g, loadRoster().slots)) { this.toasts.push("The Great Tree is asleep. A Kingdom level or a fighter of level 30 wakes it."); return; }
    }
    const make = SCREENS[spot.id];
    if (make) {
      const game = new Game(this.save.sheet);
      game.chest = this.save.chest;
      game.onlineKingdom = !!this.shared?.realm;
      this.menuGame = game;
      return open(make(screensFor(game, shell.menu, shell.settings, shell.input)));
    }
    void sc;
    const page = this.keepPage(spot, open);
    if (page) return open(page);
    // A spot nothing is built for shows nothing.
  }

  /** The stops that are not a menu of the shared screens: the Helper, the long table, the hearth, the map table, the Timeline. */
  private keepPage(spot: Spot, open: (s: Screen) => void): Screen | null {
    const sheet = this.save.sheet;
    if (spot.id === "helper") {
      const game = new Game(sheet);
      game.chest = this.save.chest;
      this.menuGame = game;
      const screens = screensFor(game, this.shell.menu, this.shell.settings, this.shell.input), menu = this.shell.menu;
      return helperScreen({ buttons: [
        { label: "Quests", run: () => menu.push(questLogScreen(this.save, () => writeSave(this.save), 0, () => this.questEnv())) },
        { label: "Info: the Glossary", run: () => menu.push(screens.glossary()) },
        { label: "Kingdom tour: what each place is for", attrs: { "data-tour-start": true }, run: () => this.tour.startFromHelper() },
        { label: "Info: every number of your fighter", run: () => menu.push(screens.info()) }] });
    }
    if (spot.id === "feast") { this.eatAtTable(); return null; }
    if (spot.id === "timeline") return timelineScreen(timelineData(sheet, () => writeSave(this.save)));
    if (spot.id === "map") {
      const land = heldLand(this.kingdomShown());
      return { title: "The map table", hints: [{ key: "B", label: "Back" }], el: h("div.col", null,
        h("div.muted", null, land.length ? `The Kingdom holds ${land.length} territories.` : "The Kingdom holds no land yet. Land is taken in attack sieges."),
        ...land.map((l) => h("div.row", null, h("b", { style: { width: "200px" } }, l.name), h("span.muted", null, `${l.gold} gold an hour`))),
        h("div.muted.small", null, "The realm map itself is not in this client yet.")) };
    }
    void open;
    return null;
  }

  /** The long table: eat one serving of the oldest feast (KingdomState.eat); the next run pays a little more. */
  private eatAtTable(): void {
    const k = this.save.chest.realm;
    const trade = G.res("res://data/kingdom/trade_config.tres");
    if (!k.feasts.length) { this.toasts.push("The long table is bare. A friend cooks at the hearth beside it."); return; }
    // A second helping would take a serving from the friends and give nothing: the dish already waiting is kept.
    const fed = String(k.fed_of(LOCAL_MEMBER));
    if (fed !== "") { this.toasts.push(`You are fed already: your next run pays ${trade.dish_percent(fed)}% more ${dishPay(trade.dish_kind(fed))}.`); return; }
    if (k.eat(LOCAL_MEMBER) !== "") { this.toasts.push("Nothing to eat."); return; }
    const tip = takeTip("first_feast", this.shell.settings.values.hints);
    this.save.sheet.bump_quest("feasts_eaten");
    sfx("castle_goods");
    writeSave(this.save);
    const dish = String(k.fed_of(LOCAL_MEMBER));
    this.toasts.push(`You ate ${trade.dish_name(dish)}: your next run pays ${trade.dish_percent(dish)}% more ${dishPay(trade.dish_kind(dish))}.` + (tip ? " " + this.buttons(tip) : ""));
  }

  /** A line with "press Interact" in it, said with the button of the device in the player's hands. */
  private buttons(line: string): string { return sayButtons(line, this.shell.input.device, this.shell.input.legend("interact")); }

  /** The guide arrow toward the tracked quest's stop and the courtyard's one-line tip, with the Hints switch. */
  private updateGuide(sc: Courtyard): void {
    const on = this.shell.settings.values.hints;
    let spot = spotFor(this.save.sheet);
    const f = sc.feet();
    let target: { x: number; y: number } | null = spot === "pen" ? { x: Number(sc.layout.pen.position.x + sc.layout.pen.size.x / 2), y: Number(sc.layout.pen.position.y + sc.layout.pen.size.y / 2) } : (spot ? this.spotPoint(spot) ?? null : null);
    // At the stop (or no stop): no arrow.
    const here = sc.spot()?.id;
    if (target && (here === spot || Math.hypot(target.x - f.x, (target.y - f.y)) < 70)) target = null;
    // The first steps and the Kingdom tour name the stop to go to (and the line beside the arrow) while they run.
    const led = this.tour.flow.target();
    if (led) {
      spot = led.spot;
      target = spot === "pen" ? { x: Number(sc.layout.pen.position.x + sc.layout.pen.size.x / 2), y: Number(sc.layout.pen.position.y + sc.layout.pen.size.y / 2) } : this.spotPoint(spot) ?? null;
      if (target && (here === spot || (spot === "pen" && sc.inPen()) || Math.hypot(target.x - f.x, target.y - f.y) < 70)) target = null;
    }
    this.guide.update(on || !!led, target ? arrowAngle(f, target) : null, led ? led.text : nextText(spot));
    const rules = AccountVault.rules();
    const tip = courtyardTip({ freeLevels: Number(this.save.sheet.stat_points_owed(rules)), treePoints: Number(this.save.chest.realm.tree_points()), spot: here ?? "" });
    this.guide.say(tip ? this.buttons(takeTip(tip, on)) : "", on);
  }

  /** The Gatekeeper's order: with friends in the room the party in the gate hall goes down together, else this player goes down alone. */
  private descend(theme: number, floor: number): void {
    if (this.room?.friends() && this.room.descend(theme, floor)) { this.shell.menu.closeAll(); return; }
    if (theme < 0) this.enterDeep(floor); else this.enterDungeon(theme, floor);
  }

  /** The Gatekeeper: one row per dungeon with its emblem, level range and three floors; the focused floor shows what waits below as rank pictures (old gatekeeper menu). */
  private descent(): Screen {
    const sheet = this.save.sheet;
    const rows: HTMLElement[] = [];
    let next = "";
    const below = h("div.gk-below", { "data-k": "below" });
    const RANKS: Record<string, string> = { grunt: "Grunt", champion: "Champion", elite: "Elite", fighter: "Fighter", boss: "Boss" };
    const show = (i: number, f: number) => {
      const t: any = DungeonRun.THEMES[i], lv: any = t.level_data(t.level_of_floor(f));
      const rk = (k: string, note = "") => h("span.rk", { title: `${RANKS[k] ?? k}${note}` }, icon(`menu/rank_${k}`), RANKS[k] ?? k);
      const kids: (HTMLElement | string)[] = [h("b", null, `${t.name} ${f}`)];
      if (lv) {
        for (const k of lv.rank_weights.keys()) kids.push(rk(String(k)));
        if (String(lv.mini_boss_rank) && Number(lv.mini_bosses) > 0) kids.push(h("span.rk", { title: `${lv.mini_bosses} mini-boss (${lv.mini_boss_rank})` }, icon(`menu/rank_${lv.mini_boss_rank}`), `${lv.mini_bosses} mini`));
        kids.push(h("span.rk", { title: `The end: ${lv.end_rank}` }, "End:", icon(`menu/rank_${lv.end_rank}`)));
        if (lv.boss_room) for (const b of t.bosses) kids.push(h("span.rk", { title: `A boss waits past the chest: ${String(b).replace(/_/g, " ")}` }, icon(bossPortrait(String(b)), "bs")));
      }
      below.replaceChildren(...kids);
    };
    DungeonRun.THEMES.forEach((t: any, i: number) => {
      const open = DungeonRun.dungeon_open(sheet, i);
      const cleared = Number(sheet.floors_cleared(t.id));
      const floors: HTMLElement[] = [];
      for (let f = 1; f <= t.floor_count(); f++) {
        const ok = DungeonRun.floor_open(sheet, i, f);
        // The floor to do next (the deepest one open) takes the focus; a cleared floor wears a tick.
        if (ok) next = `${i}_${f}`;
        const why = ok ? "" : open ? `Clear floor ${f - 1} first` : `Opens when ${String(DungeonRun.THEMES[i - 1].name)} is cleared`;
        floors.push(h("button.btn", { "data-f": true, "data-floor": `${i}_${f}`, disabled: ok ? null : true, title: why || `${t.name}, floor ${f}`, onfocus: () => show(i, f), onmouseenter: () => show(i, f), onclick: () => this.descend(i, f) }, f <= cleared ? `Floor ${f} ✓` : `Floor ${f}`));
      }
      const why = open ? "" : `Opens when ${String(DungeonRun.THEMES[i - 1].name)} is cleared`;
      rows.push(h("div.gk-row" + (open ? "" : ".locked"), { title: why || String(t.name) }, icon(`menu/dungeon_${t.id}`, "em"),
        h("div.gk-name", null, String(t.name), h("span.small.muted", { style: { fontFamily: "system-ui,sans-serif", fontWeight: "400" } }, `Lv ${t.recommended_levels.x}-${t.recommended_levels.y}`)),
        open ? null : h("span.gk-lock", { title: why, "aria-label": why }, "\u{1F512}"),
        h("div.gk-floors", null, ...floors)));
    });
    if (DeepRules.unlocked(sheet)) {
      const top = DeepRules.open_depth(sheet);
      const buttons: HTMLElement[] = [];
      for (let d = 1; d <= top; d++) buttons.push(h("button.btn", { "data-f": true, title: `Depth ${d}`, onclick: () => this.descend(-1, d) }, DeepRules.cleared_before(sheet, d) ? `Depth ${d} ✓` : `Depth ${d}`));
      rows.push(h("div.gk-row", { title: "The Deep" }, icon("menu/hourglass", "em"), h("div.gk-name", null, "The Deep"), h("div.gk-floors", { style: { flexWrap: "wrap" } }, ...buttons)));
    }
    const nx = next.split("_").map(Number);
    if (next) show(nx[0], nx[1]);
    return { title: "The Descent", el: h("div.col", { style: { gap: "8px" } }, ...rows, h("div.small.muted", null, "What waits below"), below), focus: next ? `[data-floor="${next}"]` : undefined, hints: [{ key: "A", label: "Descend" }, { key: "B", label: "Back" }] };
  }

  pauseEntries(): { label: string; screen: () => Screen; go?: () => void }[] {
    const out = [] as { label: string; screen: () => Screen; go?: () => void }[];
    if (this.scene instanceof DungeonScene) out.push({ label: "Leave the dungeon", screen: () => ({ title: "Leave", el: h("div.col", null, h("button.btn", { "data-f": true, onclick: () => { this.shell.menu.closeAll(); this.leaveDungeon(); } }, "Back to the castle (no reward)")), hints: [{ key: "B", label: "Back" }] }) });
    out.push({ label: "Quests", screen: () => questLogScreen(this.save, () => writeSave(this.save), 0, () => this.questEnv()) });
    // Another fighter of the family: the title's Characters page (five slots). The old one-click "New character" replaced the fighter
    // being played, so it is a tool of the dev pages only (?dev=1).
    if (this.scene instanceof Courtyard) out.push({ label: "Characters", go: () => { writeSave(this.save); location.href = titleUrl("characters"); }, screen: () => ({ title: "Characters", el: h("div.col", null,
      h("div.muted", null, `${String(this.save.sheet.name)} is saved. Pick another fighter of your family, or make a new one.`),
      h("button.btn", { "data-f": true, onclick: () => { writeSave(this.save); location.href = titleUrl("characters"); } }, "Go to your characters")), hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] }) });
    if (new URLSearchParams(location.search).get("dev") === "1") out.push({ label: "New character (dev)", screen: () => this.newCharacter() });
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
  /** What the quest log measures against: the character, the chest, the Kingdom the castle shows, and this browser's lesson progress. */
  questEnv(): Quests.QuestEnv { return { sheet: this.save.sheet, chest: this.save.chest, kingdom: this.kingdomShown(), ctx: questContext(this.save.chest) }; }
  /** Quests whose goal is met are done and paid (the story in order, then the lists). */
  private finishQuests(): void {
    try {
      const done = Quests.refresh(this.questEnv());
      if (done.length) sfx("quest_done");
      for (const q of done) this.toasts.push(`Quest done: ${q.title}  (${Quests.rewardText(q)})`);
      // What the character owes its Kingdom (Renown from fights and quests) is paid here: the device's Kingdom always, the Online one too.
      const dues = Quests.payDues(this.save.sheet, this.save.chest, this.clock());
      if (dues.renown > 0) { void this.shared?.renown(dues.renown); this.signTicks = SIGN_TICKS; if (dues.levels > 0) this.toasts.push(`The Kingdom reached level ${Number(this.save.chest.realm.level(G.res("res://data/kingdom/kingdom_config.tres")))}.`); }
      if (done.length || dues.renown > 0) writeSave(this.save);
    } catch (e) { console.warn("quests", e); }
  }

  /** The tracked quest as two lines for the note at the top (the courtyard's and a dungeon floor's, quest_tracker.gd). */
  tracker(): string[] {
    try {
      return Quests.trackerLines(this.questEnv());
    } catch { return ["", ""]; }
  }

  /** The dungeon's minimap data (null in the courtyard). */
  minimap(): ReturnType<DungeonScene["minimap"]> | YardMapData | null {
    const sc = this.scene;
    if (sc instanceof DungeonScene) return sc.minimap();
    if (!(sc instanceof Courtyard)) return null;
    // The courtyard's map: walls, stops, me and the friends of the room as dots (courtyard_minimap.gd). Hidden while a work yard or a menu has the screen.
    const friends = (sc.friends?.().fighters ?? []).map((f) => ({ x: f.x / 100, y: f.y / 100 }));
    return yardMap(sc.layout, sc.feet(), friends, isSpotParked);
  }
  snapshot(): Snapshot {
    const s = this.scene!.snapshot();
    if (!s.hud) return s;
    // The level and the XP bar are the saved character's (XP is paid during a run, so both move while fighting).
    const sheet = this.save.sheet, need = Number(XpRules.xp_to_next(G.res("res://data/xp_config.tres"), sheet.level, AccountVault.rules().max_level));
    const k = this.save.chest.realm, trade = G.res("res://data/kingdom/trade_config.tres"), fed = String(k.fed_of(LOCAL_MEMBER));
    const xpInfo = { xp: Number(sheet.xp), need, waiting: Number(sheet.levels_to_pick()), kingdom: Number(k.level(G.res("res://data/kingdom/kingdom_config.tres"))), deep: Number(sheet.deep_best ?? 0), fed: fed ? String(trade.dish_name(fed)) : undefined };
    return { ...s, hud: { ...s.hud, level: Number(sheet.level), xp01: need > 0 ? Math.min(1, Number(sheet.xp) / need) : 1, xpInfo } };
  }
  playerShield(): boolean { return !!this.scene!.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.scene!.sim.fighters[0].pos; return [p.x / 100, p.y / 100]; }
}
