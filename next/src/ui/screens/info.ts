import { h } from "../dom";
import type { Screen } from "../stack";
import { lore } from "../mock";

/** Info: a few short cards. */
export function info(): Screen {
  return { title: "Info", el: h("div.col", null, ...lore.map((l) => h("div.card", null, h("div.name", null, l.title), h("div", null, l.text)))), focus: ".card" };
}
