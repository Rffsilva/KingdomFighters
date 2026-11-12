# Wild group stages: the plan

Druid, Monk, Neutral body and trophy Supers (59 in the inventory; Eye of the Storm is the core group's
`tempest` and stays there). 15 stage classes, `wild_*_stage.gd`, sharing `wild_parts.gd` (motifs: beast heads,
hands, fists, feet, flames, spikes, crystals, bones, planks, glyphs). Each Skill's variant (the picture's
silhouette) is `VARIANTS` in `group_wild.gd`, keyed by the head of its chain, so its follow-ups carry the look.

| Skill | Its name promises | Look (variant) |
|---|---|---|
| world_tree (+ roots) | a colossal tree bursting up | `wild_grove` tree: a trunk rises behind the caster, a canopy over the arena, roots crash out; leaves fall |
| gaias_wrath (+ roots) | the earth raises spike forest | `wild_grove` spikes: rings of stone and wood spikes erupt outward in waves; stumps stay |
| rebirth_of_the_grove | a grove blooms, blasting out | `wild_grove` bloom: a giant flower opens at the feet, petals blast out, pollen rises; petals lie |
| wrath_of_the_wild | nature's wrath drags foes in | `wild_grove` maelstrom: thorned vines coil inward round a wide ring, leaves whirl |
| heartwood_impaler (+ thornburst) | a heartwood spear bursting thorns | `wild_thorn` lance: a grained wooden spear grows ahead, thorns burst along it |
| strangling_briars | a briar thicket strangling at range | `wild_thorn` thicket: a dome of briars grows at the spot, lashing vines curl in |
| bear_form | becoming a roaring bear | `wild_beast` bear: a giant spirit bear head looms and roars, a paw print stays |
| grizzly_rampage (+ maul) | a spirit bear mauls beside you | `wild_beast` grizzly: three-claw rakes per hit, the bear's great paw slams |
| primal_hunt | a wolf's long pounce | `wild_beast` wolf: a spirit wolf leaps along the path, claw gashes at the prey |
| spirit_stampede | a herd of spirit beasts | `wild_beast` herd: stag heads gallop with the projectile, hoof dust |
| primal_ascension | the wild wakes in you | `wild_beast` antlers: great antlers rise as a crown, a stag spirit stands behind |
| barrage (+ finisher) | a rapid flurry of punches | `wild_flurry` fists: lightning fists punch in a cone, a giant last fist |
| hundred_hands (+ finisher) | a blur of palms, burning last | `wild_flurry` palms: open palm prints stack ahead, a burning great palm |
| hundred_hand_prayer (+ seal) | a hundred hands of light | `wild_flurry` halo: a mandorla of hands of light behind, they strike; praying hands seal |
| hundred_hand_slap (+ finisher) | a blur of open-hand slaps | `wild_flurry` slaps: side-on slapping hands with comic smack stars |
| pressure_points (+ finisher) | jabs to pressure points | `wild_flurry` points: lit points on the target joined by meridian lines, a binding seal |
| lightning_legs (+ finisher) | legs blur kicking ten times | `wild_flurry` legs: a fan of kick arcs ending in feet, a great kick |
| skyward_dragon | a rising dragon uppercut | `wild_ascent` dragon: a lightning dragon coils up round the caster, head roaring overhead |
| phoenix_dive (+ crash) | a phoenix leaping, crashing down | `wild_ascent` phoenix: flame wings spread on the leap, a feather burst and binding ring |
| cyclone_ascension (+ finisher) | rising whirlwind of kicks | `wild_ascent` cyclone: a funnel of kick crescents climbs round the caster |
| spinning_bird_kick | upside-down spinning kicks | `wild_ascent` bird: a spinning disc of two wing blades travels forward, feathers trail |
| nirvana_rush | a far dash to nirvana | `wild_rush` lotus: lotuses bloom along the dash, a lightning chain, a lotus at the flurry |
| reapers_tempest | a spinning scythe tempest | `wild_rush` reaper: a wheel of scythe crescents rolls forward with embers |
| harvest_of_souls | vaulting, reaping souls | `wild_rush` souls: a ghost scythe arc over the vault, wisps drawn from each foe to you |
| grave_charge_skill (Knight's Run) | a knight's straight charge | `wild_rush` knight: a ghost lance and banner ahead, the lane marked, hoof prints |
| raging_demon (+ flurry, finisher) | a demon's seizing storm | `wild_grab` demon: an ink dark sphere swallows the grab, strike flashes, the heaven glyph |
| giant_swing (+ spin) | swinging a foe round | `wild_grab` swing: an orbit of the victim's ghosts, dust ring, a hurl streak |
| one_inch_finale | a point-blank whole-body punch | `wild_grab` finale: ki converges on the fist, a giant fist rams across the arena |
| spirit_cannon | a huge ki beam | `wild_beam` cannon: a ki ball between the hands, a thick beam with a core, a scorch |
| sunfall_palm | sunlight from the palm | `wild_beam` sun: a rayed sun disc rises behind, a sunbeam from the palm |
| ninth_heaven_gale | a gale from the ninth heaven | `wild_beam` gale: nine cloud rings stack overhead, a funnel joins them to the tornado |
| lions_roar | a lion's roar wave | `wild_roar` lion: a maned lion head roars ahead, sound arcs roll with the wave |
| heaven_splitting_roar | a roar splitting the heavens | `wild_roar` heaven: the sky cracks open over the caster, rings shake the arena |
| ghost_wail_skill (Banshee Wail) | a banshee's shriek | `wild_roar` banshee: a wailing ghost face with streaming hair, rings of the dead |
| thunder_god | becoming the thunder god | `wild_thunder` god: a ring of thunder drums behind the head, bolts round the area |
| thunder_mantra | a mantra calling a bolt | `wild_thunder` mantra: a ring of mantra glyphs at the spot, a cloud, the bolt |
| iron_body | an iron-hard body | `wild_aura` bell: an iron bell lowers over the caster and rings |
| inner_awakening | inner energy awakened | `wild_aura` eye: a third eye opens over the head, a lotus of ki bursts |
| thousand_palms | a body of a thousand palms | `wild_aura` arms: a fan of burning arms opens behind the caster |
| samsara | the wheel of life and death | `wild_aura` wheel: a great spoked wheel turns behind, crescents leave it |
| mire_pound_skill (Bog Quake) | fists into bog muck | `wild_slam` mud: muck blobs splash up in a ring, bubbles stay |
| hellfire_slam_skill (Pit Fire) | an axe into hellfire | `wild_slam` hellfire: the axe planted, a ring of flame tongues |
| breaching_slam_skill (Gate Crusher) | a battering ram slam | `wild_slam` gate: a ram's head hammer, iron-banded planks fly |
| frost_pound_skill (Glacier Slam) | frost racing out | `wild_slam` frost: ice spikes race out in a ring |
| ground_pound_skill (Mountain Quake) | the floor heaves | `wild_slam` stone: slabs tilt up in a ring, fists |
| grave_slam_skill (Tomb Crash) | a bone halberd, bone burst | `wild_slam` bone: curved rib spikes burst round |
| molten_slam_skill (Magma Crash) | a hammer into magma | `wild_slam` magma: glowing cracks and lava blobs |
| chain_blast_skill (Powder Keg) | a keg exploding | `wild_slam` keg: the keg on the back, staves and a smoke ring |
| cinder_ring_skill (Ashen Whirl) | a scythe spinning cinders | `wild_ring` cinders: a scythe sweeps the ring, cinders spiral |
| whirling_axes_skill (Axe Storm) | greataxes whirling | `wild_ring` axes: two greataxes orbit at the reach |
| tail_sweep_skill (Wyrm's Sweep) | a wyrm's tail sweeping | `wild_ring` tail: a spiked scaled tail sweeps the circle |
| curse_circle_skill (Hexing Ring) | a ring of curse | `wild_ring` hex: hex runes burst out on a ring |
| grave_circle_skill (Grasping Dead) | bony hands from the floor | `wild_ring` hands: skeletal hands claw up round the ring |
| fire_breath_skill (Dragon's Breath) | a dragon breathing fire | `wild_breath` fire: a dragon head, a cone of flame lobes |
| frost_breath_skill (Winter's Breath) | freezing breath | `wild_breath` frost: a wyrm head, a cone of ice shards and snowflakes |
| dread_rend_skill (Dread Lance) | a long two-handed thrust | `wild_lane` blade: a giant spectral blade thrusts the length |
| bomb_line_skill (Fuse Line) | three bombs in a row | `wild_lane` bombs: lit bombs on a burning fuse, bursting in turn |

Build order: Neutral (every archetype's starting shelf), then Druid and Monk, then trophies.
