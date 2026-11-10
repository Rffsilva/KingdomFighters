# Art Style: "Gilded Ruin"

**The look today (rewritten 2026-10-25 after the art review):** everything drawn in the game is a **low-poly, flat-shaded model**: fighters, armor and weapons since 2026-10-21 (the user's reference image: a faceted character in dark steel with a red cape, spiky black hair and a big hammer), and since the art review the **floors, walls and chests** of the courtyard and the dungeons, the **item, Skill and menu icons** (each rendered from a model, framed by the game) and the **effects** (cut into facets). The **mood** is still the user's 2026-10-13 direction, **Elden Ring** (a decayed, golden, vast world) crossed with **Cult of the Lamb** (cute-grim, saturated accents on dark): see [Tone](#tone). The old Cult of the Lamb *shapes* (round potato bodies, ink outlines and crescent shading) are history, kept at the end of the file.

This file is the style guide: what to make, in which colors, how a new thing gets its art, and what is still flat. Camera, sprite structure and art files are in [art.md](art.md).

## The rules in short
1. **Facets, not lines.** One flat color per triangle, lit from the top left, a thin dark rim (about 0.9 px) around each layer's silhouette. Nothing gets a gradient or a hand-drawn outline.
2. **Everything comes from a model.** New art is a model in `tools/lowpoly/` rendered by a generator in `tools/` (`gen_lowpoly_art.py` for fighters, armor and weapons, `gen_terrain_art.py` for the world, `gen_item_icons.py` for icons), never a hand drawing and never a flat shape in a painter, so a new thing matches the rest without extra work.
3. **Grey art, game colors.** The world's stone and the Skills' glyphs are rendered in grey and tinted by the game (`TerrainArt.tint`, `SkillIcons` recoloring), so a theme or an element is a few colors in data, not new art.
4. **The world is desaturated, the fighters and effects saturated.** Whatever matters to combat is brighter than anything in the environment; a floor must stay quieter than the monsters on it (the Graveyard's floor was lightened for that).
5. **Palette and element colors live in the `ArtStyle` resource**; draw code never hard-codes them.

## Pillars (all still true)
1. **Readable first.** Combat is frame data. A startup, a hitbox, a parry must read at a glance, at gameplay zoom, on a phone. Silhouette and color beat detail.
2. **Cute fighters, grim world.** Proportions and faces are Cult of the Lamb; themes, ruins and enemies are Elden Ring. Gore is stylized: ink splashes and bursts, not realism.
3. **Gold is grace.** Gold means power, safety and the player's progress: the Super gauge, the castle, sites of rest, legendary loot. Don't spend it on decoration.
4. **Every element is a look.** A Fire Special and an Arcane Special must be told apart by color and shape alone (see [Damage types](#damage-types)).
5. **Hand-drawn, cutout-animated.** Drawn parts moved by code (see [art.md](art.md)). Art stays swappable: the palette is a resource, not code.

## Tone (Elden Ring x Cult of the Lamb)
**Cute-grim fighters (Cult of the Lamb) in a vast, decaying golden world (Elden Ring).** The characters are toys you get attached to; the world is old, huge and wants them dead. Since 2026-10-21 both are drawn low poly; the table below is about tone, not about shapes.

| Take from Elden Ring | Take from Cult of the Lamb |
|---|---|
| Decayed grandeur: ruined castles, catacombs, giant trees, broken statues | Chunky characters: big round heads, wide round bodies, stubby limbs, big round eyes |
| A muted, earthy world lit by **gold** (the light of grace) | **Thick dark ink outlines**, flat color with one shadow tone |
| Mist, ash and embers in the air; scale that makes you feel small | Paper-cutout puppets: parts that rotate and squash, not frame-by-frame |
| Gothic serif titles, gold filigree UI, sparse HUD | Occult symbols, ritual circles, runes drawn on the ground |
| Each magic school has its own color and shape | Saturated accent colors that pop off a dark background |
| Bosses as towering, grotesque, beautiful set pieces | Cute-grim tone: dark themes drawn with charm |

**The rule that ties them together: the world is desaturated, the fighters and effects are saturated.** Value and saturation carry readability: whatever matters to combat (fighters, hits, projectiles, telegraphs) is brighter and more colorful than anything in the environment.

## Low poly (2026-10-21)
The user's direction: every sprite looks like a **low-poly 3D model**, flat shaded. Built from small models (`tools/lowpoly/`), rendered from each drawn direction:
- **Facets, not lines**: every triangle has one flat color, lit from the top left, so planes read by value. Shadows lean slightly cool. No gradients, no ink lines between shapes; only a thin dark rim (about 0.9 px) around each layer's silhouette, so fighters read on the dark floor.
- **Proportions** (the reference): about 4 heads tall, sturdy and broad-shouldered, a big head with a pointed chin, slanted anime eyes with a glint, sharp brows, **spiky black hair** of big shards. About 95 px tall on screen, 34 px across the shoulders.
- **Materials by value**: dark steel (#4a4d55) with mid-gray edges, deep red cloth (#8e1f24), gold for clasps and gems. The archetype colors below stay; the Barbarian's Warlord set wears the reference's dark plate and red cape.
- **Cloth and fur** are cut into uneven facets (capes with pointed hems, fur as lumpy tufts); metal and wood stay crisp.

## The world (2026-10-25, built)
The art review found the fighters faceted and the world flat. Floors, walls and chests now come from the same pipeline:
- `tools/lowpoly/terrain.py` models grey reliefs: paving stones (`floor_0..3`), two-course cut-stone wall faces (`wall_face_0..1`, tiling sideways and up), wall caps (`cap_0..1`) and the chest (`chest_closed`, `chest_open`). `tools/gen_terrain_art.py` renders them to `art/terrain/` (run it after changing a model).
- `TerrainArt` (`scripts/game/terrain_art.gd`) draws them tinted with a place's stone colors (the texture is shaded to about 75%, so the tint is the wanted color divided by `SHADE`). **A new dungeon theme needs no new art** for floors and walls: its floor colors, wall face and wall top in `tools/gen_dungeon_looks.py` tint the same stones. A theme that wants its own stone (moss, ice, sandstone) adds a texture variant and a `DungeonLook` field.
- Used by: the dungeons' floors, walls and chests (`DungeonPainter`) and the courtyard's flagstones, gate hall floor, keep, castle and hall walls, towers, merlons and the Armory and Bank bases (`CourtyardPainter._block` with a stone scale, `_stone_rect`).
- **Props** (2026-10-27, built): the wood, cloth and iron of the world come from `tools/lowpoly/props.py` too, rendered to `art/terrain/prop_*.png`. Grey, tinted like the stone: `prop_wood_face` (upright planks, tiled on counters, posts, the Armory's back wall: `TerrainArt.draw_wood_face`, and `_block(..., wood := true)`), `prop_wood_top` (planks along x, for tops, rails, roofs, signs), `prop_cloth` (banners, the stands' cloth, plaques), `prop_portcullis`, `prop_spike`, the dressing's `prop_headstone`, `prop_coffin`, `prop_bone_pile`, `prop_rubble`, `prop_mushrooms`, `prop_candle`, `prop_chain` and `prop_carving_0..2`; with their own colors, `prop_torch` (the flame stays a flickering polygon above it). Any polygon takes a texture with `TerrainArt.fill` (the texture is stretched over its bounds), a standing model is drawn by `draw_prop` at its anchor (`TerrainArt.PROP_ANCHORS`). The Armory's chest is the dungeon's chest sprite.
- **The castle courtyard** (2026-10-31, built, art only; shots in `docs/screenshots/castle-courtyard/`): the courtyard reads as a castle. **Paving**: a pale flagstone **King's Road** runs south from the Duel Pit's gate to the Bank's yard with a red cloth runner (gold edged), and a cross road joins the four gates (`_draw_roads`, `_paving`, `ROAD_*`). **The keep's wall** has merlons on its low runs too, a string course, arrow slits, buttresses, banners on the tall masses and two **pilasters** with a pyramid cap and lamp at each gate (`_draw_keep_dressing`, `_draw_pilasters`). **Towers** (`_draw_tower`): faceted shaft, glowing window, corbels and a red conical roof with a pennant, at the keep's corners, along the east wall and a **south curtain wall** (`_draw_south_wall`) that walls the ground in on the last side; the east wall has merlons. Nothing moved: walls, doors, yards and NPC spots are the same `CourtyardLayout`, and nothing here is in the sim.
- **The organic courtyard** (2026-11-04, Ricardo: "make the courtyard feel more organic, right now it feels like 2 rows of things to do with doors on the top"; built, **draft for his look**): the bailey below the keep is laid out in quarters instead of two rows of stops. **The keep's steps** (a paved square under the Duel Pit's gate, where the character arrives): the Helper, the Skill book's lectern beside him, the Wardrobe against the keep's wall right of the Duel Pit gate, lamps and banner poles; the four gates stay in the keep's wall. **The well square** (paved, in the middle): the well, benches and lamps, the Armory on its west rim. **The training yard** (east): the pen, the Trainer's rack by its gate, the Weapon Master south of the gate, archery butts, hay, crates. **The crafting quarter** (south-west, packed earth): a **forge** with a chimney and smoke (`CourtyardLayout.forge`, solid) between the Celestial Blacksmith (west) and the Gemsmith (east), a woodpile, barrels, a cart. **The road south** from the well square past the Kingdom Bank and two market stalls to the **Open World gate** in the south wall. The dueling ground and its stands stay on the west. The ground is **turf** (`ArtStyle.grass`, patches and tufts) with **paved squares** (`plazas`, uneven stone by stone edges), an uneven **flagstone apron** along the keep, **worn cobbled paths** between the quarters (`paths`, smoothed into curves, some cobbles missing; the King's Road and its runner are gone) and **earth yards** (`earth_yards`). **Set dressing** (`dressing`: trees, pines, lamps, banner poles, benches, barrels, crates, carts, hay, stalls, a woodpile, archery butts, flowers, weeds) is drawn by the painter from faceted polygons and the existing prop textures (wood, cloth, lantern, weeds, flowers, moss, vines); each kind has a small solid footprint (`DRESSING_FOOTPRINTS`, flowers and weeds have none) so nobody walks through a trunk. **Bastions** (`bastions`: the south-west and south-east corners and a bay in the east wall, each with a turret) break the curtain wall's line. **The Open World gate** (`open_world_gate`): two round towers flanking a passage, a battlemented lintel, a portcullis shut at the wall's face (solid), the "OPEN WORLD" sign (a road between two hills) and a "COMING SOON" plank; the character walks into the passage and is seen through the grille. Colors added to `ArtStyle`: `grass`, `leaf`, `leaf_dark`, `needle`, `hay`. Shots: `tools/courtyard_shots.gd` (`overview` stitches the whole courtyard, `at=x,y` stands the character there). The dressing could later be rendered as low-poly models in `tools/lowpoly/props.py` like the other props (the Mac this was made on has no numpy / Pillow).
- **The last flat shapes** (2026-10-31, built): the rest of the world is modeled in `props.py` too and drawn with `TerrainArt`. **Packed earth and sand** is a tiled `earth_0..1` texture (`TerrainArt.draw_earth`, tinted) with `prop_scuff_0..1` clods on the pen and the dueling ground. The set dressing's ground marks are standing models (`prop_puddle`, `prop_blood`, `prop_crack`, `prop_moss`, `prop_weeds`, `prop_flowers`, `prop_mist`, `prop_bones` beside `prop_bone_pile`) and its wall pieces are `prop_vines_0..1`, `prop_cobweb`, `prop_wall_crack` and the iron `prop_lantern` (its glass still flickers behind it). The courtyard has `prop_well_ring` (the water is still a polygon in its hollow), `prop_gate_arch` (the keep's four gates, tinted by each door's frame color; the sign boards are plank textured), the Bank's `prop_slate` roof, `prop_grille` and `prop_vault_door`, and the Armory's `prop_weapon_rack`, `prop_armor_stand`, `prop_round_shield` and `prop_crossed_swords` plaque. The lantern, vault door, rack, stand, shield and swords keep their own (fixed) colors like the torch; the rest are grey and tinted.
- The Graveyard's floor is a lighter, quieter green than the Crypt's stone and its weeds and flowers sparse, so dark monsters read against it.

## Palette
The palette lives in [art/style/kingdom.tres](../../art/style/kingdom.tres) (an `ArtStyle`, see [scripts/game/art_style.gd](../../scripts/game/art_style.gd)). Every color the arena, the HUD and the menus draw comes from it, so a new style is a new resource.

### World and UI
| Name | Hex | Use |
|---|---|---|
| `ink` | #1a1418 | Outlines, panel backgrounds, shadows |
| `void_color` | #120f16 | Behind the arena, the darkness at the edges |
| `stone_dark` / `stone` / `stone_light` | #221d27 / #29232e / #302935 | Flagstones, buttons |
| `grace` | #e8b84a | The light of grace: Super gauge, titles, focus, the player's ring |
| `grace_dark` | #8c6a2c | Gold trim, unfilled gauge, pressed buttons |
| `grace_pale` | #f6e3a8 | Embers, highlighted text |
| `bone` | #ecdfc4 | All text (parchment), damage numbers |

### Resources
Elden Ring's convention, so it reads at once: **Health** blood red #b8323a, **Stamina** moss green #6f9a4a, **Mana** blue #4a7fd0. The **Super gauge** is gold (`grace`): a single bar with a bar count next to it, and a vertical line marking the cap of a partial last bar (see [skills.md](skills.md#super-gauge-supers-and-ultimates)).

### Fighters
- **Team rings** under the feet: the player in `grace` gold, opponents in blood red.
- **Skin** cream #eed0ae, **hair** dark umber, **cloth** undyed linen #ded2b6, **leather** warm brown #9c5c34, **iron** worn gray #7a7c84, **trim** gold #e8b84a.
- **Family colors (Proposed)**: each family picks a **primary** (tabard, cloak, hood) and a **trim** color from a set of 12 deep heraldic colors (crimson, ultramarine, forest, plum, ochre...). Drawn as palette swaps of two reserved colors on armor layers, so any armor can wear any family's colors.
- **State tints** stay functional: hitstun red, blockstun blue, startup warm, recovery gray, invulnerable translucent.

## Elements
The game has **one element** ([damage-types.md](soft-classes/damage-types.md)); a Skill's **element** (Blunt, Slash, Pierce, Arcane, Holy, Fire, Nature, Ice, Sacred, Lightning, plus Ki) is flavor only: art and sound. Each of the 10 elements has a **glow** and a **core** color and a **shape**. Effects, projectiles, auras and loot glows of that type use them. The colors are in the `ArtStyle` (`element_colors`).

| Type | Glow / core | Shape and motion | Elden Ring feel | Cult of the Lamb feel |
|---|---|---|---|---|
| **Blunt** | #c8873a / #f2d29a | Shockwave rings, cracks in the floor, dust | Giant-crusher impacts | Cartoon impact stars |
| **Slash** | #d9dde4 / #ffffff | Crescent arcs, quick white smears, ink splashes | Bloodhound arcs | Swooshes with ink droplets |
| **Pierce** | #e8d9b8 / #ffffff | Thin straight lines, sparks at the tip | Thrusts and arrows | Speed lines |
| **Arcane** | #9b5cff / #eadcff | Orbs, glyph circles, star points | Glintstone sorcery | The purple occult glow |
| **Holy** | #f2c14e / #fff6d8 | Pillars of light from above, halos | Golden Order incantations | Golden ritual light |
| **Fire** | #ff6a2b / #ffd27a | Licking flames, embers, lingering burn | Fire Giant, Messmer's flames | Flat stylized flame tongues |
| **Nature** | #7fb83a / #e2f5b0 | Vines, thorns, spores, leaves | Rot and roots (tamed) | Anura's mushrooms and moss |
| **Ice** | #7fd8e8 / #f0fdff | Shards, frost rings, crystal facets | Frost and crystal sorcery | Flat faceted crystals |
| **Sacred** | #e88aa8 / #fff0f5 | Written runes, scrolls of light, petals | Erdtree prayers in script | Pink rune sigils |
| **Lightning** | #6fa8ff / #f4f9ff | Jagged bolts from the sky, crackle | Ancient dragon lightning | Zigzag bolts |

- **Readability rule**: the **core** is bright and outlined in ink; the **glow** is translucent. Telegraphs (an SF windup, an area about to land) use the glow alone; the hit uses the core.
- **Fire vs Holy** are close in hue: Fire is orange-red with ragged edges, Holy is yellow-gold with straight vertical shapes. Keep the shapes apart.
- **Neutral** Skills (no type yet) use Blunt's colors. The Neutral body Skills' ki (palms, ki balls, beams, auras) has a look of its own, **Ki** (#3ec9a7 / #e6fff8, a jade green), an art-only entry in `element_colors`: not an element of the sim.

## Skill effects
Every Skill has a **look** of its own, as data in the `EffectLooks` resource ([art/style/effects.tres](../../art/style/effects.tres), class in `scripts/game/effect_looks.gd`): its **element** (the colors above) and the **shape** of its projectile, ground strike or area. The arena view draws the shapes; the sim never reads this file.

| Kind | Shapes |
|---|---|
| Flying projectiles (chest height) | `orb`, `fireball` (flames streaming back), `beam` (a trail to the shooter), `arrow`, `knife`, `axe` (spinning), `boulder`, `shard`, `missile` (a weaving comet), `spark`, `crescent` (a wave of wind, frost or light), `cloud` (spores), `vine`, `chain`, `spear` (also lances of light), `glyph`, `tornado`, `palm` (an open hand of force), `ki` (a ball of ki with a trailing wisp), `roar` (rolling sound waves), `shuriken` (a spinning four-pointed star), `chakram` (a spinning steel ring), `twin_knife` (two knives side by side) |
| Ground projectiles (along the floor) | `roots`, `fissure` (a crack with rock spikes), `stampede` (spirit beasts), `crawl_rune` |
| Strikes on a spot (speed 0) | `pillar` (a column of light), `rune` (a magic circle), `arrow_rain`, `meteor`, `lightning`, `flames`, `thorns`, `clap` (a booming burst of rings and rays) |
| Areas around the user | `shockwave`, `quake` (cracks and rocks), `spin` (whirling blades), `nova` (rays and a flash), `vortex`, `frost` (ice crystals), `flames`, `thorns`, `bloom` (petals and leaves), `holy_light` (columns from the sky), `rune_ring`, `sky_bolts`, `meteor_shower`, `sky_lightning`, `clock`, `roar` (a shout's rings), `sweep` (a low arc along the floor), `chi` (rising ki motes and rings), `gale` (whirling wind of kicks) |
| Unarmed blows (on the target, `melee_shapes`) | `fist` (a fist and impact lines), `palm` (an open hand), `kick` (an arc from the hip), `knee`, `crash` (a body blow's burst) |

- A Skill's shape says **what it is** (a hatchet, a boulder, a clock face), its element says **what it's made of**. Two Skills share a shape only when they are the same kind of thing (two arrow volleys, two magic circles).
- Pass-through dashes leave a streak in their colors: a zigzag for lightning, speed lines otherwise. A buff's aura takes its own entry in `buff_types`, else the element of the Skill of the same id.
- Spells that mark the floor (runes, columns of light, clocks, vortexes) show their reach as a faint ring while they charge in SF.
- `tests/test_effect_looks.gd` checks that every Skill stage has an element and an arm motion, and that every projectile and area has a shape that fits its kind.

## Archetypes
Each archetype ([archetypes.md](soft-classes/archetypes.md)) has a look its gear, poses and effects lean into, so a fighter's build reads from their silhouette. Archetypes aren't classes: these are the looks of the gear and Skills a build tends to use.

| Archetype | Silhouette | Materials and colors | Signature effect | Reference |
|---|---|---|---|---|
| **Barbarian** (Str) | Wide, top-heavy, huge pauldrons and hammer | Fur, raw iron, bone, ochre | Floor cracks and dust rings | Elden Ring's Bloody Wolf, CotL's heavy brutes |
| **Wizard** (Int) | Tall pointed hat or hood, long staff, thin | Deep violet robes, blue-white crystal | Glyph circle under each cast | Glintstone sorcerers |
| **Ranger** (Dex) | Slim, hooded cape, a belt of throwing knives, a crossbow or a bow | Pale linen, polished steel, red sash | White streaks behind thrown blades and shots | Elden Ring scouts and hunters |
| **Cleric** (Spirit) | Robed, round halo-like hood, sceptre, seal or ceremonial whip | White and gold, cream cloth | Pillars of light, halos | Golden Order clerics, CotL's shrine |
| **Gladiator** (Str / Dex) | Bare arm, one big pauldron, axes | Bronze, red leather, scars | Crescent smears and ink splashes | Arena fighters |
| **Crusader** (Str / Spirit) | Heavy plate, tabard, flail or morning star | Burnished steel, white tabard, flame red | Burning ground, ember trails | Fire monks, Templars |
| **Druid** (Str / Int) | Antlers or a skull mask, cloak of leaves | Moss green, bark, mushrooms | Vines and spores | CotL's Anura, Elden Ring's Caelid flora |
| **Assassin** (Int / Dex) | Hooded, crouched, spellblade or ritual daggers | Night blue, frost white, silver | Shards and frost rings | Black Knife assassins |
| **Scholar** (Int / Spirit) | Hunched under tomes, scrolls hanging | Parchment, rose ink, brass | Runes written in the air | Raya Lucaria scholars |
| **Monk** (Dex / Spirit) | Barefoot, wrapped hands, chain sash | Saffron, blue cloth, bare skin | Lightning crackle and afterimages | Shaolin monks, CotL's dash afterimages |

## Defenses
How the 4 defenses ([defenses.md](soft-classes/defenses.md)) show on the HUD and on the fighter. **HUD built 2026-10-25** (`DefenseReadout`, `ArenaView._draw_defenses`, `tests/test_defense_readout.gd`): a row of chips under each fighter's bars, one per defense it has (a colored swatch and the number: **Armor 30  -38%**, **Glancing 16%**, **Regen +6.8/s**), plus the cues on the Health bar below. The base 1 Health a second everyone has isn't shown, only what the armor adds. The row shows for the player and the opponent in the Training Room and Versus, not in the Tutorial, the courtyard and dungeons (`plain_hud`). The fighter-side cues are built (2026-10-27).
- **Armor**: a thin iron rim on the Health bar (built; `ArtStyle.iron`) and a chip with the armor and the share of a hit it takes off; hits on an armored fighter spark gray (built 2026-10-27, `_draw_sparks`, sound `armor_clang`).
- **Barrier**: a translucent violet-blue shell around the fighter, cracking as it takes damage; its own bar above Health. Built (2026-10-14): a violet band over the top of the Health bars (`ArtStyle.barrier`). **The shell is built (2026-10-27)** (`ArenaView._draw_barrier_shell`: fainter and more cracked as the Barrier is taken, a flash when it takes a hit, shards and a ring when it breaks, sounds `barrier_hit` / `barrier_break`).
- **Delayed damage**: Delayed damage still to come shows as a pale segment at the end of current Health (`ArtStyle.staggered`) with a "Staggered N" label (built), and a chip with the Delayed damage percent (built); each tick pops a pale number (built).
- **Health regeneration**: a soft gold pulse on the Health bar while it regenerates through armor (built, `REGEN_PULSE_TICKS`), and a chip with the Health a second.

## Environment
- **The castle** (hub): a ruined family castle being rebuilt; warm firelight inside, mist outside. It grows as the family does (Cult of the Lamb's cult base).
- **Mission biomes (Proposed)**: each a ruined place under a big landmark: the **Erdtree-like golden tree** over everything, a **catacomb** (cold blue torchlight), a **rotting swamp** (Nature green haze), a **frozen keep** (Ice), a **burning cathedral** (Fire).
- **Arena floors**: worn flagstones in 3 close tones, laid like bricks, with soft gold light pooling at the center and dark mist at the edges. Ritual circles and runes on the floor mark special spots (boss arenas, sites of grace).
- **Atmosphere**: gold embers drifting up, ash, mist, falling leaves; slow, always in the background, never over the fighters.
- **Depth (2026-11-07, Ricardo: "Environments and NPCs still feel very 2D")**: one light for the whole world, the fighters' (upper left, in front). Everything that stands casts a soft shadow along it (`ArtStyle.shadow_dir`), faces toward the camera are lit on the left and shaded on the right and at the foot, open ground rolls in lit and shaded hills, dressing gathers in clumps, tall things overlap the fighters, every light pool has its source on screen, and NPCs are low-poly figures (`data/kingdom/npc_cast.json`), never vector shapes. The checklist and the calls are the `depth-pass` skill (`scripts/game/depth.gd`); NPCs, the `create-npc` skill.
- **Ground depth (built 2026-11-10, Ricardo: "hit them all")**: the ground is seen at the camera's angle like everything on it. A drop toward the camera shows its front face, a drop away from it a lit lip and a soft dark band, and both throw a shadow along the one light (`Depth.ledge`). The floor and ground tiles are rendered leaning to the camera, so each stone shows a front face along its near edge (`tilted` in `tools/gen_terrain_art.py`). Dungeon rooms sink or raise the middle of their floor by one or two steps (start and chest rooms rise, mini-boss and rest rooms sink, trap rooms stay flat, the others by their place) and walls stand on a plinth; the lands are cut into terraces that leave gaps for roads, camps and landmarks and end in banks over water and mud; a god's arena is a mound of three rings of steps with the god on the high ground; the Survivor field lies in three shelves. **View only**: the sim's floor is flat, nobody's feet move, so every step is between 6 and 18 screen pixels and comes from the map alone (`tests/test_ground_depth.gd`). Not built: the Versus and Training Room floor, the courtyard's paved squares.

## UI
- **Panels**: ink background, a thin gold rim, square-ish corners. Sparse, like Elden Ring's HUD.
- **Text**: parchment (`bone`) on ink. Titles, names, KO and combo counts in **Cinzel** (a classical serif, [art/fonts/](../../art/fonts/), SIL Open Font License); body text in the engine's default sans for legibility.
- **Bars**: framed in ink and gold, a lighter band on top like a wet paint stroke.
- **Buff icons** (2026-10-18): one white silhouette per buff effect in `art/ui/buffs/` (shield, coin, boot, hourglass, lightning bolt, breath, droplet), tinted with the ArtStyle's `buff_icon_colors`, on a small ink square next to Health and Mana, with gold arrows up for the tier (`buff_up`) or red arrows down for a drawback (`buff_down`).
- **Item icons** (2026-10-25): every weapon and armor piece has an icon rendered from its low-poly model (`art/icons/`, `tools/gen_item_icons.py`), drawn in a frame by the game (a rim in its rarity's color, tier diamonds, +level, gem sockets, a padlock when locked). Menus list items as tiles with the name on focus. See [item-icons.md](item-icons.md).
- **Buttons**: stone with an ink rim; hover and focus light up gold. Touch buttons are ink discs with a parchment rim; Supers and the Ultimate get gold rims.
- **Hand-drawn touches (Proposed)**: occult corner ornaments, a ritual circle behind the menu title, ink splashes behind KO.

## Animation
- **Cutout puppets**: parts rotate and slide, as already built (arms posed by code from frame data).
- **Squash and stretch** on impacts, landings and windups (Proposed): a 1 to 2 frame squash on hit, a stretch in AF.
- **Hitstop and shake** already sell hits; add ink splash bursts (Proposed) colored by element.
- **Idle breathing** and blinking eyes (Proposed) to make the fighters feel alive.

## Races

A race is drawn on the human body with its own colors and head (`RaceLook`, `art/style/races.tres`): the goblins are green with brown leather, yellow eyes, tusks and long pointed ears. See [races.md](races.md#the-goblin-look).

## Hair and the body
_(2026-10-25, Ricardo: some hair styles clip with the head or the body)_ Hair is its own canvas, drawn after the body and armor, with the bare body as a holdout. Rules for every style in `tools/lowpoly/looks.py`:
- A cap of hair keeps at least **1.7 px** over the skull on the crown (`CROWN_PAD`), or the faceted skull shows through it.
- Hair at the front and sides ends **above the shoulders** (about 54 px high); only back hair, braids and tails hang lower, and those follow the torso's surface (`surface_y`) with the armor's 2.5 px (`ARMOR_PAD`) between.
- `clear_torso` runs on every style (`hair_mesh`): a vertex inside the torso grown by `ARMOR_PAD` is pushed back onto the back (when behind the torso's middle) or lifted to where the torso ends.
- `python3 tools/hair_audit.py [--check]` lists, per style, how many vertices needed it. `tools/art_shots.gd hair` renders every style in 5 facings (`sex=0|1 only=<preset> helm=none zoom=3 hairs=0:1,1:4`). Before and after: [docs/screenshots/hair/before_after.png](../screenshots/hair/before_after.png).

## History: directions that were replaced
Kept for context; none of this describes the game today.

### Shape language (Cult of the Lamb, replaced 2026-10-21)
- **Fighters** _(Replaced 2026-10-21 by [Low poly](#low-poly-2026-10-21))_ (the user's direction, 2026-10-14: Cult of the Lamb, but humans; short and wide, never tall and lanky): round and soft. A **big round head** (about half the height, a bit wider than the body), a **wide potato body** (wider than tall), **stubby legs** that are mostly round shoes, **short puffy arms** with big mitten hands, big round ink eyes with a glint, blush and a small smile, a tuft of hair on the crown. About 90 px tall on screen and 50 px wide at the belly. The face is the family's identity; armor and weapons carry the archetype.
- **Weapons**: **big**, about as long as the fighter is tall or more (roughly the reach of their heavy attack in the sim): a war hammer is a shaft with a huge iron block, a greatmaul is longer than its wielder, a spear is longer still. Thick handles the mitten hand closes over, heads twice as wide as the shaft or more. Readable as a silhouette in all 8 facings.
- **Armor**: chunky and oversized like the weapons: helms wider than the head with wide brims, big horns, fur mantles past the shoulders, round shoulder pads.
- **Enemies**: the further from human, the more angular and Elden Ring: spikes, too many limbs, grotesque scale. Brigands are still chunky humans; demons and bosses break the proportions.
- **Environment**: heavy and vertical. Worn flagstone, broken arches, roots through stone, giant statues cut off by the camera. Big simple shapes with soft painted texture; never busy behind the fighters.
- **Magic**: geometric. Circles, runes, stars and glyphs (ritual circles under casts, sigils on Supers), against the organic world.

### Line and shading (replaced 2026-10-21)
- **Outline**: one warm near-black ink (`ink`, #1a1418) on every character, weapon and effect core. Thick: about 1.7 px on screen around each layer's silhouette, thinner (about 0.75 px) between shapes inside a layer, and thinner still for details (stitches, rivets).
- **Shading**: flat base color plus **one** shadow tone, a crescent along the lower right edge of each shape (away from the top-left light). An optional highlight on metal, hair and wet surfaces. No gradients on characters.
- **Environment**: painted, softer edges, lower contrast, no ink outline (so fighters always sit in front).
- **Light**: the arena is lit by warm gold from above and the center; the edges fall into cool purple mist and dark.

### In the prototype (the build log through 2026-10-21)
Built (2026-10-13):
- `ArtStyle` resource with the palette, the element colors and the title font ([art/style/kingdom.tres](../../art/style/kingdom.tres)).
- The arena: flagstone floor in 3 tones, gold light at the center, a ritual circle, embers drifting up, mist at the edges.
- Projectiles, areas, heals and buff auras colored by their action's element (the Proposed classification in [damage-types.md](soft-classes/damage-types.md), mapped in the arena view until `ActionData` carries an element). So the Super Fireball is now fire orange, not blue.
- HUD bars and gauges framed in ink and gold, parchment text, Cinzel for combo counts, popups and the menu title. Team rings: gold for the player, red for opponents.
- The training menu themed (`UiTheme`): ink panels, gold rims, stone buttons. Touch controls in ink and parchment.
- Placeholder sprites regenerated with the palette, thicker ink outlines and big round eyes with a glint and blush (`tools/gen_placeholder_art.py`).
- The fighters redrawn in the style (2026-10-13): a big round head with a fringe (head canvas now 56×52), a small bell-shaped tunic, short stubby legs with round shoes, sleeve arms with mitten hands. Shapes are drawn smooth (supersampled) with one shade tone, and each layer gets an ink outline around its silhouette. The leather set gets a stitched cap, a crimson scarf and shoulder pads; the Iron Helm is a riveted kettle helm. Weapons are chunkier. The fighters are shown about 35% larger (`rig.tres`: `art_scale` 0.675), closer to their body size and weapon reach in the sim.
- Effects pass (2026-10-13):
  - Buff auras are no longer a translucent disc and a body tint. A buff now draws a rotating dashed sigil ring under the feet with motes rising from it, plus an accent by type: flame tongues for Rage, sparks for lightning, an arcane star, shockwaves for blunt buffs. Rage has its own buff colors (`buff_colors`).
  - Hits burst by element at the target: a floor ring and star for blunt, an ink-edged crescent for slash, speed lines for pierce, a starburst otherwise. Swing smears take the attack's element color.
  - Every effect and state tint color (flash, hitboxes, arrows, hitstun, blockstun, startup, recovery, invulnerable) now comes from the `ArtStyle` (groups Effects and State tints), so nothing in the arena view is hard-coded.
- Attack motions (2026-10-13): a `wrist` key per motion lets the weapon follow the arm. Overhead smashes (hammer, maul, chop, smite, slam) raise the weapon high in SF and land it on the target in AF; sweeps wind up to the side and swing wide.
- Archetype gear (2026-10-13): the presets get their own looks. The Wizard wears a violet bent-cone hat with a gold band and crystal star, and a violet hooded robe with gold trim. The Barbarian wears an ochre vest with a fur mantle and bone toggles.
- Archetype gear (2026-10-14): full sets for both presets. The Barbarian's **Warlord** set adds a horned iron helm with a fur trim, iron bracers with fur cuffs over hide mittens, and iron greaves (hide trousers with iron shin plates and fur at the top of the boots). The Wizard's **Arcane** set adds spellweave gloves (long violet gloves with a gold band and a wrist crystal) and arcane leggings (violet cloth with gold bands below the knee).
- Barrier color (2026-10-14): `barrier` in the `ArtStyle` palette (a pale violet), used for the Barrier band on the Health bars.

- Animation (2026-10-13): a real walk cycle (legs swing from the hip, the trailing foot lifts), body bob, arm swing, idle breathing, lean into attacks and away from hits, squash on hit and stretch in AF, eased poses and a smear behind swings (see [art.md](art.md)). State tints are softer, and the hit flash lasts only the hit freeze.
- Weapon motions (2026-10-13): two-handed weapons (Spear, Staff) are held in both hands, and the bow sits in the off hand while the main hand draws. Every weapon attack, Special, Super and Ultimate has its own motion: jabs and hooks, club bashes, spear thrusts, sword slashes, staff sweeps, mace smites, bow draws, casts, bursts, slams, spins and prayers (`motions` in `rig.tres`).

- **New look (2026-10-14)**: the user asked for a complete new style, Cult of the Lamb with humans, short and wide fighters and much bigger weapons. Every sprite was redrawn (`tools/gen_placeholder_art.py`, rewritten): a big round head (54×46 px) with a mop of hair, a crown tuft, ears and a smile; a wide potato body (50 px at the belly); stubby legs that are mostly round shoes; short puffy arms with big mitten hands that close over the weapon's grip (the weapon is now drawn under the hand). The same height as before (about 90 px), about twice as wide. All armor redrawn to match: a kettle helm with a wide brim, a horned helm with big curling horns, a floppy wizard hat, a fur mantle that spills past the shoulders. Weapons are 1.5 to 2 times bigger, sized near their moves' reach. Thicker ink outlines and a shade crescent on every shape. Art is now drawn at 3x (`art_scale` 1/3). The shadow and team ring are drawn wider (`shadow_scale`), projectiles and arrows get an ink rim, and the overhead Health bar is wider. Follow-up (2026-10-15): with the sim unchanged, hits only landed with the sprites nearly touching, so the bodies in the sim were widened to match the sprites (`body_radius` 16 to 24) and the light attacks whose art reached furthest past their hitbox got longer reach (see the [decisions log](../decisions.md)).
- Weapons and shield (2026-10-15, the user asked): weapons are where the eye goes and where the danger comes from, so every weapon is drawn 15% bigger (`WEAPON_SCALE`). The Round Shield is now a big Viking shield (64 px across, painted crimson and bone quarters, planks, a riveted iron rim and a domed boss), brought in front of the body while bashing or blocking so it reads from every facing.

- **Skill effects review (2026-10-16, the user asked)**: many Skills reused the same orb, beam or ring, or a look that didn't match them. Every Skill now has its own look in `art/style/effects.tres` (see [Skill effects](#skill-effects)): 31 shapes for projectiles, strikes and areas, the missing elements filled in (Earthquake, War Cry, Iron Skin, Bone Crusher, Titan's Wrath...), dash streaks in the dash's own colors, buff auras of Skill buffs in their Skill's colors. Arm motions that didn't fit were changed: Cataclysm and Titan's Wrath slam the ground, Spirit Stampede and Wrath of the Wild roar, Sanctuary of Light is a prayer, Forbidden Chapter raises the tome.

- **Low poly (2026-10-21, the user asked)**: the base human and all 12 armor sets (leather, the Iron Helm, Warlord, Arcane, Duelist, Dawn vestments, Gladiator, Templar, Barkhide, Shadowweave, Runescribe, Pilgrim) are low-poly models (`tools/lowpoly/human.py`, `armor.py`) rendered by `tools/gen_lowpoly_art.py` with a small flat-shaded renderer (`tools/lowpoly/mesh.py`, a z-buffer, so armor is hidden where the base body is in front of it, e.g. a cape behind the legs). New proportions (about 4 heads tall, see [Low poly](#low-poly-2026-10-21)); the rig follows (`hip_height` 26, `neck_height` 55, `shoulder_height` 50, `arm_length` 24) and parts may reach below their anchor (`legs_drop`, `body_drop` for capes and robes, `head_drop` for hoods). Helms that cover the hair are drawn over a bald head (`hair_hidden_by`, `head_bald_<dir>.png`). The Warlord set takes the reference's look: dark layered plate, a fur mantle and a deep red cape. Weapons, the kick leg and Skill effects followed (below). **Bulkier (2026-10-22, the user: "Characters are a bit too thin. Make them 30% more bulkier", then "50% up from the original")**: legs, body and arms (and their armor) are drawn 50% wider and deeper than modeled, heads and heights unchanged (`BULK` in `tools/gen_lowpoly_art.py`); `shoulder_half_width` 23, the kicking leg 16 wide.
- **Low-poly weapons (2026-10-21)**: all 31 weapons are low-poly models (`tools/lowpoly/weapons.py`), hammers and mauls as faceted octagonal blocks like the reference's hammer, blades with ground ridges, gems and holy suns that glow. Long weapons are 5 px shorter so their tips land where they did with the shorter arms. The old drawing scripts (`gen_placeholder_art.py` and the archetype ones) are gone.
- **Dangling weapons (2026-10-21, the user asked: "make them dangle like a real flail. Same with whips")**: the Censer Flail's chain and the Penitent's Lash are drawn by the painter as a chain of links with simple verlet physics (render only, the sim's hitboxes are unchanged): gravity and damping pull them down, and each tick they are pulled toward the rigid weapon pose, weakly at rest, harder in SF and hardest in AF, so they hang and sway while idle, trail behind in the wind-up and fling out on the hit. A whip's pull tapers toward its tip, so it cracks last. Links rest on the floor outside AF. The art is only the grip (`weapon.png`); a flail's head is its own `head.png`, drawn at the last link. Numbers per weapon in `SpriteRig.dangling` (`art/human/rig.tres`): links, link length, width, colors, gravity, damping, `pull_rest` / `pull_startup` / `pull_active`. Since 2026-10-22 (the user: "Gravity on whip and flail is too low") they fall harder (gravity 2.0 and 1.6), the censer chain is shorter so it hangs clear of the floor, the lash isn't pulled out at rest, and links on the floor barely slide (`chain_floor_friction`).
- **Tomes and scrolls held like books (2026-10-21, the user asked: "don't hold them like weapons. But like books please. Their attacks should be more magic inspired")**: the Codex of Ages is an open tome and the Litany Scroll an unrolled scroll, both drawn upright at the hand facing the viewer, never swung and never smeared by the swing trail (`SpriteRig.books`: the point of the art held in the hand, and a guard pose that keeps it up in front of the chest). The two-handed tome is held in the off hand so the main hand casts. Their close-range hits are spells now: the tome's light (now **Glyph Flick**) flares a turning violet rune where it lands (`sigil`), the scroll's light (now **Psalm Spark**) and medium shoot lines of glowing golden script (`verse`); the tome Skills Sealing Word and Inkblot Retreat flare a rune and the Binding Litany's Amen shoots verses (`EffectLooks.melee_shapes`). Hitboxes and frame data unchanged. Since 2026-10-22 (the user: "Scholar should hold the tome with both hands") the Codex of Ages is held in both hands, drawn between them (`both_hands` in `SpriteRig.books`), and its light and medium move both arms together (`tome_flick`, `tome_cast`). The **Sunward Seal** is a golden **Ankh** (the user, 2026-10-22: "It looks like it is on a stick. Please make him hold it in the middle [...] Lets give an egyptian Ankh"), held the same way, upright with its crossbar in the hand and a sun gem where the arms cross. Since 2026-10-25 (the user: "the scholars tome should turn with the scholar and not be always turned towards the bottom") the tomes turn with the fighter: they have art for each facing (`weapon_<dir>.png`, the open pages toward the fighter's front, so the cover shows from behind), picked by `turns` in `SpriteRig.books`.
- **Low-poly effects (2026-10-21)**: every Skill effect, projectile, impact, aura, parry and status in the arena is cut into facets: discs are drawn as 5 to 9 sided polygons whose facets are lit from the top left and shaded toward the bottom right (`ArenaView._facet`, in place of round circles), and rings and swooshes have about ten straight sides (`_arc`); the numbers are the `FACET_*` constants in `arena_view.gd`. The kicking leg is drawn in flat lit and shaded facets with a six-sided boot, in the colors of the legs art the fighter wears (read off `legs_S_0.png`), so a kick matches the trousers. `tools/art_shots.gd` takes `special=<id>` to preview any Special.

Not built yet: family color swaps, environment art, ink splashes, blinking.
