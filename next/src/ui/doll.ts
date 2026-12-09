// A paper doll for the menus (the creator's preview and its head tiles): the layered art of art/human drawn to a 2D canvas the way
// character.ts places it (ink, plain, then one tinted layer per dye), at a facing the turn buttons set. View only.
// The tones are the rig's (rig_tones.ts); a choice one past the named ones is the look's custom color (Appearance.custom).
import { AssetStore } from "../client/assets";
import { CLOTHES_TONES, DYE_TONES, EYE_TONES, HAIR_TONES, METAL_TONES, MARKING_TONES, SKIN_TONES } from "../client/rig_tones";

export interface DollLook { sex: number; face: number; hair: number; skin: number; hair_color: number; facial_hair: number; eye_color: number; markings: number; marking_color: number; clothes_color: number; armor_dye: number; jewelry: number; jewelry_color: number; custom?: any }
/** The armor folders worn (art/armor/<folder>/): helm, chest, pants. */
export interface DollArmor { helm?: string; chest?: string; pants?: string }

/** The facings in the order the turn buttons step; the art draws five and the rest mirror them. */
export const FACINGS = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"] as const;
const MIRROR: Record<string, string> = { SW: "SE", W: "E", NW: "NE" };
const TABLES: Record<string, number[]> = { skin: SKIN_TONES, hair_color: HAIR_TONES, eye_color: EYE_TONES, clothes_color: CLOTHES_TONES, marking_color: MARKING_TONES, jewelry_color: METAL_TONES };
const DYE = "armor_dye";
const RIG = { legsDrop: 6, bodyDrop: 26, headDrop: 8, hairDrop: 34, hip: 26, neck: 55 };
const ART = 1 / 3;

