import type { Container } from "pixi.js";
import type { AssetStore } from "./assets";
// The view-model contract: everything the PixiJS client needs to draw one tick, and nothing it may change.
// The sim and the mode runners (dungeon, world, courtyard, Survivor, battle) fill a `Snapshot` after each step; the client
// only reads it. "View-side never touches the sim": no function here returns anything to the sim except `ClientInput`.
// Positions are sim units (px * 100, integers) exactly as in sim.ts, so the client divides by UNITS_PER_PX.

import type { SkillIconSpec } from "./icons";

export const UNITS_PER_PX = 100;

/** One painted layer of a fighter: a texture name, per drawn direction, with an optional tint (0xRRGGBB). */
export interface PartSpec {
  /** "legs" | "body" | "head" | "hair" | "beard" | "armor" | "back" ...; decides draw order and which layers share an animation. */
  slot: "legs" | "body" | "head" | "hair" | "beard" | "chest" | "pants" | "gloves" | "helm" | "back" | "mark" | "sash" | "echo";
  /**
   * Texture name pattern. `{d}` becomes the drawn direction (E, SE, S, NE, N), `{f}` the walk frame.
   * Examples: "male/body_{d}", "base/legs_{d}_{f}", "armor/knight_chest/chest_{d}".
   * Variants are optional siblings: `<name>_ink` (outline, never tinted), `<name>_skin`, `<name>_cloth`, `<name>_hair`, `<name>_eyes`.
   */
  pattern: string;
  tint?: number;
  /** Layers named `<pattern>_<suffix>` drawn on top with their own tints: {skin: 0xe0b48a, cloth: 0xc0392b, ...}. */
  dyes?: Record<string, number>;
  /** Size of a head-like layer (a race's bigger head), 1 when absent. */
  scale?: number;
  /** Gear level (+N) of the piece, for its shine sweep from the shine level. */
  level?: number;
  /** No ink outline drawn for this layer. */
  noInk?: boolean;
}

export interface WeaponView {
  /** Texture name pattern, `{d}` replaced like parts (art/weapons/<id>/weapon_{d}). */
  pattern: string;
  twoHanded: boolean;
  /** Length in art px, used for the swing arc. */
  length: number;
  /** Gear level (+N) of the weapon. */
  level?: number;
  /** A book (the rig's `books`): held upright, not swung. */
  book?: BookView;
}

export interface BookView {
  /** Where the book is held (fractions of its art), whether it has art per facing, and whether both hands hold it. */
  anchor: [number, number];
  turns: boolean;
  both: boolean;
}

export type V3 = [number, number, number];

/** The body language of a fighter this tick (view/fighter_motion.ts, from the rig's numbers): the client only draws it. Offsets are screen px. */
export interface MotionView {
  /** The left and the right arm: (forward, outward, up) as fractions of the arm length. */
  poses: [V3, V3];
  body: [number, number];
  head: [number, number];
  hair: [number, number];
  squash: [number, number];
  /** The facing the body is drawn in (a spin turns through the facings) and the legs' frame (0 standing, 1.. the walk cycle, 2 a stride). */
  facing?: number;
  legFrame?: number;
  /** Px the whole figure jumps sideways this tick (the shake of a body held by a hit). */
  shake?: number;
  /** How much the wrist turns the weapon ahead of the arm; 1 normal. */
  wrist: number;
  /** 0..1: a rest hold carries the weapon at `aim` (forward, outward, up) with a sway. */
  rest: number;
  aim: V3;
  carry: number;
  sway: number;
  /** Rise onto the toes (px). */
  lift: number;
  /** The whole figure steps this far along its facing (px). */
  step: [number, number];
  /** The torso's twist, radians. */
  twist: number;
  /** The head's own twist (a big blow turns the body, not the eyes), radians. */
  headTwist: number;
  /** Tilt of the body around the hips per lean. */
  tilt: number;
  lunge: boolean;
  /** Radians the fighter has toppled (KO). */
  fall: number;
  /** The off hand grips a two-handed shaft; a bow is held in the off hand. */
  gripBoth: boolean;
  bowHand: boolean;
  /** A bow shot: the string's pull 0..1 and the arrow's flight (-1 none, else 0..1). */
  shot?: [number, number];
  /** A dangling weapon (flail, lash): its family and id, which pull applies now (rest, startup, active) and how much longer the chain draws. */
  /** A kick (the knee, the axe kick ...): the leg's raise angle (radians) and reach (art px, unscaled). */
  kick?: { angle: number; reach: number };
  chain?: { family: string; id: string; pull: "rest" | "startup" | "active"; stretch: number };
}

