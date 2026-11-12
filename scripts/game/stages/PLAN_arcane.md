# Arcane group plan: the Wizard and Scholar Supers

Stage every Skill, 2026-11-12 (project files `specs/skill-stages-all.md`, brief `specs/stage-group-brief.md`).
47 Supers in the group; Starfall (`constellation`) and Time Warp (`hourglass`) are the core group's. The other
45 (and their follow-ups) are staged here by 12 stage classes. Shared drawing (beasts, books, glyphs, clock
faces, the live projectiles of a run) is in `arcane_parts.gd` (`ArcaneStage`, which every stage below extends).
Per Skill differences are `VARIANTS` in `group_arcane.gd`: each changes the silhouette (emblem, count,
arrangement, motion), never only the colour.

## Stage classes

| Look | File | Picture family |
|---|---|---|
| `arcane_summon` | `arcane_summon_stage.gd` | A gate opens on the floor (book, grove, circle, night, rift); beast emblems leap out of it toward the live familiars; the gate closes. |
| `arcane_orbit` | `arcane_orbit_stage.gd` | A great wheel round the caster: spokes, a rim and a motif per spoke (star, storm ball, note, thorn, page, eye). |
| `arcane_clock` | `arcane_clock_stage.gd` | A frozen clock field on the floor: a dial, hands that stop or run back, cracks of ice or a turning page. |
| `arcane_weather` | `arcane_weather_stage.gd` | Weather sits on the prey: a snow cloud and streaks, a hurricane funnel, a black moon dome with blade glints. |
| `arcane_fire` | `arcane_fire_stage.gd` | Fire on the floor: a sea of flame tongues round the caster, or a carpet unrolling behind a dash. |
| `arcane_meteor` | `arcane_meteor_stage.gd` | A rune target, the sky cracks, a rock falls with a tail, a crater with a molten rim. |
| `arcane_beam` | `arcane_beam_stage.gd` | Something that fires down the line: charging hands, a prism, a scroll of verses, three rune circles. |
| `arcane_vortex` | `arcane_vortex_stage.gd` | A whirl round the caster: a black hole and accretion disc, a cyclone of blades, a storm of chilled runes. |
| `arcane_ascend` | `arcane_ascend_stage.gd` | A buff or a form: an emblem rises over the caster (archon wings and crown, the book, the archmage's pointed sigil, gears of time, rings of holy text). |
| `arcane_mirror` | `arcane_mirror_stage.gd` | A pane of mirror stands, the caster steps through, it shatters, a nova where they come out. |
| `arcane_seal` | `arcane_seal_stage.gd` | A seal at range: a chained book that breaks, a sword of judgment over a sigil, wings of glyph, a spell card over bullets. |
| `arcane_litany` | `arcane_litany_stage.gd` | Words of a chant ring the target with each blow; Amen stamps a great cross of text. |

## Every Super

| Skill | Picture its name promises | Look and variant |
|---|---|---|
| Apocalypse Dragon `apocalypse_dragon` | a fire dragon from a circle | summon: circle gate, one great dragon emblem |
| Infinite Library `infinite_library` | shelves open, three owls fly | summon: book gate with shelves, three owls |
| Parliament of Owls `owl_parliament` | two owls on a branch | summon: book gate, two owls on a perch |
| Court of Owls `owl_parliament_court` | owls on a judge's bench | summon: book gate, two owls, a gavel and bench |
| Night Parade `spirit_menagerie_night` | shadow beasts march, lanterns | summon: night gate, two great shadow beasts, lanterns |
| Spirit Menagerie `spirit_menagerie` | a grove, a bear and a wolf | summon: grove gate, bear and wolf |
| Call of the Pack `call_of_the_pack` | wolves bound from the woods | summon: grove gate, two wolves, trees |
| Moon and Claw `moon_and_claw` | a pale moon, a cat and a wolf | summon: grove gate, wildcat and wolf, a moon overhead |
| Raven Storm `raven_storm` | ravens burst from a cloak | summon: night gate, a flock of ravens bursting up |
| Hydra Venom `hydra_venom` | three serpent heads from the floor | summon: rift gate, three serpent necks |
| Frost Wyrm `frost_wyrm` | an ice serpent coils up | summon: rift gate, one coiling wyrm |
| Summoning Circle `summoning_circle` | a great circle, a phoenix and a crow | summon: circle gate, phoenix and crow |
| (Living Library's owl `living_library_owl`) | the owl of the library | orbit (carries Living Library's look) |
| Seven Stars `star_familiars` | seven stars on a wheel | orbit: seven spokes, stars, a constellation rim |
| Storm Halo `storm_halo` | lightning balls in two rings | orbit: two rings of storm balls, a halo crown, bolts |
| Wisp Choir `wisp_choir` | singing wisps, music | orbit: a stave ring, six wisps, rising notes |
| Tempest of Thorns `tempest_of_thorns` | thorned vines whip round | orbit: eight vines rising from the floor, thorns |
| Living Library `living_library` | pages circle, an owl | orbit: a book under the caster, a storm of pages |
| Omniscience `omniscience`, `omniscience_word` | an all-seeing eye, words rain | orbit: a great eye opens over the caster, wisp ring, words fall |
| Frozen Hour `frozen_hour` | a clock frozen in black ice | clock: black ice dial, hands frozen, cracks spread |
| Stop the Clock `stop_the_clock` | a page of time turns back, hands stop | clock: a vast dial, hands spinning back and stopping, a page turning |
| Blizzard `blizzard` | a snow cloud, driving snow | weather: cloud over the prey, slanting snow, drifts |
| Hurricane `hurricane` | a funnel of wind | weather: a funnel column on the prey, debris |
| Moonless Night `moonless_night` | darkness, a black moon, blades | weather: a dark dome, an eclipsed moon, blade glints |
| Sea of Flames `sea_of_flames` | the floor floods with flame | fire: flame tongues rising in rings round the caster |
| Fire Carpet `fire_carpet` | a rolling carpet of fire | fire: a carpet unrolling behind the dash, a rolling wave front |
| Meteor `meteor` | a meteor at a distance | meteor: rune target, one rock and tail, crater |
| Grand Meteor `grand_meteor` | a colossal meteor, the sky splits | meteor: the sky cracks, a giant rock with chunks, a great crater |
| Hyper Beam `hyperbeam` | a house-wide beam from both hands | beam: two charge orbs, a wide inked beam |
| Prismatic Ray `prismatic_ray` | a prism splits light | beam: a prism, fanned rainbow bands that close into one ray |
| Thousand Verses `thousand_verses` | a beam of words | beam: an unrolled scroll, lines of glyphs streaming |
| Arcane Barrage `arcane_barrage` (2nd, 3rd) | three bolts | beam: three rune circles stacked ahead, one fires a bolt per part |
| Singularity `singularity`, `singularity_burst` | a black hole, then a blast | vortex: black disc, accretion ring, spiral arms in; the burst throws the ring out |
| Arcane Tempest `arcane_tempest` | the eye of a storm of blades | vortex: crescent blades orbiting in a cyclone |
| Arcane Storm `arcane_storm` | a storm of magic, chill | vortex: a ring of runes and frost sparks, lightning between |
| Archon `archon` | rise as an archon | ascend: wings of light and a rune crown rise |
| Living Grimoire `living_grimoire` | become the book | ascend: a giant open book rises behind, pages flutter |
| Archmage `archmage` | an arcane blast, then the archmage's mantle | ascend: a blast ring then a pointed sigil hat and a mantle of runes |
| Time Slip `time_slip` | time bends, speed | ascend: gears turning, clock hands racing, afterimages |
| Scripture `scripture` | an aura of holy text | ascend: rings of text turning round the caster, a tablet over the head |
| Mirror Step `mirror_step` | a mirror stepped through | mirror: a pane, shatter, nova |
| The Forbidden Chapter `forbidden_chapter` | a chained book seal at range | seal: a chained book over a seal, chains break, eruption |
| Sigil of Judgment `sigil_of_judgment` | a sigil and a sword of judgment | seal: a sigil drawn, a great sword drives down |
| Apocrypha `apocrypha` | wings of light and glyph | seal: two great glyph wings open over the area |
| Bullet Hell `bullet_hell` | a spell card and a bullet storm | seal: a card declared over the caster, rings of glyph bullets |
| Binding Litany `binding_litany`, `binding_litany_amen` | chanting blows, Amen | litany: chant words ring the target, Amen a cross of text |
