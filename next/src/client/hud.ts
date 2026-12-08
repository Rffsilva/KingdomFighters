// The in-combat HUD, drawn by Pixi on its own layer after the light overlay (never dimmed): vitals, Skill slots with cooldowns and
// mana dimming, dodge charges, the cast bar, the boss bar, party bars and the guidance line. Menus are DOM, not this.
import { TOUCH_LIVE_EVENT, isCoarse, safeInsets, touchLayout, touchLive } from "./touch_layout";
import { Container, Graphics, Sprite, Text, Texture, type TextStyleOptions } from "pixi.js";
import { BUFF_DOWN, BUFF_EFFECTS, BUFF_UP, buffTexture } from "./buff_icons";
import type { AssetStore } from "./assets";
import type { HudView, SlotView } from "./contract";
import { STYLE } from "./style";
import { IconCache, SKILL_FRAME } from "./recolor";

const label = (size: number, color: number = STYLE.bone, bold = false): TextStyleOptions => ({
  fontFamily: "Cinzel, Georgia, serif", fontSize: size, fill: color, fontWeight: bold ? "700" : "500",
  stroke: { color: STYLE.ink, width: 3, join: "round" },
});

class SlotWidget {
  readonly box = new Container();
  private back = new Graphics();
  private icon = new Sprite({ anchor: 0.5 });
  private cool = new Graphics();
  private key: Text;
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
    this.box.addChild(this.back, this.icon, this.cool, this.key, this.auto);
    this.back.roundRect(0, 0, size, size, 6).fill(STYLE.iconBack).stroke({ color: STYLE.graceDark, width: 2 });
  }
  /** The AUTO tag: this kind of attack is fired by the game (Combat options). */
  private auto: Text;
  update(s: SlotView, auto = false): void {
    const size = this.sizePx;
    this.auto.visible = auto;
    const skillTex = s.skill ? this.icons.skill(s.skill, true) : null;
    if (!s.icon && !skillTex) this.icon.visible = false;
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
    if (!s.affordable && s.cost > 0) this.cool.roundRect(0, 0, size, size, 6).fill({ color: STYLE.mana, alpha: 0.18 });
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
  private lvl = new Text({ text: "", style: label(16, STYLE.grace, true) });
  private hint = new Text({ text: "", style: label(18) });
  private castName = new Text({ text: "", style: label(14) });
  private bossName = new Text({ text: "", style: label(18, STYLE.bone, true) });
  private partyTexts: Text[] = [];
  private order = ["combo", "unique", "s1", "s2", "s3", "super", "dodge"] as const;
  private gold = new Text({ text: "", style: label(16, STYLE.grace) });

  private buffPool: Sprite[] = [];
  private icons: IconCache;
  constructor(private assets: AssetStore) {
    this.icons = new IconCache(assets);
    this.root.addChild(this.g, this.hp, this.mp, this.lvl, this.hint, this.castName, this.bossName, this.gold);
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
  update(v: HudView | null, w: number, h: number, ui = 1): void {
    this.root.visible = !!v;
    const combat = !v?.noCombat;
    if (touchLive.on !== !!v || touchLive.combat !== combat) { touchLive.on = !!v; touchLive.combat = combat; if (typeof window !== "undefined") window.dispatchEvent(new Event(TOUCH_LIVE_EVENT)); }
    if (!v) return;
    const g = this.g;
    g.clear();
    const pad = 16 * ui;
    // Vitals, bottom left.
    const coarse = isCoarse();
    const spots = coarse ? touchLayout(w, h, this.insets) : null;
    // On a phone the bar ends before the leftmost thumb button of the bottom row.
    let bw = 260 * ui;
    if (spots) {
      let left = w;
      for (const s of Object.values(spots)) if (s && s.y + s.size / 2 > h - 70) left = Math.min(left, s.x - s.size / 2);
      bw = Math.max(110, Math.min(bw, left - 2 * pad - 8));
    }
    const bh = 16 * ui;
    const bx = pad + this.insets.left, by = h - pad - this.insets.bottom - bh * 2 - 28 * ui;
    this.bar(g, bx, by, bw, bh, v.hp / Math.max(1, v.maxHp), STYLE.health, v.barrier ? v.barrier / Math.max(1, v.maxHp) : 0);
    this.bar(g, bx, by + bh + 6 * ui, bw * 0.8, bh * 0.7, v.mana / Math.max(1, v.maxMana), STYLE.mana, 0);
    this.hp.text = `${Math.ceil(v.hp)} / ${v.maxHp}`;
    this.hp.position.set(bx + 6 * ui, by - 1 * ui);
    this.hp.scale.set(ui);
    this.mp.text = `${Math.floor(v.mana)}`;
    this.mp.position.set(bx + 6 * ui, by + bh + 5 * ui);
    this.mp.scale.set(ui * 0.9);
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
    // XP strip under the vitals.
    g.rect(bx, by + bh * 1.9 + 10 * ui, bw, 4 * ui).fill({ color: STYLE.ink, alpha: 0.7 });
    g.rect(bx, by + bh * 1.9 + 10 * ui, bw * Math.max(0, Math.min(1, v.xp01 || 0)), 4 * ui).fill(STYLE.grace);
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
    const hideCombat = !!spots && !!v.noCombat;
    keys.forEach((k, i) => {
      const slot = this.slots[k];
      slot.box.visible = !hideCombat;
      if (hideCombat) return;
      const p = at(k, i);
      slot.box.position.set(p.x, p.y);
      slot.box.scale.set(p.size / 56);
      slot.update(v.slots[k === "combo" ? "combo" : k === "unique" ? "unique" : k === "s1" ? "s1" : k === "s2" ? "s2" : k === "s3" ? "s3" : k === "super" ? "super" : "dodge"], ((k === "combo" ? 1 : k === "unique" ? 2 : k === "super" ? 8 : k === "dodge" ? 0 : 4) & this.autoMask) !== 0);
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
    // Dodge charges: two pips on the dodge slot.
    const pd = at("dodge", 6);
    for (let i = 0; !hideCombat && i < 2; i++) g.circle(pd.x + pd.size * (0.3 + 0.4 * i), pd.y - 12 * ui, 4 * ui).fill(i < v.dodgeCharges ? STYLE.gracePale : STYLE.iconShelf);
    // Cast bar above the slots.
    if (v.cast >= 0) {
      const cw = Math.min(220 * ui, w - 40), cx = (w - cw) / 2, cy = spots ? h * 0.62 : sy - 40 * ui;
      this.bar(g, cx, cy, cw, 10 * ui, v.cast, STYLE.grace, 0);
      this.castName.visible = true;
      this.castName.text = v.castName ?? "";
      this.castName.position.set(w / 2, cy - 2 * ui);
      this.castName.scale.set(ui);
    } else this.castName.visible = false;
    // Boss bar, top center.
    if (v.boss) {
      const bw2 = Math.min(560 * ui, w - (spots ? 200 : 40)), x = (w - bw2) / 2, y = 44 * ui;
      this.bar(g, x, y, bw2, 14 * ui, v.boss.hp / Math.max(1, v.boss.maxHp), STYLE.health, 0);
      g.rect(x, y + 16 * ui, bw2, 4 * ui).fill({ color: STYLE.ink, alpha: 0.7 });
      g.rect(x, y + 16 * ui, bw2 * Math.max(0, Math.min(1, v.boss.poise || 0)), 4 * ui).fill(v.boss.poise > 0.85 ? STYLE.gracePale : STYLE.staggered);
      this.bossName.visible = true;
      this.bossName.text = v.boss.name;
      this.bossName.position.set(w / 2, y - 2 * ui);
      this.bossName.scale.set(ui);
    } else this.bossName.visible = false;
    // Guidance line.
    this.hint.visible = !!v.hint;
    if (v.hint) { this.hint.text = v.hint; this.hint.style.wordWrap = true; this.hint.style.wordWrapWidth = Math.max(160, Math.min(w - 120, 720)) / ui; this.hint.style.align = "center"; this.hint.anchor.set(0.5, spots ? 0 : 1); this.hint.position.set(w / 2, spots ? (v.boss ? 74 : 56) * ui : sy - (v.cast >= 0 ? 74 : 44) * ui); this.hint.scale.set(ui); }
    // Party, left.
    const party = v.party ?? [];
    while (this.partyTexts.length < party.length) { const t = new Text({ text: "", style: label(12) }); this.partyTexts.push(t); this.root.addChild(t); }
    this.partyTexts.forEach((t, i) => {
      t.visible = i < party.length;
      if (i >= party.length) return;
      const p = party[i], y = 90 * ui + i * 34 * ui;
      t.text = p.name;
      t.position.set(pad, y - 14 * ui);
      t.scale.set(ui);
      this.bar(g, pad, y, 130 * ui, 8 * ui, p.hp / Math.max(1, p.maxHp), STYLE.health, 0);
    });
    this.gold.visible = v.gold !== undefined;
    // The coins sit at the end of the level line over the vitals: the top right holds the menu button and the minimaps.
    if (v.gold !== undefined) { this.gold.text = `${v.gold} gold`; this.gold.anchor.set(1, 0); this.gold.position.set(bx + bw, by - 26 * ui); this.gold.scale.set(ui); }
  }

  private bar(g: Graphics, x: number, y: number, w: number, h: number, frac: number, color: number, barrier: number): void {
    g.roundRect(x - 2, y - 2, w + 4, h + 4, 4).fill({ color: STYLE.ink, alpha: 0.85 });
    g.roundRect(x, y, Math.max(0, w * Math.max(0, Math.min(1, frac))), h, 3).fill(color);
    if (barrier > 0) g.roundRect(x, y, w * Math.min(1, barrier), h * 0.35, 2).fill({ color: STYLE.barrier, alpha: 0.9 });
    g.roundRect(x - 2, y - 2, w + 4, h + 4, 4).stroke({ color: STYLE.graceDark, width: 1.5, alpha: 0.9 });
  }
}
