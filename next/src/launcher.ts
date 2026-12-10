// The title screen (site index), styled after the Godot game's title: void backdrop, a big Cinzel title, a centered column of stone
// buttons with an emblem chip each (Continue, Play, Battle, Settings, Info), and the release line at the bottom.
// Light on purpose: no sim, no data bundle, no Pixi. Pages: main, play (name + class), battle (practice doors), modes (every door).
import { firstPad } from "./client/pads";
import "./ui/theme.css";
import { setBase, h } from "./ui/dom";
import { CLASSES, loadFighter, openClasses, openModes, saveFighter, savedFighter } from "./modes/registry";
import { isModeParked } from "./modes/parked";
import { registerServiceWorker } from "./client/boot";
import { menuAudio } from "./client/sfx";
import { pageAudio } from "./client/audio";
import { frameCount, NEW_NODE_FRAMES, within } from "./client/ui_sounds";
import { classBadgeUrl } from "./ui/badge";
import { SLOTS, activeSlot, deleteSlot, firstEmptySlot, readRoster, selectSlot, slotInfos } from "./client/roster";

// A friend link (?join=<code>) opened on the title page goes straight to that Kingdom's courtyard.
if (new URLSearchParams(location.search).has("join")) location.replace("online.html" + location.search);
setBase("./");
registerServiceWorker();
const root = document.getElementById("app")!;
let fighter = loadFighter() ?? { name: "", classId: "barbarian" };
if (!openClasses().some((c) => c.id === fighter.classId)) fighter = { ...fighter, classId: openClasses()[0]?.id ?? "barbarian" };
const dev = new URLSearchParams(location.search).get("dev") === "1";
type Page = "main" | "play" | "battle" | "modes" | "characters";
const PAGES: readonly string[] = ["main", "play", "battle", "modes", "characters"];
let page: Page = PAGES.includes(location.hash.slice(1)) ? (location.hash.slice(1) as Page) : "main"; // an unknown #page (an old link) is the title
/** The slot the creator fills, and the slot waiting for its delete to be confirmed (-1: none). */
let newSlot = 0;
let confirming = -1;
/** The pages that led here, so Back goes to the one before (the modes list is reached from two pages). */
let trail: Page[] = [];

