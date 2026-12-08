// Tiny DOM helper: h("div.card", {onclick}, child, "text")
type Child = Node | string | number | false | null | undefined;
export function h(tag: string, attrs?: Record<string, any> | null, ...kids: Child[]): HTMLElement {
  const [name, ...cls] = tag.split(".");
  const el = document.createElement(name || "div");
  if (cls.length) el.className = cls.join(" ");
  for (const [k, v] of Object.entries(attrs ?? {})) {
    if (v == null || v === false) continue;
    if (k.startsWith("on") && typeof v === "function") el.addEventListener(k.slice(2), v);
    else if (k === "style" && typeof v === "object") Object.assign(el.style, v);
    else if (k === "class") el.classList.add(...String(v).split(" "));
    else el.setAttribute(k, v === true ? "" : String(v));
  }
  for (const k of kids) {
    if (k == null || k === false) continue;
    el.append(typeof k === "object" ? k : document.createTextNode(String(k)));
  }
  return el;
}
let _base = "./";
export const setBase = (b: string) => (_base = b);
let _art = "./art/";
/** Where the game's own art lives (`icons/<folder>/<name>.png` under it): the dev server serves ../art at /art/. */
export const setArtBase = (b: string) => (_art = b);
/** An icon by name: "folder/name" is the game's art (art/icons/folder/name.png), a flat name is a bundled placeholder. */
export const icon = (name: string, cls = "") => h("img.ic" + (cls ? "." + cls : ""), { src: name.includes("/") ? `${_art}icons/${name}.png` : `${_base}icons/${name}.png`, alt: "", draggable: "false", onerror: (e: Event) => { (e.target as HTMLElement).style.visibility = "hidden"; } });
/** The URL of a picture under the game's art folder (`icons/menu/info.png`), for CSS and plain <img>. */
export const artUrl = (path: string) => `${_art}${path}`;
/**
 * A glyph tinted with a color: the icon's shape as a mask over the color (Godot's `modulate` on the grey glyphs).
 * `spec` is a name under art/icons ("skills/slash") or a path under art ("ui/buffs/mana.svg"). No tint draws the picture as it is.
 */
export function tinted(spec: string, tint = "", size = 0, cls = "") {
  const url = /\.\w+$/.test(spec) ? artUrl(spec) : artUrl(`icons/${spec}.png`);
  const px = size ? { width: `${size}px`, height: `${size}px` } : {};
  if (!tint) return h("img.gi" + (cls ? "." + cls : ""), { src: url, alt: "", draggable: "false", style: px, onerror: (e: Event) => { (e.target as HTMLElement).style.visibility = "hidden"; } });
  return h("span.gi.tint" + (cls ? "." + cls : ""), { style: { ...px, background: tint, webkitMaskImage: `url(${url})`, maskImage: `url(${url})` } });
}
