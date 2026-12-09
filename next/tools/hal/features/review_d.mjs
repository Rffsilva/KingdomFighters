// UI review 2026-12-09, batch 3, helper D: the Trainer's Reset points and Auto-spend, the Kingdom Bank's Gear tab, the Helper's lesson list.
import { menu, closeMenus } from "./shared.js";

const body = ".kf-menu:not([hidden]) .body";
async function open(t, p, spot) {
  const w = await p.evaluate((s) => window.__hal.use(s), spot);
  await p.waitForTimeout(300);
  const m = await menu(p);
  t.ok(w?.spot === spot && m, `${spot}: walked there and opened "${m?.title ?? ""}"`, JSON.stringify(w));
}
async function leave(p) { await closeMenus(p); await p.waitForTimeout(200); }
const text = (p, sel) => p.evaluate((s) => document.querySelector(s)?.textContent ?? "", sel);
const stats = (p) => p.$$eval(`${body} .setrow > b`, (bs) => bs.map((b) => Number(b.textContent)));
const sheetStats = (p) => p.evaluate(() => [...window.__kingdom.save.sheet.stats].map(Number));

export default [
  {
    id: "menu.review_d_trainer", area: "menus", title: "Trainer: Reset points to a draft at 0, Recommended, Confirm; Auto-spend spends the points owed", timeout: 180,
    covers: { systems: ["trainer", "auto_spend"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await open(t, p, "trainer");
      const owed = Number(await text(p, `${body} .row .big`));
      // Put two points on by hand so the reset has something to take back.
      const plus = p.locator(`${body} .setrow button.btn`);
      if (owed >= 2) { await plus.nth(0).click(); await plus.nth(0).click(); await p.waitForTimeout(100); }
      const before = await sheetStats(p), spent = before.reduce((a, b) => a + b, 0);
      t.ok(spent > 0, `the fighter has stat points spent (${spent})`);
      await p.locator(`${body} [data-reset]`).click(); await p.waitForTimeout(150);
      const total = Number(await text(p, `${body} [data-left]`));
      t.ok(total >= spent && (await stats(p)).length === 6 && (await stats(p)).every((v) => v === 0), `Reset points opens a draft with every stat at 0 and ${total} points to spend`);
      await t.shot(p, "reset");
      await p.locator(`${body} [data-i="0"]`).click(); await p.locator(`${body} [data-i="0"]`).click(); await p.waitForTimeout(100);
      t.ok((await stats(p))[0] === 2 && Number(await text(p, `${body} [data-left]`)) === total - 2, "+ spends a point of the draft");
      await p.locator(`${body} [data-minus="0"]`).click(); await p.waitForTimeout(100);
      t.ok((await stats(p))[0] === 1, "- takes one back");
      t.ok(JSON.stringify(await sheetStats(p)) === JSON.stringify(before), "the character's own stats do not change before Confirm");
      await p.locator(`${body} [data-recommended]`).click(); await p.waitForTimeout(100);
      t.ok(Number(await text(p, `${body} [data-left]`)) === 0 && (await stats(p)).reduce((a, b) => a + b, 0) === total, "Recommended spends all that is left");
      await p.locator(`${body} [data-confirm]`).click(); await p.waitForTimeout(200);
      const after = await sheetStats(p);
      t.ok(after.reduce((a, b) => a + b, 0) === total && (await text(p, `${body} [data-say]`)).length > 0, `Confirm writes the stats (${after.join("/")}) and returns to the Trainer`);
      // Back drops the draft.
      await p.locator(`${body} [data-reset]`).click(); await p.waitForTimeout(100);
      await p.keyboard.press("Escape"); await p.waitForTimeout(150);
      t.ok(!!(await menu(p)) && (await p.locator(`${body} [data-reset]`).count()) === 1 && JSON.stringify(await sheetStats(p)) === JSON.stringify(after), "B drops the draft and stays in the Trainer, stats unchanged");
      // Auto-spend: take the points back, then switch it on.
      await p.evaluate(() => { const s = window.__kingdom.save.sheet; s.stats = s.stats.map(() => 0); });
      await leave(p); await open(t, p, "trainer");
      const free0 = Number(await text(p, `${body} .row .big`));
      t.ok(free0 > 0, `${free0} points are owed`);
      await p.locator(`${body} [data-auto]`).click(); await p.waitForTimeout(200);
      const line = await text(p, `${body} [data-say]`);
      t.ok(Number(await text(p, `${body} .row .big`)) === 0 && /^Auto-spend put \d+ stat points? on the .+ build\.$/.test(line), `turning Auto-spend on spends them: "${line}"`);
      t.ok((await p.evaluate(() => window.__kingdom.save.sheet.auto_spend)) === true, "the switch is saved in the sheet");
      // A level that arrives later is spent when the Trainer opens.
      await p.evaluate(() => { window.__kingdom.save.sheet.level += 1; });
      await leave(p); await open(t, p, "trainer");
      t.ok(Number(await text(p, `${body} .row .big`)) === 0 && /^Auto-spend put/.test(await text(p, `${body} [data-say]`)), "the next level's points are spent on opening");
      t.summary = `reset ${total} points, auto-spent ${free0}`;
    },
  },
  {
    id: "menu.review_d_bank", area: "menus", title: "Kingdom Bank: the Gear tab moves a piece into the bank and back, the count line changes", timeout: 180,
    covers: { systems: ["bank", "kingdom_bank_gear"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await p.evaluate(() => { window.__kingdom.save.chest.gold = 60000; });
      t.note("fixture: 60000 gold, spent at the Gambler for one piece");
      await open(t, p, "gambler");
      await p.locator(`${body} button.panel`).first().click(); await p.waitForTimeout(200);
      await leave(p);
      const armory0 = await p.evaluate(() => window.__kingdom.save.chest.pieces.length);
      t.ok(armory0 >= 1, `the Armory holds a piece (${armory0})`);
      await open(t, p, "kingdom_bank");
      t.ok((await p.locator(`${body} .tabs .tab`).count()) === 2, "the bank has two tabs, Treasury and Gear");
      await p.locator(`${body} .tabs .tab`, { hasText: "Gear" }).click(); await p.waitForTimeout(200);
      const head = () => p.$$eval(`${body} h2.sec`, (hs) => hs.map((h) => h.textContent));
      const h0 = await head();
      t.ok(h0[0] === "Your Armory" && /^Kingdom Bank: 0 of \d+ pieces$/.test(h0[1]), `two grids: ${h0.join(" | ")}`);
      await t.shot(p, "gear");
      const tile = p.locator(`${body} [data-grid="armory"] .tile`).first();
      await tile.focus(); await p.waitForTimeout(100);
      t.ok((await p.locator(`${body} .bk-card .card`).count()) === 1, "the card shows the piece on focus");
      await tile.click(); await p.waitForTimeout(200);
      const h1 = await head();
      t.ok(/^Kingdom Bank: 1 of \d+ pieces$/.test(h1[1]) && (await p.evaluate(() => window.__kingdom.save.chest.kingdom.length)) === 1, `a press puts it in the bank (${h1[1]})`);
      t.ok((await p.evaluate(() => window.__kingdom.save.chest.pieces.length)) === armory0 - 1, "and it left the Armory");
      await p.locator(`${body} [data-grid="bank"] .tile`).first().click(); await p.waitForTimeout(200);
      const h2 = await head();
      t.ok(/^Kingdom Bank: 0 of \d+ pieces$/.test(h2[1]) && (await p.evaluate(() => window.__kingdom.save.chest.pieces.length)) === armory0, "a press in the bank grid brings it back");
      t.summary = `${h0[1]} -> ${h1[1]} -> ${h2[1]}`;
    },
  },
  {
    id: "menu.review_d_helper", area: "menus", title: "The Helper: a row per lesson level with progress, a row leaves for its first unfinished lesson", timeout: 180,
    covers: { spots: ["helper"], systems: ["helper", "tutorial_lessons"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await open(t, p, "helper");
      const rows = await p.$$eval(`${body} .hl-row`, (rs) => rs.map((r) => ({ name: r.querySelector(".qn")?.textContent, count: r.querySelector(".hl-count")?.textContent, bar: !!r.querySelector(".qbar > i"), size: r.getBoundingClientRect().height })));
      t.ok(rows.length === 3 && rows.every((r) => /^\d+ \/ \d+$/.test(r.count) && r.bar && r.size >= 40), `three lesson rows with a count and a bar`, JSON.stringify(rows));
      const btns = await p.$$eval(`${body} button.btn:not(.hl-row)`, (bs) => bs.map((b) => b.textContent));
      t.ok(btns.length === 4 && /^Quests$/.test(btns[0]), `the four buttons stay below (${btns.join(" | ")})`);
      await p.locator(`${body} .hl-row`).nth(1).focus(); await p.waitForTimeout(100);
      t.ok((await text(p, `${body} .hl-covers`)).length > 30, "focusing a row says what it covers");
      await t.shot(p, "helper");
      await Promise.all([p.waitForURL(/tutorial\.html\?lesson=\d+&from=kingdom/, { timeout: 15000 }), p.locator(`${body} .hl-row`).nth(1).click()]);
      t.ok(/lesson=\d+/.test(p.url()), "a row starts that level's first unfinished lesson: " + p.url().split("/").pop());
      t.summary = rows.map((r) => `${r.name} ${r.count}`).join(", ");
    },
  },
];
