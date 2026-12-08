// Character creator view-model: the ten classes (ArchetypeList), what each starts with, the look options (Appearance).
import { Appearance } from "../../game/appearance";
import type { Game } from "./game";
import { res } from "./game";
import { iconOf } from "./armory";
import { isClassParked } from "../../modes/parked";

export interface ClassView { id: string; name: string; text: string; icon: string; weapon: string; skills: string[]; stats: string }
export interface CreatorData {
  classes: ClassView[];
  sexes: string[];
  hairs(sex: number): string[];
  skins: string[];
  /** Makes the character: the class's gear and fixed kit, named and looking as picked. Replaces the game's character. */
  create(name: string, classId: string, look: { sex: number; hair: number; skin: number }): void;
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
      g.startAs(classId, name.trim() || "Ashgrove", a);
      g.save();
    },
  };
}
export { iconOf };
