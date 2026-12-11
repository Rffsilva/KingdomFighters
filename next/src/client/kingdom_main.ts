// Entry of kingdom.html: the Kingdom's courtyard and dungeons in the new client, saved in the browser.
//   kingdom.html                                 the courtyard (walk to the Gatekeeper's hall in the south-east: the Descent)
//   kingdom.html?class=wizard&level=12&fresh=1   a new character of a class at a level (fresh=1 forgets the saved one)
//   kingdom.html?at=armory                       the courtyard, starting at a spot's id
//   kingdom.html?theme=0&floor=1&seed=7          straight into a dungeon floor (theme index 0 to 5); ?deep=1 a Depth of the Deep
import { KingdomMode } from "../modes/kingdom_mode";
import { CourtyardRoom } from "../modes/courtyard_room";
import { loadSave, newSheet, writeSave } from "./local_save";
import { AccountChest } from "../sim/account_chest";
import { dataExists, intParam, loadFighter } from "../modes/registry";
import { Shell } from "./shell";
import { Minimap } from "./minimap";
import { proceduralTextures, yardTextures } from "./courtyard_view";
import { Texture } from "pixi.js";
import * as G from "../gd/runtime";
import type { ClientInput } from "./contract";

const q = new URLSearchParams(location.search);
const status = document.getElementById("status")!;
const num = (k: string, min?: number, max?: number): number | undefined => intParam(q, k, min, max);

