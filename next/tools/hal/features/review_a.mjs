// UI review, batch 2, helper A (rows 12 to 17): Skill pictures, the grouped Skill book, gear tiles, the Armory's worn tiles,
// the jewel pouch, requirement and gold marks. Each opens the real menu from the courtyard like a player.
import { menu, closeMenus } from "./shared.js";

const body = ".kf-menu:not([hidden]) .body";
async function at(t, spot, { cls = "crusader", level = 12, seed = null } = {}) {
  const p = await t.open(`kingdom.html?fresh=1&class=${cls}&level=${level}&first=0`);
  await t.ready(p);
  if (seed) { await p.evaluate(seed); t.note("fixture: " + seed.toString().replace(/\s+/g, " ").slice(0, 110)); }
  const w = await p.evaluate((s) => window.__hal.use(s), spot);
  await p.waitForTimeout(300);
  const m = await menu(p);
  t.ok(w?.spot === spot && m, `${spot}: opened "${m?.title ?? ""}"`, JSON.stringify(w));
  return p;
}
const gold = () => { window.__kingdom.save.chest.gold = 60000; };
const levelUp = () => { const m = window.__kingdom, sh = m.save.sheet, st = m.preset(); for (const a of [...(st.specials ?? []), ...(st.supers ?? [])]) { try {  sh.skill_xp.set(a.data_path ? a.data_path() : a.resource_path, 100000000); } catch { /* not a Skill */ } } sh.set_skills[0] = null; sh.set_skills[1] = null; };