export type ActionPhase = "startup" | "active" | "recovery";

export interface ActionView {
  /** Pose family, from the ActionData: swing, thrust, slam, cast, shoot, block, dodge, hit. */
  kind: "swing" | "thrust" | "slam" | "cast" | "shoot" | "block" | "dodge" | "hurt" | "ko";
  phase: ActionPhase;
  /** 0..1 inside the whole action (startup + active + recovery). */
  t: number;
  /** 0..1 inside the current phase. */
  phaseT: number;
  /** 1 (light) to 5 (heaviest): the "rung" that scales dip, twist and lean like rig.tres. */
  rung: number;
}

export type Faction = "player" | "ally" | "enemy" | "boss" | "npc";

/** What a fighter wears or holds besides its layered parts (character_painter.gd `_draw_arm`, `_draw_book`, `_draw_sparks`). */
export interface GearView {
  /** Gloves: the art folder (art/<folder>/arm*), its gear level and dye. */
  gloves?: { folder: string; level: number; dye?: number };
  /** Wraps or fists worn over the hand of the weapon arm: art/<folder>/arm. */
  wrap?: { folder: string; level: number };
  /** The shield strapped to the off arm: art name pattern `weapons/<look>/weapon_{d}`. */
  shield?: { pattern: string; level: number };
  /** Sparks rising round the fighter from gear at its glow level: 0xRRGGBB. */
  sparks?: number;
}

export interface FighterView {
  id: number;
  x: number; // sim units
  y: number;
  /** Height above the ground in px (jump, hop, flying); 0 on the ground. */
  z: number;
  facing: number; // 0..7, as the sim: E, SE, S, SW, W, NW, N, NE
  faction: Faction;
  name?: string;
  parts: PartSpec[];
  weapon?: WeaponView;
  /** 1 = a human; bosses and big races are larger. */
  size: number;
  /** A boss's own build (boss_builds.json): its art stretched wide or squat, tall or thin. */
  build?: { width: number; height: number };
  /** Radius in px, for the shadow and the hit ring. */
  radius: number;
  moving: boolean;
  /** Walk speed in px per second, for the walk cycle rate. */
  speed: number;
  action?: ActionView;
  hp: number;
  maxHp: number;
  /** Poise bar 0..1 (1 = about to stun), bosses and enemies only. */
  poise?: number;
  /** The sim moved this fighter by a teleport on this tick (a blink): the view never blends from its old place. */
  teleported?: boolean;
  /** Status look flags. */
  flags: { invulnerable?: boolean; stunned?: boolean; ko?: boolean; blocking?: boolean; casting?: boolean };
  /** Light carried (a torch, a glow): radius px and 0xRRGGBB, or undefined. */
  light?: { radius: number; color: number; intensity: number };
  /** Own-element glow outline color, 0 = none. */
  glow?: number;
  /** How strong the glow is, 0..1 (gear below its glow level glows faintly). */
  glowK?: number;
  /** Worn and held things drawn over the arms and beside the body (gloves, wraps, a shield, a book, sparks). */
  gear?: GearView;
  /** A defeated skeleton or revenant: the folder of its pile of bones and how many ticks are left before it rises. */
  bones?: { folder: string; ticks: number };
  /** A boss's legs reach this far (px) below its feet, and follow the body's heave when its head is one mass with it (boss_builds.json). */
  groundDrop?: number;
  fusedHead?: boolean;
  /** Poses, twist, squash and offsets from the rig (when the view data is installed); the client falls back to its own simple pose without. */
  motion?: MotionView;
  /** What colors the body (arena_view.gd `_draw_fighter_body`): Bloodrage's reddening and a molting boss's glow (a color and how far toward it), a raised corpse's ghost, a boss in flight fading into the dark (alpha). */
  bodyTint?: { color: number; k: number };
  bodyAlpha?: number;
  /** A race's motes (arena_view.gd `_race_effects`): "embers" off a demon, "bone_dust", dragonkin "breath", and the dust of a heavy footfall (0 for none). */
  motes?: { kind: string; color: number; dust: number };
  /** Guarding: the shield's arc drawn on the floor (half angle, aim and reach px) while a guarding move is active, and the parry bubble or flash while blocking (arena_view.gd `_draw_guard`, `_draw_parry`). */
  guard?: { half: number; ang: number; r: number };
  parry?: { shape: string; fresh: boolean };
  /** A weapon swing in its active frames (the trail behind the tip, impact_fx.gd `note_swing`): its action serial, rung and colors. */
  swing?: { live: boolean; serial: number; rung: number; colors: [number, number] };
  /** What the old game draws around a fighter: rank marks, head bar, status, cast bar, tombstone (client/marks.ts). Absent for NPCs and figures. */
  marks?: FighterMarks;
}

