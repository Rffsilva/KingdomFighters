// The launcher (site index): pick or create your fighter, then choose a mode. Light on purpose: no sim, no data bundle, no Pixi.
import "./ui/theme.css";
import { setBase, h } from "./ui/dom";
import { CLASSES, MODES, loadFighter, saveFighter, savedFighter } from "./modes/registry";
import { registerServiceWorker } from "./client/boot";

setBase("./");
registerServiceWorker();
const root = document.getElementById("app")!;
let fighter = loadFighter() ?? { name: "", classId: "barbarian" };

const style = document.createElement("style");
style.textContent = `
  body { margin:0; background:#120f16 radial-gradient(#2a2230,#0d0b10); color:#ecdfc4; font:16px Inter,system-ui,sans-serif; min-height:100vh }
  .wrap { max-width:1040px; margin:0 auto; padding:calc(24px + env(safe-area-inset-top)) 20px 40px }
  h1 { font:700 40px Cinzel,serif; color:#f6e3a8; margin:0 0 4px; letter-spacing:.04em } .sub { opacity:.7; margin:0 0 24px }
  h2 { font:600 18px Cinzel,serif; color:#e8b84a; margin:28px 0 10px; letter-spacing:.06em }
  .classes { display:grid; grid-template-columns:repeat(auto-fill,minmax(92px,1fr)); gap:10px }
  .cls { background:#1a1418; border:1px solid #463e52; border-radius:10px; padding:10px 6px; color:inherit; cursor:pointer; display:flex; flex-direction:column; align-items:center; gap:6px; font:600 13px Cinzel,serif }
  .cls img { width:56px; height:56px; image-rendering:auto } .cls.on { border-color:#e8b84a; background:#2a2230; box-shadow:0 0 0 1px #e8b84a }
  .name { display:flex; gap:10px; align-items:center } .name input { flex:1; max-width:320px; padding:10px 12px; background:#1a1418; border:1px solid #463e52; border-radius:8px; color:#ecdfc4; font:16px Cinzel,serif }
  .modes { display:grid; grid-template-columns:repeat(auto-fill,minmax(230px,1fr)); gap:14px }
  a.mode, div.mode { display:block; text-decoration:none; color:inherit; background:linear-gradient(#241d2a,#1a1418); border:1px solid #8c6a2c; border-radius:12px; padding:16px 18px; min-height:74px }
  a.mode:hover, a.mode:focus-visible { border-color:#f6e3a8; outline:none; transform:translateY(-1px) } .mode b { display:block; font:700 20px Cinzel,serif; color:#f6e3a8; margin-bottom:6px }
  .mode span { opacity:.75; font-size:14px } .mode.soon { opacity:.45; border-color:#463e52; border-style:dashed } .mode.soon b::after { content:" · soon"; font-size:12px; opacity:.8 }
  footer { margin-top:36px; opacity:.5; font-size:13px }`;
document.head.append(style);

function render() {
  const save = () => saveFighter(fighter);
  const saved = savedFighter();
  const nameInput = h("input", { type: "text", value: fighter.name, placeholder: "Name your family", maxlength: "24", "aria-label": "Family name",
    oninput: (e: Event) => { fighter = { ...fighter, name: (e.target as HTMLInputElement).value }; save(); } }) as HTMLInputElement;
  root.replaceChildren(h("div.wrap", null,
    h("h1", null, "Kingdom Fighters"),
    h("p.sub", null, "The new build, side by side with the current game."),
    h("h2", null, "Your fighter"),
    ...(saved ? [h("div.name", null, h("span", null, `Playing ${saved.name || "Hero"}, ${CLASSES.find((c) => c.id === saved.classId)?.title ?? saved.classId}, level ${saved.level}`),
      h("button.cls", { onclick: () => { localStorage.removeItem("kf.next.save.v1"); render(); } }, "New fighter"))] : [

    h("div.name", null, nameInput),
    h("div.classes", { style: { marginTop: "12px" } }, ...CLASSES.map((c) => h("button.cls" + (c.id === fighter.classId ? ".on" : ""), { onclick: () => { fighter = { ...fighter, classId: c.id }; save(); render(); } },
      h("img", { src: `icons/archetypes_${c.id}.png`, alt: "", draggable: "false", onerror: "this.style.display=\"none\"" }), c.title)))]),
    h("h2", null, "Modes"),
    h("div.modes", null, ...[...MODES].sort((a, b) => a.order - b.order).map((m) => m.ready
      ? h("a.mode", { href: m.href, onclick: save }, h("b", null, m.title), h("span", null, m.blurb))
      : h("div.mode.soon", null, h("b", null, m.title), h("span", null, m.blurb)))),
    h("footer", null, "Playable in your browser, works offline after the first visit. Keyboard, gamepad and touch.")));
}
render();