const style = document.createElement("style");
style.textContent = `
  html,body { margin:0; min-height:100%; background:#120f16 }
  body { color:#ecdfc4; font:18px Inter,system-ui,sans-serif; min-height:100vh; overflow-x:hidden;
    background:radial-gradient(ellipse at 50% 38%,#2b2332 0%,#1a1520 45%,#0d0b10 100%) }
  body::after { content:""; position:fixed; inset:0; pointer-events:none; background:radial-gradient(ellipse at center,transparent 55%,#000a 100%) }
  .stage { box-sizing:border-box; position:relative; z-index:1; min-height:100vh; display:flex; flex-direction:column; align-items:center; justify-content:center; gap:18px;
    padding:calc(24px + env(safe-area-inset-top)) 20px calc(44px + env(safe-area-inset-bottom)) }
  .title { margin:0; font:700 clamp(40px,8vw,72px) Cinzel,serif; color:#f6e3a8; letter-spacing:.05em; text-align:center; text-shadow:0 2px 0 #5e4519,0 0 36px #e8b84a44 }
  .rule { width:min(420px,70vw); height:2px; background:linear-gradient(90deg,transparent,#8c6a2c,transparent); margin:-4px 0 6px }
  .col { display:flex; flex-direction:column; gap:14px; width:min(380px,92vw) }
  .btn { position:relative; display:flex; align-items:center; justify-content:center; box-sizing:border-box; min-height:58px; padding:9px 62px; width:100%; line-height:1.15; overflow-wrap:anywhere; text-wrap:balance;
    background:#29232e; border:2px solid #1a1418; border-radius:6px; color:#ecdfc4; font:600 22px Cinzel,serif; letter-spacing:.04em; text-decoration:none; cursor:pointer;
    box-shadow:inset 0 1px 0 #ffffff12,0 3px 0 #0008; text-align:center }
  @media (max-width:430px) { .btn { font-size:20px } }
  .btn:hover { background:#302935; border-color:#8c6a2c; color:#f6e3a8 }
  .btn:focus-visible, .btn.focus { outline:none; background:#f6e3a82e; border-color:#f6e3a8; color:#f6e3a8; box-shadow:0 0 0 2px #f6e3a855 }
  .btn:active { background:#8c6a2c; transform:translateY(1px) }
  .btn .chip { position:absolute; left:10px; top:50%; transform:translateY(-50%); box-sizing:border-box; padding:0; width:40px; height:40px; display:grid; place-items:center; background:#1a1418; border:1px solid #8c6a2c; border-radius:4px }
  .btn .chip img { width:32px; height:32px; object-fit:contain; image-rendering:auto }
  .btn:has(small) { flex-direction:column; gap:1px } .btn small { font:12px system-ui,sans-serif; letter-spacing:0; opacity:.65 }
  .btn .nm, .btn small { display:block; max-width:100%; box-sizing:border-box; overflow:hidden; text-overflow:ellipsis; white-space:nowrap }
  .btn.soon { opacity:.45; cursor:default; border-style:dashed }
  .sub { margin:0; max-width:420px; text-align:center; opacity:.7; font-size:15px; line-height:1.4 }
  h2 { margin:0; font:600 20px Cinzel,serif; color:#e8b84a; letter-spacing:.08em }
  .classes { display:grid; grid-template-columns:repeat(5,minmax(0,1fr)); gap:10px; width:min(560px,94vw) }
  .cls { background:#1a1418; border:2px solid #463e52; border-radius:8px; padding:10px 4px 8px; color:inherit; cursor:pointer; display:flex; flex-direction:column; align-items:center; gap:6px; font:600 12px Cinzel,serif; min-width:0 }
  @media (max-width:430px) { .classes { gap:6px } .cls { font-size:10px; padding:8px 1px 6px } .cls img { width:44px; height:44px } }
  .cls img { width:52px; height:52px } .cls.on { border-color:#e8b84a; background:#2a2230 } .cls:focus-visible { outline:none; border-color:#f6e3a8; box-shadow:0 0 0 2px #f6e3a855 }
  .name { width:min(380px,92vw); box-sizing:border-box; padding:12px 14px; background:#221d27; border:2px solid #8c6a2c; border-radius:6px; color:#ecdfc4; font:20px Cinzel,serif; text-align:center }
  .name:focus { outline:none; border-color:#e8b84a; background:#1a1418 }
  .modes { display:grid; grid-template-columns:repeat(auto-fill,minmax(240px,1fr)); gap:12px; width:min(960px,94vw) }
  .modes .btn { flex-direction:column; align-items:flex-start; padding:12px 16px; text-align:left } .modes .btn b { font:700 19px Cinzel,serif } .modes .btn span { font:13px system-ui,sans-serif; opacity:.7; margin-top:3px }
  .slots { display:flex; flex-direction:column; gap:10px; width:min(520px,94vw) }
  .slotrow { display:flex; gap:8px; align-items:stretch } .slotrow .btn { flex:1; min-width:0; padding:9px 18px } .slotrow .btn.del { flex:0 0 96px; padding:9px 6px; font-size:16px }
  .slotrow .btn.on { border-color:#e8b84a } .slotrow .btn.empty { opacity:.7; border-style:dashed; padding:9px 62px }
  .ask { margin:0; text-align:center; font:600 18px Cinzel,serif; color:#f6e3a8 }
  .foot { position:fixed; left:0; right:0; bottom:calc(8px + env(safe-area-inset-bottom)); z-index:1; text-align:center; font-size:12px; opacity:.45; letter-spacing:.06em }
  @media (max-height:560px) { .stage { gap:8px; justify-content:flex-start; padding-top:calc(12px + env(safe-area-inset-top)); padding-bottom:calc(12px + env(safe-area-inset-bottom)) } .col { gap:8px } .btn { min-height:46px; font-size:19px } .title { font-size:40px } .foot { display:none } }
  @media (max-height:560px) and (min-width:640px) { .classes { grid-template-columns:repeat(10,minmax(0,1fr)); gap:6px; width:min(860px,96vw) } .cls { font-size:10px; padding:6px 1px 4px } .cls img { width:40px; height:40px } .col.acts { flex-direction:row; width:min(860px,96vw) } .col.acts .btn { padding:6px 54px; flex:1 1 0; width:auto } .col.acts .btn[data-f=customize] { flex:2.2 1 0 } .slots { width:min(640px,94vw) } }`;
