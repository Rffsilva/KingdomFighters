# Hunt group stages (Ranger and Assassin Supers)

45 Supers to stage (Hunt's End and Nightfall Execution are the core group's). Fourteen stage classes, all on
`HuntStage` (`hunt_parts.gd`: shared motifs, the live projectiles of a run, the per-Skill variant from
`VARIANTS` in `group_hunt.gd`). The variant changes the silhouette (emblem, missile, count, arrangement,
motion), never only the colour. Follow-ups carry their parent's look.

Built first: Arrow Eclipse (Ranger Bow preset), Absolute Zero (Assassin Kris presets), then the rest.

| Super | Archetype | Its name promises (five words) | Stage (variant) |
|---|---|---|---|
| Arrow Eclipse | ranger | black sun rains arrows | hunt_skyfall (eclipse) |
| Arrow Storm (`arrow_storm`) | ranger | high arc volley crashes down | hunt_skyfall (arc) |
| Arrow Storm (`storm_of_arrows`) | ranger | arrow cloud wheels overhead raining | hunt_skyfall (cloud) |
| Rain of Spears | ranger | javelins hang then drop | hunt_skyfall (hang) |
| Hunt of the Beasts | ranger | great net and javelins | hunt_skyfall (net) |
| Hunter's Moon | ranger | red moon, ring of arrows | hunt_ring_rain (moon) |
| Death From Above | ranger | wheel of axes falls | hunt_ring_rain (axes) |
| Needle Rain | ranger | green needles, poison puddles | hunt_ring_rain (needles) |
| Deadeye | ranger | great eye, lightning arrow | hunt_aimed (eye) |
| Perfect Kill | ranger | bullseye, line through everything | hunt_aimed (bullseye) |
| Ballista Shot | ranger | siege ballista looses bolt | hunt_aimed (ballista) |
| Gale Arrow | ranger | wind spirals ride arrow | hunt_aimed (gale) |
| Bolt Storm | ranger | crossbow drum, bolt stream | hunt_salvo (crossbow) |
| Twin Fangs | ranger | two fangs bite prey | hunt_salvo (fangs) |
| Hunter's Verdict | ranger | five tally marks, kick | hunt_salvo (verdict) |
| Wolf Pack Volley | ranger | arrow wolves run curving | hunt_salvo (wolves) |
| Hail of Knives | assassin | frozen fan of knives | hunt_salvo (hail) |
| Chain of Heaven | ranger | golden haloed chain binds | hunt_bind (heaven) |
| Hunting Wires | ranger | razor wire strung taut | hunt_bind (wires) |
| Lion Tamer | ranger | whip crack, ring, slam | hunt_bind (tamer) |
| Net and Trident | ranger | net flies, trident follows | hunt_bind (trident) |
| Rain of Hooks | ranger | hook ring drags inward | hunt_bind (hooks) |
| Infinite Blades | ranger | three wheeling rings of knives | hunt_orbit (rings) |
| Blade Tornado | ranger | knife funnel spins upward | hunt_orbit (tornado) |
| Reaping Season | ranger | harvest scythes circle, sheaves | hunt_orbit (reap) |
| Nine Tails | assassin | fox with nine tails | hunt_orbit (fox) |
| The Final Hunt | ranger | nine cuts star prey | hunt_blink (star) |
| Vanishing Assault | ranger | smoke triangle, three stabs | hunt_blink (triangle) |
| Hidden Blade Barrage | ranger | blades bristle from everywhere | hunt_blink (barrage) |
| Final Contract | ranger | scroll, seal, one cut | hunt_blink (contract) |
| Strafing Run | ranger | sprint wake of knives | hunt_dash (strafe) |
| Blade Dancer | ranger | whirling knives dance path | hunt_dash (dance) |
| Shadow Dance | assassin | shadow pools, hopping silhouette | hunt_dash (pools) |
| Black Moon | ranger | black crescent falls, lingers | hunt_crescent (black_moon) |
| Moon Reaver | ranger | giant black crescent tears | hunt_crescent (reaver) |
| Final Judgment | ranger | world split along arc | hunt_crescent (judgment) |
| Winter Moon | assassin | frost crescent wave rolls | hunt_crescent (winter) |
| Thousand Shadows | ranger | ring of shadow selves lunge | hunt_shadows |
| Thousand Knives | ranger | knife stream, pincushion, throw | hunt_flurry (knives) |
| Frost Flurry | assassin | ice crystal grows, shatters | hunt_flurry (frost) |
| Frozen Waltz | assassin | three ice steps, rose | hunt_flurry (waltz) |
| Absolute Zero | assassin | giant snowflake, ice spikes | hunt_frost |
| Eclipse | assassin | moon swallows the sun | hunt_eclipse |
| Wild Hunt | ranger | antlered hunter, spectral pack | hunt_form (wild) |
| Umbral Ascension | assassin | shadow lotus, crown of kris | hunt_form (umbral) |