async function main() {
  const shell = new Shell({ renderer: (q.get("renderer") as "webgl" | "webgpu") ?? "webgl", viewHeight: Number(q.get("view") ?? 640) });
  status.textContent = "Loading the game data...";
  await shell.boot();
  status.textContent = "";
  // A new character: ?class=, else the launcher's pick (kf.fighter), else a Barbarian.
  // A family's first character starts in its first fight (the Crypt's first floor) and meets the courtyard after it; ?first=0 and
  // every page that names a place, a class or a level (tools, tests) keep the courtyard.
  let firstFight = false;
  if (q.get("fresh") === "1" || !loadSave()) {
    firstFight = q.get("first") !== "0" && !["class", "level", "at", "theme", "deep"].some((k) => q.has(k));
    const f = loadFighter();
    writeSave({ sheet: newSheet([q.get("class"), f?.classId].find((c) => c && dataExists(`res://data/archetypes/${c}.tres`)) ?? "barbarian", num("level", 1, 30) ?? 1, f?.name || "Hero"), chest: new AccountChest() });
  }
  for (const [name, c] of Object.entries({ ...proceduralTextures(G.res("res://data/kingdom/courtyard.tres")), ...yardTextures(G.res("res://data/kingdom/courtyard.tres")) })) shell.renderer.assets.register(name, Texture.from(c));
  const cast = JSON.parse(await (await fetch("bundle/npc_cast.json")).text());
  const mode = new KingdomMode(shell, cast, { theme: num("theme", 0), floor: num("floor", 1), deep: num("deep", 0), seed: num("seed", 0), at: q.get("at") ?? undefined, firstFight });
  // The shared castle's signs are drawn in code as the Kingdom changes: the mode names them, the page makes the textures.
  mode.signRegister = { has: (n) => shell.renderer.assets.has(n), add: (n, c) => shell.renderer.assets.register(n, Texture.from(c)) };
  // Signed in to an Online Kingdom: the courtyard is its room (friends walk in it, the Gatekeeper takes the party down). Silently solo otherwise.
  const room = CourtyardRoom.fromBrowser(() => mode.save);
  if (room) {
    room.register = mode.signRegister;
    room.say = (t) => mode.toasts.push(t);
    // A run of the room draws its own picture and controls: the courtyard's notes, map, guide and touch layer (everything fixed on the page) are put out of sight under it.
    let covered: [HTMLElement, string][] = [];
    room.onRun = (on) => {
      const cv = shell.renderer.app.canvas;
      cv.style.visibility = on ? "hidden" : ""; shell.input.enabled = !on;
      for (const [el, v] of covered) el.style.visibility = v;
      covered = [];
      if (on) for (const el of Array.from(document.body.children) as HTMLElement[]) if (el !== cv && getComputedStyle(el).position === "fixed") { covered.push([el, el.style.visibility]); el.style.visibility = "hidden"; }
    };
    mode.room = room;
    (window as any).__room = room;
    void room.start();
  }
  // The Shell hands a Mode its SimInput only; interaction needs the buttons, so the page keeps the newest ClientInput for the Mode.
  const poll = shell.input.poll.bind(shell.input);
  shell.input.poll = (): ClientInput => { const i = poll(); mode.lastInput = i; return i; };
  // Closing a menu hands the keys back.
  const prev = shell.menu.onEmpty;
  shell.menu.onEmpty = () => { shell.input.enabled = true; prev(); mode.onResume(); };
  const note = document.createElement("div");
  Object.assign(note.style, { position: "fixed", left: "14px", top: "12px", maxWidth: "46vw", pointerEvents: "none", zIndex: "5", font: '600 16px "Noto Sans","Segoe UI",system-ui,sans-serif', color: "#f6e3a8", background: "rgba(18,15,22,.72)", padding: "6px 10px", borderRadius: "6px", display: "none" });
  document.body.appendChild(note);
  setInterval(() => { const [a, b] = mode.tracker(); const low = innerHeight < 500; /* on a phone held sideways the coach line sits just under the note: the note is packed tighter and leaves it room */ note.style.top = low ? "6px" : "12px"; note.style.padding = low ? "3px 8px" : "6px 10px"; note.style.display = a ? "block" : "none"; note.textContent = a ? a : ""; if (a) { const sub = document.createElement("div"); Object.assign(sub.style, { font: "400 14px 'Noto Sans','Segoe UI',system-ui,sans-serif", color: "#ecdfc4", marginTop: "2px" }); sub.textContent = b; note.appendChild(sub); } }, 2000);
  const toast = document.createElement("div");
  Object.assign(toast.style, { position: "fixed", left: "50%", top: "112px", transform: "translateX(-50%)", pointerEvents: "none", zIndex: "6", padding: "10px 18px", background: "rgba(20,14,18,0.96)", border: "1px solid #e8b84a", borderRadius: "8px", font: '600 17px "Noto Sans","Segoe UI",system-ui,sans-serif', color: "#f6e3a8", display: "none" });
  document.body.appendChild(toast);
  let toastUntil = 0; // a line shows at once and stays 3.5 s; the next waits its turn
  setInterval(() => {
    const now = performance.now();
    if (now < toastUntil) return;
    const t = mode.toasts.shift();
    toast.style.display = t ? "block" : "none";
    if (t) { toast.textContent = t; toastUntil = now + 3500; }
  }, 250);
  // A phone has no Special button outside the pen: a "Dish" button on the page picks the hearth's dish (shown only at the hearth, on touch).
  const dish = document.createElement("button");
  dish.textContent = "Dish";
  Object.assign(dish.style, { position: "fixed", right: "14px", top: "42%", zIndex: "6", display: "none", padding: "12px 20px", background: "rgba(20,14,18,0.96)", border: "2px solid #e8b84a", borderRadius: "8px", font: "600 17px Cinzel, serif", color: "#f6e3a8", touchAction: "manipulation" });
  dish.addEventListener("pointerdown", (e) => { e.preventDefault(); mode.pickDish(); });
  document.body.appendChild(dish);
  setInterval(() => { dish.style.display = shell.input.device === "touch" && !shell.menu.top && mode.atHearth() ? "block" : "none"; }, 250);
  const map = new Minimap();
  const tickMap = () => { try { map.update(mode.minimap()); } catch { /* between scenes */ } requestAnimationFrame(tickMap); };
  requestAnimationFrame(tickMap);
  window.addEventListener("pagehide", () => mode.onLeave());
  // A phone that goes to the background often fires no pagehide: the unpaid strokes and the kills' XP are written when the page is hidden too.
  document.addEventListener("visibilitychange", () => { if (document.visibilityState === "hidden") mode.onLeave(); });
  (window as any).__kingdom = mode;
  await shell.start(mode);
}
main().catch((e) => { status.textContent = String(e?.stack ?? e); console.error(e); });
