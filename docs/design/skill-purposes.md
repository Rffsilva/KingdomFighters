# Skill purposes

Decided with Ricardo, 2026-10-26. Every Skill (Special, Super, Ultimate) has one **primary purpose**: the job it does in a fight. The star chart ([skill-design-guide.md](skill-design-guide.md)) says how much a Skill spends; the purpose says what it is for. A kit of 2 Specials, 1 Super and 1 Ultimate ([archive/combat-rework.md](archive/combat-rework.md)) is built by picking purposes that work together, and a Skill is designed by asking which purpose it serves and what the chart must show for it.

The purpose is read from the chart and the Skill's data by `tools/skill_purposes.py`, which writes [content/skill-purposes.md](../content/skill-purposes.md) (every Skill by purpose) and `data/skill_purposes.json` (the game's copy; nothing in the sim reads it, it is for menus and offers later). It is a tag, not a mechanic: it changes no number.

## The purposes

| Purpose | What it is for | Defining trait on the chart or in the data |
|---|---|---|
| **Reversal** (Specials only) | Escape pressure and punish: invulnerable from the first frame, then hit | Invulnerable from frame 0 for 6 or more frames, and it has a hitbox |
| **Mobility** | The goal is to move the user: a dash, a blink, a hop back and shoot with a bow. It may deal damage | Travels 90 px or more (forward or back); a forward travel with high hitstun is a starter instead |
| **Combo starter** | Opens a combo: you move in and the target is left in high hitstun | Hitstun 5 or more, and the user moves in (or it hits from where you stand) |
| **Combo extender** | Keeps a combo going: the target is pulled closer while in high hitstun | Hitstun 5 or more, and it pulls the target in |
| **Combo finisher** | Ends a combo: high damage that pushes enemies away | Damage 7 or more and a push of 5 or more on Displacement |
| **Control** | Locks enemies down with crowd control | CC 6 or more (a Skill with CC 4 and nothing stronger also counts) |
| **Crowd clear** | Kills hordes | Area 6 or more |
| **Burst** | A lot of damage for a long cast or a high cost | Damage 8 or more |
| **Displacement** | Sets up or escapes a fight by pulling groups in or pushing them away | Displacement 5 or more, without the damage of a finisher or the hitstun of a combo Skill |
| **Zoning** | Damage or pressure from afar | Range 6 or more |
| **Buff** | Empowers the user or the team; no attack | A buff and no damage |
| **Sustain** | Heals | Any healing |
| **Poke** | Quick, light damage with a small effect, for chip and pressure | What is left: nothing above applies |

- **Reversal is for Specials only.** Supers and Ultimates are invulnerable by rule, which would make every one of them a reversal; they get their purpose from their effect.
- **One primary purpose**, picked by the first rule that fits (Sustain, Buff, Reversal, Mobility, Finisher, Extender, Starter, Control, Crowd clear, Burst, Displacement, Zoning, Poke). A Skill can do more than one thing; only its main job is tagged.
- **Starter or extender is about who moves**: a starter moves *you* in, an extender moves the *enemy* closer. A finisher is the reverse of an extender: it pushes away.
- The thresholds (**Proposed**) are at the top of `tools/skill_purposes.py`; a judgment call goes in `PURPOSE_OVERRIDES` there.

## Using the purposes
- **Designing a Skill** (`create-skill`): name the purpose first, then check the chart shows it (a Reversal needs invulnerable frames from the start, a finisher needs both damage and push, a starter needs hitstun and a move in). Run `python3 tools/skill_purposes.py` once the data exists.
- **Archetype diversity**: besides the star chart's even axes, an archetype's pool should cover the purposes that fit its fantasy (a Cleric: Sustain and Buff; a Ranger: Mobility, Reversal and Zoning).
- **Shown in the game** (built 2026-10-26, `SkillPurposes`): a "Purpose:" line on a Skill's card in the Armory and the level-up offers, and a Purposes list in the Glossary (names and texts come from `data/skill_purposes.json`).
- **Offers lean toward variety** (built 2026-10-27, Ricardo: "I want people to know what they are choosing"): a Skill whose purpose none of the Skills the character already knows of that kind has takes `StatRules.offer_new_purpose_percent` (150, **Proposed**; 100 turns it off) of its raffle tickets (`SkillOffers.tickets`). The card shows the purpose, so the player sees what they pick.
- **Counts per archetype**: [content/skill-purposes.md](../content/skill-purposes.md) ends with each archetype's count per purpose and Skill type. Displacement was the thinnest purpose, so each of the four archetypes that had no Displacement Special got one (2026-10-27): Battering Shove (Barbarian), Repulsor Pulse (Wizard), Smiting Shove (Crusader), Glacial Gust (Assassin). Numbers **Proposed**, no balance pass.
