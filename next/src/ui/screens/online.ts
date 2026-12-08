// Online: sign in or make an account, your Kingdoms, and the Kingdom's room with the friends in it. The screens read an OnlineSession
// (src/online/session.ts) and never touch the netcode. Same look and rules as the other menus: mouse, pad, keyboard and touch.
import { h, icon } from "../dom";
import { sec } from "../kit";
import type { MenuStack, Screen } from "../stack";
import type { OnlineSession, KingdomRow, LinkInfo } from "../../online/session";
import { CLASSES } from "../../modes/registry";
import { isModeParked } from "../../modes/parked";

/** `.col` and `.row` set `display:flex`, which beats the browser's `[hidden]` rule: a hidden form (the sign-up fields, the recovery box, the
 *  guest's Keep card) showed for everybody. One rule makes `hidden` hold inside the menus. */
if (typeof document !== "undefined" && !document.getElementById("kf-hidden-rule")) {
  const st = document.createElement("style"); st.id = "kf-hidden-rule"; st.textContent = ".kf-menu [hidden] { display: none !important; }";
  document.head.append(st);
}

/** A player's class as its picture (the class's weapon, as on the title's class picker); the keep when the class is not known. */
const classIcon = (classId: string) => {
  const art = CLASSES.find((c) => c.id === classId)?.icon.replace(/^art\/icons\//, "").replace(/\.png$/, "");
  return art ? icon(art, "lg") : icon("castle_keep", "lg");
};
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
  let busy = false;
  const go = async (create: boolean) => {
    // Say what is missing here instead of sending a request the server refuses; one request at a time.
    const missing = !email.value.trim() ? "Type your email." : !pass.value ? "Type your password." : create && !name.value.trim() ? "Type your name." : create && !invite.value.trim() ? "Type the invite code a friend gave you." : "";
    if (missing) { msg.textContent = missing; return; }
    if (busy) return;
    busy = true; submit.setAttribute("disabled", ""); msg.textContent = "";
    try { await send(create); } finally { busy = false; submit.removeAttribute("disabled"); }
  };
  const send = async (create: boolean) => {
    const ok = create ? await s.register(invite.value, email.value, name.value, pass.value) : await s.signIn(email.value, pass.value);
    if (ok) stack.replace(next()); else msg.textContent = s.notice;
  };
  const toggle = h("button.btn", { "data-f": true, onclick: () => { makeNew.hidden = !makeNew.hidden; toggle.textContent = makeNew.hidden ? "Make an account" : "Back to sign in"; submit.textContent = makeNew.hidden ? "Sign in" : "Make the account"; } }, "Make an account");
  const submit = h("button.btn.primary", { "data-f": true, onclick: () => go(!makeNew.hidden) }, "Sign in");
  // Lost the password: the recovery key written down when the account was made, or a code mailed to the address (when the server can mail).
  const secret = text("secret", "text", "Recovery key or mailed code"), fresh = text("newpassword", "password", "New password");
  fresh.autocomplete = "new-password";
  const recoverBox = h("div.col", { hidden: true, "data-recover": true, style: { gap: "10px" } }, field("Recovery key or mailed code", secret), field("New password", fresh),
    h("div.row", { style: { flexWrap: "wrap" } },
      h("button.btn", { "data-f": true, "data-act": "key", onclick: () => void recover("key") }, "Use my recovery key"),
      h("button.btn", { "data-f": true, "data-act": "mail", onclick: () => void recover("mail") }, "Mail me a code"),
      h("button.btn", { "data-f": true, "data-act": "code", onclick: () => void recover("code") }, "Use the mailed code")));
  const recover = async (how: "key" | "mail" | "code") => {
    if (!email.value.trim()) { msg.textContent = "Type your email."; return; }
    if (how === "mail") { await s.forgot(email.value); msg.textContent = s.notice; return; }
    if (!secret.value.trim()) { msg.textContent = "Type your recovery key or the mailed code."; return; }
    if (!fresh.value) { msg.textContent = "Type a new password."; return; }
    const ok = how === "key" ? await s.recover(email.value, secret.value, fresh.value) : await s.reset(email.value, secret.value, fresh.value);
    if (ok) stack.replace(next()); else msg.textContent = s.notice;
  };
  const lost = h("button.btn", { "data-f": true, "data-lost": true, onclick: () => { recoverBox.hidden = !recoverBox.hidden; lost.textContent = recoverBox.hidden ? "Lost my password" : "Hide"; } }, "Lost my password");
  const el = h("div.col", { style: { gap: "12px", maxWidth: "420px" } },
    h("div.small.muted", null, "Kingdom Fighters is in a private test: you need an invite from a friend's Kingdom to make an account."),
    field("Email", email), field("Password", pass), makeNew, msg, h("div.row", null, submit, toggle, lost), recoverBox, serverLine(s));
  el.addEventListener("keydown", (e) => { if ((e as KeyboardEvent).key === "Enter" && (e.target as HTMLElement).tagName === "INPUT") void go(!makeNew.hidden); });
  return { title: "Online", el, focus: "input", hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}

/** A friend link opened by someone who is not signed in: who invites, to which Kingdom, a name and one button. `play` takes the name. */
export function welcome(s: OnlineSession, info: LinkInfo, defaultName: string, play: (name: string) => Promise<boolean>, haveAccount: () => void): Screen {
  const name = text("name", "text", "Your name");
  name.value = defaultName;
  name.maxLength = 24;
  const msg = note(s);
  const go = async () => {
    join.disabled = true;
    const ok = await play(name.value.trim() || "Friend");
    if (!ok) { join.disabled = false; msg.textContent = s.notice; }
  };
  const join = h("button.btn.primary", { "data-f": true, "data-join": true, style: { fontSize: "20px", padding: "14px 22px" }, onclick: () => void go() }, `Join ${info.kingdomName}`) as HTMLButtonElement;
  const el = h("div.col", { style: { gap: "14px", maxWidth: "440px" } },
    h("div.row", null, icon("castle_keep", "lg"), h("div.grow", null,
      h("div.small.muted", null, info.by ? `${info.by} invites you to the Kingdom` : "You are invited to the Kingdom"),
      h("div", { style: { font: "600 26px Cinzel" } }, info.kingdomName))),
    field("Your name", name), join, msg,
    h("div.row", null, h("button.btn", { "data-f": true, onclick: haveAccount }, "I have an account")),
    h("div.small.muted", null, "You play right away. You can add an email later to keep your account on other devices."));
  el.addEventListener("keydown", (e) => { if ((e as KeyboardEvent).key === "Enter" && (e.target as HTMLElement).tagName === "INPUT") void go(); });
  return { title: "Join your friends", el, focus: "[data-join]", hints: [{ key: "A", label: "Join" }, { key: "B", label: "Back" }] };
}

/** The quest log's Friends list counts a link handed out (docs/design/quests.md); nothing without a saved character. */
function noteFriendLink(): void {
  // Loaded on demand: this screen stays free of the game's data.
  void import("../../client/local_save").then((m) => { const sv = m.loadSave(); if (sv && sv.sheet.note_quest("friend_link")) m.writeSave(sv); }).catch(() => { /* no save on this page */ });
}

/** Hands a link to the player's friends: the phone's share sheet, else the clipboard; "shown" when neither worked (the page shows the link). */
export async function handOver(url: string, title: string): Promise<"shared" | "copied" | "shown"> {
  const nav: any = navigator;
  try {
    if (nav.share && matchMedia("(pointer: coarse)").matches) { await nav.share({ title, text: `Join my Kingdom, ${title}, in Kingdom Fighters`, url }); return "shared"; }
  } catch { /* closed the sheet, or not allowed: copy instead */ }
  try { await nav.clipboard.writeText(url); return "copied"; } catch { return "shown"; }
}

/** Your Kingdoms as cards; found one, or join with a code. */
export function kingdoms(stack: MenuStack, s: OnlineSession, enter: (k: KingdomRow) => Promise<void>): Screen {
  const list = h("div.col");
  const msg = note(s);
  const code = text("invite", "text", "Invite code"), found = text("kingdom", "text", "Name of the new Kingdom");
  const fill = () => {
    list.replaceChildren(...(s.kingdoms.length ? s.kingdoms.map((k) => h("button.row.panel", { "data-f": true, style: { color: "inherit", textAlign: "left" }, onclick: () => void enter(k) },
      icon("castle_keep", "lg"), h("div.grow", null, h("div", { style: { font: "600 18px Cinzel" } }, k.name), h("div.small.muted", null, `${k.members} ${k.members === 1 ? "member" : "members"} · ${k.role === "admin" ? "admin" : "player"}`)),
      h("span", { style: { color: k.online ? "var(--up)" : "#9a9298" } }, k.online ? `● ${k.online} online` : "Enter"))) : [h("div.muted", null, "You are in no Kingdom yet. Found one, or join with a friend's invite code.")]));
    msg.textContent = s.notice;
  };
  fill();
  s.onChange = fill;
  // A guest (came in by a friend link) keeps the account with an email and a password.
  const keepMail = text("email", "email", "Email"), keepPass = text("password", "password", "Password (8 or more)");
  keepPass.autocomplete = "new-password";
  const keepBox = h("div.col", { hidden: !s.guest, "data-keep": true });
  const who = h("div.grow.small.muted", null, s.guest ? `Playing as ${s.name} (guest)` : `Signed in as ${s.name}`);
  const keepRow = h("div.row", { style: { flexWrap: "wrap" } }, keepMail, keepPass, h("button.btn", { "data-f": true, onclick: async () => {
    const key = await s.keep(keepMail.value, keepPass.value);
    if (!key) { msg.textContent = s.notice; return; }
    who.textContent = `Signed in as ${s.name}`;
    keepBox.replaceChildren(sec("Account kept"), h("div", null, "Write down your recovery key: ", h("b", { style: { letterSpacing: ".1em", userSelect: "all" } }, key)),
      h("div.small.muted", null, "It resets your password if you ever lose it."));
  } }, "Keep"));
  keepBox.append(sec("Keep this account"), h("div.small.muted", null, "You are playing as a guest in this browser. Add an email and a password to play on any device."), keepRow);
  // A recovery key the server just gave (a new account, a recovery) is shown once.
  const keyShown = h("div.col", { hidden: !s.pendingKey, "data-recovery-key": true });
  const showKey = () => keyShown.replaceChildren(sec("Your recovery key"), h("div", null, "Write it down: it gets you back in if you lose your password. ", h("b", { style: { letterSpacing: ".1em", userSelect: "all" } }, s.pendingKey)),
    h("button.btn", { "data-f": true, "data-act": "keyok", onclick: () => { s.pendingKey = ""; keyShown.hidden = true; keyShown.replaceChildren(); } }, "I wrote it down"));
  if (s.pendingKey) showKey();
  const press = (input: HTMLInputElement, btn: () => HTMLElement | null) => input.addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); btn()?.click(); } });
  press(found, () => found.parentElement?.querySelector("button") ?? null);
  press(code, () => code.parentElement?.querySelector("button") ?? null);
  const el = h("div.col", null, keyShown, h("div.row", null, who, h("button.btn", { "data-f": true, onclick: (e: Event) => {
      // A guest has no way back in: ask once before throwing the account away.
      const b = e.currentTarget as HTMLButtonElement;
      if (s.guest && !b.dataset.sure) { b.dataset.sure = "1"; b.textContent = "Sign out and lose this guest account?"; return; }
      s.signOut(); stack.replace(signIn(stack, s, () => kingdoms(stack, s, enter)));
    } }, "Sign out")),
    sec("Your Kingdoms"), list, msg, keepBox,
    sec("Found a Kingdom"), h("div.row", null, found, h("button.btn", { "data-f": true, onclick: async () => { if (!found.value.trim()) { msg.textContent = "Type a name for the new Kingdom."; return; } if (await s.found(found.value)) found.value = ""; fill(); } }, "Found")),
    sec("Join with a code"), h("div.row", null, code, h("button.btn", { "data-f": true, onclick: async () => { if (!code.value.trim()) { msg.textContent = "Type the invite code a friend gave you."; return; } if (await s.joinWithInvite(code.value)) code.value = ""; fill(); } }, "Join")));
  return { title: "Online Kingdoms", el, onBack: () => { s.onChange = () => {}; }, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}