/** A status effect or a buff on a body: its id, its element key in the effect looks (`status_types` / `buff_types`) and the time left. */
export interface AuraView { id: string; name: string; type: string; ticks: number; rooted?: boolean; form?: boolean }

/** View data of one fighter's marks (arena_view.gd `_draw_fighter_body`): everything is read from the sim, nothing is written. */
export interface FighterMarks {
  /** Index of the fighter, for the ring's team color (0 = gold, else red) and the party seat color. */
  ring: number;
  /** A unit of the dungeon (not a player): it gets the thin monster bar. */
  monster: boolean;
  /** UnitData.rank 0..3 (a pip each on the bar; Champion 1, Elite 2). */
  rank: number;
  /** A soldier with a rank: the Champion / Elite ring. */
  rankRing: boolean;
  miniBoss: boolean;
  /** A boss that is up: the crimson ground mark and, awake, its bar is at the top. */
  boss: boolean;
  dormant: boolean;
  /** Health 0..1, delayed damage (the share of max Health still to come) and the Barrier 0..1 (0 = none). */
  hp01: number;
  stagger01: number;
  barrier01: number;
  hasBarrier: boolean;
  /** Draw the bar over the head (false for an awake boss and the dead). */
  bar: boolean;
  /** A party seat: the role icon (0 damage, 1 tank, 2 healer) and the seat's name over the head. */
  seat?: { name: string; role: number };
  status?: AuraView;
  stun?: number;
  buff?: AuraView;
  hyperarmor?: boolean;
  /** Ticks left of the hunter's mark and whether a taunt holds. */
  markTicks?: number;
  taunt?: boolean;
  /** Barrier shell: 0..1 of the Barrier left, absent without. */
  shell?: number;
  /** Cast bar fill 0..1 (a channel drains). */
  cast?: number;
  /** A fallen player's tombstone: hits taken and hits to break; a pile of bones: time left to rise 0..1. */
  tomb?: { taken: number; total: number };
  bones?: number;
}

export interface BossBarView {
  /** Unit id (for the portrait icons/bosses/<id>), name, Health, poise 0..1. */
  unit?: string;
  name: string;
  hp: number;
  maxHp: number;
  poise: number;
  /** Health percents where the phases still to come start (notches on the bar). */
  phases?: number[];
  ward?: { value: number; max: number };
  molt?: { max: number; cracks: number; count: number; hits: number; faster: number };
  /** A god's bar: its id (the frame color and end shape) and the phase it is in / how many there are. */
  god?: { id: string; phase: number; phases: number };
}

