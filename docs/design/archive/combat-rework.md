# Combat rework (decided 2026-10-26, stages 1 to 3 built)

Ricardo's cut-the-complexity pass on combat (thread "Cut complexity and make the game clearer"). It replaces light / medium / heavy, the Gatling and the second weapon with a smaller kit. **This is a major rewrite and it will be built slowly, in stages** (see Build order). Until a stage is built, [combat.md](../combat.md) and the other docs still describe the game. The pre-rework game is kept by the `play-test-1` tag. Items marked **Proposed** are Claude's, not confirmed.

## The kit at a glance
| Before | After |
|---|---|
| Light, medium, heavy, Gatling chains | **Combo** (cone, 3-hit chain) and **Unique** (one per weapon family) |
| 3 Specials, 2 Supers, 1 Ultimate per weapon set, 2 weapon sets | **2 Specials, 1 Super, 1 Ultimate** for the character. No second weapon, no weapon swap |
| Ultimate costs 3 bars | Ultimate costs **2 bars** |
| Super gauge | Called **SG** from now on. Same fill calculation as today (0.3 per damage dealt, 0.15 per damage taken) |
| Specials cost Mana and Stamina | Specials cost **Mana only** |
| One-handed weapon + dual wield or shield | One-handed weapons split into **main hand** and **off hand** |
| Players have no poise (flinch from everything) | **Poise is a filling bar** for everyone, bosses included |
| Glancing Blows | Renamed **Delayed damage** (Dexterity's armor defense, mechanic unchanged) |

## Buttons (Xbox notation; Proposed layout where marked)
| Button | Action |
|---|---|
| X | **Combo** attack |
| Y | **Unique** attack |
| A | **Dash** (the dodge and the dash are the same action) |
| B | **Block** with an off hand, **parry** without one |
| LB / RB | Special 1 / Special 2 (**Proposed**) |
| LT | Super (**Proposed**) |
| RT | Ultimate (**Proposed**) |

Skills sit on the top buttons (bumpers and triggers). Keyboard and touch layouts follow the same split and are redone with it (**Proposed** when built, see [controls.md](../controls.md)). The two-button rule for Supers and Ultimates and the Soulslike gamepad preset need a pass once the layout is built.

## Combo attack
- A **melee cone** attack (22 degrees half angle, and every hit is melee: about 72 px for the first hit, see [weapon-attack-design.md](../weapon-attack-design.md); decided 2026-10-28). Pressing it again during the window after a hit continues the chain: **about 3 hits** for a normal character, each with its own animation. Fewer or more for some families if their feel needs it.
- The cone hits every target inside it once per swing (one attack, one hit per target), which is what makes it good against hordes.
- **The Gatling is gone.** The chain is the only link between Combos.
- Each hit costs Stamina. The chain's later hits cost **Proposed** 20% more, as today's chains do (combat.md).
- Reach, cone angle and frame data come from the weapon family, as the move sets do today.

## Unique attack
- **One per weapon family, 20 in all** (24 families today, minus the 4 that become off hands: Shield, Seal, Catalyst and the new Buckler, which replaces the Crossbow).
- It is an **attack**: it costs **Stamina only** (no Mana, no cooldown), uses the family's own action and fills SG like any attack.
- It is what makes a family feel different. A bow fires an arrow, but each family has its own, a Unique is never shared. Tiers of a family share it, as they share move sets today.
- Contact rules, poise damage and range are per family and written family by family when built.

## Cancels
- **Attacks** cancel into **Skills** and into the **dash**, **only on hit**.
- **Dash**: its recovery frames (RF) can be cancelled into an attack (**Dash cancel**).
- **Block and parry** cancel into a dash **only when they actually block or parry**.
- The other limit on all of it is **Stamina**, so frame data still matters: nothing is free.

## Skills
- **2 Specials, 1 Super, 1 Ultimate** for the character, chosen from the archetype's pool. They belong to the character, not a weapon. A typed Skill still needs a weapon of its type in hand (as today).
- **Specials** cost Mana only. **Supers** cost 1 SG bar, the **Ultimate 2 bars**.
- **Mana** is refilled by attack damage dealt (as today, see combat.md). **SG** is filled by attack and Special damage dealt, and by damage taken at the half rate, as now.
- This removes the second weapon set's Skill list. The roughly 760-Skill pools shrink to what 4 slots need: the pool, offers and level-up pages are redesigned in a later stage (this also settles the cut-complexity audit's Skills item and Mana-versus-Stamina question).
- Weapon swap and dual wielding of two attacking weapons are gone.

