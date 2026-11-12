# Might group stages: the plan (Barbarian and Gladiator Supers)

44 Supers (35 Barbarian, 9 Gladiator), 22 follow-ups. Stage every Skill, 2026-11-12 (project files
`specs/skill-stages-all.md`, brief `specs/stage-group-brief.md`). Every stage file is `might_<name>_stage.gd`,
every look `might_<name>`; shared parts (rocks, cracks, fists, blades, horns, laurels, the tracked projectile)
are in `might_parts.gd`, which every might stage extends. A Super's silhouette is set by its variant
(`VARIANTS` in `group_might.gd`, keyed by the chain's first Skill id); colours come from the run (Barbarian
ochre and bone, Gladiator bronze, or the element for fire, nature and holy).

Built first: the presets' Supers (Rage Grab, Cataclysm, Titan of the Arena, Pollice Verso), then the rest.

| Super (follow-ups) | Arch. | The name promises | Stage look, variant: what draws it |
|---|---|---|---|
| Cataclysm | B | rubble storm swallowing the floor | `might_maelstrom` `rubble`: floor plates and boulders spiral inward round a dark cracked pit |
| Bloodstorm | B | whirling blades and blood | `might_maelstrom` `blood`: crescent blades orbit inward, blood drops flung, red pool |
| Titan of the Arena (Titan Quake) | B | a giant's spinning greatswords | `might_spin` `titan`: two huge blades windmill round the caster, sand spiral; quake: sand crater |
| Spinning Titan | B | a walking tornado of steel | `might_spin` `tornado`: stacked spinning rings rising into a cone, spiral scar behind |
| Whirlwind | G | a wind spiral of axes | `might_spin` `whirlwind`: wind curls and three axe heads circling |
| Giant Swing (Spin) | B | an enemy swung in a circle | `might_grapple` `swing`: chain on the prey, then a ring orbit track with motion arcs and a fling arrow |
| Hundred-Ton Hold (Slam, Throw) | B | a hundred-ton iron weight | `might_grapple` `ton`: shackle grab, a giant iron weight drops on the slam, the throw's orbit |
| Rage Grab | B | a raging claw seizing | `might_grapple` `rage`: a giant red claw reaches and closes on the prey, then rage horns of flame |
| Final Atomic Drop (Impact) | B | carried to the sky, an atomic blast | `might_grapple` `atomic`: a sky column, then a mushroom cloud and blast ring |
| Berserker Rush | B | a berserker's blood fury | `might_charge` `berserk`: a horned skull leads the charge, war-paint streaks behind |
| Glory Charge | B | laurels and a wall crash | `might_charge` `glory`: laurel wreath round the charger, a brick wall bursts at the end |
| Raging Bull | B | a charging bull | `might_charge` `bull`: a giant bull head with horns ahead, hoof dust |
| Stampede | B | a herd trampling | `might_charge` `herd`: beast heads running in lanes beside, hoof prints |
| Feral Rampage (Leap) | B | the beast's claws and jaws | `might_charge` `feral`: claw rakes along the path, beast jaws snap at the leap |
| March of the Righteous (End) | B | burning banners on the march | `might_march` `banners`: burning standards planted along the path, a pillar of fire at the end |
| Holy Crusade | B | a holy shield line | `might_march` `crusade`: a phalanx of cross shields marching ahead, hammer prints |
| Earthquake Rampage | B | quaking footsteps | `might_march` `stomps`: giant footprints, each a crack star and a ring of lifting slabs |
| Wrath of the Mountain (Eruption) | B | a canyon and a mountain's wrath | `might_march` `canyon`: two rock lips open a trench, spires erupt at the end |
| Titan's Wrath | B | a titan's two fists | `might_crater` `fists`: two giant fists fall from the sky, drag-in chevrons, twin fist craters |
| Arena Quake | B | the arena's sand ripples | `might_crater` `ripples`: a planted halberd, three sand waves rolling out |
| Mountain Breaker (`mountain_sunderer`, Aftershock) | B | a crater pit and flipping slabs | `might_crater` `pit`: a leap arc, a deep crater pit, slabs flip out on the aftershock |
| Mountain Breaker (`mountain_breaker`) | B | a mountain peak broken | `might_crater` `peak`: a rock peak bursts up at the slam and shatters |
| Earthsplitter | B | one deep split in the earth | `might_fissure` `split`: one jagged glowing fissure following the quake wave |
| Tectonic Slam | B | three cracks, tilting plates | `might_fissure` `tectonic`: three cracks fan out, plates tilt up between them |
| Earthshaper | B | stone spikes racing out | `might_fissure` `spikes`: a row of stone spires rising behind the wave |
| Avalanche | B | a slope of rolling rocks | `might_rockfall`: a mountain slope looms behind, boulders tumble forward with the wave |
| Godhand Strike | B | the fist of a god, time stops | `might_godhand`: the world greys and stills, a gold fist descends from the sky and lands |
| Jotun Wrath | B | a frost giant | `might_mantle` `jotun`: a horned giant's head and shoulders rise behind, frost ring |
| Unbreakable | B | turning to iron | `might_mantle` `iron`: riveted iron plates close round the body, an anvil ring |
| Champion of the Sands | G | the arena's champion | `might_mantle` `sands`: a ring of colosseum arches, a sand whirl, a laurel crown |
| Headsman | B | the headsman's axe | `might_execution` `headsman`: a giant axe raised overhead, falls like a guillotine, a block line |
| Execution (Death Blow) | G | a death sentence | `might_execution` `skull`: a skull sentence over the prey, two great cuts in an X |
| Bone Crusher (Backswing, Finisher) | B | bones snapping | `might_flurry` `bones`: a great bone over the prey cracks at each blow and shatters |
| Templar Storm (Blast) | B | a storm of flail blows | `might_flurry` `templar`: spiked flail heads strike from every side, a cross blast |
| Hundred Cuts (Throw) | G | a hundred cuts | `might_flurry` `cuts`: cut lines pile up round the prey, then the thrown axe |
| Meteor Flail (Impact) | B | a flail turned meteor | `might_meteor` `flail`: a spiked ball orbits with a fire trail, then falls from the sky |
| Hellfire Slam (Wave) | B | hellfire rolling out | `might_meteor` `hellfire`: a fire leap arc, a burning crater, a wall of flame rolling ahead |
| Ragnarok Cleave | B | the end of the world split | `might_cleave`: a crescent over the head, the sky splits, a rift follows the wave |
| Avalanche Spear (Quake) | B | a spear driving a rockslide | `might_lance` `avalanche`: a long lance wedge pushing a rock pile, a quake ring |
| Impaler (Lift, Hurl) | G | a pike impaling | `might_lance` `impaler`: a pike shaft runs through the prey, lifts it, hurls it on an arc |
| Ave Imperator (Dash, Cleave) | G | the emperor's salute | `might_imperial` `eagle`: an imperial eagle standard rises, the javelin's streak, a laurel cleave |
| Pollice Verso | G | the thumb turned down | `might_imperial` `thumb`: a giant thumbs-down hand over the prey, the spear's verdict |
| Colosseum Finale (Cleave) | G | the colosseum's last act | `might_imperial` `arches`: arches spin round the caster, then the great cleave |
| Axe Storm | G | a storm of axes | `might_axes`: a whirling cloud of axes round the thrown storm |

17 stage classes. Barbarian Supers sharing a class always differ by emblem, count or motion (a variant).
