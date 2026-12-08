// Phones are played sideways (scripts/game/orientation_guard.gd): held upright the view shrinks to a strip nobody can read. On a touch screen whose
// window is taller than wide a card covers the game, asking to turn the phone, and takes no input until it is turned (held buttons are let go).
import type { Input } from "./input";

/** How much taller than wide the window must be before the card shows, so a nearly square window (a tablet split screen) is left alone. */
export const PORTRAIT_RATIO = 1.15;
export const wantsCover = (w: number, h: number, touch: boolean): boolean => touch && h > w * PORTRAIT_RATIO;

/** Mounts the card (hidden until the window is portrait); returns its remover. Called with the page's touch controls, so only a touch screen has it. */
export function mountOrientationGuard(input: Input, parent: HTMLElement = document.body): () => void {
  const cover = document.createElement("div");
  cover.dataset.orientationCard = "1";
  cover.style.cssText = "position:fixed;inset:0;z-index:9999;display:none;flex-direction:column;align-items:center;justify-content:center;gap:28px;background:#0a070c;color:#e8b84a;font:700 30px Cinzel,Georgia,serif;text-align:center;touch-action:none;user-select:none;-webkit-user-select:none";
  const phone = document.createElement("div");
  phone.style.cssText = "width:68px;height:120px;border:5px solid #e8b84a;border-radius:12px;position:relative;animation:kf-turn 1.6s ease-in-out infinite";
  phone.innerHTML = "<div style=\"position:absolute;left:50%;bottom:8px;width:24px;height:5px;margin-left:-12px;background:#e8b84a\"></div>";
  const label = document.createElement("div");
  label.textContent = "Turn your phone sideways";
  const style = document.createElement("style");
  style.textContent = "@keyframes kf-turn{0%,15%{transform:rotate(0)}70%,100%{transform:rotate(-90deg)}}";
  cover.append(style, phone, label);
  parent.appendChild(cover);
  let was = false;
  const check = () => {
    const on = wantsCover(innerWidth, innerHeight, true);
    cover.style.display = on ? "flex" : "none";
    input.covered = on;
    if (on && !was) input.releaseAll();
    was = on;
  };
  const block = (e: Event) => { e.preventDefault(); e.stopPropagation(); };
  for (const t of ["pointerdown", "touchstart", "contextmenu"]) cover.addEventListener(t, block);
  addEventListener("resize", check); addEventListener("orientationchange", check);
  check();
  return () => { input.covered = false; removeEventListener("resize", check); removeEventListener("orientationchange", check); cover.remove(); };
}
