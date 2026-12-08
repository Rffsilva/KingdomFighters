// What a fighter looks like, from its stats: the ViewHooks `look` for the SnapshotBuilder. Port of the choosing half of
// character_painter.gd (_head_parts, _draw_part, tints from the rig's tone tables). Races with a body of their own are drawn from
// their folder; other fighters wear the human base, dyed. View-side only.
import type { PartSpec } from "./contract";
import { bookOf, crownOf, gearOf, glowOf, sashOf } from "./gear_look";
import type { FighterLook } from "../view/snapshot";
import { viewData } from "./view_data";
import { UNIT_BODY_FOLDERS } from "./unit_bodies";
import { CLOTHES_TONES, EYE_TONES, HAIR_TONES, SKIN_TONES } from "./rig_tones";
import { toneOf } from "../ui/doll";

/** Races whose art lives in art/human/<folder>/ with a body and head of their own (art/style/races.tres own_body). */
const RACE_SKIN: Record<string, number> = { goblin: 0x7a9a4a, orc: 0x6f8f55, troll: 0x7d8a6a, skeleton: 0xd8d2c0, demon: 0xa04030, dragonkin: 0x8a6a3a };


const hexColor = (c: any): number | null => {
  const h = typeof c === "string" ? c : c?.$color;
  if (!h || h.length < 7) return null;
  const alpha = h.length >= 9 ? parseInt(h.slice(7, 9), 16) : 255;
  return alpha > 0 ? parseInt(h.slice(1, 7), 16) : null;
};
const lvl = (p: any): number => Number(p?.gear_level) || 0;
const folderOf = (res: string): string => res.replace("res://art/", "");

export function lookOf(sim: any, i: number): FighterLook {
  const f = sim.fighters[i];
  const s = f.stats;
  const a = s.appearance;
  const sex = a?.sex === 1 ? "female" : "male";
  const skinColor = a ? toneOf(a, "skin") : SKIN_TONES[2];
  const raceId: string = s.race?.id ? String(s.race.id) : "";
  const rl = viewData()?.races.find((l: any) => String(l.race_id) === raceId);
  const raceFolder: string = rl?.own_body ? folderOf(rl.folder) : "";
  const unitId = s.unit?.id ? String(s.unit.id) : "";
  const ownFolder = raceFolder && UNIT_BODY_FOLDERS.has(unitId) ? `human/${unitId}` : raceFolder;
  const skin = (rl && hexColor(rl.skin_color)) ?? RACE_SKIN[raceId] ?? skinColor;
  const cloth = (rl && hexColor(rl.clothes_color)) ?? (a ? toneOf(a, "clothes_color") : CLOTHES_TONES[0]);
  const eyes = (rl && hexColor(rl.eye_color)) ?? (a ? toneOf(a, "eye_color") : EYE_TONES[0]);
  const hair = (rl && hexColor(rl.hair_color)) ?? (a ? toneOf(a, "hair_color") : HAIR_TONES[0]);
  const parts: PartSpec[] = [];
  const dyeOf = a && a.armor_dye > 0 ? { dye: toneOf(a, "armor_dye") } : undefined;
  const bodyFolder = ownFolder || `human/${sex}`;
  const legFolder = ownFolder || "human/base";
  const headFolder = raceFolder || `human/${sex}`;
  const face = rl ? 0 : a?.face ?? 0;
  parts.push({ slot: "legs", pattern: `${legFolder}/legs_{d}_{f}` });
  if (s.pants) parts.push({ slot: "pants", pattern: `armor/${s.pants.art_folder()}/legs_{d}_{f}`, dyes: dyeOf, level: lvl(s.pants) });
  parts.push({ slot: "body", pattern: `${bodyFolder}/body_{d}`, dyes: { skin, cloth } });
  if (s.chest) parts.push({ slot: "chest", pattern: `armor/${s.chest.art_folder()}/body_{d}`, dyes: dyeOf, level: lvl(s.chest) });
  // The family sash over the chest armor (humans only; no family color, no sash).
  const sash = !rl && a ? sashOf(a) : undefined;
  if (sash) parts.push(sash);
  const headScale = rl?.head_scale && rl.head_scale !== 1 ? rl.head_scale : undefined;
  parts.push({ slot: "head", pattern: `${headFolder}/head_${face}_{d}`, dyes: rl ? { skin, eyes } : { skin, eyes, hair }, scale: headScale });
  // The face's markings and a woman's jewelry (the creator's choices), over the head under the hair.
  if (!rl && a?.markings > 0) parts.push({ slot: "mark", pattern: `${headFolder}/mark_${a.markings}_{d}`, dyes: { skin, mark: toneOf(a, "marking_color") } });
  if (!rl && a?.sex === 1 && a?.jewelry > 0) parts.push({ slot: "mark", pattern: `${headFolder}/jewel_${a.jewelry}_{d}`, dyes: { metal: toneOf(a, "jewelry_color") } });
  if (!rl && a?.facial_hair > 0) parts.push({ slot: "beard", pattern: `${headFolder}/beard_${a.facial_hair}_{d}`, dyes: { hair } });
  // While in a form the fighter wears the form's crown instead of its helm (helm_of); the hair then shows.
  const crown = crownOf(f);
  if (!s.helm || crown) { if (!rl || raceId !== "skeleton") parts.push({ slot: "hair", pattern: `${headFolder}/hair_${rl ? 0 : a?.hair ?? 0}_{d}`, dyes: { hair }, scale: headScale }); }
  if (crown) parts.push({ slot: "helm", pattern: `armor/${crown}/head_{d}`, scale: headScale });
  else if (s.helm) parts.push({ slot: "helm", pattern: `armor/${s.helm.art_folder()}/head_{d}`, dyes: dyeOf, scale: headScale, level: lvl(s.helm) });
  const w = s.weapon;
  const rig = viewData()?.rig;
  // A fighter in a form glows gold while it lasts (the arena's form aura, reduced to the outline).
  const glow = glowOf(s, rig) ?? (crown ? { color: 0xffd24a, k: 1 } : null);
  const size = (s.unit && s.unit.size_percent ? s.unit.size_percent : 100) / 100;
  return {
    parts,
    weapon: w ? { pattern: `weapons/${w.id}/weapon_{d}`, twoHanded: !!w.two_handed, length: 60, level: lvl(w), book: bookOf(rig, w) } : undefined,
    gear: gearOf(s),
    glow: glow?.color,
    glowK: glow?.k,
    size,
    radius: Math.round((s.body_radius ?? 14) * size),
  };
}
