import { mountPadCursor } from "../client/pad_cursor";
import { h } from "./dom";
import { glyph } from "../client/legend";
import { Nav, Device } from "./nav";
import { pageAudio } from "../client/audio";
import { frameCount, NEW_NODE_FRAMES, within } from "../client/ui_sounds";
import "./m1.css";
import "./review_e.css";

/** The fighter's strip on a Kingdom menu's title row (menu_header.gd): name and level, XP bar, Health, Mana, gold. */
export interface HeaderInfo { name: string; level: number; xp: number; xpNeed: number; health: number; mana: number; gold: number }
/** The one menu stack of the page (the "?" buttons and the Stats button open their pages on it). */
export let activeStack: MenuStack | undefined;

export interface Hint { key: "A" | "B" | "LB" | "RB" | "Start" | "X" | "Y"; label: string }
export interface Screen {
  title: string;
  el: HTMLElement;
  hints?: Hint[];
  /** A page with choices not saved yet (the creator): a click on the dim backdrop does not go Back, only Back does. */
  keepOnOutsideClick?: boolean;
  /** Set by the stack: a screen whose `hints` change (a castle page) calls it to redraw the footer. */
  refreshHints?(): void;
  /** Return true if the screen handled Back itself (closed a sub-page); otherwise the screen is popped. */
  onBack?(): boolean | void;
  /** LB / RB / Q / E / Tab: switch tab. */
  onTab?(d: number): void;
  /** Called each time the screen comes back to the top (a page above it was closed): refresh what may have changed meanwhile. */
  onShow?(): void;
  /** CSS selector of the control that takes focus first. */
  focus?: string;
  wide?: boolean;
  /** The Glossary part (a topic id) the title row's "?" opens, "" for none. */
  help?: string;
  /** Show the fighter's strip (name, level, XP, Health, Mana, gold) on the title row: the Kingdom menus. */
  strip?: boolean;
  /** A card that must be answered with one of its own buttons (a run's result): Back, Start, the backdrop and the phone's Close do nothing. */
  modal?: boolean;
}

const KEYS: Record<string, string> = { A: "Enter", B: "Esc", LB: "Q", RB: "E", Start: "M", X: "J", Y: "K" };

/** The menu windows: a stack over the game canvas, a dimmed backdrop, one hint footer. */
export class MenuStack {
  readonly layer: HTMLElement;
  private stack: Screen[] = [];
  private nav: Nav;
  private hints: HTMLElement;
  private closeEl!: HTMLButtonElement;
  private title: HTMLElement;
  private body: HTMLElement;
  private win: HTMLElement;
  private crumbs: HTMLElement;
  private stripEl: HTMLElement;
  private helpEl: HTMLButtonElement;
  /** Set by `screensFor`: the live fighter's strip, and the page the Stats button opens. */
  headerInfo?: () => HeaderInfo | null;
  statsScreen?: () => Screen | null;
  onEmpty: () => void = () => {};
  /** Which control had focus (its index among the [data-f] ones and its key), so a screen that redraws itself keeps the focus where it was. */
  private lastIdx = -1;
  private lastKey = "";
  /** The control that opened each page below the top one (its index and key), so Back lands on it and not on the first stop. */
  private opened: { idx: number; key: string }[] = [];
  /** The frame the window's content was last built or redrawn (a focus right after it is not a step). */
  /** When each piece of the window was put in (the roots of what a page drew): a focus on a control that has just appeared is not a step. */
  private added = new WeakMap<Node, { f: number; at: number }>();
  private isFresh(el: Element): boolean {
    for (let n: Node | null = el; n && n !== this.layer; n = n.parentNode) {
      const a = this.added.get(n);
      if (a && within(NEW_NODE_FRAMES, frameCount() - a.f, performance.now() - a.at)) return true;
    }
    return false;
  }
  private stripKey = "";
  private builtFrame = 0;
  private builtAt = 0;