document.head.append(style);

const emblem = (n: string) => h("span.chip", null, h("img", { src: n.includes("/") ? n : `art/icons/menu/${n}.png`, alt: "", draggable: "false", onerror: "this.parentElement.style.visibility='hidden'" }));
const go = (p: Page, back = false) => { if (back) trail.pop(); else if (p === "main") trail = []; else if (p !== page) trail.push(page); page = p; history.replaceState(null, "", p === "main" ? location.pathname : `#${p}`); render(); };
const door = (label: string, icon: string, on: () => void, f = label.toLowerCase().replace(/\W+/g, "-")) => h("button.btn", { type: "button", "data-f": f, onclick: on }, emblem(icon), label);
const link = (label: string, icon: string, href: string, extra?: string, f = label.toLowerCase().replace(/\W+/g, "-")) => h("a.btn", { href, "data-f": f }, emblem(icon), extra ? h("span.nm", null, label) : label, ...(extra ? [h("small", null, extra)] : []));
const back = () => door("Back", "back", () => goBack());
const goBack = () => { pageAudio().play("ui_back"); if (page === "characters" && confirming >= 0) { confirming = -1; render(); return; } go(trail[trail.length - 1] ?? (page === "modes" ? "battle" : page === "play" ? (slotInfos().some(Boolean) ? "characters" : "main") : "main"), true); };
/** The creator for the first empty slot, or the Characters page when all five are taken. */
const createNew = () => { const i = firstEmptySlot(); if (i < 0) go("characters"); else { newSlot = i; go("play"); } };
const className = (id: string) => CLASSES.find((c) => c.id === id)?.title ?? id;
const title = () => [h("h1.title", null, "Kingdom Fighters"), h("div.rule")];

function mainPage() {
  // The active slot may be empty (a character was deleted): play the first one that is left.
  if (!slotInfos()[activeSlot()]) { const first = slotInfos().find(Boolean); if (first) selectSlot(first.slot); }
  const saved = savedFighter();
  const cls = saved && (CLASSES.find((c) => c.id === saved.classId)?.title ?? saved.classId);
  return [...title(), h("div.col", null,
    ...(saved ? [link("Continue", "continue", "kingdom.html", `${saved.name || "Hero"} · ${cls} · Lv ${saved.level}`)] : []),
    door("Play", "kingdom", () => (saved ? go("modes") : createNew())),
    door("Characters", "join_party", () => go("characters")),
    door("Battle", "battle", () => go("battle")),
    link("Settings", "settings", "hub.html#settings"),
    link("Info", "info", "hub.html#info"))];
}

/** The slot the creator will fill: the one picked on the Characters page, kept for the page that opens next. */
const NEWSLOT_KEY = "kf.next.newslot";
try { sessionStorage.removeItem(NEWSLOT_KEY); } catch { /* none */ }
function customizeLink() {
  const a = link("Customize look and weapons", "kingdom", "hub.html#creator", undefined, "customize");
  a.addEventListener("click", () => { try { sessionStorage.setItem(NEWSLOT_KEY, String(newSlot)); } catch { /* private mode: the first empty slot it is */ } });
  return a;
}

function playPage() {
  const input = h("input.name", { type: "text", value: fighter.name, placeholder: "Name your family", maxlength: "24", "aria-label": "Family name",
    oninput: (e: Event) => { fighter = { ...fighter, name: (e.target as HTMLInputElement).value }; saveFighter(fighter); } }) as HTMLInputElement;
  return [h("h2", null, slotInfos().some(Boolean) ? "A new fighter" : "Your first fighter"), input,
    h("div.classes", null, ...openClasses().map((c) => h("button.cls" + (c.id === fighter.classId ? ".on" : ""), { type: "button",
      onclick: () => { fighter = { ...fighter, classId: c.id }; saveFighter(fighter); render(); root.querySelector<HTMLElement>(".cls.on")?.focus({ preventScroll: true }); } },
      h("img", { src: c.icon, alt: "", draggable: "false", onerror: "this.style.display='none'" }), c.title))),
    h("div.col.acts", null, door("Begin", "kingdom", () => { fighter = { ...fighter, name: fighter.name.trim() }; saveFighter(fighter); selectSlot(newSlot); location.href = "kingdom.html"; }),
      customizeLink(), back()),
    ...(slotInfos().some(Boolean) ? [h("p.sub", null, `Goes into slot ${newSlot + 1}. Your other characters stay.`)] : [])];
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
    h("div.col", null, door("New fighter", "kingdom", createNew), door("Characters", "join_party", () => go("characters")), back())];
}

