import "./theme.css";
import { h } from "./dom";
import { MenuStack, Screen } from "./stack";
import { armory } from "./screens/armory";
import { skillBook } from "./screens/skills";
import { castle } from "./screens/kingdom";
import { kingdoms } from "./screens/lobby";
import { settings } from "./screens/settings";

export { MenuStack } from "./stack";
export { setBase } from "./dom";
export * as kit from "./kit";

/** The landing menu: four doors. */
export function landing(stack: MenuStack): Screen {
  const door = (label: string, to: () => Screen) => h("button.btn", { "data-f": true, onclick: () => stack.push(to()) }, label);
  return { title: "Kingdom Fighters", el: h("div.landing", null,
    door("Kingdom", () => hub(stack)), door("Online", () => kingdoms(stack)), door("Settings", () => settings()), door("Info", () => hub(stack))), hints: [{ key: "A", label: "Choose" }] };
}
/** Stand-in for the courtyard's NPC stops until the world scene exists: opens each NPC menu. */
export function hub(stack: MenuStack): Screen {
  const door = (label: string, to: () => Screen) => h("button.btn", { "data-f": true, onclick: () => stack.push(to()) }, label);
  return { title: "Courtyard", el: h("div.landing", null, door("Armory", () => armory()), door("Skill book", () => skillBook(stack)), door("Castle", () => castle())) };
}
export const screens = { landing, hub, armory: () => armory(), skillBook, castle: () => castle(), kingdoms, settings: () => settings() };
