// Character creator view-model: the ten classes (ArchetypeList), what each starts with, the look options (Appearance).
import { Appearance } from "../../game/appearance";
import type { Game } from "./game";
import { res } from "./game";
import { iconOf } from "./armory";
import { isClassParked } from "../../modes/parked";
import { firstEmptySlot, selectSlot } from "../../client/roster";

export interface ClassView { id: string; name: string; text: string; icon: string; weapon: string; skills: string[]; stats: string }
export interface CreatorData {
  classes: ClassView[];
  sexes: string[];
  hairs(sex: number): string[];
  skins: string[];
  /** Makes the character: the class's gear and fixed kit, named and looking as picked, in the first empty slot (the others stay, and the account's chest). Returns "" or why not. */
  create(name: string, classId: string, look: { sex: number; hair: number; skin: number }): string;
}
const STAT = ["Strength", "Intelligence", "Precision", "Spirit"];
/** Skin tone swatches for the tiles (the sprites carry the real tones). */
const SKIN_SWATCH = ["#f6d9bf", "#f1c9a5", "#e3b48a", "#d9a374", "#c68c5e", "#a8704a", "#8a5a3a", "#6b4630", "#53362a", "#3b271f"];

export function creatorData(g: Game): CreatorData {
  const list = res("res://data/archetypes/all.tres");
  // A parked class is not offered to a new fighter; the class this fighter already is always shows.
  const own = (g as any).sheet?.archetype;
  const ownClass = String(own?.id ?? own ?? "").replace(/^res:\/\/data\/archetypes\/|\.tres$/g, "");
  return {
    classes: list.archetypes.filter((a: any) => !isClassParked(String(a.id)) || String(a.id) === ownClass).map((a: any) => {
      const w = a.weapons[0];
      const top = a.starting_stats.map((v: number, i: number) => [v, i]).filter(([v, i]: number[]) => i < 4 && v > 0).sort((x: number[], y: number[]) => y[0] - x[0]).map(([, i]: number[]) => STAT[i]);
      return { id: a.id, name: a.display_name, text: a.description, icon: a.id === "assassin" ? "archetypes/assassin" : iconOf(a.icon_weapon ?? w), weapon: w ? w.display_name : "Fists", skills: [...a.starter_specials.slice(0, 3), ...a.starter_supers.slice(0, 1)].map((s: any) => s.display_name), stats: top.join(" · ") };
    }),
    sexes: Appearance.SEX_NAMES.slice(),
    hairs: (sex) => Appearance.HAIR_NAMES[sex].slice(),
    skins: SKIN_SWATCH,
    create(name, classId, look) {
      const a = new Appearance();
      a.sex = look.sex; a.hair = look.hair; a.skin = look.skin;
      if (g.persist) {
        // The fighter in play is kept as it is in its own slot; the new one takes the first empty slot.
        const slot = firstEmptySlot();
        if (slot < 0) return "All five slots are full. Delete a fighter on the title page first.";
        g.save();
        selectSlot(slot);
      }
      g.startAs(classId, name.trim() || "Ashgrove", a);
      g.save();
      return "";
    },
  };
}
export { iconOf };