  constructor(parent: HTMLElement = document.body) {
    this.title = h("h1.title");
    this.crumbs = h("div.crumbs");
    this.body = h("div.body");
    this.hints = h("div.hints");
    this.stripEl = h("div.strip", { hidden: true });
    this.helpEl = h("button.help", { type: "button", "data-f": "help", "aria-label": "What this means", hidden: true, onclick: () => { const t = this.top?.help; if (t) void import("./screens/glossary").then((m) => this.push(m.helpScreen(t))); } }, "?") as HTMLButtonElement;
    // A Close button in every header (the old game's "Close (Esc / Menu)"): a mouse or a finger needs no Esc key. One level deep it closes, deeper it goes back a page.
    this.closeEl = h("button.closex", { type: "button", "data-f": "close", "aria-label": "Close", title: "Close (Esc)", onclick: () => this.back() }, "✕") as HTMLButtonElement;
    this.win = h("div.window", { role: "dialog" }, h("header", null, this.crumbs, h("div.titlerow", null, this.title, this.stripEl, this.helpEl, this.closeEl)), this.body, this.hints);
    this.layer = h("div.kf-menu", { hidden: true }, this.win);
    parent.append(this.layer);
    activeStack = this;
    mountPadCursor(() => !this.layer.hidden);
    this.nav = new Nav({
      back: () => this.back(),
      close: () => { if (!this.top?.modal) this.closeAll(); },
      tab: (d) => { if (this.top?.onTab) { pageAudio().play("ui_tab", undefined, 1.5); this.top.onTab(d); } },
      root: () => (this.layer.hidden ? null : this.win),
    });
    this.nav.onDevice = () => this.renderHints();
    this.layer.addEventListener("focusin", (e) => {
      const t = e.target as HTMLElement;
      const items = this.items();
      this.lastIdx = items.indexOf(t);
      this.lastKey = t.dataset?.k ?? t.dataset?.i ?? t.dataset?.s ?? t.dataset?.id ?? t.dataset?.c ?? "";
      // A step of the focus sounds (ui_move, rate limited), but not a focus a menu grabs in the frames right after it was built.
      // A finger's tap focuses what it presses: the press has its own sound. A page that redraws and puts the focus back in the same breath (a slider, a toggle, a "+") is only
      // known to have been rebuilt once the observer below has run, so the decision waits for it.
      if (this.nav.device === "touch") return;
      queueMicrotask(() => { if (!this.isFresh(t)) pageAudio().play("ui_move", undefined, 1, 1); });
    });
    // A press: ui_select at the end of its frame, so that a press that opens or closes a window makes the window's sound alone (a tab's press is the tab sound).
    this.layer.addEventListener("click", (e) => {
      const t = (e.target as HTMLElement | null)?.closest?.("button,[data-f]") as HTMLElement | null;
      // The footer's Back and Close have their own sound, and a slider's step has the slider's tick: one sound for one press.
      if (!t || !this.win.contains(t) || t.hasAttribute("disabled") || t.classList.contains("hint-btn") || t.hasAttribute("data-adjust")) return;
      const frame = frameCount(), at = performance.now(), tab = t.classList.contains("tab");
      setTimeout(() => pageAudio().select(frame, tab ? "ui_tab" : "ui_select", tab ? 1.5 : 1, at), 0);
    }, true);
    // A screen that redraws itself (a tab, a bought piece, a gift) removes the focused control: put the focus back on its twin.
    if (typeof MutationObserver !== "undefined") new MutationObserver((records) => { const f = frameCount(), at = performance.now(); for (const r of records) r.addedNodes.forEach((n) => this.added.set(n, { f, at })); this.builtFrame = f; this.builtAt = at; this.keepFocus(); if (this.top?.strip) this.drawStrip(); }).observe(this.body, { childList: true, subtree: true });
    this.layer.addEventListener("pointerdown", (e) => { if (e.target === this.layer && !this.top?.keepOnOutsideClick) this.back(); });
  }

  private items(): HTMLElement[] { return Array.from(this.body.querySelectorAll<HTMLElement>("[data-f]")).filter((e) => !e.hasAttribute("disabled")); }
  private keepFocus() {
    if (this.layer.hidden || this.lastIdx < 0 || this.nav.device === "touch") return;
    const a = document.activeElement;
    if (a && a !== document.body && this.win.contains(a)) return;
    const items = this.items();
    if (!items.length) return;
    const key = this.lastKey;
    const twin = key ? items.find((e) => (e.dataset.k ?? e.dataset.i ?? e.dataset.s ?? e.dataset.id ?? e.dataset.c) === key) : undefined;
    (twin ?? items[Math.min(this.lastIdx, items.length - 1)]).focus({ preventScroll: true });
  }

  get top(): Screen | undefined { return this.stack[this.stack.length - 1]; }
  get device(): Device { return this.nav.device; }