/** A potion or coins on the floor (arena_view.gd `_draw_pickups`): where it lies, how long it has been there and where it was thrown from. */
export interface PickupView {
  id: number;
  x: number;
  y: number;
  kind: "health" | "mana" | "gold";
  age: number;
  /** Ticks the toss lasts (the pickup flies from `from` until then). */
  ready: number;
  from: { x: number; y: number };
  /** True while a blinking pickup is in its dark half (skip drawing it). */
  hidden: boolean;
}

export interface ProjectileView {
  id: number;
  x: number;
  y: number;
  z: number;
  /** Direction of travel as a facing 0..7 or an angle in radians when `angle` is set. */
  facing: number;
  angle?: number;
  /** Look key in effects.ts: "arrow", "fire", "frost", "holy", "arcane", "poison", "bolt", "boomerang". */
  look: string;
  /** The shape from the effect looks ("orb", "fireball", "beam", "arrow", "knife", "axe", ...) and the element ("fire", "ice", ...): they win over `look` when set. */
  shape?: string;
  element?: string;
  /** Impact rung 1..5 of the Skill that fired it: bigger heads and wider trails. */
  rung?: number;
  radius: number;
  /** A familiar (a spirit animal of light): its look ("owl", "wolf", ...) picks art/familiars/<look>; `ticksLeft` fades it out. */
  familiar?: string;
  ticksLeft?: number;
}

/** A ground shape painted for an attack that is about to land (enemy telegraphs, Skill indicators). */
export interface GroundShapeView {
  id: number;
  x: number;
  y: number;
  shape: "circle" | "cone" | "line" | "ring";
  /** Radius in px (circle, ring, cone), or length (line). */
  size: number;
  /** Cone half angle or line width. */
  spread: number;
  angle: number; // radians, screen-space ground plane
  /** 0..1: how close the hit is. The shape fills as it nears. */
  fill: number;
  kind: "danger" | "friendly" | "heal";
}

import type { Op } from "./vec_ops";
export type { Op } from "./vec_ops";

export interface PropView {
  id: number;
  x: number;
  y: number;
  /** Texture name of the prop sprite (terrain/ground_rocks_4, ...). */
  texture: string;
  anchor?: [number, number];
  scale?: number;
  /** Multiplies the picture (0xRRGGBB): the white stone and hide props take their color from the land's palette. */
  tint?: number;
  /** Casts a shadow. */
  shadow?: boolean;
  light?: { radius: number; color: number; intensity: number };
  /** Drawn with vectors instead of a picture (screen px offsets from the foot; the sprite is not used). Shadow half width and height in px. */
  ops?: Op[];
  shadowR?: number;
  shadowH?: number;
}

/** One-shot things that happened this tick: the client plays the look and sound, never the sim. */
export type GameEvent =
  | { type: "hit"; x: number; y: number; z: number; rung?: number; amount: number; crit?: boolean; element?: string; weight: number; targetId: number; attackerId?: number; blocked?: boolean; /** The way the blow went (radians, sim plane), the colors it is drawn in (an archetype's accent on a physical Skill) and whether a Skill stage owns the look (a quieter burst). */ angle?: number; colors?: [number, number]; staged?: boolean }
  | { type: "heal"; x: number; y: number; z: number; amount: number }
  | { type: "death"; id: number; x: number; y: number }
  | { type: "spawn"; x: number; y: number; look?: string }
  | { type: "sound"; name: string; x?: number; y?: number }
  /** A finished sound cue from the SoundDirector (volume, pitch, delay): the shell hands it to GameAudio.playCue. */
  | { type: "cue"; sound: string; pos: [number, number]; volume: number; pitch: number; delay_ms?: number; from_ms?: number; dip?: number }
  /** A Skill's look at its first active frame: an area, a strike or a melee flash, in the element's colors, sized by its rung. */
  | { type: "skillfx"; kind: "area" | "strike" | "melee" | "reach"; shape: string; element: string; x: number; y: number; angle: number; size: number; rung: number; accent?: number }
  | import("./boss_look").BossEvent
  | { type: "burst"; x: number; y: number; z?: number; look: string; size?: number }
  | { type: "shake"; amount: number }
  | { type: "text"; x: number; y: number; text: string; color?: number }
  | { type: "pickup"; x: number; y: number; kind: "gold" | "item" | "potion" };

