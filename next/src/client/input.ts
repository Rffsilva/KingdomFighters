// Input: keyboard, gamepad and touch, all first-class, all producing the same ClientInput. Defaults are the repo's
// (scripts/game/input_bindings.gd): WASD moves, J Combo, K Unique, Space Dodge, Q / E / F Specials, I Super, P or Enter Interact,
// R orders, N map; pad Xbox layout: A Interact, B Dodge, X Combo, Y Unique, LB / RB / LT Specials, RT Super, left stick moves.
// Rebinding is stored in localStorage and applies to the keyboard (the pad has the one preset, as in the game).
import { TOUCH_PREFS_EVENT, buzz, readTouchPrefs } from "./touch_prefs";
import { mountOrientationGuard } from "./orientation";
import { connectedPads } from "./pads";
import { ACTIONS, type Action, type ClientInput } from "./contract";
import { DEFAULT_KEYS, keyLabel, mergeKeys, rebindKeys } from "./keymap";
import { PAD_NAME, glyph, notePad } from "./legend";
import { TOUCH_LIVE_EVENT, isCoarse, safeInsets, touchLayout, touchLive } from "./touch_layout";

export type Device = "keyboard" | "gamepad" | "touch";

export { DEFAULT_KEYS };
const MOVE_KEYS = { up: ["KeyW"], down: ["KeyS"], left: ["KeyA"], right: ["KeyD"] };

/** Xbox pad (standard mapping) button index per action. */
const PAD: Partial<Record<Action, number>> = { interact: 0, dodge: 1, normal: 2, unique: 3, special_1: 4, special_2: 5, special_3: 6, super: 7, map: 8, menu: 9, order: 11 };
const STICK_DEADZONE = 0.3;

/** Whether a key press lands in a text box (typing), not in the game. */
export function typesText(t: EventTarget | null): boolean {
  const el = t as HTMLElement | null;
  if (!el || typeof el.tagName !== "string") return false;
  const tag = el.tagName.toLowerCase();
  if (tag === "textarea" || el.isContentEditable) return true;
  if (tag !== "input") return false;
  const type = String((el as HTMLInputElement).type ?? "text").toLowerCase();
  return !["button", "checkbox", "radio", "range", "submit", "reset", "image", "file", "color"].includes(type);
}

const blank = (): Record<Action, boolean> => Object.fromEntries(ACTIONS.map((a) => [a, false])) as Record<Action, boolean>;

export class Input {
  /** A phone starts as touch, so no key letters show on the skill bar. */
  device: Device = isCoarse() ? "touch" : "keyboard";
  private keys = new Set<string>();
  private bindings: Record<Action, string[]> = structuredClone(DEFAULT_KEYS);
  private held = blank();
  private edge = blank();
  private touchHeld = blank();
  private touchMove: [number, number] = [0, 0];
  /** Set while input is off (a menu): what is held when it comes back on must be let go of and pressed again, not fire at once. */
  private swallow = false;
  private stick: [number, number] = [0, 0];
  private listening: ((code: string) => void) | null = null;
  /** Menus may eat input while open. */
  enabled = true;

  private off: (() => void)[] = [];

  constructor(target: Window = window) {
    const on = <K extends keyof WindowEventMap>(type: K, fn: (e: WindowEventMap[K]) => void) => { target.addEventListener(type, fn as any); this.off.push(() => target.removeEventListener(type, fn as any)); };
    on("keydown", (e) => {
      if (this.listening) { e.preventDefault(); this.listening(e.code); this.listening = null; return; }
      if (e.repeat) return;
      // Typing in a text box is not play: the keys stay the box's (a name, an email, a code).
      if (typesText(e.target)) return;
      // A key pressed with Cmd (the Mac's shortcuts) never sends its keyup: it would stay held, so it is not taken.
      if (e.metaKey) return;
      this.keys.add(e.code);
      this.device = "keyboard";
      // A tap shorter than one frame (a slow frame, a quick finger) is down and up again before the next poll reads the
      // held keys: the press is noted here, so it is never lost.
      if (this.enabled) for (const a of ACTIONS) if (this.bindings[a].includes(e.code)) this.edge[a] = true;
      if (this.enabled && (Object.values(this.bindings).some((c) => c.includes(e.code)) || Object.values(MOVE_KEYS).some((c) => c.includes(e.code)))) e.preventDefault();
    });
    on("keyup", (e) => this.keys.delete(e.code));
    // Focus lost (alt-tab, a dialog, a hidden tab): a key released out there never sends its keyup, so nothing stays held.
    on("blur", () => this.releaseAll());
    if (typeof document !== "undefined") {
      const hide = () => { if (document.hidden) this.releaseAll(); };
      document.addEventListener("visibilitychange", hide);
      this.off.push(() => document.removeEventListener("visibilitychange", hide));
    }
  }

