# Bug batch 6, bundle A: Skills, Uniques and gear rules

## Fixed (in a player's words)

1. Pack of Two (Wolf Companion capstone) now calls two wolves. It used to call one. (`scripts/game/skill_upgrades.gd`, `scripts/sim/combat_sim.gd`)
2. Twin Cubs (Grizzly Familiar capstone) now calls two cubs. It used to call one. (same files)
3. Force Push knocks the enemy back, as its card says. It used to only hurt. (`data/specials/force_push.tres`, `scripts/sim/combat_sim.gd`)
4. Force Pull (Force Push capstone) now draws enemies to you. It did nothing. (same)
5. Warding Word shoves close foes away, as its card says. (`data/specials/warding_word.tres`)
6. Temple Bell shoves foes away, as its card says. (`data/specials/temple_bell.tres`)
7. Lash Pull (Penitent Lash Unique) pulls an enemy to you. The hit itself used to cancel the pull. (`scripts/sim/combat_sim.gd`)
8. Gravity Well (Staff Unique) drags enemies toward its centre. The hit used to cancel the drag. (same)
9. The Juggernaut node said it refilled "Dodges" (charges are gone); it now says Stamina. (`tools/data/skill_trees/barbarian.json`)
10. The Unyielding Gladiator capstone text now says it refills Stamina, as it does. (`tools/data/skill_trees/gladiator.json`)
11. Bramble Snare node said "a rank" for a one-rank node. (`tools/data/skill_trees/druid.json`)
12. The buff chip and the Glossary table called Stamina refills "Dodge refill" and "33% of the charges" (dodge charges are gone). Now "Stamina refill" and "33% of the Stamina". (`scripts/game/buff_icons.gd`, `scripts/game/glossary.gd`, `next/src/client/buff_icons.ts`, `next/src/ui/data/glossary.json`)

## For others

- Thousand Needles, node "nerve_needles": the stagger only applies on the last hit of a needle (`hits_left == 1`), but the needle often lands only 5 or 6 of its 8 hits, so the stagger rarely shows. A fix needs a number or rule choice, so it is not made. Suggested: apply it when the needle ends, hit or not.
- Comments in `scripts/sim/buff_tiers.gd:18` and `scripts/sim/buff_data.gd:46` still say "dodge charges".
- The Reserve attribute text mentions Ultimates (retired).

## Not checked

- Held Block against every boss kind, and the 60 Uniques with a real boss other than the goblin warlord.
- About 115 capstones show no change on a lone cast; the ones sampled need allies, a Mark, a kill or a follow-up hit, so were not fixed.
