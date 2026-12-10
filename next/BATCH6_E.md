# Bug batch 6, round 2, bundle E: Skills, Uniques, monsters and gear rules (branch claude/project-thread-82pacz)

Played in the generated sim (vitest and vite-node scripts on real fighters against goblin grunts, Champions, Elites, Race Fighters and all 49 bosses and gods): every one of the 60 Uniques (20 preset weapons x 3 picks) against every boss kind with the boss AI on and off, held Block against Stamina 0, every node and capstone of the 170 Skill trees baked alone and compared with the base Skill in 5 fights (a lone enemy, a crowd with an ally and a Mark, a far crowd, enemies with Burning / Slowed / Rooted / Staggered, real monster AI), monsters for 60 seconds each next to a player who never fights back. No error, NaN or stuck state came out of the Uniques against bosses, the monsters never stood still for more than a second, and a held Block at 0 Stamina rises as soon as 10 comes back.

## Fixed

1. A guest's held Block showed on the owner's screen as a Unique swing for shield weapons (Hammer, Axe, Flail, Club): the owner's copy of a guest runs with an empty input, so the new tap rule always turned the copy's guard into the Unique. A copy of another player's fighter now skips the tap rule. (`scripts/sim/combat_sim.gd`)
2. A boss was shoved by any body that touched it: walking into it, a dodge through it, an enemy dragged onto it by a Gravity Well. Bosses are never moved; the other body gives way alone now. (`scripts/sim/combat_sim.gd`; this also fixes the standing failure "gravity well: a boss is never dragged" of `tests/test_signature_uniques_3.gd`)
3. The Black Hole (and the Gravity Well, Hurricane, Eclipse, Last Rites, Heaven's Thunder, World Tree and Black Moon zones) dragged its victims toward the caster along the shot's heading, out of the zone they were meant to be held in: after two hits the enemy was 170 px away, the other ten hits and the Black Hole's "Supernova" end burst hit nothing. A planted zone now draws its victims to its own centre and stops there. (`scripts/sim/combat_sim.gd`)
4. Shove of Faith "throws the enemy back" but never moved anyone, so its "+20% push a rank" node and its "Come to the Light" capstone did nothing. Six more Skills with the same card or knockback node did not shove either: Wings of Mercy, Avatar of Dawn, Spear Lunge Beast, Primal Roar, Backflip Shot, Rolling Volley. They shove now (bosses still never move). (`data/specials/*.tres`)
5. "+10% damage a rank" on Consecrate and on Gravity Well did nothing at all (their hit is 1, and 1 plus 30% rounds back to 1); on hits of 3 and 4 the first rank did nothing. A rank of damage now adds at least 1. (`scripts/game/skill_upgrades.gd`)
6. The Bell Vault node "The bell's light mends 15% more a rank" did nothing, because the bell heals through its ring, not the Skill's own heal. It mends more now. (`scripts/game/skill_upgrades.gd`)
7. The Glossary's words for Block, Dodge, Cancel and the refill buff were fixed by hand in the JSON, but the source that writes it still said "a short, timed window", "spends one of your Stamina", "costs its charge" and "dodge refill", so the next dump would bring them back. The source says what the JSON says now, with the Block and Dodge costs read from the data. (`scripts/game/glossary.gd`; a fresh `tools/glossary_dump.gd` run gives the committed `glossary.json` word for word)
8. The Reserve attribute (an old weapon attribute that counts as Surge) still said "your Supers and Ultimates". (`tools/gen_attributes.py`, `data/attributes/attribute_table.tres`)
9. Four class cards (Ranger, Gladiator, Assassin, Monk) and three Skill cards (Knifepoint Rush, Viper Knife, Death Lotus) still said "Dexterity" in the data; the stat is Agility. (`data/archetypes/{ranger,gladiator,assassin,monk}.tres`, `data/specials/{knifepoint_rush,viper_knife,death_lotus}.tres`)

## Checks

- `tests/test_batch6_e.gd` (Godot), `next/test/game/batch6_e.test.ts` (vitest).
- Godot: test_skill_upgrades, test_glossary, test_held_block, test_shield_weapons, test_stamina, test_attributes, test_attribute_rework, test_signature_uniques 1 to 4 pass.

## For others

- `tests/test_combat_sim.gd` fails 25 of 195 checks before and after this batch (parry timing, "staff full gatling ends in a bolt", "every weapon attack has a melee hitbox" for 12 zone tiles): stale tests, not touched.
- More Skills whose card says they push or throw foes back have no `shoves` flag and no knockback node (Dragon Punch, Ground Slam, Lumen Shard, Miracle, Second Wind, Shatter, Somersault Kick, Stone Fling, Thunderclap Palm, Tiger Knuckle, Wraith Thrust, Inner Awakening, Heaven-splitting Roar, Arena Quake, Time Warp, Temple of Dawn). Either add `shoves = true` (as for the seven above) or cut the words. A design call, not made. Suggested: add the flag to the single-target ones, cut the words from the area bursts.
- Mending (gear attribute, "increase the healing you do") scales only the Skill's own heal, not healing rings, zones or the bell. Suggested: leave, or say "your Skills' healing".
- About 60 capstones show nothing in a fight that has no ally, no kill, no Shade or no second press (Shades, "if the target dies", "press again", "allies inside"); their effects were read, not played.
- A monster that picked the Unique and then spent its Stamina on a dodge stands at reach until 35 Stamina is back (at most about 1 second in 60 s of fighting; not changed).
- `scripts/sim/buff_tiers.gd:18` and `buff_data.gd:46` comments still say "dodge charges". The Training Room and Pen menus of the Godot game still say "Dodges" for the free-Stamina switch (the new client's label is bundle H's).
- Black Hole and its seven kin hit about three times as often now that enemies stay inside (the hits were always in the data): a balance pass may want to look.

## Not checked

- Capstones that need a second press, a Shade, a kill or a Combo hit between casts (about 60), and hybrid Skills with every weapon of both families.
- Old saves in the browser (only the Godot `weapon_picks` reader and its clamp were read).
- The Great Tree and feast texts (no word of dodge charges, Precision or the amplifier was found in them).
