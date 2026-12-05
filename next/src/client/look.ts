// What a fighter looks like, from its stats: the ViewHooks `look` for the SnapshotBuilder. Port of the choosing half of
// character_painter.gd (_head_parts, _draw_part, tints from the rig's tone tables). Races with a body of their own are drawn from
// their folder; other fighters wear the human base, dyed. View-side only.
import type { PartSpec } from "./contract";
import type { FighterLook } from "../view/snapshot";
import { CLOTHES_TONES, DYE_TONES, EYE_TONES, HAIR_TONES, SKIN_TONES } from "./rig_tones";

/** Races whose art lives in art/human/<folder>/ with a body and head of their own (art/style/races.tres own_body). */
const RACE_SKIN: Record<string, number> = { goblin: 0x7a9a4a, orc: 0x6f8f55, troll: 0x7d8a6a, skeleton: 0xd8d2c0, demon: 0xa04030, dragonkin: 0x8a6a3a };

const tone = (table: number[], i: number, fallback: number): number => (i >= 0 && i < table.length ? table[i] : fallback);

export function lookOf(sim: any, i: number): FighterLook {
  const f = sim.fighters[i];
  const s = f.stats;
  const a = s.appearance;
  const sex = a?.sex === 1 ? "female" : "male";
  const skinColor = tone(SKIN_TONES, a?.skin ?? 2, SKIN_TONES[2]);
  const raceId: string = s.race?.id ? String(s.race.id) : "";
  const skin = RACE_SKIN[raceId] ?? skinColor;
  const cloth = tone(CLOTHES_TONES, a?.clothes_color ?? 0, CLOTHES_TONES[0]);
  const parts: PartSpec[] = [];
  const dyeOf = a && a.armor_dye > 0 ? { dye: tone(DYE_TONES, a.armor_dye - 1, 0xffffff) } : undefined;
  parts.push({ slot: "legs", pattern: "human/base/legs_{d}_{f}" });
  if (s.pants) parts.push({ slot: "pants", pattern: `armor/${s.pants.art_folder()}/legs_{d}_{f}`, dyes: dyeOf });
  parts.push({ slot: "body", pattern: `human/${sex}/body_{d}`, dyes: { skin, cloth } });
  if (s.chest) parts.push({ slot: "chest", pattern: `armor/${s.chest.art_folder()}/body_{d}`, dyes: dyeOf });
  const face = a?.face ?? 0;
  parts.push({ slot: "head", pattern: `human/${sex}/head_${face}_{d}`, dyes: { skin, eyes: tone(EYE_TONES, a?.eye_color ?? 0, EYE_TONES[0]) } });
  if (a?.facial_hair > 0) parts.push({ slot: "beard", pattern: `human/${sex}/beard_${a.facial_hair}_{d}`, dyes: { hair: tone(HAIR_TONES, a.hair_color, HAIR_TONES[0]) } });
  if (!s.helm) parts.push({ slot: "hair", pattern: `human/${sex}/hair_${a?.hair ?? 0}_{d}`, dyes: { hair: tone(HAIR_TONES, a?.hair_color ?? 0, HAIR_TONES[0]) } });
  else parts.push({ slot: "helm", pattern: `armor/${s.helm.art_folder()}/head_{d}`, dyes: dyeOf });
  const w = s.weapon;
  const size = (s.unit && s.unit.size_percent ? s.unit.size_percent : 100) / 100;
  return {
    parts,
    weapon: w ? { pattern: `weapons/${w.id}/weapon_{d}`, twoHanded: !!w.two_handed, length: 60 } : undefined,
    size,
    radius: Math.round((s.body_radius ?? 14) * size),
  };
}