  push(s: Screen) { const first = !this.stack.length; if (!first && !this.layer.hidden) this.opened[this.stack.length - 1] = { idx: this.lastIdx, key: this.lastKey }; this.stack.push(s); this.show(); if (first) pageAudio().windowOpened(); }
  replace(s: Screen) { this.stack[this.stack.length - 1] = s; this.show(); }
  back() {
    const s = this.top;
    if (!s || s.modal) return;
    if (s.onBack?.()) { pageAudio().play("ui_back"); return; }
    this.stack.pop();
    const from = this.opened[this.stack.length - 1];
    this.opened.length = Math.max(0, this.stack.length - 1);
    if (this.stack.length) { pageAudio().play("ui_back"); this.show(); this.refocus(from); } else this.hide();
  }
  closeAll() { this.stack = []; this.opened = []; this.hide(); }
  /** Puts the focus back on the control that opened the page now on show. */
  private refocus(from?: { idx: number; key: string }) {
    if (!from || from.idx < 0) return;
    const items = this.items();
    const twin = from.key ? items.find((e) => (e.dataset.k ?? e.dataset.i ?? e.dataset.s ?? e.dataset.id ?? e.dataset.c) === from.key) : undefined;
    (twin ?? items[Math.min(from.idx, items.length - 1)])?.focus({ preventScroll: true });
  }
  private hide() { const was = !this.layer.hidden; this.layer.hidden = true; if (was) pageAudio().windowClosed(); this.onEmpty(); }

  private show() {
    const s = this.top!;
    this.layer.hidden = false;
    this.title.textContent = s.title;
    this.crumbs.replaceChildren(...this.stack.slice(0, -1).map((p) => h("span", null, p.title)));
    this.win.classList.toggle("wide", !!s.wide);
    this.helpEl.hidden = !s.help;
    this.drawStrip(s, true);
    s.refreshHints = () => { if (this.top === s) this.renderHints(); };
    s.onShow?.();
    this.builtFrame = frameCount(); this.builtAt = performance.now();
    this.body.replaceChildren(s.el);
    this.lastIdx = -1; this.lastKey = "";
    this.body.scrollTop = 0; // a new page starts at its top, wherever the last one was scrolled to
    this.renderHints();
    const f = (s.focus && s.el.querySelector<HTMLElement>(s.focus)) || s.el.querySelector<HTMLElement>("[data-f]");
    f?.focus({ preventScroll: true });
  }

  /** The fighter's strip on the title row, redrawn each time a page is shown. */
  private drawStrip(s: Screen = this.top!, fresh = false) {
    const info = s.strip ? this.headerInfo?.() : null;
    this.stripEl.hidden = !info;
    if (!info) { this.stripKey = ""; return; }
    // Drawn again only when a number changed: the page's own changes (a gift, a roll, a point) move the gold and the level, and the Stats button keeps its focus.
    const key = JSON.stringify(info);
    if (key === this.stripKey && !fresh) return;
    this.stripKey = key;
    const xp = info.xpNeed > 0 ? Math.min(1, info.xp / info.xpNeed) : 1;
    this.stripEl.replaceChildren(
      h("div.who", null, h("div.line", null, h("b", { class: "nm", title: info.name }, info.name), h("span.lv", null, `Lv ${info.level}`)),
        h("div.xp", { title: info.xpNeed > 0 ? `${info.xp} / ${info.xpNeed} XP` : "Highest level" }, h("i", { style: { width: `${Math.round(xp * 100)}%` } }))),
      h("span.vit", null, `Health ${info.health}`, info.mana > 0 ? `   Mana ${info.mana}` : ""),
      h("span.gold", null, `${info.gold.toLocaleString("en-US")} gold`),
      ...(this.statsScreen ? [h("button.btn.stats", { type: "button", "data-f": "stats", title: "Every number of the character", onclick: () => { const st = this.statsScreen?.(); if (st) this.push(st); } }, "Stats")] : []));
  }

  private renderHints() {
    const s = this.top;
    if (!s) return;
    const pad = this.nav.device === "pad";
    this.layer.dataset.dev = this.nav.device;
    const hs = s.hints ?? [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }];
    // The header's button: "✕" closes the first page, "‹" goes back from a deeper one; a modal card has its own buttons.
    this.closeEl.hidden = !!s.modal;
    this.closeEl.textContent = this.stack.length > 1 ? "‹" : "✕";
    this.closeEl.setAttribute("aria-label", this.stack.length > 1 ? "Back" : "Close");
    this.closeEl.title = this.stack.length > 1 ? "Back (Esc)" : "Close (Esc)";
    // A phone has no keys: the footer of key hints is not drawn there (the header's button closes), which gives the page the room.
    if (!pad && typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches) {
      this.hints.classList.add("touch"); this.hints.replaceChildren(); this.hints.hidden = true;
      return;
    }
    this.hints.classList.remove("touch");
    this.hints.hidden = false;
    this.hints.replaceChildren(
      // The Back hint is a button too: every menu can be worked with the mouse alone.
      ...hs.map((x) => h(x.key === "B" ? "button.hint.hint-go" : "span.hint", x.key === "B" ? { type: "button", onclick: () => this.back() } : null, h("kbd" + (pad ? ".pad" : ""), null, pad ? glyph(x.key) : KEYS[x.key] ?? x.key), x.label)),
    );
  }
}
