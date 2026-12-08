// The Glossary's BBCode (the subset glossary.gd writes) as DOM: [b] [i] [color=#hex] [font_size=n] [img=n color=#hex]path[/img] [table=n][cell]..[/cell][/table].
import { h, tinted } from "./dom";

/** "res://art/icons/status/stunned.png" and "res://art/ui/buffs/arrow.svg" as the specs `tinted` takes. */
export function artSpec(path: string): string {
  return path.replace(/^res:\/\/art\/icons\//, "").replace(/^res:\/\/art\/ui\//, "ui/").replace(/^res:\/\/art\//, "art/").replace(/\.png$/, "");
}

export type BNode = { tag: "text"; text: string } | { tag: "img"; spec: string; color: string; size: number } | { tag: "b" | "i" | "color" | "font_size" | "table" | "cell"; arg: string; kids: BNode[] };
const TAG = /\[(\/?)(b|i|color|font_size|img|table|cell)(?:[= ]([^\]]*))?\]/g;

/** The BBCode as a tree (no DOM: the tests read it). */
export function parseBBCode(text: string): BNode[] {
  const stack: { kids: BNode[]; tag?: string }[] = [{ kids: [] }];
  let at = 0, m: RegExpExecArray | null;
  const re = new RegExp(TAG.source, "g");
  const top = () => stack[stack.length - 1];
  while ((m = re.exec(text))) {
    if (m.index > at) top().kids.push({ tag: "text", text: text.slice(at, m.index) });
    at = re.lastIndex;
    const [, close, name, arg = ""] = m;
    if (close) { for (let i = stack.length - 1; i > 0; i--) if (stack[i].tag === name) { stack.length = i; break; } continue; }
    if (name === "img") {
      const end = text.indexOf("[/img]", at);
      const path = text.slice(at, end < 0 ? text.length : end);
      at = end < 0 ? text.length : end + 6; re.lastIndex = at;
      top().kids.push({ tag: "img", spec: artSpec(path), color: /color=(#\w+)/.exec(arg)?.[1] ?? "", size: Number(/^(\d+)/.exec(arg)?.[1] ?? 18) });
      continue;
    }
    const node: BNode = { tag: name as any, arg, kids: [] };
    top().kids.push(node);
    stack.push({ kids: (node as any).kids, tag: name });
  }
  if (at < text.length) top().kids.push({ tag: "text", text: text.slice(at) });
  return stack[0].kids;
}

function render(n: BNode): Node {
  if (n.tag === "text") return document.createTextNode(n.text);
  if (n.tag === "img") return tinted(n.spec, n.color, n.size + 2, "inline");
  const kids = n.kids.map(render);
  if (n.tag === "b") return h("b", null, ...kids);
  if (n.tag === "i") return h("i", null, ...kids);
  if (n.tag === "table") return h("div.gl-table", { style: { gridTemplateColumns: `repeat(${Number(n.arg) || 1}, auto)` } }, ...kids);
  if (n.tag === "cell") return h("div.gl-cell", null, ...kids);
  if (n.tag === "color") return h("span", { style: { color: n.arg } }, ...kids);
  return h("span", null, ...kids);
}
/** Parses `text` into nodes: a text run, <b>, <i>, a colored span, an icon, a table. */
export const bbcode = (text: string): Node[] => parseBBCode(text).map(render);
