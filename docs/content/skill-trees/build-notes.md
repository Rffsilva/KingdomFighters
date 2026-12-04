# Skill tree build notes (2026-12-04): where the build differs from the design doc

Collected from the helpers' reports, for the final report to Ricardo and for a later polish pass. All on branch claude/project-thread-y7mfi2 unless merged.

## Wizard
- Launched Motes: no second press; motes fly at the nearest enemies on cast. Fire Shield: attacker Burning + 10% less damage. Watchful Owl: dives at enemies within 140 px. Frost Owl, Heavy Well: +3 s cooldown (they add Slow). Event Horizon: Black Hole's base status Rooted -> Slowed, capstone Roots. Focused Ray: x2 damage, one hit. Ice Wall: one rubble heap at the end. Mirror: decoy for 3 s (no image sprite). Ring of Fire: 12 rubble heaps. Great Horned Owl: not ridden, giant owl + 30% speed. Dragonfall: rain of 7 bursts. Overload: longer charge, not hold. Twin Cast: only a second opening beam. Apocalypse Dragon: steered, caster does not ride. Hyper Beam sweeps (hit-look audit flags it, added to KNOWN_FLAGGED).
- No art for Mirror image and Fire Shield.

## Druid
- Two-part rule: ActionData.part2. Rootbreaker now Roots with a 6 s cooldown.
- Echo capstones (Hunter's Snare, Overgrowth, Hunting Bond, Thorn Burst, Hornets, Yggdrasil) are bites on weapon hits. Guard Wolf, Den Mother: taunt lands on the Druid (nothing solo). Pounce: leap 50% farther through enemies, +10 Mana. Creeping Thorns: wider and longer from the start, does not grow. Hurricane: no lift; crushing blow at the end. Twisters: three storms on nearest enemies. Feral Rampage: a 12 s buff, not a new move set. Ironwood: knockback not blocked. Forest: five smaller trees. Great Pack costs 1 more bar.
- Quest text, charts, Skill book text of renamed Skills not regenerated.

## Barbarian
- Gut Hook, Mountain Shove, Colossus Fist now really push on a normal hit (`shoves`): CONFIRM with Ricardo. Juggernaut buff now +10% damage dealt.
- Challenge replaces Stagger with Challenged. Bowling: neighbours take the hit. Dividing Line, Rubble Wall, Fissures: ground tiles, no body block. Boulder: no burst. Leap Again, There and Back: automatic second leap, +15 Mana. Twilight: no pull. Raise the Earth: stops shots, not bodies. Last Stand: ring of four slabs, traps the caster too; a rift also blocks allies and bosses. Iron Giant: +50% max Health, taunts all. Head Count heals the Barbarian (against "only Spirit heals"). Running of the Bulls, World Splitter: +1 bar.
- Old Super modifiers still in tools/data/super_modifiers.json (unused).

## Ranger
- Parting Gift, Caltrops, Lingering Image: one trap at the start. Lingering Image: pulls enemies, no decoy. Shadow Shot: flat 12 damage. Executioner's Shot: any shot fells a Marked enemy under a third Health. Eye of the Storm: ramps, does not move. Pinning Rain: one slowing trap. Blur: an extra arrow on each Combo. Smoke: AI picks another target. Perfect Kill: held charge, "time slows" NOT built; its Root moved to the Nailed capstone. Hobble made at run time (no file, no icon).

## Across all
- No icons, sounds or looks of their own for capstones. test_effect_looks: new tiles of the Druid lack an element and arm motion.
- Key names that clashed between classes were renamed (see the brief, "Names").

## Crusader
- Smiting Chain needed a real yank (`ActionData.yank_px`, never a boss). Hallowed Crush heal ring is centred on the Crusader. Verdict: next Combo or Unique hit repeats the pillar's damage, no burst. Vow for Another: heal to the most wounded ally + own taunt, damage not redirected. Pillars of the Temple, Cathedral of Steel: a ring of rubble, not a cross. Templar Storm base: area round the Crusader. Seraph's Wrath: no seraph model (pillars). Unbroken Vow: stance 0.4 s to 0.8 s (small). Hundred Blows: 10 Mana a loop, at most 10. Bastion and Banner buffs only on a fighter with no other buff.
- Hit-look audit flags holy_crusade, sacred_flames, templar_storm (added to KNOWN_FLAGGED): stage art needs a pass.
- tools/skill_pools/crusader.py (and the Druid's) still carry the old Skill names.

## Other threads
- Gear review thread keys armor "cuts" on the style ids in data/skill_trees.json: gladiator champion, skirmisher, showman; assassin blade, shadow, phantom; scholar sage, cantor, illuminator; monk reaper, abbot, wheel (first six classes already match). Check at each merge; tell that thread if one differs.

## Gladiator
- Cleave and Cast: no Mark; lifts the target 0.5 s, 6 s cooldown. Pinning Chop: Root on the whole hit. Sandstorm (Arena Quake) uses a Mark plus Slow (Mark is Ranger/Monk's: review). Titan of the Arena: a buff, not a form. Hatchet Rain, Javelin Volley, Hundred Hands: instant bites, not projectiles. Follow the Axe, Leap to the Pin: only on a hit. One Great Spear roots the biggest enemy within 420 px.

## Scholar
- Second part that heals: ActionData.sch_mends / sch_mend_who. Apocrypha 2 bars: next 3 Specials within 30 s cast again free as a hymn (kinds and stats swapped). test_skill_pools fails "apocrypha is a Super": a 2 bar Super must be in the "ultimate" pool with cancels_anything, Ultimate poise, invulnerable SF+AF (cleanup).
- Nave: allies healed in addition. Marching Hymn: familiars hit 30% harder. Spell Card: 40% less damage in the stream. Danmaku: 3x wide, no spiral. Hymn of Dawn: verses by themselves. Vigil Light: hold fires again each second, 12 Mana. Choir: two extra verses. Wandering Storm: one steered storm. AI and auto combat do not know the mend or the gag.

## Assassin
- Two-part Skills lost their old Marks (Mark is Ranger/Monk's); capstones use "under a status" or Bleeding. Base Skills that already Mark (Assassinate, Ghost Kunai, Shades, Final Contract) still do.
- Bodyguards: Shades echo Combo and Unique hits only. Thousand Cuts: 60 px, 150% harder. Raven King: one raven dive for 600%. Shadow Dance: always five dashes; "darkness" = monsters pick someone else, no screen darkening. Corona: not a ring. A Shade's repeat is an area hit round the Shade.
- test_hit_look flags shadow_dance_5 (FAR): the last dash meets the arena wall in the audit. Needs a look (cleanup).

## Monk
- Tethered Flash: active frames 4 to 12 (three crescents). Moon Reaver is a boomerang. Smoke and Steel, Offering: fixed 8 s window. Clear Sky: "no cooldown" does nothing (Storm Lotus has none); removes Stagger, +30% damage. Storm Dragon: seeking projectile. Turning Wheel, Tolling Bell: instant area hits. Black Fang, Reaper's Vault, Reaping Hook drop the Holy part.

## Cleric Supers
- Sanctuary's base unchanged. Judgment Day's mark replaces the Root on the first pillar. Hammerfall, Seven Seals, Cathedral cost 20 Mana. Wield the Dawn: a buff, not a new Combo. Seven Seals: one steered zone dropping pillars. Guardian Angel: halves damage, no angel body. Carry teleports the ally. Cathedral destroys enemy shots in the dome. Carry, buffs and the Resurrection rising do NOT work on online allies yet.
- hammer_of_dawn added to hit-look KNOWN_FLAGGED (WIDE).

## State 2026-12-04 afternoon
All 170 trees are hand trees with a default capstone (data/skill_trees.json). Per-class tests pass together.
