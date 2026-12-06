// Online: sign in or make an account, your Kingdoms, and the Kingdom's room with the friends in it. The screens read an OnlineSession
// (src/online/session.ts) and never touch the netcode. Same look and rules as the other menus: mouse, pad, keyboard and touch.
import { h, icon } from "../dom";
import { sec } from "../kit";
import type { MenuStack, Screen } from "../stack";
import type { OnlineSession, KingdomRow } from "../../online/session";

const field = (label: string, input: HTMLElement) => h("label.col", { style: { gap: "4px" } }, h("span.small.muted", null, label), input);
const text = (name: string, type = "text", ph = "") => h("input", { name, type, placeholder: ph, "data-f": true, autocomplete: type === "password" ? "current-password" : "on",
  style: { padding: "10px 12px", background: "#1a1418", border: "1px solid #463e52", borderRadius: "8px", color: "#ecdfc4", font: "16px Inter,system-ui,sans-serif" } }) as HTMLInputElement;
const note = (s: OnlineSession) => h("div.small", { style: { color: "var(--down, #d96b6b)", minHeight: "20px" } }, s.notice);
const serverLine = (s: OnlineSession) => h("div.small.muted", null, `Server: ${s.url.replace(/^wss?:\/\//, "")}`);

/** Sign in, or make an account with an invite link's code from a friend's Kingdom. */
export function signIn(stack: MenuStack, s: OnlineSession, next: () => Screen): Screen {
  const email = text("email", "email", "Email"), pass = text("password", "password", "Password");
  const name = text("name", "text", "Your name"), invite = text("invite", "text", "Invite code");
  const makeNew = h("div.col", { hidden: true, style: { gap: "10px" } }, field("Your name", name), field("Invite code", invite));
  const msg = note(s);
  const go = async (create: boolean) => {
    const ok = create ? await s.register(invite.value, email.value, name.value, pass.value) : await s.signIn(email.value, pass.value);
    if (ok) stack.replace(next()); else msg.textContent = s.notice;
  };
  const toggle = h("button.btn", { "data-f": true, onclick: () => { makeNew.hidden = !makeNew.hidden; toggle.textContent = makeNew.hidden ? "Make an account" : "Back to sign in"; submit.textContent = makeNew.hidden ? "Sign in" : "Make the account"; } }, "Make an account");
  const submit = h("button.btn.primary", { "data-f": true, onclick: () => go(!makeNew.hidden) }, "Sign in");
  const el = h("div.col", { style: { gap: "12px", maxWidth: "420px" } },
    h("div.small.muted", null, "Kingdom Fighters is in a private test: you need an invite from a friend's Kingdom to make an account."),
    field("Email", email), field("Password", pass), makeNew, msg, h("div.row", null, submit, toggle), serverLine(s));
  el.addEventListener("keydown", (e) => { if ((e as KeyboardEvent).key === "Enter" && (e.target as HTMLElement).tagName === "INPUT") void go(!makeNew.hidden); });
  return { title: "Online", el, focus: "input", hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}

/** Your Kingdoms as cards; found one, or join with a code. */
export function kingdoms(stack: MenuStack, s: OnlineSession, enter: (k: KingdomRow) => Promise<void>): Screen {
  const list = h("div.col");
  const msg = note(s);
  const code = text("invite", "text", "Invite code"), found = text("kingdom", "text", "Name of the new Kingdom");
  const fill = () => {
    list.replaceChildren(...(s.kingdoms.length ? s.kingdoms.map((k) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" }, onclick: () => void enter(k) },
      icon("castle_keep", "lg"), h("div.grow", null, h("div", { style: { font: "600 18px Cinzel" } }, k.name), h("div.small.muted", null, `${k.members} members · ${k.role === "admin" ? "admin" : "player"}`)),
      h("span", { style: { color: k.online ? "var(--up)" : "#9a9298" } }, k.online ? `● ${k.online} online` : "Enter"))) : [h("div.muted", null, "You are in no Kingdom yet. Found one, or join with a friend's invite code.")]));
    msg.textContent = s.notice;
  };
  fill();
  s.onChange = fill;
  const el = h("div.col", null, h("div.row", null, h("div.grow.small.muted", null, `Signed in as ${s.name}`), h("button.btn", { "data-f": true, onclick: () => { s.signOut(); stack.replace(signIn(stack, s, () => kingdoms(stack, s, enter))); } }, "Sign out")),
    sec("Your Kingdoms"), list, msg,
    sec("Found a Kingdom"), h("div.row", null, found, h("button.btn", { "data-f": true, onclick: async () => { if (found.value.trim() && await s.found(found.value)) found.value = ""; fill(); } }, "Found")),
    sec("Join with a code"), h("div.row", null, code, h("button.btn", { "data-f": true, onclick: async () => { if (await s.joinWithInvite(code.value)) code.value = ""; fill(); } }, "Join")));
  return { title: "Online Kingdoms", el, onBack: () => { s.onChange = () => {}; }, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}

/** The Kingdom's room: who is in it, an invite for friends, and the doors that take the party out together. */
export function room(stack: MenuStack, s: OnlineSession): Screen {
  const k = s.kingdom!;
  const players = h("div.row", { style: { flexWrap: "wrap" } });
  const status = h("div.small", { style: { minHeight: "20px", color: "var(--grace, #e8b84a)" } });
  const inviteBox = h("b", { style: { letterSpacing: ".15em" } }, "");
  const names: Record<string, string> = { dungeon: "Crypt dungeon", survivors: "Survivors", world: "Open World", siege: "Siege" };
  const doors = h("div.row", { style: { flexWrap: "wrap" } }), goRow = h("div.row");
  const level = () => Math.max(1, Math.min(30, s.room!.sheet.level));
  const drawDoors = () => {
    doors.replaceChildren(...Object.keys(names).map((d) => h("button.btn" + (s.door === d ? ".primary" : ""), { "data-f": true, onclick: () => { status.textContent = ""; s.stand(d); drawDoors(); } }, names[d])),
      h("button.btn", { "data-f": true, title: "Stand on the left mark of the tiltyard", onclick: () => { s.duelMark(0); drawDoors(); } }, "Duel: left mark"),
      h("button.btn", { "data-f": true, title: "Stand on the right mark: the duel starts when both are taken", onclick: () => { s.duelMark(1); drawDoors(); } }, "Duel: right mark"));
    goRow.replaceChildren(...(s.door ? [h("span.small", null, `At the ${names[s.door]} gate: ${s.standing(s.door)} here.`),
      h("button.btn.primary", { "data-f": true, onclick: () => { s.go(level()); setTimeout(() => { status.textContent = s.refusal(); }, 700); } }, "Go together")] : [h("span.small.muted", null, "Step to a gate first; friends step there too.")]));
  };
  drawDoors();
  const refresh = () => {
    const ps = s.players();
    players.replaceChildren(...ps.map((p) => h("div.slot" + (p.me ? ".host" : ""), { style: { color: "inherit" } }, icon("archetypes_barbarian", "lg"), h("div", null, p.name), h("div.small.muted", null, p.me ? `Level ${p.level} · you` : `Level ${p.level}`))));
    drawDoors();
    if (s.status === "reconnecting") status.textContent = `Connection lost. Trying again (${s.attempts + 1})...`;
    else if (s.status === "gone") status.textContent = "Connection lost. Go back and enter the Kingdom again.";
    else if (s.notice === "Connection won back.") status.textContent = s.notice;
    else if (s.doing() && !status.textContent) status.textContent = "Setting off...";
  };
  refresh();
  s.onChange = refresh;
  void s.invite(k.code).then((t) => { inviteBox.textContent = t; });
  const el = h("div.col", null,
    h("div.row", null, h("div.grow", null, h("div.small.muted", null, "Kingdom"), h("div", { style: { font: "600 22px Cinzel" } }, k.name)),
      h("div.panel.row", null, h("span.small.muted", null, "Invite a friend"), inviteBox)),
    sec("In the courtyard"), players, status,
    sec("Go out together"), doors, goRow,
    h("div.small.muted", null, "Anyone in the room can join: the one who asks is the owner of the fight and decides the monsters."));
  return { title: k.name, el, onBack: () => { s.leave(); s.onChange = () => {}; }, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Leave" }] };
}
