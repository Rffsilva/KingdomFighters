# One damage type, elements are flavor

Part of the [Soft Class System](README.md).

> **Decided 2026-10-28 (Ricardo): "The skills still can have elemental inspiration but the game will only have 1 damage type."** There are no damage types as a mechanic: no per-type scaling, resistances, weaknesses, Wards gems or identity effects. All damage is the same kind and works through the 4 weapon types (Melee, Ranged, Magic, Holy) and their scaling, see [weapons.md](weapons.md#weapon-types-decided-2026-10-14).

## Elements (flavor)
A Skill or attack can still be inspired by an element: **Blunt, Slash, Pierce, Arcane, Holy, Fire, Nature, Ice, Sacred, Lightning** (and **Ki** for the Neutral body Skills). The element is art data:

- its **colors** and effect look (`EffectLooks.elements`, `ArtStyle.element_colors`, `art/style/`),
- its **sound** (`SoundMap` picks `hit_<element>_<weight>` and `cast_<element>`),
- its **tag** (`SkillTags`: Fire, Ice, Lightning, ...), which feeds **Resonance** (two or more equipped Skills sharing a tag strengthen each other, see [skill-upgrades.md](../skill-upgrades.md)), and the status mark of its upgrade tree.

Nothing in the sim reads an element. A new Skill picks the element its idea shows; it changes how the Skill looks and sounds and which tags it shares, not how much damage it does.

## History
Earlier (2026-10-13 to 15) the 10 types were proposed as a mechanic (scaling weights, identity effects, resistances) and then as archetype identities; both were dropped. The archetypes are defined by their class identity (stats, weapons, armor), not an element.