/** The color a look picks for a color part: its rig tone, or its custom color when the pick is one past the named ones. */
export function toneOf(look: DollLook, part: string): number {
  const idx = (look as any)[part] as number;
  const table = part === DYE ? DYE_TONES : TABLES[part];
  const named = table.length + (part === DYE ? 1 : 0);
  const hex = look.custom?.$get ? look.custom.$get(part, "") : look.custom?.[part];
  if (idx >= named && typeof hex === "string" && /^#[0-9a-f]{6}/i.test(hex)) return parseInt(hex.slice(1, 7), 16);
  const i = part === DYE ? idx - 1 : idx;
  return table[Math.max(0, Math.min(table.length - 1, i))] ?? 0xffffff;
}

interface Layer { name: string; bottom: number; dyes: [string, number][] }

/** What the figure holds in the creator's preview: a weapon (art id of art/weapons/<id>) and the shield a one-handed melee weapon carries (its art id). */
export interface DollHeld { weapon?: string; shield?: string }
// Where the hands are at each art facing (game px from the figure's centre line, y up is negative from the waist), and which way the weapon leans.
const HAND: Record<string, number> = { S: 24, SE: 18, E: 8, NE: 18, N: 24 };
const HAND_Y = -24;
const LEAN = 0.22;

/** The layers of a look at a facing, from the back to the front. `head` keeps only the head, its markings, beard, jewelry and hair. */
export function dollLayers(look: DollLook, dir: string, armor: DollArmor | null, head = false): Layer[] {
  const sex = look.sex === 1 ? "female" : "male", art = MIRROR[dir] ?? dir;
  const skin = toneOf(look, "skin");
  const out: Layer[] = [];
  const dye = armor && look.armor_dye > 0 ? [["dye", toneOf(look, DYE)] as [string, number]] : [];
  if (!head) {
    out.push({ name: `human/base/legs_${art}_0`, bottom: RIG.legsDrop, dyes: [] });
    if (armor?.pants) out.push({ name: `armor/${armor.pants}/legs_${art}_0`, bottom: RIG.legsDrop, dyes: dye });
    out.push({ name: `human/${sex}/body_${art}`, bottom: -RIG.hip + RIG.bodyDrop, dyes: [["skin", skin], ["cloth", toneOf(look, "clothes_color")]] });
    if (armor?.chest) out.push({ name: `armor/${armor.chest}/body_${art}`, bottom: -RIG.hip + RIG.bodyDrop, dyes: dye });
  }
  const hb = -RIG.neck + RIG.headDrop;
  out.push({ name: `human/${sex}/head_${look.face}_${art}`, bottom: hb, dyes: [["skin", skin], ["eyes", toneOf(look, "eye_color")], ["hair", toneOf(look, "hair_color")]] });
  if (look.markings > 0) out.push({ name: `human/${sex}/mark_${look.markings}_${art}`, bottom: hb, dyes: [["skin", skin], ["mark", toneOf(look, "marking_color")]] });
  if (look.sex === 0 && look.facial_hair > 0) out.push({ name: `human/${sex}/beard_${look.facial_hair}_${art}`, bottom: hb, dyes: [["hair", toneOf(look, "hair_color")]] });
  if (look.sex === 1 && look.jewelry > 0) out.push({ name: `human/${sex}/jewel_${look.jewelry}_${art}`, bottom: hb, dyes: [["metal", toneOf(look, "jewelry_color")]] });
  if (!armor?.helm) out.push({ name: `human/${sex}/hair_${look.hair}_${art}`, bottom: -RIG.neck + RIG.hairDrop, dyes: [["hair", toneOf(look, "hair_color")]] });
  else out.push({ name: `armor/${armor.helm}/head_${art}`, bottom: hb, dyes: dye });
  return out;
}

const hex = (c: number) => [(c >> 16) & 255, (c >> 8) & 255, c & 255];

export class Doll {
  private assets: AssetStore;
  private ready: Promise<void>;
  constructor(base = "") {
    this.assets = new AssetStore(base);
    this.ready = this.assets.init();
  }
  /** The picture of a texture name as a canvas (null while missing). */
  private src(name: string): { c: CanvasImageSource; x: number; y: number; w: number; h: number } | null {
    if (!this.assets.has(name)) return null;
    const t: any = this.assets.tex(name);
    const res = t.source?.resource, k = t.source?.resolution || 1, f = t.frame;
    if (!res || !f || f.width < 1) return null;
    // A frame of an atlas pack (the built game) has its transparent margins trimmed away: put it back on a canvas of the picture's
    // own size once, so every layer keeps its place on the figure (loose files have no trim and pass through).
    if (t.trim && t.orig && (t.trim.x > 0 || t.trim.y > 0 || t.orig.width > f.width || t.orig.height > f.height)) {
      let c = this.whole.get(name);
      if (!c) {
        c = document.createElement("canvas");
        c.width = Math.max(1, Math.round(t.orig.width * k)); c.height = Math.max(1, Math.round(t.orig.height * k));
        c.getContext("2d")!.drawImage(res, f.x * k, f.y * k, f.width * k, f.height * k, t.trim.x * k, t.trim.y * k, f.width * k, f.height * k);
        this.whole.set(name, c);
      }
      return { c, x: 0, y: 0, w: c.width, h: c.height };
    }
    return { c: res, x: f.x * k, y: f.y * k, w: f.width * k, h: f.height * k };
  }
  private whole = new Map<string, HTMLCanvasElement>();
  /** Loads the layers' pictures (each plain, ink and dye file; the ones that do not exist are skipped). */
  async load(layers: Layer[], held?: DollHeld): Promise<void> {
    await this.ready;
    const names: string[] = [];
    for (const id of [held?.weapon, held?.shield]) if (id) for (const d of ["S", "SE", "E", "NE", "N"]) names.push(`weapons/${id}/weapon_${d}`, `weapons/${id}/weapon`);
    for (const l of layers) names.push(l.name, `${l.name}_ink`, ...l.dyes.map(([k]) => `${l.name}_${k}`));
    await this.assets.preload(names);
  }

  /** Draws `layers` into `canvas`, scaled to fit, a facing's mirror drawn flipped. Returns false while pictures are missing. */
  draw(canvas: HTMLCanvasElement, layers: Layer[], dir: string, pad = 6, crop?: [number, number, number, number], held?: DollHeld): boolean {
    const g = canvas.getContext("2d")!;
    g.clearRect(0, 0, canvas.width, canvas.height);
    const flip = !!MIRROR[dir];
    type Item = { s: NonNullable<ReturnType<Doll["src"]>>; l: Layer; suffix: string; tint?: number };
    const items: Item[] = [];
    for (const l of layers) {
      for (const [suffix, tint] of [["_ink", undefined], ["", undefined], ...l.dyes.map(([k, c]) => [`_${k}`, c] as [string, number])] as [string, number | undefined][]) {
        const s = this.src(l.name + suffix);
        if (s) items.push({ s, l, suffix, tint });
      }
    }
    if (!items.length) return false;
    // The weapon in the right hand (the left of the picture when the figure faces us) and the shield on the other arm.
    const art = MIRROR[dir] ?? dir;
    const hx = HAND[art] ?? 18;
    const pic = (id: string) => this.src(`weapons/${id}/weapon_${art}`) ?? this.src(`weapons/${id}`.concat("/weapon"));
    const front = !art.startsWith("N");
    const wpn = held?.weapon ? pic(held.weapon) : null, shd = held?.shield ? pic(held.shield) : null;
    type Prop = { s: NonNullable<ReturnType<Doll["src"]>>; x: number; y: number; rot: number; shield: boolean };
    const props: Prop[] = [];
    if (wpn) props.push({ s: wpn, x: -hx, y: HAND_Y, rot: -LEAN, shield: false });
    if (shd) props.push({ s: shd, x: hx * 0.9, y: HAND_Y - 4, rot: 0, shield: true });
    // The bounding box of the figure in game px (x centered, y up from the feet), to fit the canvas.
    let top = Infinity, bottom = -Infinity, half = 0;
    for (const it of items) { top = Math.min(top, it.l.bottom - it.s.h * ART); bottom = Math.max(bottom, it.l.bottom); half = Math.max(half, it.s.w * ART / 2); }
    for (const p of props) {
      const len = p.s.h * ART, w = p.s.w * ART;
      if (p.shield) { top = Math.min(top, p.y - len / 2); bottom = Math.max(bottom, p.y + len / 2); half = Math.max(half, Math.abs(p.x) + w / 2); }
      else { top = Math.min(top, p.y - len * Math.cos(p.rot)); half = Math.max(half, Math.abs(p.x) + len * Math.sin(-p.rot) + w / 2); }
    }
    // `crop` is a window in game px [centre x, centre y (up is negative), width, height]: the head tiles show the head only.
    const sc = crop ? Math.min(canvas.width / crop[2], canvas.height / crop[3]) : Math.min((canvas.width - pad * 2) / (half * 2), (canvas.height - pad * 2) / (bottom - top));
    const cx = crop ? canvas.width / 2 - crop[0] * sc : canvas.width / 2, oy = crop ? canvas.height / 2 - crop[1] * sc : (canvas.height - (bottom - top) * sc) / 2 - top * sc;
    const tmp = document.createElement("canvas");
    const drawProp = (p: Prop) => {
      const w = p.s.w * ART * sc, h = p.s.h * ART * sc;
      g.save();
      if (flip) { g.translate(canvas.width, 0); g.scale(-1, 1); }
      g.translate(cx + p.x * sc, oy + p.y * sc);
      g.rotate(p.rot);
      // A weapon's art hangs from its grip (the top of the picture) along the weapon; held up, it turns over so the tip is above the hand.
      if (p.shield) g.drawImage(p.s.c, p.s.x, p.s.y, p.s.w, p.s.h, -w / 2, -h / 2, w, h);
      else { g.rotate(Math.PI); g.drawImage(p.s.c, p.s.x, p.s.y, p.s.w, p.s.h, -w / 2, 0, w, h); }
      g.restore();
    };
    if (!front) props.forEach(drawProp);
    for (const it of items) {
      const w = it.s.w * ART * sc, h = it.s.h * ART * sc, y = oy + it.l.bottom * sc - h;
      tmp.width = Math.max(1, Math.ceil(w)); tmp.height = Math.max(1, Math.ceil(h));
      const t = tmp.getContext("2d")!;
      t.globalCompositeOperation = "source-over"; t.clearRect(0, 0, tmp.width, tmp.height);
      t.drawImage(it.s.c, it.s.x, it.s.y, it.s.w, it.s.h, 0, 0, w, h);
      if (it.tint !== undefined) {
        const [r, gg, b] = hex(it.tint);
        t.globalCompositeOperation = "multiply"; t.fillStyle = `rgb(${r},${gg},${b})`; t.fillRect(0, 0, tmp.width, tmp.height);
        t.globalCompositeOperation = "destination-in"; t.drawImage(it.s.c, it.s.x, it.s.y, it.s.w, it.s.h, 0, 0, w, h);
      }
      g.save();
      if (flip) { g.translate(canvas.width, 0); g.scale(-1, 1); }
      g.drawImage(tmp, cx - w / 2, y);
      g.restore();
    }
    if (front) props.forEach(drawProp);
    return true;
  }
}
