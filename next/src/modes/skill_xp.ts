// Skill experience and Skill quests by play (scripts/game/super_tally.gd): a run's scene feeds a SuperTally from the sim's events every tick, and
// the run's end writes it into the character's sheet (Skills level by use, Skill quests count, new Skills are earned). View side: it only reads the sim.
import * as G from "../gd/runtime";
import { SuperTally } from "../game/super_tally";
import { sfx } from "../client/sfx";

// The level-up chime the tally plays when a Skill gained a level (SoundPlayer.sfx in the Godot game).
G.setExternal("SoundPlayer", { sfx: (name: string) => sfx(String(name)) });

/** A tally for one run: `share` is the percent of the Skill quest counters the mode adds (Survivor 25), `minutes` the counter it keeps by time alive. */
export function newTally(share = 100, minutes = ""): SuperTally {
  const t = new SuperTally();
  t.enabled = true;
  t.share_percent = share;
  t.minute_counter = minutes;
  return t;
}

/** What `payTally` found: the Skills that gained levels as lines, and the Skills learned. */
export interface TallyPaid { changed: boolean; lines: string[] }

/** Writes the tally into `sheet` (Skill experience, Skill quests, the feats) and says what came of it: "Fireball is level 3", "Learned: Frost Nova". The sheet is
 *  changed in memory; the caller writes the save. */
export function payTally(tally: SuperTally, sheet: any): TallyPaid {
  const ups = tally.skill_ups.length, learned = tally.learned.length;
  const changed = !!tally.save_into(sheet);
  const lines: string[] = [];
  for (const u of tally.skill_ups.slice(ups)) lines.push(`${String(u[0])} is level ${Number(u[1])}`);
  const fresh = tally.learned.slice(learned).map((a: any) => String(a.display_name));
  if (fresh.length) lines.push(`Learned: ${fresh.join(", ")} (see the Skill book)`);
  return { changed, lines };
}