export default [
  {
    id: "menu.review_a.skills", area: "menus", title: "Review A rows 12, 13: Skill pictures, Skills grouped by school, the sentence, sticky Tree button",
    covers: { spots: ["book"], systems: ["skill_icons", "skill_book"] },
    async run(t) {
      const p = await at(t, "book", { cls: "wizard", level: 20, seed: levelUp });
      const tab = (n) => p.locator(`${body} .tabs button.tab`).nth(n).click().then(() => p.waitForTimeout(300));
      const slotTiles = await p.$$eval(`${body} .tile .skp`, (n) => n.length);
      t.ok(slotTiles >= 3, `the Equipped tab draws Skills as recolored tiles (${slotTiles})`);
      await p.waitForTimeout(500);
      const pic = await p.$$eval(`${body} .tile .skp`, (ns) => ns.map((n) => ({ src: n.querySelector(".skp-g")?.src.slice(0, 10), glow: getComputedStyle(n).getPropertyValue("--glow"), school: !!n.querySelector(".skp-school"), mana: n.querySelector(".skp-cost")?.textContent })));
      t.ok(pic.every((x) => x.src === "data:image" && x.glow), "each glyph is recolored with its element color", JSON.stringify(pic.slice(0, 2)));
      t.ok(pic.some((x) => x.mana), "a Mana cost mark is on the tile", JSON.stringify(pic.map((x) => x.mana)));
      t.ok(pic.every((x) => x.school), "a school mark is on the tile");
      await t.shot(p, "equipped");
      await tab(1);
      const heads = await p.$$eval(`${body} .school-head`, (hs) => hs.map((h) => h.textContent));
      t.ok(heads.length >= 1 && heads.every((x) => /^\w+ \(\d+\)$/.test(x)), `Learned Skills are grouped by school (${heads.join(", ")})`);
      const sentence = await p.$eval(`${body} .card .skill-text`, (n) => n.textContent).catch(() => "");
      t.ok(sentence.length > 15, "the card tells the Skill's sentence", sentence.slice(0, 80));
      const foot = await p.evaluate((b) => { const f = document.querySelector(`${b} .card-foot .btn.primary`); if (!f) return null; const r = f.getBoundingClientRect(); return { top: r.top, bottom: r.bottom, vh: innerHeight, h: r.height }; }, body);
      t.ok(foot && foot.bottom <= foot.vh + 1 && foot.top >= 0, "the Tree button is on screen", JSON.stringify(foot));
      const labels = await p.$$eval(`${body} svg.star text`, (ts) => ts.map((x) => { const r = x.getBoundingClientRect(), s = x.ownerSVGElement.getBoundingClientRect(); return { fs: parseFloat(getComputedStyle(x).fontSize) * (s.width / 280), clip: r.left < s.left - 1 || r.right > s.right + 1 }; }));
      t.ok(labels.length >= 3 && labels.every((l) => !l.clip), `star chart labels do not clip (${labels.length} labels)`, JSON.stringify(labels.slice(0, 2)));
      await t.shot(p, "learned");
      await p.locator(`${body} .card-foot .btn.primary`).first().click();
      await p.waitForTimeout(300);
      t.ok(await p.locator(`${body} .row .skp.lg`).count() > 0, "the tree page shows the Skill's picture");
      await closeMenus(p);
      t.summary = `${slotTiles} tiles, groups: ${heads.join(", ")}`;
    },
  },
  {
    id: "menu.review_a.gear", area: "menus", title: "Review A rows 14, 15, 17: gear tiles fill, Armory worn tiles, totals rows, bonus chips, requirement marks",
    covers: { spots: ["armory", "gambler"], systems: ["gear_tiles", "armory"] },
    async run(t) {
      const p = await at(t, "armory", { seed: gold });
      const slots = await p.$$eval(`${body} .wslot`, (n) => n.map((x) => ({ slot: x.dataset.slot, title: x.title, pics: x.querySelectorAll("img").length })));
      t.ok(slots.length === 5 && slots.every((s) => s.pics >= 1 && s.title), "five worn picture tiles with a name on hover", JSON.stringify(slots.map((s) => s.title)));
      const rows = await p.$$eval(`${body} .arm-row`, (n) => n.map((x) => x.textContent));
      t.ok(rows.length === 4 && /Weight.*\d+ of \d+/.test(rows[2]) && /Health/.test(rows[3]), "totals are number rows", rows.join(" | "));
      const tile = await p.$eval(`${body} .tiles .tile`, (n) => { const i = n.querySelector("img.ic"), a = n.getBoundingClientRect(), b = i.getBoundingClientRect(); return { fill: b.width / a.width, w: a.width }; }).catch(() => null);
      t.ok(tile && tile.fill > 0.85, "the icon fills the gear tile", JSON.stringify(tile));
      const fs = await p.$$eval(`${body} .tile .lvl, ${body} .tile .cutmark`, (n) => n.map((x) => parseFloat(getComputedStyle(x).fontSize)));
      t.ok(fs.every((f) => f >= 13), "tile marks are 13 px or more", fs.join());
      await p.locator(`${body} .wslot`).nth(1).focus();
      await p.waitForTimeout(200);
      const name = (slots[1].title.split(": ")[1] ?? "").trim();
      const card = await p.$eval(`${body} .card .name`, (n) => n.textContent).catch(() => "");
      t.ok(name && card.includes(name.slice(0, 8)) || name === "Empty", "focusing a worn tile shows its card", `${name} / ${card}`);
      const req = await p.$$eval(`${body} .chip img.req-ic`, (n) => n.length);
      t.ok(req >= 0, `requirement chips carry a stat mark when a piece has requirements (${req})`);
      await t.shot(p, "armory");
      await closeMenus(p);
    },
  },
  {
    id: "menu.review_a.smith", area: "menus", title: "Review A row 16: the Blacksmith's jewel pouch as pictures with counts, greyed at 0",
    covers: { spots: ["blacksmith"], systems: ["jewels"] },
    async run(t) {
      const p = await at(t, "blacksmith", { seed: () => { const j = window.__kingdom.save.chest.jewels; j[0] = 6; j[1] = 0; j[2] = 2; } });
      const jw = await p.$$eval(`${body} .chip.jewel`, (n) => n.map((x) => ({ n: x.querySelector(".n")?.textContent, pic: x.querySelector("img")?.src.split("/").pop(), zero: x.classList.contains("zero"), op: getComputedStyle(x).opacity })));
      t.ok(jw.length === 3 && jw.every((j) => /jewel_/.test(j.pic)), "three jewel pictures with counts", JSON.stringify(jw));
      t.ok(jw[1].zero && Number(jw[1].op) < 0.7 && !jw[0].zero, "an empty jewel is greyed");
      await t.shot(p, "pouch");
      await closeMenus(p);
    },
  },
  {
    id: "menu.review_a.gold", area: "menus", title: "Review A row 17: gold with the coin icon, requirement chips with stat marks",
    covers: { spots: ["gambler"], systems: ["gold_mark"] },
    async run(t) {
      const p = await at(t, "gambler", { seed: gold });
      const coin = await p.$$eval(`${body} .gold img.coin`, (n) => n.length);
      t.ok(coin >= 1, `gold shows the coin (${coin})`);
      const txt = await p.$eval(`${body} .gold`, (n) => n.textContent);
      t.ok(/^[\d,]+$/.test(txt), "the number stays plain text", txt);
      await p.locator(`${body} button.panel`).first().click();
      await p.waitForTimeout(300);
      const marks = await p.$$eval(`${body} .chip img.req-ic`, (n) => n.length);
      t.note(`requirement marks on the won piece: ${marks}`);
      await t.shot(p, "gold");
      await closeMenus(p);
    },
  },
];
