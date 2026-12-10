// The in-combat HUD, drawn by Pixi on its own layer after the light overlay (never dimmed): vitals, Skill slots with cooldowns and
// mana dimming, Stamina, the cast bar, the boss bar, party bars and the guidance line. Menus are DOM, not this.
import { readTouchPrefs } from "./touch_prefs";
import { TOUCH_LIVE_EVENT, isCoarse, safeInsets, touchLayout, touchLive } from "./touch_layout";
import { Container, Graphics, Sprite, Text, Texture, type TextStyleOptions } from "pixi.js";
import { BUFF_DOWN, BUFF_EFFECTS, BUFF_UP, buffTexture } from "./buff_icons";
import type { AssetStore } from "./assets";
import type { AuraView, BossBarView, HudView, SlotView } from "./contract";
import { auraColors, lighten } from "./marks";
import { bossPortrait, statusGlyph, menuIcon } from "./icons";
import { STYLE } from "./style";
import { IconCache, SKILL_FRAME } from "./recolor";

/** Running text over the world is plain sans (the old game's rule: Cinzel is for titles, names and the combo count only). */
export const BODY_FONT = '"Noto Sans", "Segoe UI", system-ui, -apple-system, sans-serif';
const label = (size: number, color: number = STYLE.bone, bold = false): TextStyleOptions => ({
  fontFamily: BODY_FONT, fontSize: size, fill: color, fontWeight: bold ? "700" : "500",
  stroke: { color: STYLE.ink, width: 3, join: "round" },
});

interface GodTheme { frame: number; pip: number; end: string }
/** Each god's bar: frame color, pip color and the shape at both ends (arena_view.gd GOD_BAR_THEMES). */
const GOD_THEMES: Record<string, GodTheme> = {
  aurelion: { frame: 0xfad15c, pip: 0xfff299, end: "horn" },
  morwen: { frame: 0xb38cf2, pip: 0xe0ccff, end: "thorn" },
  gorthak: { frame: 0xcc2e24, pip: 0xff8059, end: "fang" },
  ulgrim: { frame: 0x9e9a8f, pip: 0xd9e6b3, end: "block" },
  zul_vahar: { frame: 0xf2661f, pip: 0xffcc4d, end: "flame" },
  skrabba: { frame: 0x9e6629, pip: 0xb3d959, end: "spike" },
};

class SlotWidget {
  readonly box = new Container();
  private back = new Graphics();
  private icon = new Sprite({ anchor: 0.5 });
  private cool = new Graphics();
  private key: Text;
  /** The word on a slot that has no picture (the Dodge: the old game's button is the word too, there is no Dodge icon file). */
  private word: Text;
  private sizePx: number;
  private frameKind = 0;
  constructor(size: number, private assets: AssetStore, private icons: IconCache) {
    this.sizePx = size;
    this.key = new Text({ text: "", style: label(Math.round(size * 0.28), STYLE.gracePale, true) });
    this.key.anchor.set(0.5, 1);
    this.key.position.set(size / 2, size + 2);
    this.icon.position.set(size / 2, size / 2);
    this.auto = new Text({ text: "AUTO", style: label(Math.round(size * 0.2), STYLE.gracePale, true) });
    this.auto.anchor.set(0.5, 0); this.auto.position.set(size / 2, 2); this.auto.visible = false;
    this.word = new Text({ text: "", style: label(Math.round(size * 0.24), STYLE.gracePale, true) });
    this.word.anchor.set(0.5); this.word.position.set(size / 2, size / 2); this.word.visible = false;
    this.box.addChild(this.back, this.icon, this.word, this.cool, this.key, this.auto);
    this.back.roundRect(0, 0, size, size, 6).fill(STYLE.iconBack).stroke({ color: STYLE.graceDark, width: 2 });
  }
  /** The AUTO tag: this kind of attack is fired by the game (Combat options). */
  private auto: Text;
  update(s: SlotView, auto = false, mana = Infinity): void {
    const size = this.sizePx;
    this.auto.visible = auto;
    const skillTex = s.skill ? this.icons.skill(s.skill, true) : null;
    const wordOnly = s.icon === "dodge" && !skillTex;
    this.word.visible = wordOnly; this.word.text = wordOnly ? "Dodge" : ""; this.word.alpha = s.affordable ? 1 : 0.4;
    if ((!s.icon && !skillTex) || wordOnly) this.icon.visible = false;
    else {
      this.icon.texture = skillTex ?? this.assets.tex(s.icon);
      this.icon.visible = true;
      const t = this.icon.texture;
      if (t.width > 1) this.icon.scale.set((size * 0.82) / Math.max(t.width, t.height));
    }
    this.icon.alpha = s.affordable ? 1 : 0.4;
    this.key.text = s.key;
    this.box.alpha = !s.key && !s.icon && !skillTex ? 0.3 : 1; // an empty slot (no Skill learned) reads as empty
    this.key.scale.set(s.key.length > 3 ? 0.72 : 1); // "Square", "Triangle" fit the slot
    this.cool.clear();
    if (s.cooldown > 0) this.cool.roundRect(0, 0, size, size * s.cooldown, 6).fill({ color: 0x000000, alpha: 0.6 });
    if (!s.affordable && s.cost > mana) this.cool.roundRect(0, 0, size, size, 6).fill({ color: STYLE.mana, alpha: 0.18 });
    this.back.tint = s.cooldown > 0 ? 0x999999 : 0xffffff;
    // A Super's frame is paler, a big Super's red.
    const kind = s.skill?.kind ?? 0;
    if (kind !== this.frameKind) {
      this.frameKind = kind;
      this.back.clear().roundRect(0, 0, size, size, 6).fill(STYLE.iconBack).stroke({ color: SKILL_FRAME[kind], width: kind ? 3 : 2 });
    }
  }
}

