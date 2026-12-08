import { h, icon } from "../dom";
import { sec } from "../kit";
import type { MenuStack, Screen } from "../stack";
import { party, rooms } from "../mock";

/** Online Kingdoms: your Kingdoms as cards, then the party room with slots. */
export function kingdoms(stack: MenuStack): Screen {
  const el = h("div.col", null, sec("Your Kingdoms"),
    ...rooms.map((r) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" }, onclick: () => stack.push(partyRoom(r.name)) },
      icon("castle_keep", "lg"), h("div.grow", null, h("div", { style: { font: "600 18px Cinzel" } }, r.name), h("div.small.muted", null, `${r.members} ${r.members === 1 ? "member" : "members"} · Kingdom level ${r.level}`)),
      h("span", { style: { color: r.online ? "var(--up)" : "#9a9298" } }, r.online ? `● ${r.online} online` : "○ empty"))),
    h("div.row", null, h("button.btn", { "data-f": true }, "Found a Kingdom"), h("button.btn", { "data-f": true }, "Join with a code")));
  return { title: "Online", el };
}
export function partyRoom(name: string): Screen {
  const el = h("div.col", null,
    h("div.row", null, h("div.grow", null, h("div.small.muted", null, "Kingdom"), h("div", { style: { font: "600 22px Cinzel" } }, name)), h("div.panel.row", null, h("span.small.muted", null, "Invite code"), h("b", { style: { letterSpacing: ".2em" } }, "KF-7Q2M"), h("button.btn", { "data-f": true, style: { padding: "4px 10px" } }, "Copy"))),
    sec("Party"),
    h("div.row", { style: { flexWrap: "wrap" } }, ...party.map((p) => h("button.slot" + (p?.ready ? ".ready" : "") + (p?.host ? ".host" : ""), { "data-f": true, style: { color: "inherit" } },
      ...(p ? [icon("archetypes_assassin", "lg"), h("div", null, p.name), h("div.small.muted", null, `${p.cls} · Lv ${p.lvl}`), h("div.small", { style: { color: p.ready ? "var(--up)" : "var(--grace)" } }, p.host ? "Host" : p.ready ? "Ready" : "Choosing…")] : [h("div.muted", { style: { padding: "36px 0" } }, "Open slot")])))),
    h("div.row", null, h("button.btn.primary", { "data-f": true }, "Go to the courtyard"), h("span.small.muted", null, "Anyone can join: the owner decides the fights.")));
  return { title: name, el, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Leave" }] };
}