## Hands: main hand and off hand
- One-handed weapons are **main hand** or **off hand**. Two-handed weapons use both.
- **All off hands block.** Off hands that don't block may come later; not now. Off hands have no attacks to start with (defensive only).
- **B blocks with an off hand and parries without one.** **Two-handed weapons keep the parry** and have no off hand.
- A weapon's scaling is what the stat does *for that item*; it is not a property of the stat itself.

| Off hand | Scales with | Effect of its scaling |
|---|---|---|
| Shield | Strength | Reduces the Stamina lost per blocked hit |
| Seal | Spirit | Reduces the passive Stamina drain of holding the block (Holy block, as today) |
| Catalyst | Intelligence | Increases the block's area |
| Buckler (new, replaces the Crossbow) | Dexterity | Reduces the SF and RF of the block. It has no attacks |

- **A one-handed weapon can also go in the off hand** (2026-10-30): B parries with it and it adds 10% of its base damage and scaling, see [parry-and-dual-wield.md](parry-and-dual-wield.md).
- **Throwing weapons** move to the main hand.
- **Crossbows are removed.** Their content (weapons, icons, art, presets, Skills) is retired, not deleted from history.
- The 20 families left with attacks are the main-hand and two-handed ones.

## Poise: a filling bar
- Poise stops being all or nothing. Every fighter has a **poise bar**. Each hit adds **poise damage**; when the bar is **full the fighter flinches** (hitstun) and the bar empties. The bar drains back over time.
- The higher the bar's maximum, the more hits it takes. Hits below the flinch point don't interrupt the action.
- **Players have a static poise bar** (the same for everyone), so in PvP Combos and Uniques stagger each other. Nothing gives players poise defense, to keep PvP balanced. Bosses and mobs get theirs from their unit data. **Bosses have poise** (they did not flinch at all except from Ultimates before).
- Attacks have **poise damage**: Combo low, Unique more, Skills most (**Proposed**; numbers when built, a balance pass only if Ricardo asks).
- **Strength**: adds **flat damage to attacks, before scaling**, and (since 2026-10-27) **max Stamina**; the poise damage it added went when Endurance was removed. It no longer adds flat melee damage in the old way; it fuels the Barbarian: more damage means more Mana and more SG while the fight goes on.
- **Delayed damage** (Dexterity's armor defense, formerly Glancing Blows): a share of hit damage is taken over time instead, as the old "Staggered damage". It has nothing to do with poise; it was renamed so "Staggered" doesn't clash with the poise flinch.
- The buff effect "poise" and the monster poise ranks (light, medium, heavy, super, ultimate) are replaced by bar values when built.

## What this touches (why it is staged)
The sim (actions, input, cancels, poise, stats, SG), input bindings and touch, the AI, enemy soldier kits (Grunts did lights only: now Combos), weapon data (~40 weapons, 24 families: new move sets), off hands as a new equip slot, the Characters screen and Armory, the 10 archetype presets and their Skill pools, the Tutorial (30 lessons rewritten), the Glossary, art and animation (3 Combo hits and a Unique per family), SFX mapping, Online netcode and saves (old characters migrated: a second weapon set's gear goes to the Armory), and every test and the balance and weapon sims. Rollback stays deterministic: integer math only.

## Build order (Proposed; each stage a merged PR and a play test)
1. **Input and kit** (built 2026-10-26): new buttons, A as dash, B as block/parry, Combo and Unique buttons (Combo plays the light, Unique the heavy; the medium is only reached through the dash attack, the parry counter and the guard counter, and by the AI), 2 Specials + 1 Super + 1 Ultimate (the kit is sliced, the pools are redone in stage 6), SG and the 2-bar Ultimate, Specials on Mana only (`SimConfig.specials_cost_stamina`), weapon swap button gone (the sim still holds the second set until stage 4). Bosses keep their whole kit (`SimInput.special_extra`). The Soulslike layout is RB Combo, RT Unique, LT block, A dash, X / B Specials, Y Super, LB Ultimate. The Tutorial's lessons on medium, medium gatling and weapon swap are dropped and a few others trimmed; stage 7 rewrites it.
2. **Combo chain and cancels** (built 2026-10-26): melee Combos also hit a cone (since 2026-10-28 Uniques do not: only a Unique with its own `cone_percent` has one, the others carry -1 = none; `ActionData.cone_percent`, default `SimConfig.normal_cone_percent` 40 = 22 degrees half angle (was 100 = 45 until 2026-10-28), on top of the box, so reach is unchanged); the chain (still today's light, medium, heavy slots under the one Combo button, 3 hits; the families get their own hits in stage 5) continues up to `SimConfig.chain_window_frames` (8) into the recovery of a hit that connected; any Combo or Unique that connected cancels into a Special, Super or the dash, and a Combo into a Unique marked `combo_cancel` (Skills don't cancel into Skills); the dash's last frames cancel into the Combo (the dash attack) or the Unique; a successful parry or block cancels into the dash. Stamina limits all of it (chain hits cost 120%). The view still draws the box, not the cone.
3. **Poise bar** (built 2026-10-26) for everyone: `FighterState.poise_milli`, hits add `SimConfig.poise_damage` by poise level (40 / 70 / 100 / 150 / 300, **Proposed**) plus Strength (`StatRules.poise_damage_per_point`), a full bar flinches and empties (a fighter already in hitstun stays flinched), the bar waits 60 frames then drains 60 a second; players' bar is static (100), units get `UnitData.poise_max` or their rank's (Champion 160, Elite 220, Boss 300, so one Ultimate staggers a Boss); a poise buff adds 40 a tier; blocks and parries add none. The gatling no longer keeps its first hit's poise. Strength's flat damage was already added before scaling. "Glancing Blows" is now "Delayed damage" in every text (code names unchanged). The HUD shows a thin poise bar under Health. Tests that assume a hit flinches by its level use `tests/poise_legacy.gd`; `tests/test_poise.gd` tests the bar with the real numbers.
4. **Hands** (built 2026-10-26): one weapon set (`FighterStats.weapon` and `off_hand`; the second set, the swap action and the Versus start set are gone, an old character's second-set gear is tucked into the Armory by `AccountChest.tuck_spares`), `WeaponData.off_hand_kind` (Shield, Seal, Catalyst, Buckler) with `StatRules.off_hand_effect` (Shield: less stamina per blocked hit, Seal: less hold drain, Catalyst: wider block arc, Buckler: faster block), all off hands block and have no attacks (their old attack data stays on the files until stage 5), Power comes from the main hand only, the Wasp Buckler line (Dexterity) replaces the Crossbows (art and icons rendered), the chest's off hand slot only offers off hand items. The Ranger is Knives + Buckler. Tests that assumed two sets or off hand attacks were rewritten or dropped.
5. **Uniques and Combo chains per weapon family** (built 2026-10-26, in one PR): `WeaponData.unique` (read by Y through `unique_action()`, the heavy when empty), one Unique per main hand family written by `tools/gen_uniques.py` from the family's heavy move (`<family>_unique.tres` next to the move files, shared by every tier, numbers **Proposed**), see the table below. The Combo chain stays the family's light, medium and heavy (about 3 hits). Each Unique has its own arm motion (`tools/gen_unique_motions.py`, built in #363) and the view draws the cone of a swing that has one (only Arena Cleave, Tome Slam and the Censer's front swipe: a thrust, a whip or a slam is not a fan).

| Family | Unique | What it is |
|---|---|---|
| War Hammer | Earthshaker | a slam all around the hammer |
| Greatmaul | Colossus Crush | a slow forward moving slam that pulls the target in and lets a Combo link (reviewed 2026-10-27) |
| Bloodsand Axe | Arena Cleave | a wide swing that catches a crowd |
| Colosseum Halberd | Impaling Sweep | the halberd's long reach in one hard thrust |
| Elderthorn Spear | Impaling Lunge | a lunge across the floor that opens a wound |
| Dawnbreaker | Dawn Cleave | a long, bright blow of the great blade |
| Censer Flail | Orbiting Censer | one spin all around, a single round with nothing after it (2026-11-03; it had a front swipe follow-up until then), radius 112 (was 84) |
| Thornroot Cudgel | Briar Lash | a reaching swing that slows the target |
| Penitent Lash | Scourge | a long whip that cuts and bleeds |
| Dawnfist Wraps | Fist Flurry | a fast burst of hits |
| Rimeblood Kris | Rime Stab | a quick stab that chills |
| Gloamfrost Spellblade | Storm Beam | the raised blade looses a short, thick beam of lightning (changed 2026-10-28, was Frostbound Slash) |
| Windreaper | Reaping Gale | one advancing 360 degree swipe, a single hit (reviewed 2026-10-27) |
| Kestrel Knives | Quick Hurl | a fast throw to keep the distance |
| Galewing Recurve | Piercing Shot | a slow, hard arrow |
| Staff | Arcane Surge | a burst of mana all around the staff |
| Wand | Spark Burst | a fast spark, little damage |
| Last Rite Sceptre | Rite of Judgment | a ring of holy light |
| Litany Scroll | Recitation | a chant that wounds all around, again and again |
| Codex Of Ages | Tome Slam | the codex brought down wide and hard |

**Uniques review (2026-10-27, with Ricardo, all 20 one by one).** Changes made: Earthshaker hitstun 40 (positive on hit); Colossus Crush redesigned (30 / 6 / 22, 230%, moves 120 px, pulls in 40 px, hitstun 40, links a Combo); Orbiting Censer is a spin into a front swipe; Reaping Gale is one advancing swipe (150%, hitstun 36); Impaling Sweep, Impaling Lunge and Scourge bodies 24 / 20 / 20 px wide (narrow boxes make diagonals unreliable); Quick Hurl hitstun 22 and Spark Burst 20 (they combo only at point blank); Piercing Shot startup 24 and push 48 (Ricardo will keep watching: it is the Bow's only ranged attack); Arcane Surge area 76 and hitstun 26, Rite of Judgment radius 100 and hitstun 26, Tome Slam hitstun 26 (a big area should be neutral on hit); Rime Stab -1 on block (blockstun 11). Liked as they were: Arena Cleave, Impaling Sweep, Impaling Lunge, Dawn Cleave, Briar Lash, Scourge, Fist Flurry, Rime Stab, Frostbound Slash, Recitation. **A Combo links into a Unique, and since 2026-10-28 a Combo hit that connected can also cancel into the Unique of 12 families** (`ActionData.combo_cancel`, `CombatSim.is_unique_cancel`, same on-hit window as the cancel into Skills; Ricardo reversed the earlier "never cancels into it"): Earthshaker, Arena Cleave, Impaling Sweep, Dawn Cleave, Orbiting Censer, Briar Lash, Scourge, Fist Flurry, Rime Stab, Storm Beam, Reaping Gale, Spark Burst. The slow set-up (Colossus Crush), the opener (Impaling Lunge), the ranged Uniques (Quick Hurl, Piercing Shot) and the area casts (Arcane Surge, Rite of Judgment, Recitation, Tome Slam) stay link only. A Unique never cancels into a Unique, and a whiff cancels nothing. Blockstun is a flat number per action, copied from the family's heavy. The Tutorial's Greatmaul dummies start their Unique 6 ticks earlier (`opponent_first` 90) to hit at the same moment.

6. **Skills** (built 2026-10-26, slots and presets): a character equips **2 Specials, 1 Super and 1 Ultimate** (`CharacterSheet.SET_KINDS`, the Armory's and the Characters screen's Skill slots, the fight HUD's bar), the 10 presets carry 2 + 1 + 1, a character saved with 3 + 2 + 1 slots keeps its first 2 Specials, its first Super and its Ultimate. **The pools and the level-up offers are unchanged** for now (a character still learns about 19 Skills by level 30 and picks which 4 to equip): shrinking or reshaping them is a design question on the to-do list.
7. **Tutorial, Glossary, AI and soldier kits, saves migration, cleanup.**

## Open questions
- Exact bar sizes, poise damage per attack and drain rate (numbers, **Proposed** at build time).
- The Soulslike and Custom gamepad presets, keyboard keys and touch buttons for the new layout.
- Whether the Combo chain length varies by family (two-handers 2?).

**Storm Beam (2026-10-28, Ricardo):** the sword's Unique had a 140% cone and a 180 px box that did not match its animation ("no way a sword could cover all that"). It is now a lightning beam: a projectile (`storm_beam_projectile.tres`: radius 32 against the usual 10 to 14, speed 560, lifetime 14, so it flies about 130 px and is gone, 200 px from the user at most) with a point-blank box at the blade (reach 72, 22 px wide, no cone), the same 18 / 4 / 24, 22 Stamina and 138% as before (the Slowed status went: it was frost). Drawn as a `bolt` (new flying shape: a glowing sheath round a jagged core that crackles, with forks), lightning element, the beam's shot sound. The arm motion raises the blade and thrusts it forward. `tools/gen_uniques.py` takes a family name (`gen_uniques.py gloamfrost_spellblade`) and writes the beam from its `PROJECTILES` and `LOOKS` tables.


## Free Combos and one hitbox per weapon (decided and built 2026-11-01)

- **Combo hits cost no Stamina** (and don't pause its regeneration). Only a weapon's Unique, the dash and the block spend it; Skills cost Mana. `CombatSim.is_combo_hit`. Stamina gems (Thrift) and Precision's cost cut now matter for Uniques and the dash.
- **One hitbox per weapon**: the light, medium and heavy hits of a family share the same reach, half width and cone; the weapon's length class sets it (short 49, medium 60, long 79 px past the body, widths 18 / 22 / 26; bare hands 20, the Lash 118). Speed, damage, hitstun, step-in, sound and effects tell the hits apart. Hits that were areas (Sacred Mace and Dawnbreaker heavies, the Codex's) are the same box now. The Wand's and Staff's heavy blasts keep their reach. `tools/gen_combo_hitboxes.py` writes it; the Fists hook, the mace Smite and the Lash overhead arm motions were stretched to match (`art/human/rig.tres`).