  /** Takes the listeners away (a view that ends, like an Online run): an Input left alive keeps eating the keys of whatever comes next. */
  /** The "Turn your phone sideways" card is showing (orientation.ts): a solo run waits under it (an Online run has its own loop). */
  covered = false;
  dispose(): void { for (const f of this.off) f(); this.off = []; this.releaseAll(); }

  /** Forgets every held key and touch button (the stick too). */
  releaseAll(): void {
    this.keys.clear();
    this.touchHeld = blank();
    this.touchMove = [0, 0];
    this.edge = blank();
  }

  /** The keys now bound, per action (the Keys page lists them; the settings save the ones that differ). */
  get keymap(): Record<Action, string[]> { return this.bindings; }
  /** The saved overrides over the defaults (the settings call this on load and on every change). */
  setBindings(saved: unknown): void { this.bindings = mergeKeys(saved); }
  /** Binds a key; a key another action had is swapped over to it. Returns the action swapped, or "". */
  rebind(action: Action, code: string): Action | "" {
    const r = rebindKeys(this.bindings, action, code);
    this.bindings = r.keys;
    return r.swapped;
  }
  /** Waits for the next key, then resolves with its code (used by the controls page). */
  captureKey(): Promise<string> {
    return new Promise((res) => (this.listening = res));
  }
  cancelCapture(): void { const l = this.listening; this.listening = null; l?.(""); }
  resetBindings(): void { this.bindings = structuredClone(DEFAULT_KEYS); }

  /** A press made by a button on the page (a menu button the mouse or a finger taps): read as that action's key at the next poll. */
  press(a: Action): void { if (this.enabled) this.edge[a] = true; }

  /** Touch controls call these. */
  setTouchMove(x: number, y: number): void { this.touchMove = [x, y]; if (x || y) this.device = "touch"; }
  setTouchButton(a: Action, down: boolean): void { if (down && !this.touchHeld[a]) this.edge[a] = true; this.touchHeld[a] = down; if (down) this.device = "touch"; }

  /** Reads everything once per frame. Call before stepping the sim; edges are cleared by the read. */
  poll(): ClientInput {
    const held = blank();
    let mx = 0, my = 0;
    if (!this.enabled) { this.swallow = true; this.edge = blank(); }
    if (this.enabled) {
      const k = (codes: string[]) => codes.some((c) => this.keys.has(c));
      if (k(MOVE_KEYS.left)) mx -= 1;
      if (k(MOVE_KEYS.right)) mx += 1;
      if (k(MOVE_KEYS.up)) my -= 1;
      if (k(MOVE_KEYS.down)) my += 1;
      for (const a of ACTIONS) held[a] = k(this.bindings[a]) || this.touchHeld[a];
      // Gamepads: the first connected pad with any input wins the device label.
      const pads = connectedPads();
      for (const p of pads) {
        let any = false;
        const sx = p.axes[0] ?? 0, sy = p.axes[1] ?? 0;
        let px = 0, py = 0;
        if (Math.hypot(sx, sy) > STICK_DEADZONE) { px = sx; py = sy; any = true; }
        if (p.buttons[14]?.pressed) { px -= 1; any = true; }
        if (p.buttons[15]?.pressed) { px += 1; any = true; }
        if (p.buttons[12]?.pressed) { py -= 1; any = true; }
        if (p.buttons[13]?.pressed) { py += 1; any = true; }
        mx += px; my += py;
        for (const a of ACTIONS) {
          const b = PAD[a];
          if (b === undefined) continue;
          const btn = p.buttons[b];
          // Triggers are analog: a low threshold so they answer as fast as a button.
          const on = !!btn && (btn.pressed || btn.value > 0.2);
          if (on) { held[a] = true; any = true; }
        }
        if (any) { this.device = "gamepad"; notePad(p.id); }
      }
      mx += this.touchMove[0];
      my += this.touchMove[1];
    }
    const len = Math.hypot(mx, my);
    if (len > 1) { mx /= len; my /= len; }
    this.stick = [mx, my];
    const pressed = blank();
    if (this.swallow && this.enabled) { this.swallow = false; this.held = held; this.edge = blank(); }
    for (const a of ACTIONS) {
      pressed[a] = (held[a] && !this.held[a]) || this.edge[a];
      this.edge[a] = false;
    }
    this.held = held;
    return { moveX: mx, moveY: my, held, pressed };
  }