export interface SlotView {
  /** Icon texture name, "" for an empty slot. */
  icon: string;
  /** A Skill's icon: its glyph recolored by element with corner marks (the client builds it). Wins over `icon`. */
  skill?: SkillIconSpec;
  /** 0..1 cooldown still to go (0 = ready). */
  cooldown: number;
  /** Mana cost; the slot dims when the player cannot pay it. */
  cost: number;
  affordable: boolean;
  /** Key legend for the current input device ("Q", "LB"). */
  key: string;
}

export interface HudView {
  hp: number;
  maxHp: number;
  barrier?: number;
  mana: number;
  maxMana: number;
  /** Super gauge 0..1 and bars (1 to 3). */
  superGauge: number;
  superBars: number;
  /** Full Super bars held (the number beside the gauge) and, when the capacity ends on a part of a bar (3.5 bars), how far that last bar fills 0..1 (arena_view.gd `_draw_super_gauge`). */
  superStock?: number;
  superCapFrac?: number;
  /** The fighter wears Armor (total defense above 0): the Health bar gets an iron rim (`_draw_health_cues`). */
  armored?: boolean;
  level: number;
  xp01: number;
  /** The XP bar's numbers (xp_bar.gd): XP held and XP the level takes (0 at the highest level), earned levels waiting for the Trainer, and the chips at its right end: the Kingdom's level, the best Depth of the Deep, the dish the member is fed with. */
  xpInfo?: { xp: number; need: number; waiting: number; kingdom?: number; deep?: number; fed?: string };
  slots: { combo: SlotView; unique: SlotView; s1: SlotView; s2: SlotView; s3: SlotView; super: SlotView; dodge: SlotView; interact?: SlotView };
  /** Stamina held and its bar's size (the green bar under Mana: the dodge, the Unique and Block take it). */
  stamina: number;
  maxStamina: number;
  /** The player's cast bar, 0..1, or -1 when not casting. */
  cast: number;
  castName?: string;
  /** Boss bar at the top; hidden when absent. */
  boss?: BossBarView;
  /** Further bosses that are awake, stacked under the first. */
  moreBosses?: BossBarView[];
  /** The player's poise 0..1 (a thin band under Health, only while it holds anything) and the delayed damage 0..1 of max Health. */
  poise?: number;
  stagger?: number;
  /** The status effect (or stun) on the player: chip with icon, name and seconds left; the buff's name and seconds. */
  status?: AuraView;
  buff?: AuraView;
  /** Hit counters: the player's combo and the freshest one on another fighter; `age` 0..1 is how far it has faded. */
  combo?: { hits: number; age: number };
  comboOther?: { hits: number; age: number };
  /** Short guidance line ("Press P to open the chest"). */
  hint?: string;
  /** The line is a status (counters, the sand clock): the Hints setting does not hide it. */
  hintIsStatus?: boolean;
  /** Nothing can be fought here (the courtyard outside the pen): a phone hides the Combo, Skill and Dodge buttons. */
  noCombat?: boolean;
  /** Party members' bars at the left. */
  party?: { name: string; hp: number; maxHp: number; role?: number; down?: boolean; rise?: number }[];
  gold?: number;
  /** The player's buff, by effect (BuffTiers.Effect order 0..5) and tier (1 to 3, -1 to -3 for a drawback). */
  buffs?: { effect: number; tier: number }[];
}

