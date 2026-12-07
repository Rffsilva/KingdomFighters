// The title screen (site index), styled after the Godot game's title: void backdrop, a big Cinzel title, a centered column of stone
// buttons with an emblem chip each (Continue, Play, Battle, Settings, Info), and the release line at the bottom.
// Light on purpose: no sim, no data bundle, no Pixi. Pages: main, play (name + class), battle (practice doors), modes (every door).
import "./ui/theme.css";
import { setBase, h } from "./ui/dom";
import { CLASSES, loadFighter, openClasses, openModes, saveFighter, savedFighter } from "./modes/registry";
import { isModeParked } from "./modes/parked";
import { registerServiceWorker } from "./client/boot";

// A friend link (?join=<code>) opened on the title page goes straight to that Kingdom's courtyard.
if (new URLSearchParams(location.search).has("join")) location.replace("online.html" + location.search);
setBase("./");
registerServiceWorker();
const root = document.getElementById("app")!;
let fighter = loadFighter() ?? { name: "", classId: "barbarian" };
if (!openClasses().some((c) => c.id === fighter.classId)) fighter = { ...fighter, classId: openClasses()[0]?.id ?? "barbarian" };
const dev = new URLSearchParams(location.search).get("dev") === "1";
type Page = "main" | "play" | "battle" | "modes";
let page: Page = (location.hash.slice(1) as Page) || "main";

const style = document.createElement("style");
style.textContent = `
  html,body { margin:0; min-height:100%; background:#120f16 }
  body { color:#ecdfc4; font:18px Inter,system-ui,sans-serif; min-height:100vh; overflow-x:hidden;
    background:radial-gradient(ellipse at 50% 38%,#2b2332 0%,#1a1520 45%,#0d0b10 100%) }
  body::after { content:""; position:fixed; inset:0; pointer-events:none; background:radial-gradient(ellipse at center,transparent 55%,#000a 100%) }
  .stage { position:relative; z-index:1; min-height:100vh; display:flex; flex-direction:column; align-items:center; justify-content:center; gap:18px;
    padding:calc(24px + env(safe-area-inset-top)) 20px calc(24px + env(safe-area-inset-bottom)) }
  .title { margin:0; font:700 clamp(40px,8vw,72px) Cinzel,serif; color:#f6e3a8; letter-spacing:.05em; text-align:center; text-shadow:0 2px 0 #5e4519,0 0 36px #e8b84a44 }
  .rule { width:min(420px,70vw); height:2px; background:linear-gradient(90deg,transparent,#8c6a2c,transparent); margin:-4px 0 6px }
  .col { display:flex; flex-direction:column; gap:14px; width:min(380px,92vw) }
  .btn { position:relative; display:flex; align-items:center; justify-content:center; box-sizing:border-box; min-height:58px; padding:9px 56px; width:100%;
    background:#29232e; border:2px solid #1a1418; border-radius:6px; color:#ecdfc4; font:600 22px Cinzel,serif; letter-spacing:.04em; text-decoration:none; cursor:pointer;
    box-shadow:inset 0 1px 0 #ffffff12,0 3px 0 #0008; text-align:center }
  .btn:hover { background:#302935; border-color:#8c6a2c; color:#f6e3a8 }
  .btn:focus-visible, .btn.focus { outline:none; background:#f6e3a82e; border-color:#f6e3a8; color:#f6e3a8; box-shadow:0 0 0 2px #f6e3a855 }
  .btn:active { background:#8c6a2c; transform:translateY(1px) }
  .btn .chip { position:absolute; left:10px; top:50%; transform:translateY(-50%); width:40px; height:40px; display:grid; place-items:center; background:#1a1418; border:1px solid #8c6a2c; border-radius:4px }
  .btn .chip img { width:32px; height:32px; object-fit:contain; image-rendering:auto }
  .btn:has(small) { flex-direction:column; gap:1px } .btn small { font:12px system-ui,sans-serif; letter-spacing:0; opacity:.65 }
  .btn.soon { opacity:.45; cursor:default; border-style:dashed }
  .sub { margin:0; max-width:420px; text-align:center; opacity:.7; font-size:15px; line-height:1.4 }
  h2 { margin:0; font:600 20px Cinzel,serif; color:#e8b84a; letter-spacing:.08em }
  .classes { display:grid; grid-template-columns:repeat(5,1fr); gap:10px; width:min(560px,94vw) }
  .cls { background:#1a1418; border:2px solid #463e52; border-radius:8px; padding:10px 4px 8px; color:inherit; cursor:pointer; display:flex; flex-direction:column; align-items:center; gap:6px; font:600 12px Cinzel,serif }
  .cls img { width:52px; height:52px } .cls.on { border-color:#e8b84a; background:#2a2230 } .cls:focus-visible { outline:none; border-color:#f6e3a8; box-shadow:0 0 0 2px #f6e3a855 }
  .name { width:min(380px,92vw); box-sizing:border-box; padding:12px 14px; background:#221d27; border:2px solid #8c6a2c; border-radius:6px; color:#ecdfc4; font:20px Cinzel,serif; text-align:center }
  .name:focus { outline:none; border-color:#e8b84a; background:#1a1418 }
  .modes { display:grid; grid-template-columns:repeat(auto-fill,minmax(240px,1fr)); gap:12px; width:min(960px,94vw) }
  .modes .btn { flex-direction:column; align-items:flex-start; padding:12px 16px; text-align:left } .modes .btn b { font:700 19px Cinzel,serif } .modes .btn span { font:13px system-ui,sans-serif; opacity:.7; margin-top:3px }
  .foot { position:fixed; left:0; right:0; bottom:calc(8px + env(safe-area-inset-bottom)); z-index:1; text-align:center; font-size:12px; opacity:.45; letter-spacing:.06em }
  @media (max-height:560px) { .stage { gap:8px; justify-content:flex-start } .col { gap:8px } .btn { min-height:46px; font-size:19px } .title { font-size:40px } }`;
