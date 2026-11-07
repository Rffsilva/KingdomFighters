# Presentation and Art

## View
- **2D isometric**, in the style of **Diablo 3 and 4**, with a **steeper camera angle** than Diablo so the space around the character reads evenly in all directions.
- **8 directions** for movement, facing and attacks.

## Art Style
Confirmed:
- **Mood: grim but colorful.** The look mixes **Elden Ring** and **Cult of the Lamb**: cute, chunky, ink-outlined fighters in a vast, decaying golden world. The full style guide (palette, element colors, archetype looks, UI) is [art-style.md](art-style.md). The exact look will be iterated during development.
- **Hand-drawn style**, kept flexible: switchable art styles may come in the future, so art must stay separate from gameplay code.
- **Sprite-based**, with **customizable** sprites.
- Animations are simple, light and crisp.
- Each character sprite has **4 parts**, one per armor slot:

| Part | Armor drawn on top | Notes |
|---|---|---|
| **Head** | Helm | The character's identity (face, hair) |
| **Body** | Chest | Torso |
| **Arms** | Gloves | Posed by **motions** (data in `rig.tres`): a wind-up and a sweep of strike poses, one set per weapon attack, Special, Super and Ultimate. Two-handed weapons are held in both hands |
| **Legs** | Pants | Animate movement (walk cycle) |

- **All attacks are combinations of these 3 arm motions.**
- **Armor is drawn on top of the base part**, as a transparent layer over the base human. A full helm covers the whole head, an open one leaves the face visible.
- **Weapons are their own layer**, held in the right hand.
- **Drawing order follows the facing**: an arm reaching away from the camera goes behind the body, one reaching toward it in front.