/** A big floor that is laid cell by cell around the camera (the Open World: 12000 px of land): `at` says the texture and tint of each cell. */
export interface GroundView {
  /** Cell size in world px (a square of this many px on the ground plane). */
  cell: number;
  /** Cell (cx, cy) covers world px [cx*cell, (cx+1)*cell); `tex` is a texture name, `tint` 0xRRGGBB. */
  at(cx: number, cy: number): { tex: string; tint: number };
  /** Flat pieces lying in cell (cx, cy): weeds, stones, bones (world px offset from the cell's corner, a scale and anchor fraction). Drawn with the floor, never sorted. */
  /** Called once for each chunk of `n` x `n` cells at (cx0, cy0) built: adds what lies over the floor there (Survivor's steps between shelves). */
  decorate?(box: import("pixi.js").Container, cx0: number, cy0: number, n: number): void;
  clutter?(cx: number, cy: number): { tex: string; tint: number; dx: number; dy: number; scale: number; anchor: [number, number] }[];
}

export interface AreaView {
  /** Optional identity: when set, the renderer rebuilds the floor only when it changes (cheaper than comparing the whole area). */
  key?: string;
  /** Optional cell-by-cell floor for areas too big for `floorTiles` (drawn only near the camera). */
  ground?: GroundView;
  /** Textures the ground uses, to preload (the cell floor cannot be listed from `at`). */
  groundTextures?: string[];
  /** Playable rectangle half sizes in px, the floor is drawn out to it. */
  halfWidth: number;
  halfHeight: number;
  theme: "courtyard" | "crypt" | "warcamp" | "ember" | "troll" | "roost" | "graveyard" | "scrapmoor" | "plain";
  /** Ambient light 0 (black) to 1 (full day). */
  ambient: number;
  /** The ambient light's own color (0xRRGGBB, multiplied over the world: warm at dusk, blue at night); the scalar `ambient` is then only the darkness. */
  ambientColor?: number;
  /** Ground vector art lying on the floor (roads, camp rings, ledges, shorelines) for the ground rectangle [x0, y0, x1, y1) in px: drawn once per chunk and kept. */
  groundOps?: (x0: number, y0: number, x1: number, y1: number) => Op[];
  /** Tile texture names the floor picks from per cell (three tones). */
  floorTiles: string[];
  floorTint: number;
  /** Walls as rectangles in px: drawn as a lit block with a top face. */
  walls: { x: number; y: number; w: number; h: number; height: number; top?: number; front?: number; roof?: number }[];
  /** A color tint for the whole scene (day/night, ember glow). */
  fog?: number;
  /** A dungeon floor's set dressing, walls, gate and lights (client/dungeon_dress.ts); with `tileMap`. */
  dungeon?: import("./dungeon_dress").DungeonDress;
  /** The void past the floor and rock (a dungeon theme's void_color), else the style's. */
  voidColor?: number;
  /** Floor drawn only inside this polygon (px, sim plane); the rest is void. The courtyard's castle outline. */
  outline?: [number, number][];
  /** Ground patches over the floor (px): the courtyard's quarters and streets. `tile` picks a floor texture, else a flat color. */
  patches?: { x: number; y: number; w: number; h: number; color: number; alpha?: number; tile?: string[] }[];
  /** Words written on the ground: quarter and place names (px). */
  labels?: { x: number; y: number; text: string; size?: number; color?: number; alpha?: number }[];
  /** A dungeon's tile grid: floor only on floor cells, walls drawn from the cells that touch them. */
  tileMap?: TileMapView;
  /** The courtyard's painted scenery (client/courtyard_scene.ts): built once when the area changes, drawn over the floor and sorted with the props. */
  scenery?: { build(assets: AssetStore): SceneryBuild };
}

/** What a scenery builder returns: the ground (over the floor), things that stand (sorted by `y` in px with the fighters and props), a per-frame hook. */
export interface SceneryBuild {
  ground: Container;
  props: { y: number; node: Container }[];
  tick?(seconds: number): void;
}