document.head.append(style);

const emblem = (n: string) => h("span.chip", null, h("img", { src: `art/icons/menu/${n}.png`, alt: "", draggable: "false", onerror: "this.parentElement.style.visibility='hidden'" }));
const go = (p: Page) => { page = p; history.replaceState(null, "", p === "main" ? location.pathname : `#${p}`); render(); };
const door = (label: string, icon: string, on: () => void) => h("button.btn", { type: "button", onclick: on }, emblem(icon), label);
const link = (label: string, icon: string, href: string, extra?: string) => h("a.btn", { href }, emblem(icon), label, ...(extra ? [h("small", null, extra)] : []));
const back = () => door("Back", "back", () => go(page === "modes" ? "battle" : "main"));
const title = () => [h("h1.title", null, "Kingdom Fighters"), h("div.rule")];

function mainPage() {
  const saved = savedFighter();
  const cls = saved && (CLASSES.find((c) => c.id === saved.classId)?.title ?? saved.classId);
  return [...title(), h("div.col", null,
    ...(saved ? [link("Continue", "continue", "kingdom.html", `${saved.name || "Hero"} · ${cls} · Lv ${saved.level}`)] : []),
    door("Play", "kingdom", () => (saved ? go("modes") : go("play"))),
    door("Battle", "battle", () => go("battle")),
    link("Settings", "settings", "hub.html#settings"),
    link("Info", "info", "hub.html#info"))];
}

