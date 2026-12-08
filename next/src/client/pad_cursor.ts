// A mouse the right stick drives (scripts/game/pad_cursor.gd), so a pad player can point and click in menus. It appears when the right stick is pushed
// across a menu and hides at any other input (a real mouse, a key, a touch, a pad button other than A, the left stick). While shown, A is a click at the
// cursor, and pushing the stick against the top or bottom of the screen scrolls the window under it. The cursor moves by sending mouse events, so the
// menus' hover focus works as with a real mouse. A push that is mostly up or down, with the cursor not shown, scrolls the window of the focused control
// (scroll_support.gd's right stick, F2). View only: it reads input and never touches the sim.
import { firstPad } from "./pads";

/** Tilt below this does nothing. */
export const DEADZONE = 0.25;
/** Pixels per second at full tilt. */
export const SPEED = 900;
/** Pixels from the screen's top or bottom where a push scrolls instead. */
export const EDGE = 6;
/** Scroll pixels per second at full tilt against an edge, and with the stick alone. */
export const EDGE_SCROLL = 900;
export const STICK_SCROLL = 700;
/** A tilt this much more up/down than sideways is a scroll, not a pointer move. */
export const VERTICAL_RATIO = 2;

/** The cursor's state, shared with the menu's own pad handling (nav.ts): while it is shown, A is the cursor's click. */
export const padCursor = { shown: false, x: 0, y: 0 };

/** True when the push is a scroll of the focused window: nearly straight up or down and the cursor is not shown. */
export const isStickScroll = (tx: number, ty: number, shown: boolean): boolean => !shown && Math.abs(ty) >= DEADZONE && Math.abs(ty) >= VERTICAL_RATIO * Math.abs(tx);

/** The nearest ancestor of `el` (or itself) that scrolls vertically. */
export function scrollerOf(el: Element | null): HTMLElement | null {
  for (let e: Element | null = el; e && e !== document.documentElement; e = e.parentElement) {
    const s = getComputedStyle(e).overflowY;
    if ((s === "auto" || s === "scroll") && (e as HTMLElement).scrollHeight > (e as HTMLElement).clientHeight) return e as HTMLElement;
  }
  return null;
}

/** Mounts the cursor for the page; `menuOpen` says whether a menu window has the screen (it only works there). Returns its remover. */
export function mountPadCursor(menuOpen: () => boolean, parent: HTMLElement = document.body): () => void {
  const dot = document.createElement("div");
  dot.dataset.padCursor = "1";
  dot.style.cssText = "position:fixed;left:0;top:0;width:22px;height:22px;pointer-events:none;z-index:10000;display:none;transform-origin:0 0";
  dot.innerHTML = "<svg width=\"22\" height=\"24\" viewBox=\"0 0 22 24\"><polygon points=\"0,0 0,22 6.6,16.5 12,24 16.5,22 11.5,14.3 17.6,13.6\" fill=\"#ecdfc4\" stroke=\"#1a1418\" stroke-width=\"2\"/></svg>";
  parent.appendChild(dot);
  (window as any).__padCursor = padCursor; // for the checks that play with a stubbed pad (tools/hal)
  let raf = 0, last = 0, click = false, rest = 0, prevA = false;
  const hide = () => {
    if (click) { click = false; push("mouseup"); }
    padCursor.shown = false; dot.style.display = "none";
  };
  const push = (type: string) => {
    const el = document.elementFromPoint(padCursor.x, padCursor.y);
    if (!el) return;
    el.dispatchEvent(new MouseEvent(type, { bubbles: true, cancelable: true, clientX: padCursor.x, clientY: padCursor.y, button: 0, buttons: type === "mousedown" ? 1 : 0, view: window }));
    if (type === "mouseup") { (el.closest("[data-f]") as HTMLElement | null)?.focus({ preventScroll: true }); (el as HTMLElement).click?.(); }
  };
  // Any other input ends it (a real mouse, a key, a touch).
  for (const t of ["keydown", "touchstart"]) addEventListener(t, () => { if (padCursor.shown) hide(); }, true);
  addEventListener("mousemove", (e) => { if (padCursor.shown && e.isTrusted) hide(); }, true);
  addEventListener("pointerdown", (e) => { if (padCursor.shown && e.isTrusted) hide(); }, true);
  const frame = (now: number) => {
    raf = requestAnimationFrame(frame);
    const dt = Math.min(0.1, (now - (last || now)) / 1000); last = now;
    const pad = firstPad();
    if (!pad || !menuOpen()) { if (padCursor.shown) hide(); return; }
    const tx = pad.axes[2] ?? 0, ty = pad.axes[3] ?? 0, tilt = Math.hypot(tx, ty);
    if (padCursor.shown) {
      // Only the left stick or a button other than A ends it; the right stick is ours.
      if (Math.hypot(pad.axes[0] ?? 0, pad.axes[1] ?? 0) > 0.5 || pad.buttons.some((b, i) => b.pressed && i !== 0)) hide();
      else {
        const a = !!pad.buttons[0]?.pressed;
        if (a !== prevA) { prevA = a; click = a; push(a ? "mousedown" : "mouseup"); }
      }
    }
    if (tilt < DEADZONE) { rest = 0; return; }
    if (isStickScroll(tx, ty, padCursor.shown)) {
      const focused = document.activeElement, win = scrollerOf(focused && focused !== document.body ? focused : document.querySelector(".kf-menu .body"));
      rest += ty * STICK_SCROLL * dt; const px = Math.trunc(rest); rest -= px;
      if (win) win.scrollTop += px;
      return;
    }
    if (!padCursor.shown) {
      padCursor.shown = true; prevA = !!pad.buttons[0]?.pressed;
      padCursor.x = innerWidth / 2; padCursor.y = innerHeight / 2;
      dot.style.display = "block";
    }
    const nx = Math.max(0, Math.min(innerWidth - 1, padCursor.x + tx * SPEED * dt)), ny = Math.max(0, Math.min(innerHeight - 1, padCursor.y + ty * SPEED * dt));
    // Pushed against the top or bottom: the window under it scrolls.
    if ((ty < 0 && padCursor.y <= EDGE) || (ty > 0 && padCursor.y >= innerHeight - 1 - EDGE)) {
      rest += ty * EDGE_SCROLL * dt; const px = Math.trunc(rest); rest -= px;
      const win = scrollerOf(document.elementFromPoint(padCursor.x, padCursor.y));
      if (win) win.scrollTop += px;
    }
    if (nx !== padCursor.x || ny !== padCursor.y) {
      padCursor.x = nx; padCursor.y = ny;
      dot.style.transform = `translate(${nx}px,${ny}px)`;
      const el = document.elementFromPoint(nx, ny);
      el?.dispatchEvent(new MouseEvent("mousemove", { bubbles: true, clientX: nx, clientY: ny, view: window }));
      el?.dispatchEvent(new PointerEvent("pointermove", { bubbles: true, clientX: nx, clientY: ny, pointerType: "mouse" }));
    }
  };
  raf = requestAnimationFrame(frame);
  return () => { cancelAnimationFrame(raf); dot.remove(); };
}
