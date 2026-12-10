// The menus' live game: one real saved character (CharacterSheet), the account's chest (AccountChest, with the Kingdom's
// state in `chest.realm`) and the rules they run on, all from the generated game logic (src/game, src/sim). The view-model
// builders in this folder read it and hand plain data to the screens; the screens never touch it. Every change a menu
// makes goes through the same methods the Godot menus call, then `save()` writes it to the browser's storage.
import * as G from "../../gd/runtime";
import { installData } from "../../gd/data";
import { CLASSES } from "../../sim/_registry";
import { GAME_CLASSES } from "../../game/_registry";
import { installGameExternals } from "../../game/externals";
import { CharacterSheet } from "../../game/character_sheet";
import { AccountChest } from "../../sim/account_chest";
import { LootItem } from "../../sim/loot_item";
import { GearInstance } from "../../sim/gear_instance";
import { StatRules } from "../../sim/stat_rules";
import { Appearance } from "../../game/appearance";

export interface Bundle { res: Record<string, any>; text: Record<string, string> }

/** Installs the data loader and the game's external helpers. Call once, with the bundle (`build/data/bundle.json.gz` in the browser) or a reader (tests). */
export function installGame(read: (rel: string) => any, readText: (resPath: string) => string | null): void {
  installData("", { ...CLASSES, ...GAME_CLASSES }, read);
  installGameExternals(readText);
}
export async function loadBundle(url = "bundle/bundle.json.gz"): Promise<Bundle> {
  const r = await fetch(url);
  if (!r.ok) throw new Error("no data bundle at " + url);
  const stream = r.body!.pipeThrough(new DecompressionStream("gzip"));
  return JSON.parse(await new Response(stream).text());
}
export async function installBundle(url?: string): Promise<void> {
  const b = await loadBundle(url);
  installGame((rel) => b.res[rel], (p) => b.text[p] ?? null);
}

export const res = (p: string): any => G.res(p);
/** Slots in the Armory: 0 is the weapon, 1 to 4 the armor (helm, gloves, chest, pants), like GearChest. */
export const SLOT_NAMES = ["Weapon", "Helm", "Gloves", "Chest", "Pants"];
export const STAT_NAMES = ["Strength", "Intelligence", "Agility", "Spirit", "Carry Weight", "Health points"];
/** The stat the game calls Agility is `dexterity` inside; a few data descriptions still say "Dexterity": a player reads Agility. */
export const agilityWord = (text: string): string => text.replace(/\bDexterity\b/g, "Agility");

import { loadSave, writeSave } from "../../client/local_save";
const OLD_KEY = "kf.menus.save.v1"; // the menus' own save before the shared one; read once if no shared save exists

export class Game {
  sheet: any;
  chest: any = new AccountChest();
  /** The Kingdom the menu shows is a server Kingdom (the courtyard sets it): the bank's gear is the server's, which this client does not reach yet. */
  onlineKingdom = false;
  config = res("res://data/sim_config.tres");
  rules: any = this.config.stat_rules ?? new StatRules();
  catalog = res("res://data/training_catalog.tres");
  base = res("res://data/fighters/player.tres");
  chestConfig = res("res://data/loot/chest_config.tres");
  jewels = res("res://data/loot/jewel_table.tres");
  kingdomConfig = res("res://data/kingdom/kingdom_config.tres");
  castleConfig = res("res://data/kingdom/castle_config.tres");
  xpConfig = res("res://data/xp_config.tres");
  /** The player's key in the Kingdom's lists. */
  who = "You";
  /** Seconds since 1970; a test can fix it. */
  clock: () => number = () => Math.floor(Date.now() / 1000);
  /** Called after every change (the browser saves to storage). */
  onChange: () => void = () => {};

  constructor(sheet?: any) {
    this.sheet = sheet ?? new CharacterSheet();
  }
  get kingdom(): any { return this.chest.realm; }