/** The five slots: pick one to play, make a new fighter in an empty one, delete one after a confirm step. */
function charactersPage() {
  const infos = slotInfos();
  const active = activeSlot();
  const rows = infos.map((c, i) => {
    if (!c) return h("div.slotrow", null, h("button.btn.empty", { type: "button", "data-f": `slot-${i}`, onclick: () => { newSlot = i; go("play"); } }, emblem("kingdom"), `Slot ${i + 1}: new fighter`));
    if (confirming === i) return h("div.slotrow", null,
      h("button.btn.del", { type: "button", "data-f": `keep-${i}`, onclick: () => { confirming = -1; render(); } }, "Keep"),
      h("button.btn", { type: "button", "data-f": `confirm-${i}`, onclick: () => { deleteSlot(i); confirming = -1; render(); } }, `Delete ${c.name || "Hero"} for good`));
    return h("div.slotrow", null,
      h("button.btn" + (i === active ? ".on" : ""), { type: "button", "data-f": `slot-${i}`, onclick: () => { selectSlot(i); go("main"); } },
        classBadgeUrl(CLASSES.find((k) => k.id === c.classId)?.icon ?? "art/icons/menu/kingdom.png", c.classId, 40), h("span.nm", null, c.name || "Hero"), h("small", null, `${className(c.classId)} · Lv ${c.level}${i === active ? " · playing" : ""}`)),
      h("button.btn.del", { type: "button", "data-f": `del-${i}`, onclick: () => { confirming = i; render(); } }, "Delete"));
  });
  const ask = infos[confirming];
  return [h("h2", null, "Your characters"), ...(ask ? [h("p.ask", null, `Delete ${ask.name || "Hero"}, ${className(ask.classId)} level ${ask.level}?`)] : []),
    h("div.slots", null, ...rows), h("p.sub", null, `Up to ${SLOTS} characters. They follow you to other devices when you are signed in to the game server.`),
    h("div.col", null, back())];
}

/** The footer: the version, and the keys only where there are keys (a phone has none, a pad has its own buttons). */
function footText(): string {
  if (matchMedia("(pointer:coarse)").matches) return "Version 0.1.0";
  return firstPad() ? "Version 0.1.0  ·  D-pad Moves  ·  A Selects" : "Version 0.1.0  ·  Arrows Move  ·  Enter Select";
}