function playPage() {
  const saved = savedFighter();
  const input = h("input.name", { type: "text", value: fighter.name, placeholder: "Name your family", maxlength: "24", "aria-label": "Family name",
    oninput: (e: Event) => { fighter = { ...fighter, name: (e.target as HTMLInputElement).value }; saveFighter(fighter); } }) as HTMLInputElement;
  return [h("h2", null, "Your first fighter"), input,
    h("div.classes", null, ...openClasses().map((c) => h("button.cls" + (c.id === fighter.classId ? ".on" : ""), { type: "button",
      onclick: () => { fighter = { ...fighter, classId: c.id }; saveFighter(fighter); render(); } },
      h("img", { src: c.icon, alt: "", draggable: "false", onerror: "this.style.display='none'" }), c.title))),
    h("div.col", null, door("Begin", "kingdom", () => { saveFighter(fighter); if (saved) localStorage.removeItem("kf.next.save.v1"); location.href = "kingdom.html"; }), back()),
    ...(saved ? [h("p.sub", null, `Begins a new family: ${saved.name || "Hero"} stays only until you start.`)] : [])];
}

function battlePage() {
  return [...title(), h("div.col", null,
    link("Tutorial", "tutorial", "tutorial.html"), link("Training Room", "training", "training.html"), ...(isModeParked("duel") ? [] : [link("Duel Pit", "versus", "training.html?mode=duel")]),
    door("All modes", "online", () => go("modes")), back())];
}

function modesPage() {
  const saved = savedFighter();
  return [h("h2", null, saved ? `${saved.name || "Hero"}: pick a door` : "Pick a door"),
    h("div.modes", null, ...openModes(dev).map((m) => m.ready
      ? h("a.btn", { href: m.href }, h("b", null, m.title), h("span", null, m.blurb))
      : h("div.btn.soon", null, h("b", null, m.title), h("span", null, m.blurb)))),
    h("div.col", null, door("New fighter", "kingdom", () => go("play")), back())];
}

function render() {
  const body = { main: mainPage, play: playPage, battle: battlePage, modes: modesPage }[page]();
  root.replaceChildren(h("div.stage", null, ...body), h("div.foot", null, "Kingdom Fighters · browser build · keyboard, gamepad and touch"));
  const first = root.querySelector<HTMLElement>("a.btn, button.btn, input.name");
  if (first && !matchMedia("(pointer:coarse)").matches) first.focus({ preventScroll: true });
}
// Keys and pad: arrows or WASD step through the buttons, Escape or B goes back one level.
addEventListener("keydown", (e) => {
  const t = e.target as HTMLElement;
  if (t instanceof HTMLInputElement && !["ArrowDown", "ArrowUp", "Escape"].includes(e.key)) return;
  const items = Array.from(root.querySelectorAll<HTMLElement>("a.btn, button"));
  const i = items.indexOf(document.activeElement as HTMLElement);
  const step = ["ArrowDown", "ArrowRight", "s", "d"].includes(e.key) ? 1 : ["ArrowUp", "ArrowLeft", "w", "a"].includes(e.key) ? -1 : 0;
  if (step) { e.preventDefault(); items[(i + step + items.length) % items.length]?.focus(); }
  else if (e.key === "Escape" && page !== "main") go(page === "modes" ? "battle" : "main");
});
let padHeld = false;
setInterval(() => {
  const p = navigator.getGamepads?.().find(Boolean); if (!p) return;
  const items = Array.from(root.querySelectorAll<HTMLElement>("a.btn, button")); const i = items.indexOf(document.activeElement as HTMLElement);
  const dy = p.buttons[13]?.pressed || p.axes[1] > 0.6 ? 1 : p.buttons[12]?.pressed || p.axes[1] < -0.6 ? -1 : 0;
  const act = p.buttons[0]?.pressed, bk = p.buttons[1]?.pressed;
  if (!(dy || act || bk)) { padHeld = false; return; } if (padHeld) return; padHeld = true;
  if (dy) items[(i + dy + items.length) % items.length]?.focus(); else if (act) (document.activeElement as HTMLElement)?.click(); else if (page !== "main") go(page === "modes" ? "battle" : "main");
}, 60);
render();