/** The Kingdom's room: who is in it, an invite for friends, and the doors that take the party out together. */
export function room(stack: MenuStack, s: OnlineSession): Screen {
  const k = s.kingdom!;
  const before = s.onChange; // the Kingdoms page's redraw, put back when the player leaves the room
  const players = h("div.row", { style: { flexWrap: "wrap" } });
  const status = h("div.small", { style: { minHeight: "20px", color: "var(--grace, #e8b84a)" } });
  // One button brings friends in: it hands over the Kingdom's link (with the gate the player stands at, so the party gathers there).
  const linkBox = h("input", { readOnly: true, hidden: true, "data-link": true, onfocus: () => linkBox.select(),
    style: { width: "100%", boxSizing: "border-box", padding: "8px 10px", background: "#1a1418", border: "1px solid #463e52", borderRadius: "8px", color: "#ecdfc4", font: "14px Inter,system-ui,sans-serif" } }) as HTMLInputElement;
  const inviteLabel = "Invite friends";
  const inviteBtn = h("button.btn.primary", { "data-f": true, "data-invite": true, title: "Copies a link: a friend who opens it stands in this courtyard", onclick: async () => {
    const url = await s.shareLink(location.href);
    if (!url) { status.textContent = s.notice; return; }
    linkBox.value = url; linkBox.hidden = false;
    const how = await handOver(url, k.name);
    noteFriendLink();
    inviteBtn.textContent = how === "copied" ? "Link copied" : how === "shared" ? "Link sent" : "Copy the link below";
    setTimeout(() => { inviteBtn.textContent = inviteLabel; }, 2500);
  } }, icon("menu/join_party", "sm"), inviteLabel) as HTMLButtonElement;
  const names: Record<string, string> = { dungeon: "Crypt dungeon", survivors: "Survivors", world: "Open World", siege: "Siege" };
  const doors = h("div.row", { style: { flexWrap: "wrap" } }), goRow = h("div.row");
  // Parties that are already out: one button goes after them.
  const out = h("div.col", { hidden: true, "data-runs": true });
  let outKey = "";
  const drawOut = () => {
    const runs = s.doing() ? [] : s.runs();
    const key = runs.map((r) => `${r.id}:${r.free}:${r.names.join(",")}`).join("|");
    if (key === outKey) return;
    outKey = key;
    out.hidden = runs.length === 0;
    out.replaceChildren(sec("Friends are out"), ...runs.map((r) => h("button.btn.primary", { "data-f": true, "data-run": String(r.id), style: { alignSelf: "flex-start" },
      onclick: () => { status.textContent = ""; s.joinRun(r); setTimeout(() => { if (!s.doing()) status.textContent = s.refusal(); }, 1500); } },
      `Join ${r.names.join(", ") || "them"}: ${names[r.door]}`)));
  };
  const level = () => Math.max(1, Math.min(30, s.room!.sheet.level));
  // Redrawn only when what it shows changed: rebuilt every half second, the focused door or "Go together" was replaced under a pad or keyboard player
  // and the focus jumped to another button.
  let doorsKey = "", goKey = "";
  const drawDoors = () => {
    const nowDoors = String(s.door);
    if (nowDoors !== doorsKey) { doorsKey = nowDoors; paintDoors(); }
    if (nowDoors !== goKey) { goKey = nowDoors; paintGo(); }
    if (s.door) goText.textContent = `At the ${names[s.door]} gate: ${s.standing(s.door)} here.`; // the count moves as friends step in, the button stays
  };
  const goText = h("span.small");
  const paintDoors = () => {
    doors.replaceChildren(...Object.keys(names).filter((d) => !(d === "siege" && isModeParked("battles"))).map((d) => h("button.btn" + (s.door === d ? ".primary" : ""), { "data-f": true, onclick: () => { status.textContent = ""; s.stand(d); drawDoors(); } }, names[d])),
      ...(isModeParked("duel") ? [] : [h("button.btn", { "data-f": true, title: "Stand on the left mark of the tiltyard", onclick: () => { s.duelMark(0); drawDoors(); } }, "Duel: left mark"),
      h("button.btn", { "data-f": true, title: "Stand on the right mark: the duel starts when both are taken", onclick: () => { s.duelMark(1); drawDoors(); } }, "Duel: right mark")]));
  };
  const paintGo = () => {
    goRow.replaceChildren(...(s.door ? [goText,
      h("button.btn.primary", { "data-f": true, onclick: () => { s.go(level()); setTimeout(() => { status.textContent = s.refusal(); }, 700); } }, "Go together")] : [h("span.small.muted", null, "Step to a gate first; friends step there too.")]));
  };
  drawDoors();
  // Members with roles. Admins kick and make a new invite code; the owner also promotes and demotes (the server decides who may).
  const memberBox = h("div.col", { "data-members": true });
  const isAdmin = k.role === "admin";
  const drawMembers = async () => {
    const ms = await s.members(k.code);
    const myOwner = ms.some((m) => m.me && m.owner);
    memberBox.replaceChildren(...ms.map((m) => h("div.row.panel", { "data-member": m.name },
      h("div.grow", null, h("span", { style: { font: "600 16px Cinzel" } }, m.name), h("span.small.muted", null, ` ${m.owner ? "owner" : m.role}${m.online ? " · here" : ""}`)),
      ...(myOwner && !m.owner && !m.me ? [h("button.btn", { "data-f": true, "data-act": "role", onclick: async () => { await s.setRole(k.code, m.id, m.role === "admin" ? "player" : "admin"); status.textContent = s.notice; void drawMembers(); } }, m.role === "admin" ? "Make player" : "Make admin")] : []),
      ...(isAdmin && !m.owner && !m.me && (myOwner || m.role !== "admin") ? [h("button.btn", { "data-f": true, "data-act": "kick", onclick: async () => { await s.kick(k.code, m.id); status.textContent = s.notice; void drawMembers(); } }, "Kick")] : []))),
      ...(isAdmin ? [h("div.row", null, h("button.btn", { "data-f": true, "data-act": "newcode", onclick: async () => {
        const c = await s.invite(k.code);
        codeLine.textContent = c ? `New invite code: ${c}` : s.notice;
      } }, "New invite code"), codeLine)] : []));
  };
  const codeLine = h("b", { "data-code": true, style: { letterSpacing: ".08em", userSelect: "all" } });
  void drawMembers();
  let seen = "";
  const refresh = () => {
    const ps = s.players();
    // Who is a member, and who is here, change when a friend walks in or out: the list is asked for again then (it was drawn once, so a friend who joined never showed).
    const who = ps.map((p) => p.id).sort().join(",");
    if (seen !== "" && who !== seen) void drawMembers();
    seen = who || "-";
    players.replaceChildren(...ps.map((p) => h("div.slot" + (p.me ? ".host" : ""), { style: { color: "inherit" } }, classIcon(p.classId), h("div", null, p.name), h("div.small.muted", null, p.me ? `Level ${p.level} · you` : `Level ${p.level}`))));
    drawDoors();
    drawOut();
    if (s.status === "reconnecting") status.textContent = `Connection lost. Trying again (${s.attempts + 1})...`;
    else if (s.status === "gone") status.textContent = s.notice && s.notice !== "The connection was lost." ? s.notice : "Connection lost. Go back and enter the Kingdom again.";
    else if (s.notice === "Connection won back.") status.textContent = s.notice;
    else if (status.textContent === "Connection won back.") status.textContent = "";
    else if (s.doing() && !status.textContent) status.textContent = "Setting off...";
    else if (!s.doing() && status.textContent === "Setting off...") status.textContent = "";
  };
  refresh();
  s.onChange = refresh;
  const el = h("div.col", null,
    h("div.row", null, h("div.grow", null, h("div.small.muted", null, "Kingdom"), h("div", { style: { font: "600 22px Cinzel" } }, k.name)),
      h("button.btn", { "data-f": true, "data-walk": true, title: "Opens the walkable courtyard: your friends walk in it, and the Gatekeeper takes the party down", onclick: () => {
        const to = new URL("kingdom.html", location.href), server = new URL(location.href).searchParams.get("kf_server");
        if (server) to.searchParams.set("kf_server", server);
        s.leave(); location.href = to.toString();
      } }, "Walk into the courtyard"), inviteBtn),
    linkBox,
    sec("In the courtyard"), players, status,
    out,
    sec("Members"), memberBox,
    sec("Go out together"), doors, goRow,
    h("div.small.muted", null, "Anyone in the room can join: the one who asks is the owner of the fight and decides the monsters."));
  return { title: k.name, el, onBack: () => { s.leave(); s.onChange = before; void s.loadKingdoms(); }, hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Leave" }] };
}
