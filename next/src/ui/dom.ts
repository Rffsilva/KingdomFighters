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
export const icon = (name: string, cls = "") => h("img.ic" + (cls ? "." + cls : ""), { src: `${_base}icons/${name}.png`, alt: "", draggable: "false" });
