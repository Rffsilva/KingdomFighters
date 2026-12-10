// Character creator view-model: the ten classes (ArchetypeList), what each starts with, the look options (Appearance).
import { picOf, type SkillPic } from "../skill_pic";
import { Appearance } from "../../game/appearance";
import type { Game } from "./game";
import { res, agilityWord } from "./game";
import { iconOf } from "./armory";
import { isClassParked } from "../../modes/parked";
import { firstEmptySlot, selectSlot, slotInfos } from "../../client/roster";
import type { DollArmor } from "../doll";
import { shieldLookOf } from "../../client/gear_look";

export interface ClassView { id: string; name: string; text: string; icon: string; weapon: string; skills: string[]; /** the pictures of those Skills */ skillPics: (SkillPic | null)[]; stats: string; /** the stat colors of its badge ring (one, or two for a hybrid) */ ring: string[] }
export interface WeaponChoice { id: string; name: string; icon: string; note: string; /** the shield a one-handed melee weapon carries (art id), or "" */ shield: string }
export interface CreatorData {
  classes: ClassView[];
  sexes: string[];
  hairs(sex: number): string[];
  skins: string[];
  /** The weapons a new fighter of the class can start with (a tier 1 weapon its starting stats allow). */
  weapons(classId: string): WeaponChoice[];
  /** The armor the class starts in, as art folders, for the preview. */
  armorOf(classId: string): DollArmor;
  /** A fresh look, as the sheet keeps it. */
  newLook(): any;
  /** The look the fighter in play has, to edit (the wardrobe), and its name. */
  current(): { name: string; classId: string; look: any } | null;
  /** Saves a changed look on the fighter in play (the wardrobe). */
  restyle(look: any): void;
  /** Makes the character: the class's gear and fixed kit, named and looking as picked, in the first empty slot (the others stay, and the account's chest). Returns "" or why not. */
  create(name: string, classId: string, look: any, weaponId?: string): string;
}
const STAT = ["Strength", "Intelligence", "Agility", "Spirit"];
/** The four stats' colors (stat_marks.gd COLORS). */
const STAT_COLOR = ["#d2504f", "#4a7fd0", "#6fbf5a", "#e8b84a"];
/** Skin tone swatches for the tiles (the sprites carry the real tones). */
const SKIN_SWATCH = ["#f6d9bf", "#f1c9a5", "#e3b48a", "#d9a374", "#c68c5e", "#a8704a", "#8a5a3a", "#6b4630", "#53362a", "#3b271f"];

export function creatorData(g: Game): CreatorData {
  const list = res("res://data/archetypes/all.tres");
  // A parked class is not offered to a new fighter; the class this fighter already is always shows.
  const own = (g as any).sheet?.archetype;
  const ownClass = String(own?.id ?? own ?? "").replace(/^res:\/\/data\/archetypes\/|\.tres$/g, "");
  const arch = (id: string) => list.archetypes.find((a: any) => String(a.id) === id);
  return {
    classes: list.archetypes.filter((a: any) => !isClassParked(String(a.id)) || String(a.id) === ownClass).map((a: any) => {
      const w = a.weapons[0];
      const top = a.starting_stats.map((v: number, i: number) => [v, i]).filter(([v, i]: number[]) => i < 4 && v > 0).sort((x: number[], y: number[]) => y[0] - x[0]);
      return { id: a.id, name: a.display_name, text: agilityWord(String(a.description ?? "")), icon: a.id === "assassin" ? "archetypes/assassin" : iconOf(a.icon_weapon ?? w), weapon: w ? w.display_name : "Fists", skills: [...a.starter_specials.slice(0, 3), ...a.starter_supers.slice(0, 1)].map((s: any) => s.display_name), skillPics: [...a.starter_specials.slice(0, 3), ...a.starter_supers.slice(0, 1)].map((s: any) => picOf(s)), stats: top.map(([, i]: number[]) => STAT[i]).join(" · "), ring: top.slice(0, 2).map(([, i]: number[]) => STAT_COLOR[i]) };
    }),
    sexes: Appearance.SEX_NAMES.slice(),
    hairs: (sex) => Appearance.HAIR_NAMES[sex].slice(),
    skins: SKIN_SWATCH,
    weapons(classId) {
      const a = arch(classId);
      if (!a) return [];
      return a.starting_weapons(g.catalog.weapons).map((w: any) => ({ id: String(w.id), name: w.display_name, icon: iconOf(w), note: [w.types_text?.() ?? "", w.blocks?.() ? "Shield: tap Y strikes, hold Y blocks" : w.two_handed ? "Two-handed" : "One-handed"].filter(Boolean).join(" · "), shield: shieldLookOf(w) }));
    },
    armorOf(classId) {
      const a = arch(classId);
      const f = (i: number) => { const p = a?.armor?.[i]; return p ? String(p.art_folder()) : undefined; };
      return { helm: f(0), chest: f(2), pants: f(3) };
    },
    newLook: () => new Appearance(),
    current() {
      const s = g.sheet;
      // A copy: the wardrobe changes it live, and Back without Save must leave the fighter's own look as it was.
      if (!s || !s.appearance) return null;
      const look = Object.assign(new Appearance(), s.appearance);
      look.custom = s.appearance.custom?.$duplicate ? s.appearance.custom.$duplicate() : { ...(s.appearance.custom ?? {}) };
      return { name: String(s.name), classId: String(s.archetype), look };
    },
    restyle(look) { g.sheet.appearance = look; g.save(); },
    create(name, classId, look, weaponId) {
      if (g.persist) {
        // The fighter in play is kept as it is in its own slot; the new one takes the first empty slot.
        let slot = firstEmptySlot();
        // The slot picked on the title's Characters page, when it is still empty.
        try {
          const want = Number(sessionStorage.getItem("kf.next.newslot"));
          sessionStorage.removeItem("kf.next.newslot");
          if (Number.isInteger(want) && want >= 0 && slotInfos()[want] === null) slot = want;
        } catch { /* no session storage */ }
        if (slot < 0) return "All five slots are full. Delete a fighter on the title page first.";
        g.save();
        selectSlot(slot);
      }
      const w = weaponId ? g.catalog.weapons.find((x: any) => x && String(x.id) === weaponId) : undefined;
      const a = look instanceof Appearance ? look : Object.assign(new Appearance(), look);
      g.startAs(classId, name.trim() || "Ashgrove", a, w);
      g.save();
      return "";
    },
  };
}
export { iconOf };
