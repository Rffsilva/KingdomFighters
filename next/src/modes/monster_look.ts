// What monsters, Race Fighters, bosses and gods look like: the races draw their own body, head and legs (art/human/<race>/), and a unit with
// a folder of its own (a boss: art/human/<unit id>/, body with the head drawn in) draws that instead. Humans keep `lookOf`.
// Port of the choosing half of character_painter.gd (`own`, `_unit_body_folder`, the head folder). View-side only.
import type { PartSpec } from "./../client/contract";
import type { FighterLook } from "../view/snapshot";
import { lookOf } from "../client/look";
import { ECHO_CHARMS } from "../client/gear_look";
import { viewData } from "../client/view_data";
import { BOSS_BUILDS, FIGHTER_BUILDS, MINI_BOSS_BUILD } from "./boss_builds";
import { RACE_LOOKS, UNIT_BODIES, UNIT_LEGS } from "./race_data";

/** The look, with the body's own build (a boss wide or squat, a Race Fighter's frame, a mini-boss's bigger one; character_painter.gd). */
export function monsterLook(sim: any, i: number): FighterLook {
  const look = baseLook(sim, i);
  const s = sim.fighters[i].stats;
  const unit = s.unit?.id ? String(s.unit.id) : "";
  const fighter = s.race_fighter ? String(s.race_fighter) : "";
  const mini = !fighter && s.unit && Number(s.drop_coins) > 0 && String(s.unit.category) === "0" ? MINI_BOSS_BUILD : undefined;
  const build = BOSS_BUILDS[unit] ?? (fighter ? FIGHTER_BUILDS[fighter] : undefined) ?? mini;
  // A boss's legs reach below its feet by `ground_drop` and follow the body's heave when its head is one mass with it (boss_builds.json).
  const own = unit ? viewData()?.builds?.builds?.[unit] : undefined;
  const out: FighterLook = { ...look, build: build ?? look.build };
  if (own?.ground_drop) out.groundDrop = Number(own.ground_drop) * (look.size ?? 1);
  if (own?.fused_head) out.fusedHead = true;
  // The pile of bones a race that comes back leaves.
  const raceId = s.race?.id ? String(s.race.id) : "";
  if (RACE_LOOKS[raceId]?.own) out.bonesFolder = `human/${raceId}`;
  return out;
}

function baseLook(sim: any, i: number): FighterLook {
  const f = sim.fighters[i];
  const s = f.stats;
  const raceId: string = s.race?.id ? String(s.race.id) : "";
  const race = RACE_LOOKS[raceId];
  if (!race?.own) return lookOf(sim, i);
  const base = lookOf(sim, i);
  const unitId: string = s.unit?.id ? String(s.unit.id) : "";
  const own = UNIT_BODIES.has(unitId) ? unitId : raceId;
  const legsFolder = UNIT_LEGS.has(unitId) ? unitId : raceId;
  const dyes = { skin: race.skin, cloth: race.cloth };
  const parts: PartSpec[] = [{ slot: "legs", pattern: `human/${legsFolder}/legs_{d}_{f}`, dyes }];
  // Armor pieces of the unit (a fighter in gear) stay over the body as the base look has them.
  for (const p of base.parts) if (p.slot === "pants") parts.push(p);
  parts.push({ slot: "body", pattern: `human/${own}/body_{d}`, dyes });
  for (const p of base.parts) if (p.slot === "chest") parts.push(p);
  // A Race Fighter wears its race's echo charm over the chest.
  const charm = s.race_fighter ? ECHO_CHARMS[raceId] : "";
  if (charm) parts.push({ slot: "echo", pattern: `armor/${charm}/body_{d}` });
  // A unit with a body of its own has its head drawn into it; the others wear the race's head and hair.
  if (own === raceId) {
    const face = Math.min(4, Math.max(0, s.appearance?.face ?? 0));
    parts.push({ slot: "head", pattern: `human/${raceId}/head_${face}_{d}`, dyes: { skin: race.skin, eyes: race.eyes } });
    if (!s.helm) parts.push({ slot: "hair", pattern: `human/${raceId}/hair_${Math.min(4, s.appearance?.hair ?? 0)}_{d}`, dyes: { hair: race.hair } });
  }
  for (const p of base.parts) if (p.slot === "helm") parts.push(p);
  return { ...base, parts };
}