  /** The starting character of `archetypeId`: its gear, its fixed kit and the body Skills every class has. */
  static fresh(archetypeId: string, name = "Ashgrove", look?: any): Game {
    const g = new Game();
    g.chest.gold = 0;
    g.startAs(archetypeId, name, look);
    return g;
  }
  startAs(archetypeId: string, name: string, look?: any, weapon?: any): void {
    const a = res(`res://data/archetypes/${archetypeId}.tres`);
    const s = new CharacterSheet();
    s.name = name;
    if (look) s.appearance = look;
    s.start_as(a, weapon ? [weapon] : []);
    s.start_fixed_kit(a);
    freeSkills(s);
    this.sheet = s;
    // The account's chest (gold, the Armory, the Kingdom) belongs to the family, not to one fighter: a new fighter keeps it.
    this.kingdom.settle(this.clock(), this.castleConfig);
  }
  get archetype(): any { return res(`res://data/archetypes/${this.sheet.archetype}.tres`); }
  /** The character's stats as the sim reads them (gear on). */
  fighter(): any { return this.sheet.to_preset(this.catalog.presets, this.base); }

  /** A piece (WeaponData or ArmorData) goes in the Armory as a fresh LootItem. */
  addToArmory(piece: any, rarity = 0): any {
    const it = new LootItem(piece, rarity, this.sheet.archetype);
    this.chest.pieces.push(it);
    return it;
  }
  /** The pieces of the Armory as wearable copies, each remembering the LootItem it came from. */
  armoryCopies(): Map<any, any> {
    const m = new Map<any, any>();
    for (const piece of this.chest.pieces) m.set(piece.to_instance(), piece);
    return m;
  }
  lootOf(owned: any): any { return LootItem.from_instance(owned, this.sheet.archetype); }
  gearOf(k: number): any { return k < 1 ? this.sheet.weapons[k] : this.sheet.armor[k - 1]; }
  place(k: number, item: any): void { if (k < 1) this.sheet.weapons[k] = item; else this.sheet.armor[k - 1] = item; }

  // --- saving: the character as its own dictionary, the Armory and the Kingdom as the account's ---
  toJSON(): any {
    return { sheet: G.toPlain(this.sheet.to_dict(true)), gold: this.chest.gold, jewels: this.chest.jewels.slice(), pieces: this.chest.pieces.map(pieceOut), realm: G.toPlain(this.kingdom.to_dict()) };
  }
  changed(): void { this.onChange(); }
  /** False for the dev gallery's demo save, which must not overwrite the player's. */
  persist = true;
  save(): void {
    if (this.persist) writeSave({ sheet: this.sheet, chest: this.chest }); // the one browser save every mode plays (local_save.ts)
    this.onChange();
  }
  static load(): Game | null {
    const s = loadSave();
    if (s) { const g = new Game(); g.sheet = s.sheet; g.chest = s.chest; return g; }
    try {
      const raw = localStorage.getItem(OLD_KEY);
      return raw ? Game.fromJSON(JSON.parse(raw)) : null;
    } catch { return null; }
  }
  static fromJSON(j: any): Game {
    const g = new Game();
    g.sheet = CharacterSheet.from_dict(G.fromPlain(j.sheet));
    g.chest.gold = j.gold ?? 0;
    g.chest.jewels = j.jewels ?? [0, 0, 0, 0, 0];
    g.chest.pieces = (j.pieces ?? []).map(pieceIn);
    if (j.realm) g.chest.realm = (res as any) && kingdomIn(j.realm);
    return g;
  }
}

import { KingdomState } from "../../sim/kingdom_state";
function kingdomIn(j: any): any { return KingdomState.from_dict(G.fromPlain(j)); }
function pieceOut(p: any): any {
  return { path: GearInstance.base_of(p.item).resource_path, rarity: p.rarity, attrs: p.attributes.slice(), level: p.gear_level, cut: p.cut };
}
function pieceIn(o: any): any {
  const it = new LootItem(res(o.path), o.rarity, "");
  it.attributes = o.attrs; it.gear_level = o.level; it.cut = o.cut ?? "";
  return it;
}

/** Every class's body Skills (the free ones), as CharacterSheet.grant_free_skills does. */
export function freeSkills(s: any): number {
  let added = 0;
  const cat = CharacterSheet.CATALOG;
  [cat.specials, cat.supers].forEach((list: any[], kind: number) => {
    const known = s.learned(kind);
    for (const skill of list) if (skill && skill.is_body_skill() && !known.includes(skill)) { known.push(skill); added++; }
  });
  return added;
}
export { Appearance };
