# Faith group stages: the plan (Cleric and Crusader Supers)

46 Supers (34 Cleric, 12 Crusader) on 13 stage classes: faith_pillar, faith_sanctum, faith_blaze, faith_descend,
faith_heavens, faith_wings, faith_wheel, faith_nova, faith_divine, faith_ray, faith_strike, faith_blessing,
faith_ascension (one file each, `<look>_stage.gd`). Every stage extends `faith_parts.gd` (the group's shared
helpers: the run's caster index, its live projectiles, the spot a ground cast lands on, columns, wings, halos,
crosses, suns, flames, chains). Each class keeps a `VARIANTS := {id: {...}}` table: the variant changes the
silhouette (emblem, count, arrangement or motion), never only the colour. Follow-ups carry their parent's look.

| Super | Picture its name promises | Stage look (variant) |
|---|---|---|
| Sanctuary (`sanctuary`) | a dome of light rises round you | `faith_sanctum` (dome: ribs arch over the zone) |
| Hallowed Circle (`hallowed_circle`) | a great hallowed circle, cross inside | `faith_sanctum` (cross: a ring with a floor cross and four rays) |
| Sanctum Circle (`sanctum_circle`) | a circle of holy script | `faith_sanctum` (script: two counter turning rings of glyphs) |
| Temple of Dawn (`temple_of_dawn`) | a temple of columns rises | `faith_sanctum` (temple: columns round the rim under a lintel ring) |
| Rapture (`rapture`) | foes lifted on chains of light | `faith_sanctum` (chains: chains from a sky ring down to every foe inside) |
| Sacred Flames (`sacred_flames`) | a ring of sacred fire | `faith_blaze` (ring: flame tongues round the rim) |
| Holy Inferno (`holy_inferno`) | a pillar of holy fire swallows all | `faith_blaze` (inferno: a towering fire column and a filled field of flames) |
| Pyre (`pyre`) | you stand on a burning pyre | `faith_blaze` (pyre: crossed logs under you, flames climbing a stake) |
| Heaven's Verdict (`heavens_verdict`) | heaven's scales pass a sentence | `faith_pillar` (verdict: a column under a pair of scales) |
| Last Rites (`last_rites`) | a grave cross, a column | `faith_pillar` (rites: a cross planted on the foe, a thin long column) |
| Sunfall (`sunfall`) | the sun falls as a column | `faith_pillar` (sun: a sun disc drops down its column) |
| Seraph's Wrath (`seraphs_wrath`) | six pillars of seraph fire | `faith_pillar` (ring6: six columns round the foe, feather tops) |
| Judgment Day (`judgment_day` + 2 follow-ups) | three great pillars, I II III | `faith_pillar` (judgment: three ever wider columns on one spot, numerals) |
| Triune Pillars (`triune_pillars` + 2 follow-ups) | three pillars, a trinity | `faith_pillar` (triune: three columns in a row joined by a triangle) |
| Hammer of Dawn (`hammer_of_dawn`) | a giant hammer of light falls | `faith_descend` (hammer: a maul head swings down, crater and rays) |
| Palm of Heaven (`buddhas_palm`) | a colossal palm comes down | `faith_descend` (palm: an open hand presses down, a palm print left) |
| Heaven's Gate (`heavens_gate`) | a gate of light opens on the foe | `faith_heavens` (gate: arched doors open, a spiral drags in) |
| Heaven's Thunder (`heavens_thunder`) | heaven's gate in the sky, thunder | `faith_heavens` (thunder: a gate in a cloud ring, bolts rain down) |
| Rain of Light (`rain_of_light`) | spears of light rain down | `faith_heavens` (spears: fall and stand in the ground) |
| Angelic Descent (`angelic_descent`) | rise on wings, come down in light | `faith_wings` (angel: two great wings, a landing column) |
| Seraph's Descent (`seraphs_descent`) | a seraph crashes down in fire | `faith_wings` (seraph: six fiery wings, a burning cross scorch) |
| Host of Angels (`host_of_angels`) | twelve angels wheel round you | `faith_wheel` (host: winged angels with halos on each orbiter) |
| Choir of Halos (`choir_of_halos`) | rings of halos circle you | `faith_wheel` (halos: tilted halos on each orbiter, two rings) |
| Nirvana Wheel (`nirvana_wheel`) | the wheel of rebirth turns | `faith_wheel` (dharma: an eight spoked fire wheel rolls out) |
| Exorcism (`exorcism`) | a seal banishes spirits | `faith_nova` (exorcism: a pentacle seal, wisps fleeing out) |
| Hymn of Dawn (`hymn_of_dawn`) | the dawn rises round you | `faith_nova` (dawn: a half sun rises behind you, rays fan) |
| Sanctuary (`sanctuary_of_light`) | a ward pushes foes back | `faith_nova` (ward: a ring of shield stones bursts out and holds) |
| The Last Crusade (`last_crusade`) | a cross of holy fire splits the earth | `faith_nova` (cross: a burning cross cracks out to the reach) |
| Divine Intervention (`divine_intervention`) | a hand of god reaches down | `faith_divine` (hand: clouds part, a giant hand reaches, light bursts) |
| Divine Resurrection (`divine_resurrection`) | heaven raises you, ankh | `faith_divine` (ankh: a wide column, a rising ankh and wings) |
| Requiem of Light (`requiem_of_light`) | a tolling bell, the requiem | `faith_divine` (bell: a great bell tolls, sound rings fall each hit) |
| Revelation (`revelation`) | the last book opens in the sky | `faith_divine` (book: an open book, pages and light shafts falling) |
| Ray of Absolution (`ray_of_absolution`) | a holy ray binds the sinner | `faith_ray` (ray: a straight beam, chains bind its end) |
| Super Fireball (`super_fireball`) | a huge fireball | `faith_ray` (fireball: a great fire orb with a comet tail) |
| Cleansing Fire (`cleansing_fire`) | a wall of fire rolls forward | `faith_ray` (wave: a rolling wall of flame tongues) |
| Dawn of the Crusade (`dawn_of_the_crusade`) | a sun rises behind you, fire floods | `faith_ray` (dawn: a sun behind you, a fan of fire ahead) |
| Flagellant's Fury (`flagellants_fury` + finisher) | a whip flurry, a final lash | `faith_strike` (whip: curling lashes, a long final crack) |
| Zealot's Fury (`zealots_fury` + finisher) | a frenzy of blows, a fiery end | `faith_strike` (zealot: a fan of blow stars, a burning finisher) |
| Divine Verdict (`divine_verdict` + burst) | a sentence: a sword of judgment | `faith_strike` (verdict: a great sword drops point first, burst ring) |
| Crusade (`crusade`) | a banner charge | `faith_strike` (crusade: a cross banner streams behind the charge) |
| Hymn of the Faithful (`hymn_of_the_faithful`) | a sung hymn | `faith_blessing` (hymn: notes rise round a halo) |
| Second Life (`second_life`) | a new life: rebirth | `faith_blessing` (ankh: an ankh rises out of a flame, a heart beats) |
| Unbroken Vow (`unbroken_vow`) | a sword sworn on, a chain unbroken | `faith_blessing` (vow: a sword planted, an unbroken chain ring) |
| Aegis of Flame (`aegis_of_flame`) | a shield of flame | `faith_blessing` (aegis: a flaming shield crest, a fire aura) |
| Avatar of Light (`avatar_of_light`) | you become an avatar of light | `faith_ascension` (avatar: a giant figure of light, halo and wings) |
| Sun Champion (`sun_champion`) | the sun crowns you | `faith_ascension` (sun: a sun disc behind, a crown of rays) |

Build order: the Supers of the presets and the fixed kits first (Sanctuary, Hallowed Circle, Heaven's Verdict,
Triune Pillars, Divine Verdict, Crusade, Pyre, Sunfall, ...), then the rest.