export interface TileMapView {
  /** Cell size in px (64) and the top-left corner of cell (0,0) in px. */
  tile: number;
  ox: number;
  oy: number;
  cols: number;
  rows: number;
  /** One char per cell, row by row: "0" wall, "1" floor, "2" floor of a raised room, "3" floor of a sunk room. */
  cells: string;
  /** Per-cell room tint multiplier (0xRRGGBB) by cell index, for rooms only: others are absent. */
  tints?: Record<number, number>;
  /** The tints are final (a grey texture's modulate) and the picture is the painter's variant of the cell (DungeonPainter's floor). */
  exact?: boolean;
  wallHeight: number;
  wallTop: number;
  wallFront: number;
}

export interface Snapshot {
  tick: number;
  area: AreaView;
  fighters: FighterView[];
  projectiles: ProjectileView[];
  ground: GroundShapeView[];
  props: PropView[];
  /** Potions and gold lying on the floor. */
  pickups?: PickupView[];
  events: GameEvent[];
  hud: HudView | null;
  /** Who the camera follows (fighter id) or null for a fixed view. */
  cameraTarget: number | null;
  /** Optional: the camera looks here instead (sim units), e.g. from the player toward a god. */
  cameraFocus?: { x: number; y: number };
  /** A dungeon floor's per-frame state (the gate, the spikes); with `area.dungeon`. */
  dungeon?: import("./dungeon_paint").DungeonDyn;
  /** Skills being cast or just cast this tick, for the staging (cast floor and aura, gather, release, stages, aftermath): see `SkillRunView`. */
  runs?: SkillRunView[];
  /** Vector art on the floor this tick (ground px): yard floors, god floors, flame rings. Drawn under the props. */
  floorOps?: Op[];
  /** Vector art over everything (screen-plane px): rain, fireflies, wings, the night's veil. */
  airOps?: Op[];
  /** Boss floor and sky effects this tick (view/boss_fx.ts): the hunter's ring, the burning floor, walls, the gate, helpers, the veil and the blizzard. */
  bossFx?: import("./boss_look").BossFx;
  /** Optional: how far the camera is pulled back (1 = the usual view, 0.85 sees more of the floor). */
  zoom?: number;
}

/** One fighter's Skill in progress (skill_staging.gd, super_stages.gd as data): where, what look, how far through. */
export interface SkillRunView {
  id: number;
  /** The action serial: a new one is a new cast. */
  serial: number;
  /** The caster, in sim units, and the way it aims (radians, sim plane). */
  x: number;
  y: number;
  angle: number;
  /** The Skill's id and its stage look ("" for none): the stage map names it. */
  aid: string;
  look: string;
  element: string;
  /** The Skill's [glow, core]. */
  colors: [number, number];
  rung: number;
  /** A Super (1 to 3 bars), and a Special or Super. */
  isSuper: boolean;
  isSpecial: boolean;
  /** Ticks into the action, and its startup, active and whole length (ticks). */
  tick: number;
  startup: number;
  active: number;
  total: number;
  /** The caster's archetype id ("barbarian", ..., "" for none) and whether the Skill is sky-worthy (a big Super over an area or a rain). */
  arch: string;
  sky: boolean;
  /** The Skill's reach in px (an area's radius, else its melee reach or projectile range). */
  reach: number;
  /** An area Skill (it is drawn round the caster), a projectile Skill, a friendly (heal or buff) Skill. */
  area: boolean;
  shot: boolean;
  friendly: boolean;
  /** Where the caster is going (a rush): the sim position now. */
  rush: boolean;
}

/** What the client hands back to the game each frame: the pressed state of every action, plus the stick vector. */
export interface ClientInput {
  /** Move vector in -1..1 on screen axes (x right, y down); the sim turns it into a facing like the Godot game. */
  moveX: number;
  moveY: number;
  /** Held right now. */
  held: Record<Action, boolean>;
  /** Went down since the last read (edge). */
  pressed: Record<Action, boolean>;
}

export const ACTIONS = ["normal", "unique", "dodge", "special_1", "special_2", "special_3", "super", "interact", "order", "map", "reset", "step_frame", "menu"] as const;
export type Action = (typeof ACTIONS)[number];