  /** The legend for an action on the device in use, for the HUD ("Q", "LB", a touch label). */
  legend(a: Action | "move"): string {
    if (a === "move") return this.device === "gamepad" ? "the left stick" : this.device === "touch" ? "" : "WASD";
    if (this.device === "gamepad") return PAD_NAME[a] ? glyph(PAD_NAME[a]) : "";
    if (this.device === "touch") return "";
    return keyLabel(this.bindings[a][0] ?? "");
  }
}

/** A hint written with the word "interact" ("Press interact: Armory") names the real button: "Press P", "Press A" on a pad, "Tap Use" on a phone. */
export function sayButtons(text: string, device: Device, interactLegend: string): string {
  if (!text) return text;
  const press = device === "touch" ? "Tap Use" : `Press ${interactLegend || "Interact"}`;
  return text.replace(/\b([Pp])ress [Ii]nteract\b/g, (_m, p: string) => (p === "p" ? press[0].toLowerCase() + press.slice(1) : press));
}

/**
 * On-screen touch controls: a floating left stick and the action buttons at the right thumb, as DOM so they never cost a Pixi
 * frame. Shown only on touch devices (or with ?touch=1). Thumb sizes are large; the layout follows the safe areas.
 */
export function mountTouchControls(input: Input, parent: HTMLElement = document.body): () => void {
  const touchy = matchMedia("(pointer: coarse)").matches || new URLSearchParams(location.search).has("touch");
  if (!touchy) return () => {};
  const root = document.createElement("div");
  root.style.cssText = "position:fixed;inset:0;pointer-events:none;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;z-index:5;font:600 14px Cinzel,Georgia,serif";
  const pad = document.createElement("div");
  pad.style.cssText = "position:absolute;bottom:0;width:45%;height:60%;pointer-events:auto;touch-action:none";
  const knobBase = document.createElement("div");
  knobBase.style.cssText = "position:absolute;width:120px;height:120px;border-radius:50%;border:2px solid #e8b84a88;background:#1a141855;display:none";
  const knob = document.createElement("div");
  knob.style.cssText = "position:absolute;left:35px;top:35px;width:50px;height:50px;border-radius:50%;background:#e8b84acc";
  knobBase.appendChild(knob);
  pad.appendChild(knobBase);
  let id = -1, cx = 0, cy = 0;
  pad.addEventListener("pointerdown", (e) => {
    if (id !== -1) return; // the stick already has its finger
    id = e.pointerId; pad.setPointerCapture(id);
    const r = pad.getBoundingClientRect(); cx = e.clientX; cy = e.clientY;
    knobBase.style.display = "block"; knobBase.style.left = `${cx - r.left - 60}px`; knobBase.style.top = `${cy - r.top - 60}px`;
  });
  pad.addEventListener("pointermove", (e) => {
    if (e.pointerId !== id) return;
    let dx = (e.clientX - cx) / 55, dy = (e.clientY - cy) / 55;
    const l = Math.hypot(dx, dy);
    if (l > 1) { dx /= l; dy /= l; }
    knob.style.transform = `translate(${dx * 45}px,${dy * 45}px)`;
    input.setTouchMove(Math.abs(dx) < 0.15 ? 0 : dx, Math.abs(dy) < 0.15 ? 0 : dy);
  });
  const end = (e: PointerEvent) => { if (e.pointerId !== id) return; id = -1; knobBase.style.display = "none"; knob.style.transform = ""; input.setTouchMove(0, 0); };
  pad.addEventListener("pointerup", end);
  pad.addEventListener("pointercancel", end);
  // A finger the page lost without a pointerup (the capture was taken away, the page lost focus): the stick must be free for the next touch.
  pad.addEventListener("lostpointercapture", end);
  const dropStick = () => { id = -1; knobBase.style.display = "none"; knob.style.transform = ""; };
  // The app sent to the background (a phone has no blur then) or the page left: the finger's pointerup may never come, so the stick must be free.
  // Input already lets go of the held buttons then; the fingers counted on each button are forgotten too (a lifted finger's pointerup may never arrive).
  const dropFingers = () => { for (const [a, f] of fingers_of) { f.clear(); const b = buttons.get(a); if (b) b.style.background = names[a] ? "#1a141888" : "transparent"; } };
  const dropHidden = () => { if (document.hidden) { dropStick(); dropFingers(); input.setTouchMove(0, 0); } };
  const dropAll = () => { dropStick(); dropFingers(); };
  addEventListener("blur", dropAll);
  document.addEventListener("visibilitychange", dropHidden);
  addEventListener("pagehide", dropAll);
  root.addEventListener("contextmenu", (e) => e.preventDefault());
  document.documentElement.style.overscrollBehavior = "none";
  root.appendChild(pad);
  // Buttons: Combo big in the corner, the rest on two arcs around it (touch_layout.ts). They are only hit zones: the HUD draws the
  // skill icons and cooldowns in them. They show once the scene's HUD is live, not over a loading screen.
  const names: Partial<Record<Action, string>> = { interact: "Use" };
  const buttons = new Map<Action, HTMLDivElement>();
  const fingers_of = new Map<Action, Set<number>>();
  for (const a of Object.keys(touchLayout(800, 400)) as Action[]) {
    const btn = document.createElement("div");
    btn.style.cssText = "position:absolute;border-radius:16%;border:2px solid transparent;background:transparent;color:#ecdfc4;display:flex;align-items:center;justify-content:center;pointer-events:auto;touch-action:none";
    // A button the HUD draws no icon in (Use) has its own plate; set after cssText, which would wipe it.
    if (names[a]) { btn.textContent = names[a]!; btn.style.borderColor = "#e8b84a99"; btn.style.background = "#1a141888"; }
    // Every finger on the button: a second finger landing on a held button (a thumb that rolls, two thumbs) must not let it go when the first lifts.
    const fingers = new Set<number>();
    fingers_of.set(a, fingers);
    btn.addEventListener("pointerdown", (e) => { e.preventDefault(); btn.setPointerCapture(e.pointerId); fingers.add(e.pointerId); input.setTouchButton(a, true); buzz(); btn.style.background = "#e8b84a44"; });
    const up = (e: PointerEvent) => {
      fingers.delete(e.pointerId);
      if (fingers.size) return;
      input.setTouchButton(a, false); btn.style.background = names[a] ? "#1a141888" : "transparent";
    };
    btn.addEventListener("pointerup", up);
    btn.addEventListener("pointercancel", up);
    btn.addEventListener("lostpointercapture", up);
    buttons.set(a, btn);
    root.appendChild(btn);
  }
  const layout = () => {
    // The preferences (client/touch_prefs.ts): the left-handed layout puts the stick on the right, the opacity fades the whole layer.
    const prefs = readTouchPrefs();
    pad.style.left = prefs.leftHanded ? "auto" : "0"; pad.style.right = prefs.leftHanded ? "0" : "auto";
    root.style.opacity = String(prefs.opacity);
    const spots = touchLayout(innerWidth, innerHeight, safeInsets(), prefs.leftHanded);
    for (const [a, btn] of buttons) {
      const s = spots[a]!;
      btn.style.left = `${s.x - s.size / 2}px`; btn.style.top = `${s.y - s.size / 2}px`;
      btn.style.width = btn.style.height = `${s.size}px`;
    }
  };
  const live = () => {
    root.style.display = touchLive.on ? "block" : "none";
    // Where nothing can be fought only Use stays; a held combat button is let go.
    for (const [a, btn] of buttons) {
      const show = touchLive.combat || a === "interact";
      btn.style.display = show ? "flex" : "none";
      if (!show) { fingers_of.get(a)?.clear(); input.setTouchButton(a, false); }
    }
    // Hidden with a finger down: no pointerup will come, so the stick and the buttons are let go here.
    if (!touchLive.on) { id = -1; knobBase.style.display = "none"; knob.style.transform = ""; input.setTouchMove(0, 0); for (const a of buttons.keys()) { fingers_of.get(a)?.clear(); input.setTouchButton(a, false); } }
  };
  layout(); live();
  addEventListener("resize", layout);
  addEventListener("orientationchange", layout);
  addEventListener(TOUCH_LIVE_EVENT, live);
  addEventListener(TOUCH_PREFS_EVENT, layout);
  parent.appendChild(root);
  const dropGuard = mountOrientationGuard(input, parent);
  // For a page that ends its own view (an Online run): takes the controls and their listeners away.
  return () => {
    removeEventListener("blur", dropAll); document.removeEventListener("visibilitychange", dropHidden); removeEventListener("pagehide", dropAll);
    removeEventListener("resize", layout); removeEventListener("orientationchange", layout); removeEventListener(TOUCH_LIVE_EVENT, live); removeEventListener(TOUCH_PREFS_EVENT, layout);
    dropGuard(); input.releaseAll(); root.remove();
  };
}