let builtFrame = 0, builtAt = 0;
function render() {
  builtFrame = frameCount(); builtAt = performance.now();
  if (page !== "characters") confirming = -1;
  const body = { main: mainPage, play: playPage, battle: battlePage, modes: modesPage, characters: charactersPage }[page]();
  root.replaceChildren(h("div.stage", null, ...body), h("div.foot", null, footText()));
  // Asked to confirm a delete: the safe answer (Keep) holds the focus, so one Enter or A cannot pick another slot.
  const first = root.querySelector<HTMLElement>("[data-f^=keep-]") ?? root.querySelector<HTMLElement>("a.btn, button.btn, input.name");
  if (first && !matchMedia("(pointer:coarse)").matches) first.focus({ preventScroll: true });
}
// Keys and pad: arrows or WASD step through the buttons, Escape or B goes back one level. The class picker is a grid of five: up and down move a row.
const CLASS_COLS = 5;
let touching = false; // the last press was a finger (a tap focuses what it presses: no step sound for it)
function moveFocus(dx: number, dy: number) {
  touching = false;
  const items = Array.from(root.querySelectorAll<HTMLElement>("a.btn, button, input.name"));
  const i = items.indexOf(document.activeElement as HTMLElement);
  const cur = items[i];
  if (cur?.classList.contains("cls")) {
    const cls = items.filter((e) => e.classList.contains("cls")), ci = cls.indexOf(cur);
    if (dy) {
      const to = ci + dy * CLASS_COLS;
      (cls[to] ?? items[items.indexOf(cls[dy > 0 ? cls.length - 1 : 0]) + dy])?.focus();
    } else cls[(ci + dx + cls.length) % cls.length].focus();
    return;
  }
  items[(i + (dy || dx) + items.length) % items.length]?.focus();
}
addEventListener("keydown", (e) => {
  if (e.ctrlKey || e.metaKey || e.altKey) return; // Ctrl+D, Alt+Left and the like stay the browser's
  const key = e.key.length === 1 ? e.key.toLowerCase() : e.key; // Caps Lock or Shift makes "A" of "a"
  // A held Esc must not walk back through every page (a held Enter on a button clicks it once).
  if (e.repeat && !key.startsWith("Arrow") && !["a", "d", "w", "s"].includes(key)) { if (key === "Escape" || key === "Enter" || key === " ") e.preventDefault(); return; }
  const t = e.target as HTMLElement;
  if (t instanceof HTMLInputElement && !["ArrowDown", "ArrowUp", "Escape"].includes(key)) return;
  const dy = ["ArrowDown", "s"].includes(key) ? 1 : ["ArrowUp", "w"].includes(key) ? -1 : 0;
  const dx = ["ArrowRight", "d"].includes(key) ? 1 : ["ArrowLeft", "a"].includes(key) ? -1 : 0;
  if (dx || dy) { e.preventDefault(); moveFocus(dx, dy); }
  else if (key === "Escape" && page !== "main") goBack();
});
let padHeld = false;
setInterval(() => {
  const p = firstPad(); if (!p) return;
  const dy = p.buttons[13]?.pressed || p.axes[1] > 0.6 ? 1 : p.buttons[12]?.pressed || p.axes[1] < -0.6 ? -1 : 0;
  const dx = p.buttons[15]?.pressed || p.axes[0] > 0.6 ? 1 : p.buttons[14]?.pressed || p.axes[0] < -0.6 ? -1 : 0;
  const act = p.buttons[0]?.pressed, bk = p.buttons[1]?.pressed;
  if (!(dx || dy || act || bk)) { padHeld = false; return; } if (padHeld) return; padHeld = true;
  if (dx || dy) moveFocus(dy ? 0 : dx, dy); else if (act) (document.activeElement as HTMLElement)?.click(); else if (page !== "main") goBack();
}, 60);
// Back from the game with the browser's Back button: the page comes from memory, so redraw it with the character as it is now.
addEventListener("pageshow", (e) => { if (e.persisted) render(); });
render();

// Signed in: pull the account's characters (and push this device's), once the game data is loaded; a Godot browser save is taken over first.
// Both wait on the data only when there is something to do, so a first visit with neither stays light.
(async () => {
  const signedIn = !!localStorage.getItem("kf.online.token.v1");
  const { godotSaveWaiting, importGodotSave } = await import("./client/godot_import");
  const files = await godotSaveWaiting();
  if (!files && !signedIn) return;
  const { bootData } = await import("./client/boot");
  await bootData();
  if (files && importGodotSave(files)) render();
  if (signedIn) {
    const { startVaultSync } = await import("./online/vault_sync");
    const sync = startVaultSync();
    if (sync) { sync.redraws = true; sync.onChange = () => { if (readRoster()) render(); }; }
  }
})().catch((e) => console.warn("saves", e));

// The title's sounds, as the Godot menus have them: the title track, ui_move on a step of the focus (not on the first focus of a page), ui_select on a press,
// ui_start on the doors that begin the game. (The pages that load after a link have their own: the stack's.)
menuAudio("title");
// A finger's tap focuses what it presses: the press has its own sound, not a step of the focus as well.

addEventListener("pointerdown", (e) => { touching = e.pointerType === "touch"; }, true);
addEventListener("keydown", () => { touching = false; }, true);
root.addEventListener("focusin", () => { if (!touching && !within(NEW_NODE_FRAMES, frameCount() - builtFrame, performance.now() - builtAt)) pageAudio().play("ui_move"); });
root.addEventListener("click", (e) => {
  const t = (e.target as HTMLElement).closest?.("a.btn,button") as HTMLElement | null;
  if (!t || t.textContent === "Back") return; // Back has its own sound
  const start = t.matches("a.btn[href^='kingdom'],a.btn[href^='online']") || t.textContent?.startsWith("Begin");
  const a = pageAudio();
  a.play(start ? "ui_start" : "ui_select");
});