**Built in the prototype** (to iterate during development):
- **Draw 5 directions and mirror 3** (E→W, NE→NW, SE→SW) for legs, body and head, so each part needs 5 drawings instead of 8.
- **Arms and weapons are moved by code**, not drawn frame by frame (a "cutout" style, as in Cult of the Lamb). Each arm motion is stored as a rotation of the shoulder (the 3 motion types are its 3 axes), and the game projects it into the isometric view for each facing. One attack definition then works in all 8 directions, and its animation comes straight from its frame data (SF = wind-up, AF = swing, RF = return).
- **Motion is layered on in code** (`character_painter.gd`, tuned in `rig.tres`): a 4-frame walk cycle with the legs swinging from the hip and the trailing foot lifting, the body bobbing mid-step and the arms swinging opposite the legs; idle breathing; the body leaning back in SF, forward in AF and back when hit or blocking; a squash on the hit freeze and a stretch at the start of AF; a smear behind each swing. Arm poses ease in SF (fast into the wind-up, then hold) and RF, and ease from one state to the next so nothing pops, but AF always snaps so hits stay crisp. The wrist aims weapons forward and up from the arm, so a lowered weapon is held out in front. Each weapon attack, Special, Super and Ultimate plays its own motion from the `motions` library in `rig.tres` (wind-up, strike poses, the off arm's pose, and flags for both-arm moves, spins and barrages). Two-handed weapons are gripped with both hands; the bow is held in the off hand and drawn with the main hand.
- **Customization** through palette swaps (e.g. family colors), swappable torso and head parts, and equipment that shows on the sprite.

## Art Files
- Art lives in `art/`, apart from gameplay data, so the art style can be swapped:
  - `art/human/base/`: the base human. `head_<dir>.png`, `body_<dir>.png`, `legs_<dir>_<frame>.png` (frame 0 standing, 1 to 4 the walk cycle) for the 5 drawn directions (S, SE, E, NE, N), and one `arm.png` (hanging down, shoulder at the top).
  - `art/armor/<armor id>/`: the same file names, only for the part the piece covers.
  - `art/weapons/<weapon id>/weapon.png`: grip at the top. Fists have none, and neither do the Dawnfist Wraps: they are worn like gloves and drawn over the arm as `art/weapons/dawnfist_wraps/arm.png`.
  - `art/weapons/<weapon id>/head.png`: only for a dangling weapon with a separate head (a flail), drawn centered on the chain's last link. The chain itself is drawn from `SpriteRig.dangling`, see [art-style.md](art-style.md#built).
  - `art/human/rig.tres`: where the parts sit (hip, neck and shoulder heights, arm length) and which arm motion each attack uses.
- `art/style/`: the `ArtStyle` resources (palette, element colors, title font). `art/fonts/`: fonts and their licenses.
- Everything is drawn at 3x and shown at `art_scale` (1/3 in `rig.tres`). Since 2026-10-21 the fighters are low poly, about 4 heads tall (about 95 px tall on screen, 34 px across the shoulders). Their body in the sim stays `body_radius` 24 (2026-10-15), so the shadow and team ring (`shadow_scale`) show it.
- **Looks** (the character creator, 2026-10-24): `art/human/base/` holds what both sexes share (legs, arm); `art/human/male/` and `art/human/female/` hold `body_<dir>`, each face's `head_<face>_<dir>` and each hair style's `hair_<hair>_<dir>` (`tools/lowpoly/looks.py`, names in `scripts/game/appearance.gd`). Hair isn't drawn under helms that cover it (`hair_hidden_by` in `rig.tres`); helms are rendered over the bald head, so any hair style goes under them.
- **Skin layers**: a part with skin is split into `<file>_ink.png` (its outline, drawn first), `<file>_skin.png` (the skin in a grey, drawn tinted with the character's skin tone over `skin_key`) and `<file>.png` (the rest). The 10 skin tones are `skin_tones` in `rig.tres`. Hair, brows and beards go on `<file>_hair.png` the same way, tinted with `hair_tones` (10 hair colors); the eyes on `_eyes` (`eye_tones`), the plain shirt and sleeves on `_cloth` (`clothes_tones`) and painted markings on `_mark` (`marking_tones`). Facial hair (`beard_<n>_<dir>`) and markings (`mark_<n>_<dir>`) are drawn over the face; they have no art facing away (NE, N).
- **Armor dye**: each armor set's dyeable colors (`DYES` in `tools/lowpoly/armor.py`: the cloth, the cape, the paint) are drawn again on `<file>_dye.png` in greys (the main one at `dye_key`), drawn over the piece tinted with the character's dye (`dye_tones`); Original draws nothing over it. Armor showing skin (the Gladiator's bare chest, bare arms) is split the same way.
- Part canvases (screen px, at 1x): legs 60×44, body 84×66, head 84×72, arm 26×30. A part may reach below its anchor (`legs_drop` 6, `body_drop` 26 for capes and robe skirts, `head_drop` 8 for hoods), so its anchor is that far above the canvas's bottom center.
- **The art is generated**: fighters and armor by `tools/gen_lowpoly_art.py` (low-poly models in `tools/lowpoly/`: `human.py` for the base human and its proportions, `armor.py` for every armor set, `weapons.py` for every weapon, `mesh.py` for the modeling primitives and the flat-shaded renderer). `weapons.py` models every weapon. `tools/art_shots.gd` renders screenshots of the art (every preset in 5 facings, a move as a strip of frames, or the arena) for reviews.


## Bosses and gods move with weight (2026-11-07, Ricardo: "reflect power and strength")
Render only. A boss rears back and steps deeper in an attack, eases into its wind-up pose slowly so the body telegraphs the blow, breathes slow and deep, shifts its weight while it waits and stomps when it walks (`boss_*` keys of `SpriteRig`, `CharacterPainter._animate`); every boss blow throws dust and shakes a nearby screen (`ArenaView._boss_strikes`). Every boss and god action plays a `boss_*` motion (smash, pound, stomp, roar, call, hurl, lob, breath, cast, ring, charge, leap, spin, sweep, jab, drum, brace, wail) written by `tools/gen_boss_motions.py`, which fails with `--check` when a boss action has none. Skills: `boss-animation`, `create-boss`. Skrabba's fight draws her heap, giant hands that lift and slam and rising slime plumes (`WorldPainter._draw_god_*`, `ArenaView.SCENE_DRAWN`). She wears a set of her own (`tools/lowpoly/god_armor.py`: a crown of gold wheel-spokes over a cracked porcelain brow, a plated gown of mauve rags, gold-ringed gauntlets, a great skirt hemmed with coins, written as gear by `tools/gen_field_bosses.py` `god_gear`) and her mouth opens as a cart rolls in (`_draw_god_mouth`; the mouth's place, `GOD_MOUTH_UP`, was set from a screenshot and not seen open). Not done: a body model of her own (she is still the goblin body at 320%), per-boss signature poses beyond the shared motions.
