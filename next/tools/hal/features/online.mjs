// Online: two real browser pages and a local Node game server (never the live one), through the checks that already exist
// (tools/online_ui.ts, tools/courtyard_room.ts, tools/online_browser.ts). Hal runs each as its own process, one at a time (they share
// ports), and takes their screenshots into the report. Plus the shared castle's signs, which need no server.
import { spawn } from "node:child_process";
import { mkdirSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { menu } from "./shared.js";

function tool(t, script, env = {}, seconds = 200) {
  const shots = join(t.env.out, "online", t.feature.id);
  mkdirSync(shots, { recursive: true });
  return new Promise((done) => {
    const child = spawn(process.platform === "win32" ? "npx.cmd" : "npx", ["--yes", "tsx", script], { cwd: t.env.nextRoot, env: { ...process.env, KF_PARKED: "none", ...env, KF_SHOTS: shots }, shell: process.platform === "win32" });
    let out = "";
    const add = (d) => { out += d; };
    child.stdout.on("data", add); child.stderr.on("data", add);
    const timer = setTimeout(() => { out += "\n(Hal stopped it: too long)"; child.kill("SIGKILL"); }, seconds * 1000);
    child.on("close", (code) => {
      clearTimeout(timer);
      const lines = out.split("\n").map((l) => l.trim()).filter(Boolean);
      for (const f of readdirSync(shots).filter((n) => n.endsWith(".png")).sort()) t.adopt(f.replace(/^online_ui_|\.png$/g, ""), join(shots, f));
      done({ code, lines, ok: code === 0 && lines.includes("ok") });
    });
  });
}
const online = (id, title, script, env, what, covers) => ({
  id, area: "online", title, alone: "online", timeout: 260, slow: true, covers,
  async run(t) {
    const r = await tool(t, script, env);
    for (const l of r.lines.filter((l) => !/^npm (warn|notice)/i.test(l)).slice(-12)) t.note(l.slice(0, 240));
    const errs = r.lines.filter((l) => /page\d (error|console):|ERRORS|FAILED/.test(l) && !/Failed to load resource/.test(l));
    t.ok(r.ok, what, `exit ${r.code}: ${r.lines.slice(-3).join(" / ").slice(0, 300)}`);
    for (const e of errs.slice(0, 5)) t.ok(false, "no page error during the check", e.slice(0, 240));
    t.summary = r.ok ? "ok" : "did not finish";
  },
});

export default [
  online("online.friend_link", "Online: an account, a Kingdom, a friend joins by link, the party clears the Crypt", "tools/online_ui.ts", { MODE: "dungeon" },
    "sign up, found a Kingdom, a guest joins by the friend link, both go down the Crypt, the result card pays and leads back to the room",
    { pages: ["online.html"], systems: ["online_room", "friend_links", "guest_accounts", "online_dungeon", "accounts", "kingdoms"] }),
  online("online.guest_keeps", "Online: a guest follows the link again and keeps the account", "tools/online_ui.ts", { MODE: "dungeon", LINK: "1" },
    "a second visit of the link goes straight into the room; the guest turns into a kept account", { systems: ["friend_links", "guest_accounts"] }),
  online("online.survivors", "Online: the party plays Survivor together", "tools/online_ui.ts", { MODE: "survivors" }, "both pages run one Survivor run and the result is paid", { systems: ["online_survivors"] }),
  online("online.survivor_cards", "Online: a Survivor card is picked in a party", "tools/online_ui.ts", { MODE: "survivors", CARDS: "1" }, "the card pick shows and is taken", { systems: ["online_survivors", "survivor_cards"] }),
  online("online.world", "Online: the party walks an Open World land", "tools/online_ui.ts", { MODE: "world" }, "both pages run the land", { systems: ["online_world"] }),
  online("online.siege", "Online: the party fights a siege", "tools/online_ui.ts", { MODE: "siege" }, "both pages run the siege and the result is shown", { systems: ["online_siege"] }),
  online("online.duel", "Online: two friends duel in the pit", "tools/online_ui.ts", { MODE: "duel" }, "both step on a mark, the duel runs and ends with a result", { systems: ["online_duel"] }),
  online("online.connection_lost", "Online: a lost connection is won back", "tools/online_ui.ts", { MODE: "dungeon", DROP: "1" }, "the room is entered again by itself after the connection drops", { systems: ["reconnect"] }),
  online("online.courtyard_room", "Online: the walkable courtyard is the Kingdom's room, the Gatekeeper takes the party down", "tools/courtyard_room.ts", {},
    "two members see each other walk in kingdom.html and go down a dungeon together", { systems: ["courtyard_room"] }),
  online("online.wire", "Online: the wire check (co-op descent and a rollback duel, no menus)", "tools/online_browser.ts", {}, "the descent and the duel run on both pages", { systems: ["netcode"] }),
  {
    id: "castle.shared", area: "online", title: "The shared castle: signs, trophies, friends at work, the deeds board",
    covers: { systems: ["shared_castle", "deeds_board"] },
    async run(t) {
      const { LIVED_IN } = await import("../../shared_castle_shots.mjs");
      const p = await t.open("kingdom.html?fresh=1&class=cleric&level=12&first=0");
      await t.ready(p);
      const empty = await p.evaluate(() => window.__kingdom.signs?.signs.length ?? 0);
      await p.evaluate((realm) => window.__kingdom.showKingdom(realm), LIVED_IN);
      await p.waitForTimeout(1500);
      const signs = await p.evaluate(() => (window.__kingdom.signs?.signs ?? []).map((s) => ({ kind: s.kind, title: s.title, line: s.line, at: s.at ?? s.pos ?? null })));
      t.ok(signs.length > empty, `a lived-in Kingdom shows more signs than an empty one (${signs.length} against ${empty})`);
      t.ok(signs.some((s) => /Ana|Rui|Marta/.test(s.line + s.title)), "the signs name the members who did the work", JSON.stringify(signs.slice(0, 4)));
      for (const at of [[-720, -330], [0, 120]]) { await p.evaluate((a) => window.__kingdom.scene.hold({ x: a[0], y: a[1] }), at); await p.waitForTimeout(1500); await t.shot(p, at[0] ? "yards" : "square"); }
      // The deeds board: stand by it and press Interact.
      const board = signs.find((s) => s.kind === "board");
      if (t.ok(board, "the castle has its deeds board", signs.map((s) => s.kind).join(","))) {
        const r = await p.evaluate(() => { const m = window.__kingdom, b = m.signs.signs.find((s) => s.kind === "board"); const at = b.at ?? b.pos ?? b; m.scene.hold({ x: at.x, y: at.y + 24 }); let opened = false; for (const dy of [24, 40, 8, -24]) { m.scene.hold({ x: at.x, y: at.y + dy }); if (m.scene.spot()) continue; window.__hal.interact(2); if (document.querySelector(".kf-menu:not([hidden])")) { opened = true; break; } } return { opened, at }; });
        await p.waitForTimeout(300);
        const m = await menu(p);
        t.ok(r.opened && m, "Interact at the board opens the Kingdom's deeds", JSON.stringify(r));
        if (m) { t.ok(/Ana|Rui|Marta/.test(m.text), "the deeds name who did them", m.text.slice(0, 160)); await t.shot(p, "deeds"); }
      }
      t.summary = `${signs.length} signs`;
    },
  },
];
