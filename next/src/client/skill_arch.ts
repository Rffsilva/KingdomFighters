// skill_shapes.gd `archetype_of`: the archetype a Skill is read as, from its stat requirements, else the caster's weapon scaling, else its stats.
const HYBRID_SHARE = 0.4;
const PURE: Record<string, string> = { strength: "barbarian", intelligence: "wizard", dexterity: "ranger", spirit: "cleric" };
const BY_STATS: Record<string, string> = {
  "dexterity+strength": "gladiator", "spirit+strength": "crusader", "intelligence+strength": "druid",
  "dexterity+intelligence": "assassin", "intelligence+spirit": "scholar", "dexterity+spirit": "monk",
};

function fromWeights(req: Record<string, number>, anySecond = false): string {
  const keys = Object.keys(req).sort((x, y) => req[y] - req[x] || (x < y ? -1 : 1));
  const top = req[keys[0]];
  if (top <= 0) return "";
  const second = req[keys[1]];
  if (second > 0 && (anySecond || second >= HYBRID_SHARE * top)) {
    const pair = [keys[0], keys[1]].sort().join("+");
    return BY_STATS[pair] ?? PURE[keys[0]];
  }
  return PURE[keys[0]];
}

/** The archetype id of `action` used by a fighter with `stats` ("" for none). */
export function archetypeOf(action: any, stats: any): string {
  if (action) {
    const f = fromWeights({ strength: +action.requires_strength || 0, intelligence: +action.requires_intelligence || 0, dexterity: +action.requires_dexterity || 0, spirit: +action.requires_spirit || 0 });
    if (f) return f;
  }
  if (!stats) return "";
  const w = stats.main_hand?.();
  if (w?.scaling) {
    const s = w.scaling;
    const f = fromWeights({ strength: +s.strength || 0, intelligence: +s.intelligence || 0, dexterity: +s.dexterity || 0, spirit: +s.spirit || 0 }, true);
    if (f) return f;
  }
  return fromWeights({ strength: +stats.strength || 0, intelligence: +stats.intelligence || 0, dexterity: +stats.dexterity || 0, spirit: +stats.spirit || 0 });
}