export class Hud {
  readonly root = new Container();
  private g = new Graphics();
  private slots: Record<string, SlotWidget> = {};
  private hp = new Text({ text: "", style: label(14) });
  private mp = new Text({ text: "", style: label(12) });
  private sp = new Text({ text: "", style: label(12) });
  private lvl = new Text({ text: "", style: label(16, STYLE.grace, true) });
  private hint = new Text({ text: "", style: label(18) });
  private castName = new Text({ text: "", style: label(14) });
  private bossName = new Text({ text: "", style: label(18, STYLE.bone, true) });
  private partyTexts: Text[] = [];
  private order = ["combo", "unique", "s1", "s2", "s3", "super", "dodge"] as const;
  private gold = new Text({ text: "", style: label(16, STYLE.grace) });

  private buffPool: Sprite[] = [];
  private pics: Sprite[] = [];
  private picN = 0;
  private extra: Text[] = [];
  private extraN = 0;
  private comboText = new Text({ text: "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 40, fill: STYLE.grace, fontWeight: "700", stroke: { color: STYLE.ink, width: 5, join: "round" } } });
  private comboOther = new Text({ text: "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 40, fill: STYLE.grace, fontWeight: "700", stroke: { color: STYLE.ink, width: 5, join: "round" } } });
  private icons: IconCache;
  constructor(private assets: AssetStore) {
    this.icons = new IconCache(assets);
    this.root.addChild(this.g, this.hp, this.mp, this.sp, this.lvl, this.hint, this.castName, this.bossName, this.gold, this.comboText, this.comboOther);
    this.comboOther.anchor.set(0, 0); this.comboText.anchor.set(1, 0);
    this.hint.anchor.set(0.5, 1);
    this.castName.anchor.set(0.5, 1);
    this.bossName.anchor.set(0.5, 1);
    for (const k of this.order) {
      const w = new SlotWidget(56, assets, this.icons);
      this.slots[k] = w;
      this.root.addChild(w.box);
    }
  }

  /** Lay out and draw for a screen of w x h CSS px. `ui` scales everything (touch screens get larger). */
  /** Attack kinds the game fires itself (AutoFlags bits: Combo 1, Unique 2, Specials 4, Supers 8); their slots show AUTO. */
  autoMask = 0;
  private insets = safeInsets();
  update(v: HudView | null, w: number, h: number, ui = 1, bodies: { x: number; y: number; w: number; h: number }[] = []): void {
    this.root.visible = !!v;
    const combat = !v?.noCombat;
    if (touchLive.on !== !!v || touchLive.combat !== combat) { touchLive.on = !!v; touchLive.combat = combat; if (typeof window !== "undefined") window.dispatchEvent(new Event(TOUCH_LIVE_EVENT)); }
    if (!v) return;
    const g = this.g;
    g.clear();
    this.picN = 0; this.extraN = 0;
    const pad = 16 * ui;
    // Vitals, bottom left.
    const coarse = isCoarse();
    const prefs = readTouchPrefs();
    const spots = coarse ? touchLayout(w, h, this.insets, prefs.leftHanded) : null;
    // On a phone the bar ends before the leftmost thumb button of the bottom row (the left-handed layout puts the bar at the right, past the buttons).
    let bw = 260 * ui;
    let bxAt = pad + this.insets.left;
    if (spots) {
      let left = w, right = 0;
      for (const s of Object.values(spots)) if (s && s.y + s.size / 2 > h - 70) { left = Math.min(left, s.x - s.size / 2); right = Math.max(right, s.x + s.size / 2); }
      if (prefs.leftHanded) { bw = Math.max(110, Math.min(bw, w - right - 2 * pad - 8)); bxAt = w - pad - this.insets.right - bw; }
      else bw = Math.max(110, Math.min(bw, left - 2 * pad - 8));
    }
    const bh = 16 * ui;
    const bx = bxAt, by = h - pad - this.insets.bottom - bh * 2.2 - 31 * ui; // Health, Mana, Stamina and the XP strip with its words stack above the bottom pad
    // Nothing can be fought in the courtyard: no Health, Mana or Skill slots there (the old courtyard showed a name and a level only).
    const calm = !!v.noCombat;
    this.hp.visible = this.mp.visible = this.sp.visible = !calm;
    if (!calm) {
    this.bar(g, bx, by, bw, bh, v.hp / Math.max(1, v.maxHp), STYLE.health, v.barrier ? v.barrier / Math.max(1, v.maxHp) : 0);
    // Armor: an iron rim around the Health bar (a defense cue). "Show every gauge" draws the empty slot of a Barrier too.
    if (v.armored) g.roundRect(bx - 3, by - 3, bw + 6, bh + 6, 5).stroke({ color: STYLE.iron, width: 2 });
    if (prefs.allGauges && !v.barrier) g.roundRect(bx, by, bw, bh * 0.35, 2).stroke({ color: STYLE.barrier, width: 1, alpha: 0.6 });
    if (v.stagger) { // delayed damage: the end of the Health bar that it will still take
      const hp01 = Math.max(0, Math.min(1, v.hp / Math.max(1, v.maxHp))), sw = Math.min(hp01, v.stagger) * bw;
      g.roundRect(bx + hp01 * bw - sw, by, sw, bh, 3).fill(STYLE.staggered);
    }
    this.bar(g, bx, by + bh + 6 * ui, bw * 0.8, bh * 0.7, v.mana / Math.max(1, v.maxMana), STYLE.mana, 0);
    // Stamina: the green bar under Mana (the dodge, the Unique and Block take it, time refills it).
    this.bar(g, bx, by + bh + 6 * ui + bh * 0.7 + 3 * ui, bw * 0.8, bh * 0.5, v.stamina / Math.max(1, v.maxStamina), STYLE.stamina, 0);
    if (v.poise || prefs.allGauges) { // the poise bar: a thin band under Health while it holds anything (always with "Show every gauge")
      const poise = v.poise ?? 0;
      g.rect(bx, by + bh + 1.5 * ui, bw, 3 * ui).fill({ color: STYLE.ink, alpha: 0.8 });
      g.rect(bx, by + bh + 1.5 * ui, bw * poise, 3 * ui).fill(poise > 0.85 ? STYLE.gracePale : STYLE.grace);
    }
    if (prefs.allGauges || v.stagger) { // the Delayed damage slot: the hourglass and the Health it will still take
      const pending = Math.round((v.stagger ?? 0) * v.maxHp);
      this.pic(menuIcon("hourglass"), bx + bw - 46 * ui, by - 12 * ui, 14 * ui, lighten(STYLE.staggered, 0.5));
      this.words(String(pending), bx + bw - 36 * ui, by - 4 * ui, 13 * ui, lighten(STYLE.staggered, 0.5), 0);
    }
    }
    this.hp.text = `${Math.ceil(v.hp)} / ${v.maxHp}`;
    this.hp.position.set(bx + 6 * ui, by - 1 * ui);
    this.hp.scale.set(ui);
    this.mp.text = `${Math.floor(v.mana)}`;
    this.mp.position.set(bx + 6 * ui, by + bh + 5 * ui);
    this.mp.scale.set(ui * 0.9);
    this.sp.text = `${Math.floor(v.stamina)}`;
    this.sp.position.set(bx + 6 * ui, by + bh + 6 * ui + bh * 0.7 + 1 * ui);
    this.sp.scale.set(ui * 0.7);
    this.lvl.text = `Lv ${v.level}`;
    this.lvl.position.set(bx, by - 26 * ui);
    this.lvl.scale.set(ui);
    // Buff effects above the level: an icon each, its tier's arrows beside it.
    let used = 0;
    const take = (): Sprite => {
      let sp = this.buffPool[used];
      if (!sp) { sp = new Sprite({ texture: Texture.EMPTY, anchor: { x: 0.5, y: 0.5 } }); this.buffPool.push(sp); this.root.addChild(sp); }
      used++; sp.visible = true; sp.rotation = 0;
      return sp;
    };
    (v.buffs ?? []).forEach((b, i) => {
      const e = BUFF_EFFECTS[b.effect];
      if (!e) return;
      const size = 24 * ui, ax = bx + i * 44 * ui, ay = by - 26 * ui - 32 * ui;
      g.rect(ax - 2 * ui, ay - 2 * ui, size + 4 * ui, size + 4 * ui).fill({ color: STYLE.ink, alpha: 0.8 });
      const ic = take();
      ic.texture = buffTexture(e.icon); ic.tint = e.color;
      ic.width = ic.height = size; ic.position.set(ax + size / 2, ay + size / 2);
      const up = b.tier > 0;
      for (let k = 0; k < Math.abs(b.tier); k++) {
        const ar = take(), as = 11 * ui;
        ar.texture = buffTexture("arrow"); ar.tint = up ? BUFF_UP : BUFF_DOWN;
        ar.width = ar.height = as;
        ar.rotation = up ? 0 : Math.PI;
        ar.position.set(ax + size + 1 * ui + as / 2, (up ? ay + size - (k + 1) * as * 0.8 : ay + k * as * 0.8) + as / 2);
      }
    });
    for (let i = used; i < this.buffPool.length; i++) this.buffPool[i].visible = false;
    // The buff's name and seconds left, then the status chip above it.
    let ty = by - 26 * ui - 36 * ui;
    if (v.buff) {
      ty -= 4 * ui;
      this.words(`${v.buff.name.toUpperCase()}  ${(v.buff.ticks / 60).toFixed(1)} s`, bx, ty, 16 * ui, lighten(auraColors(v.buff.type)[0], 0.3));
      ty -= 22 * ui;
    }
    if (v.status) this.statusChip(g, v.status, bx, ty - 22 * ui, ui);
    // XP strip under the vitals, with its words (xp_bar.gd): the XP toward the next level, "Level up! Visit the Trainer" while a level waits, a gain pop-up,
    // and at the right the Kingdom's level, the best Depth and the dish the member is fed with.
    const yx = by + bh * 2.2 + 12 * ui; // under the Stamina bar (which ends at 2.2 bars + 9 px), not over it
    g.rect(bx, yx, bw, 4 * ui).fill({ color: STYLE.ink, alpha: 0.7 });
    g.rect(bx, yx, bw * Math.max(0, Math.min(1, v.xp01 || 0)), 4 * ui).fill(STYLE.grace);
    if (v.xpInfo) this.xpWords(v, bx, yx, bw, ui);
    // Skill slots, bottom center, with the Super gauge above. On a phone each icon sits in its thumb button (touch_layout.ts).
    const size = 56 * ui;
    const gap = 8 * ui;
    const keys = this.order;
    const total = keys.length * size + (keys.length - 1) * gap;
    const sx = Math.max(bx + bw + 24 * ui, (w - total) / 2);
    const sy = spots ? by - 60 * ui : h - pad - size - 14 * ui;
    const ACT: Record<string, string> = { combo: "normal", unique: "unique", s1: "special_1", s2: "special_2", s3: "special_3", super: "super", dodge: "dodge" };
    const at = (k: string, i: number): { x: number; y: number; size: number } => {
      const sp = spots?.[ACT[k] as "normal"];
      return sp ? { x: sp.x - sp.size / 2, y: sp.y - sp.size / 2, size: sp.size } : { x: sx + i * (size + gap), y: sy, size };
    };
    // Nothing can be cast in the courtyard: on a phone the Combo, Skill and Dodge buttons go away (Use, the stick and Menu stay).
    const hideCombat = !!v.noCombat;
    keys.forEach((k, i) => {
      const slot = this.slots[k];
      slot.box.visible = !hideCombat;
      if (hideCombat) return;
      const p = at(k, i);
      slot.box.position.set(p.x, p.y);
      slot.box.scale.set(p.size / 56);
      slot.update(v.slots[k === "combo" ? "combo" : k === "unique" ? "unique" : k === "s1" ? "s1" : k === "s2" ? "s2" : k === "s3" ? "s3" : k === "super" ? "super" : "dodge"], ((k === "combo" ? 1 : k === "unique" ? 2 : k === "super" ? 8 : k === "dodge" ? 0 : 4) & this.autoMask) !== 0, v.mana);
      if (spots) slot.box.alpha *= prefs.opacity; // the touch opacity setting fades the buttons' icons with the buttons
    });
    // Super bars: 1 to 3 segments over the Super slot.
    const ps = at("super", 5);
    const segW = ps.size / Math.max(1, v.superBars);
    const superX = ps.x;
    const sy2 = ps.y;
    for (let i = 0; !hideCombat && i < v.superBars; i++) {
      const fill = Math.max(0, Math.min(1, v.superGauge * v.superBars - i));
      g.rect(superX + i * segW + 1, sy2 - 16 * ui, segW - 2, 5 * ui).fill({ color: STYLE.ink, alpha: 0.8 });
      g.rect(superX + i * segW + 1, sy2 - 16 * ui, (segW - 2) * fill, 5 * ui).fill(fill >= 1 ? STYLE.gracePale : STYLE.grace);
    }
    // The number of full Super bars, and a line where a part-bar capacity ends (3.5 bars).
    if (!hideCombat && v.superStock !== undefined) {
      this.words(String(v.superStock), ps.x + ps.size + 6 * ui, ps.y - 8 * ui, 16 * ui, v.superStock > 0 ? STYLE.grace : lighten(STYLE.bone, 0), 0, true);
      if (v.superCapFrac) { const lx = superX + (v.superBars - 1) * segW + 1 + (segW - 2) * v.superCapFrac; g.moveTo(lx, sy2 - 19 * ui).lineTo(lx, sy2 - 8 * ui).stroke({ color: STYLE.bone, width: 2 }); }
    }
    // Cast bar above the slots.
    if (v.cast >= 0) {
      const cw = Math.min(220 * ui, w - 40), cx = (w - cw) / 2, cy = spots ? h * 0.62 : sy - 40 * ui;
      this.bar(g, cx, cy, cw, 10 * ui, v.cast, STYLE.grace, 0);
      this.castName.visible = true;
      this.castName.text = v.castName ?? "";
      this.castName.position.set(w / 2, cy - 2 * ui);
      this.castName.scale.set(ui);
    } else this.castName.visible = false;
    // Boss bars, top center, stacked: the first, then the others that are awake.
    const bosses = v.boss ? [v.boss, ...(v.moreBosses ?? [])] : [];
    if (bosses.length) {
      bosses.forEach((b, row) => this.bossBar(g, b, row, w, ui, !!spots));
    }
    this.bossName.visible = false;
    // Guidance line.
    this.hint.visible = !!v.hint;
    if (v.hint) { this.hint.text = v.hint; this.hint.style.wordWrap = true; this.hint.style.wordWrapWidth = Math.max(160, Math.min(w - 120, 720)) / ui; this.hint.style.align = "center"; this.hint.anchor.set(0.5, spots ? 0 : 1); this.hint.position.set(w / 2, spots ? (v.boss ? 74 + 62 * (v.moreBosses?.length ?? 0) : 70) * ui : sy - (v.cast >= 0 ? 74 : 44) * ui); this.hint.scale.set(ui);
      // A dark strip behind the line, so it reads on grass and stone alike.
      const hb = this.hint.getBounds(); g.roundRect(hb.x - 12 * ui, hb.y - 5 * ui, hb.width + 24 * ui, hb.height + 10 * ui, 6 * ui).fill({ color: STYLE.ink, alpha: 0.72 }); }
    // Party, left: role icon, name, Health; a fallen member's bar is grey with the rise ring filling.
    const party = v.party ?? [];
    while (this.partyTexts.length < party.length) { const t = new Text({ text: "", style: label(12) }); this.partyTexts.push(t); this.root.addChild(t); }
    this.partyTexts.forEach((t, i) => {
      t.visible = i < party.length;
      if (i >= party.length) return;
      const p = party[i], y = 90 * ui + i * 34 * ui + (v.boss ? 62 * ui * (1 + (v.moreBosses?.length ?? 0)) - 40 * ui + (spots ? 24 * ui : 0) : 0);
      t.text = p.down ? `${p.name}  (down)` : p.name;
      t.alpha = p.down ? 0.6 : 1;
      t.position.set(pad + 18 * ui, y - 14 * ui);
      t.scale.set(ui);
      this.pic(menuIcon(["role_damage", "role_tank", "role_healer"][p.role ?? 0]), pad + 7 * ui, y - 6 * ui, 15 * ui, 0xffffff, p.down ? 0.5 : 1);
      this.bar(g, pad, y, 130 * ui, 8 * ui, p.hp / Math.max(1, p.maxHp), p.down ? STYLE.staggered : STYLE.health, 0);
      if (p.down && p.rise !== undefined) g.rect(pad, y + 10 * ui, 130 * ui * p.rise, 3 * ui).fill(STYLE.bone);
    });
    for (let k = this.picN; k < this.pics.length; k++) this.pics[k].visible = false;
    for (let k = this.extraN; k < this.extra.length; k++) this.extra[k].visible = false;
    // Hit counters: the player's on the right, the freshest on another fighter on the left.
    const hits = (t: Text, c: { hits: number; age: number } | undefined, x: number) => {
      t.visible = !!c;
      if (!c) return;
      t.text = `${c.hits} HITS`; t.alpha = 1 - c.age; t.scale.set(ui * 0.8); t.position.set(x, h * 0.3);
    };
    hits(this.comboText, v.combo, w - pad - this.insets.right);
    hits(this.comboOther, v.comboOther, pad + this.insets.left);
    this.gold.visible = v.gold !== undefined;
    // The coins sit at the end of the level line over the vitals: the top right holds the menu button and the minimaps.
    if (v.gold !== undefined) { this.gold.text = `${Number(v.gold).toLocaleString("en-US")} gold`; this.gold.anchor.set(1, 0); this.gold.position.set(bx + bw, by - 26 * ui); this.gold.scale.set(ui); }
    // The HUD fades while a fighter stands behind the bars or the buttons (arena_view.gd `_update_hud_fade`, HUD_FADE_ALPHA 0.25, speed 0.2).
    const covers = [{ x: bx - 8, y: by - 70 * ui, w: bw + 16, h: h - (by - 70 * ui) }];
    if (!hideCombat) { let x0 = w, y0 = h, x1 = 0; keys.forEach((k, i) => { const p = at(k, i); x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y - 18 * ui); x1 = Math.max(x1, p.x + p.size); }); covers.push({ x: x0, y: y0, w: x1 - x0, h: h - y0 }); }
    const hit = bodies.some((b) => covers.some((c) => b.x < c.x + c.w && b.x + b.w > c.x && b.y < c.y + c.h && b.y + b.h > c.y));
    this.fade += Math.max(-0.2, Math.min(0.2, (hit ? 0.25 : 1) - this.fade));
    this.root.alpha = this.fade;
  }

  private fade = 1;
  /** The XP bar's line under the strip and the "+N XP" that pops up over the vitals when XP comes in. */
  private gainXp = 0; private gainAt = 0; private lastXp = -1; private lastLevel = -1;
  private xpWords(v: HudView, bx: number, yx: number, bw: number, ui: number): void {
    const x = v.xpInfo!, now = performance.now();
    if (this.lastLevel === v.level && x.xp > this.lastXp) { this.gainXp += x.xp - this.lastXp; this.gainAt = now; }
    this.lastXp = x.xp; this.lastLevel = v.level;
    const size = 13 * ui, y = yx + 6 * ui + size;
    let line = x.need > 0 ? `${x.xp} / ${x.need} XP` : "Highest level";
    if (x.waiting > 0) line += "   Level up! Visit the Trainer";
    this.words(line, bx, y, size, x.waiting > 0 ? STYLE.gracePale : STYLE.bone, 0);
    let rx = bx + bw;
    if (x.kingdom && x.kingdom > 0) { this.words(String(x.kingdom), rx, y, size, STYLE.grace, 1); this.pic(menuIcon("kingdom"), rx - 28 * ui - String(x.kingdom).length * 7 * ui, y - 6 * ui, 18 * ui, STYLE.grace); rx -= 38 * ui + String(x.kingdom).length * 7 * ui; }
    if (x.deep && x.deep > 0) { const n = String(x.deep).length * 8 * ui; this.words(String(x.deep), rx, y, size, STYLE.grace, 1); this.pic(menuIcon("hourglass"), rx - n - 12 * ui, y - 6 * ui, 16 * ui, STYLE.grace); rx -= n + 36 * ui; }
    if (x.fed) this.words(`Fed: ${x.fed}`, rx, y, size, STYLE.bone, 1);
    const age = now - this.gainAt;
    if (this.gainXp > 0 && age < 2500) this.words(`+${this.gainXp} XP`, bx + bw * 0.55, yx - 40 * ui, 15 * ui, lighten(STYLE.gracePale, 0), 0, true);
    else if (age >= 2500) this.gainXp = 0;
  }

  /** A picture for this frame (pooled): an icon at its center, `size` px, tinted. */
  private pic(name: string, x: number, y: number, size: number, tint = 0xffffff, alpha = 1): void {
    const tex = this.assets.tex(name);
    if (tex === Texture.EMPTY) return;
    let sp = this.pics[this.picN];
    if (!sp) { sp = new Sprite({ anchor: 0.5 }); this.pics.push(sp); this.root.addChild(sp); }
    this.picN++;
    sp.visible = true; sp.texture = tex; sp.tint = tint; sp.alpha = alpha; sp.position.set(x, y);
    sp.scale.set(size / Math.max(tex.width, tex.height));
  }

  /** A line of text for this frame (pooled). */
  private words(s: string, x: number, y: number, size: number, color: number, anchorX = 0, bold = false): void {
    let t = this.extra[this.extraN];
    if (!t) { t = new Text({ text: "", style: label(14) }); this.extra.push(t); this.root.addChild(t); }
    this.extraN++;
    t.visible = true; t.text = s; t.anchor.set(anchorX, 1); t.position.set(x, y);
    t.style.fontSize = size; t.style.fill = color; t.style.fontWeight = bold ? "700" : "500";
  }

  /** The status chip: the status's glyph in its colors, its name and the seconds left (arena_view.gd `_draw_status_chip`). */
  private statusChip(g: Graphics, a: AuraView, x: number, y: number, ui: number): void {
    const [, core] = auraColors(a.type), box = 26 * ui;
    g.rect(x - 2, y - 2, box + 4, box + 4).fill({ color: STYLE.ink, alpha: 0.8 });
    this.pic(statusGlyph(a.id), x + box / 2, y + box / 2, box, auraColors(a.type)[0]);
    this.words(`${a.name.toUpperCase()}  ${(a.ticks / 60).toFixed(1)} s`, x + box + 8 * ui, y + 19 * ui, 16 * ui, lighten(core, 0.3));
  }

  /** One boss bar at row `row`: name, frame, Health with notches where the next phases start, Ward, Molt scales, a god's trim. */
  private bossBar(g: Graphics, b: BossBarView, row: number, w: number, ui: number, compact: boolean): void {
    const bw = Math.min(560 * ui, w - (compact ? 200 : 40)), x = (w - bw) / 2, y = (44 + (compact ? 24 : 0) + 62 * row) * ui, bh = 18 * ui; // on a phone the quest note holds the top left: the bar sits under it
    const share = Math.max(0, Math.min(1, b.hp / Math.max(1, b.maxHp)));
    const theme = b.god ? GOD_THEMES[b.god.id] ?? GOD_THEMES.aurelion : null;
    this.words(b.name, w / 2, y - 6 * ui, 22 * ui, STYLE.grace, 0.5, true);
    g.rect(x - 3, y - 3, bw + 6, bh + 6).fill(STYLE.ink);
    g.rect(x - 2, y - 2, bw + 4, bh + 4).stroke({ color: STYLE.graceDark, width: 1 });
    g.rect(x, y, bw, bh).fill({ color: STYLE.voidColor, alpha: 0.9 });
    if (b.unit) this.pic(bossPortrait(b.unit), x - 30 * ui, y + bh / 2, 40 * ui);
    if (theme) this.godTrim(g, theme, b, x, y, bw, bh, ui);
    g.rect(x, y, bw * share, bh).fill(STYLE.health);
    g.rect(x, y, bw * share, 5 * ui).fill(lighten(STYLE.health, 0.25));
    for (const pct of b.phases ?? []) {
      const nx = x + (bw * pct) / 100;
      g.moveTo(nx, y - 2).lineTo(nx, y + bh + 2).stroke({ color: STYLE.bone, alpha: 0.8, width: 2 });
    }
    if (b.ward) {
      g.rect(x, y + bh - 6 * ui, bw * Math.min(1, b.ward.value / Math.max(1, b.ward.max)), 8 * ui).fill(STYLE.barrier);
      this.words(`Ward ${b.ward.value}`, x + bw - 150 * ui, y + bh + 20 * ui, 14 * ui, lighten(STYLE.barrier, 0.5), 0);
    }
    this.words(`${Math.ceil(b.hp)} / ${b.maxHp}`, x + 6 * ui, y + 15 * ui, 14 * ui, STYLE.bone);
    g.rect(x, y + bh + 2 * ui, bw, 4 * ui).fill({ color: STYLE.ink, alpha: 0.7 });
    g.rect(x, y + bh + 2 * ui, bw * b.poise, 4 * ui).fill(b.poise > 0.85 ? STYLE.gracePale : STYLE.staggered);
    if (b.molt) this.moltBar(g, b.molt, w / 2, y + bh + 14 * ui, ui);
  }

  /** The molt bar: one scale for each crack the boss can take; a cracked one glows and is split, the next fills with hits. */
  private moltBar(g: Graphics, m: NonNullable<BossBarView["molt"]>, cx: number, y: number, ui: number): void {
    const sw = 34 * ui, sh = 12 * ui, gap = 6 * ui, total = m.max * (sw + gap) - gap, x0 = cx - total / 2;
    for (let k = 0; k < m.max; k++) {
      const rx = x0 + k * (sw + gap), mx = rx + sw / 2, my = y + sh / 2;
      const diamond = [rx, my, mx, y, rx + sw, my, mx, y + sh];
      g.poly(diamond).fill({ color: STYLE.ink, alpha: 0.85 });
      if (k < m.cracks) {
        g.poly(diamond).fill(lighten(STYLE.moltColors[1], 0.15));
        g.moveTo(mx - 5, y).lineTo(mx + 1, my).lineTo(mx - 3, y + sh).stroke({ color: STYLE.ink, width: 2 });
      } else if (k === m.cracks && m.count > 0) {
        const hx = (sw / 2) * (m.count / Math.max(1, m.hits)), hy = (sh / 2) * (m.count / Math.max(1, m.hits));
        g.poly([mx - hx, my, mx, my - hy, mx + hx, my, mx, my + hy]).fill(STYLE.moltColors[0]);
      }
      g.poly(diamond).stroke({ color: STYLE.bone, alpha: 0.8, width: 1.5 });
    }
    this.words(m.faster <= 0 ? "Scales" : `Scales cracked: ${m.faster}% faster`, x0 + total + 4 * ui + 4, y + 11 * ui, 13 * ui, STYLE.bone);
  }

  /** What sets a god's bar apart: a double frame in the god's color, a shape at both ends, a line over the name and a pip per phase. */
  private godTrim(g: Graphics, th: GodTheme, b: BossBarView, x: number, y: number, bw: number, bh: number, ui: number): void {
    const gold = th.frame;
    g.rect(x - 5, y - 5, bw + 10, bh + 10).stroke({ color: gold, alpha: 0.9, width: 2 });
    g.rect(x - 9, y - 9, bw + 18, bh + 18).stroke({ color: gold, alpha: 0.35, width: 1 });
    const mid = y + bh / 2;
    for (const side of [-1, 1]) {
      const ex = side < 0 ? x - 5 - 4 : x + bw + 5 + 4;
      const P = (dx: number, dy: number): [number, number] => [ex + side * dx, mid + dy];
      let pts: [number, number][];
      switch (th.end) {
        case "thorn": pts = [P(0, -14), P(8, -6), P(22, -2), P(8, 2), P(20, 12), P(0, 14)]; break;
        case "fang": pts = [P(0, -14), P(14, -10), P(6, 0), P(14, 10), P(0, 14)]; break;
        case "block": pts = [P(0, -14), P(16, -14), P(16, 14), P(0, 14)]; break;
        case "flame": pts = [P(0, 14), P(2, -2), P(10, -8), P(8, -20), P(-4, -6), P(-6, 4)]; break;
        case "spike": pts = [P(0, -12), P(10, -16), P(24, 0), P(10, 16), P(0, 12)]; break;
        default: pts = [P(0, -12), P(18, 0), P(0, 12), P(-4, 0)];
      }
      g.poly(pts.flat()).fill(gold);
      g.poly(pts.flat()).stroke({ color: STYLE.ink, width: 1.5 });
    }
    const mx = x + bw / 2;
    g.moveTo(mx - 90, y - 6).lineTo(mx + 90, y - 6).stroke({ color: gold, alpha: 0.7, width: 2 });
    if (b.god && b.god.phases > 0) {
      const n = b.god.phases;
      g.rect(mx - n * 11 - 4, y + bh + 22 * ui, n * 22 + 8, 22).fill({ color: STYLE.ink, alpha: 0.75 });
      for (let k = 0; k < n; k++) {
        const cx = mx + (k - (n - 1) / 2) * 22, cy = y + bh + 33 * ui;
        g.circle(cx, cy, 6).fill({ color: STYLE.ink, alpha: 0.8 });
        g.circle(cx, cy, 4.5).fill(k < b.god.phase ? th.pip : { color: gold, alpha: 0.25 });
      }
    }
  }

  private bar(g: Graphics, x: number, y: number, w: number, h: number, frac: number, color: number, barrier: number): void {
    g.roundRect(x - 2, y - 2, w + 4, h + 4, 4).fill({ color: STYLE.ink, alpha: 0.85 });
    g.roundRect(x, y, Math.max(0, w * Math.max(0, Math.min(1, frac))), h, 3).fill(color);
    if (barrier > 0) g.roundRect(x, y, w * Math.min(1, barrier), h * 0.35, 2).fill({ color: STYLE.barrier, alpha: 0.9 });
    g.roundRect(x - 2, y - 2, w + 4, h + 4, 4).stroke({ color: STYLE.graceDark, width: 1.5, alpha: 0.9 });
  }
}
