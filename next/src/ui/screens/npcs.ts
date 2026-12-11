import { artUrl } from "../dom";
import { jewelIcon } from "../../client/icons";
import { skillTile } from "../skill_pic";
import { h, icon } from "../dom";
import "../review_b.css";
import "../review_d.css";
import { moveDiagram, JOB_COLOR } from "../move_diagram";
import { bar, compareCard, tapToPreview, gold, oddsGauge, sec, tabs, tileFace } from "../kit";
import type { Screen } from "../stack";
import type { CompareData } from "../kit";
import type { WorldDeskData, BankData, GamblerData, BlacksmithData, ForgePiece, InfoData, BankPiece, TrainerData, WeaponMasterData } from "../views/npcs";

/** Trainer: stat points (one row per stat), Reset points (a draft of every stat at 0 to spend again, Recommended, Confirm), the Auto-spend switch. */
export function trainer(data: TrainerData): Screen {
  const el = h("div.col");
  let say = data.onOpen();
  /** The Reset points draft: null on the main page. */
  let draft: number[] | null = null;
  let total = 0;
  const refocus = (sel: string) => el.querySelector<HTMLElement>(sel)?.focus();
  const switchRow = () => h("button.btn.tr-switch" + (data.auto() ? ".on" : ""), { "data-f": true, "data-auto": true, role: "switch", "aria-checked": String(data.auto()), title: "On: new stat points are spent by the recommended build for your class, by itself. Reset points takes them back for free.",
    onclick: () => { say = data.setAuto(!data.auto()); render(); refocus("[data-auto]"); } }, h("span.box"), "Auto-spend stat points (recommended build)");
  function respend() {
    const d = draft!, left = total - d.reduce((a, b) => a + b, 0), stats = data.stats();
    const cap = Math.max(60, ...d);
    el.replaceChildren(h("div.row", null, h("b", null, "Points to spend"), h("span.big", { "data-left": true, style: { fontSize: "28px" } }, left), h("span.muted.small.grow", null, `of ${total}: every stat starts at 0 again. Free; Skills stay.`)),
      ...stats.map((s, i) => h("div.setrow", null, h("span.k", null, s.k), h("div.grow", null, bar(d[i] / cap)), h("b", { style: { width: "34px", textAlign: "right" } }, d[i]),
        h("button.btn.tr-minus", { "data-f": true, "data-minus": i, "aria-disabled": d[i] > 0 ? null : "true", title: `Take a point off ${s.k}`, onclick: () => { if (d[i] > 0) d[i]--; respend(); refocus(`[data-minus="${i}"]`); } }, "-"),
        h("button.btn", { "data-f": true, "data-i": i, "aria-disabled": left > 0 ? null : "true", title: `Add a point to ${s.k}`, style: { padding: "4px 14px" }, onclick: () => { if (left > 0) d[i]++; respend(); refocus(`[data-i="${i}"]`); } }, "+"))),
      h("div.row", { style: { flexWrap: "wrap" } },
        h("button.btn.grow", { "data-f": true, "data-recommended": true, "aria-disabled": left > 0 ? null : "true", title: "Spends the points left by the recommended build for your class (you can still change them with + and -).", onclick: () => { if (left <= 0) return; data.recommended(d, left).forEach((n, i) => { d[i] += n; }); respend(); refocus("[data-recommended]"); } }, `Recommended: spend the ${left} left`),
        h("button.btn.primary.grow", { "data-f": true, "data-confirm": true, onclick: () => { data.confirm(d); draft = null; say = "Your points are spent again."; render(); refocus("[data-reset]"); } }, left > 0 ? `Confirm points (${left} not spent)` : "Confirm points"),
        h("button.btn.grow", { "data-f": true, "data-stop": true, onclick: () => { draft = null; render(); refocus("[data-reset]"); } }, "Back: keep my points")));
  }
  function render() {
    if (draft) return respend();
    const free = data.free();
    // Reset points and Auto-spend sit right under the points (shown first on a phone); they stay last in the page's order so a "+" is the first focus.
    el.replaceChildren(h("div.row", { style: { order: "-2" } }, h("b", null, "Points to spend"), h("span.big", { style: { fontSize: "28px" } }, free)),
      ...data.stats().map((s, i) => h("div.setrow", null, h("span.k", null, s.k), h("div.grow", null, bar(s.v / s.cap)), h("b", { style: { width: "34px", textAlign: "right" } }, s.v),
        h("button.btn", { "data-f": true, "data-i": i, "aria-disabled": free ? null : "true", style: { padding: "4px 14px" }, onclick: () => { say = free ? data.add(i) : "No points to spend."; render(); refocus(`[data-i="${i}"]`); } }, "+"))),
      say ? h("div.state", { "data-say": true }, say) : "", free ? "" : h("div.muted.small", null, `Levels give points: ${data.perLevel()} for each level you reach.`),
      h("div.muted.small", { "data-agility": true }, "Agility also makes your Stamina bar hold 2 more per point."),
      h("div.row", { style: { flexWrap: "wrap", order: "-1" } }, h("button.btn.grow", { "data-f": true, "data-reset": true, title: `Take back all ${data.respendTotal()} stat points and spend them again (free; Skills stay)`,
        onclick: () => { total = data.respendTotal(); draft = data.stats().map(() => 0); say = ""; render(); refocus("[data-recommended]"); } }, "Reset points"), switchRow()));
  }
  render();
  const scr: Screen = { title: "Trainer", el, hints: [{ key: "A", label: "Add a point" }, { key: "B", label: "Back" }], onBack: () => { if (!draft) return false; draft = null; render(); refocus("[data-reset]"); return true; } };
  return scr;
}

/** Weapon Master: a picker per attack button for the weapon in your hand. One pick each, free to change. */
export function weaponMaster(data: WeaponMasterData): Screen {
  const el = h("div.col");
  function render() {
    const moves = data.moves();
    if (!moves.length) { el.replaceChildren(h("div.muted", null, "Bring me a weapon. Fists have no moves to change: put a weapon in your main hand at the Armory.")); return; }
    el.replaceChildren(h("div.row", null, icon(data.icon(), "lg"), h("div", { style: { font: "600 20px Cinzel" } }, data.weapon())), ...moves.map((m) =>
      h("div.col", null, h("div.row", null, sec(m.slot)), ...(m.kind === "unique" && data.shield?.() ? [h("div.muted.small", { "data-shield": true }, "With this shield, tap Y to strike with the Unique and hold Y to block.")] : []), h("div.row", { style: { flexWrap: "wrap" } }, ...m.picks.map((p) => h("button.panel.col.mv" + (p.cur ? ".sel" : ""), { "data-f": true, "data-k": `${m.kind}${p.index}`, title: p.sentence || p.name, style: { color: "inherit", textAlign: "left", width: "236px", borderColor: p.cur ? "var(--grace)" : "" }, onclick: () => { data.pick(m.kind, p.index); render(); el.querySelector<HTMLElement>(`[data-k="${m.kind}${p.index}"]`)?.focus(); } },
        h("div.row", { style: { gap: "6px" } }, icon(`moves/${p.id}`, "lg"), moveDiagram(p.action, p.job, data.cone())),
        h("b", null, p.name, p.cur ? " ✓" : ""), h("span.small.mv-job", { style: { color: JOB_COLOR[p.job] ?? "" } }, p.job), h("span.small.muted", null, p.sentence), h("span.small", null, p.numbers)))))));
  }
  render();
  return { title: "Weapon Master", el, wide: true, hints: [{ key: "A", label: "Pick" }, { key: "B", label: "Back" }] };
}

/** Celestial Blacksmith: pick a piece, see it now → one level up, the chance, the jewel pouch. */
export function blacksmith(data: BlacksmithData): Screen {
  const el = h("div");
  let sel: ForgePiece | undefined;
  let say = "";
  function render() {
    const pieces = data.pieces();
    sel = pieces.find((p) => sel && p.id === sel.id) ?? pieces[0];
    const side = h("div.col", { style: { width: "330px" } });
    const show = (p: ForgePiece) => {
      sel = p;
      const c = data.card(p);
      side.replaceChildren(compareCard(c.card),
        c.next ? h("div.panel", { style: { textAlign: "center" } }, h("div.muted.small", null, "Chance"), oddsGauge(c.chance, c.fail), c.chance >= 100 ? "" : h("div.small.muted", null, c.fail)) : "",
        h("button.btn.primary", { "data-f": true, "aria-disabled": c.can ? "true" : null, onclick: () => { say = c.can ? c.can : data.upgrade(p); render(); el.querySelector<HTMLElement>(".btn.primary")?.focus(); } }, c.can ? c.can : "Upgrade"),
        say ? h("div.state", null, say) : "");
    };
    if (sel) show(sel);
    el.replaceChildren(h("div.row", { style: { alignItems: "flex-start", gap: "18px" } },
      h("div.col.grow", null, sec("Jewel pouch"), h("div.row.pouch", null, ...data.jewels().map((j) => h("span.chip.jewel." + (j.n ? "have" : "need") + (j.n ? "" : ".zero"), { title: `${j.name}: ${j.n}`, "data-jewel": j.kind }, h("img.jewel-ic", { src: artUrl(`${jewelIcon(j.kind)}.png`), alt: "" }), h("span.n", null, "x" + j.n)))),
        sec("Your gear"), h("div.tiles", null, ...pieces.map((p) => h("button.tile.r-" + p.rarity + (p.worn ? ".worn" : ""), { "data-f": true, title: `${p.name} (${p.worn ? "worn" : p.where === "Armory" ? "in the Armory" : "owned"})`, style: { color: "inherit" }, onfocus: () => show(p), onclick: () => show(p) }, ...tileFace(p.icon, { tier: p.tier, attrs: p.attrs, level: p.level, cut: p.cut }))))), side));
  }
  render();
  return { title: "Celestial Blacksmith", el, wide: true, focus: ".tile", hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Back" }] };
}

/** Gambler: one tile per slot at the price; the dice pick a piece of your kind and level and it goes to the Armory. */
export function gambler(data: GamblerData): Screen {
  const el = h("div.col");
  let say = "", won: CompareData | undefined;
  const ICON = ["slots/main_hand", "slots/helm", "slots/gloves", "slots/chest", "slots/pants"];
  function render() {
    const price = data.price(), short = data.purse() < price;
    el.replaceChildren(h("div.row", null, sec("The dice pick a piece of your kind and level"), h("span.grow"), gold(data.purse())),
      h("div.row", { style: { flexWrap: "wrap" } }, ...data.slots.map((n, i) => h("button.panel.col", { "data-f": true, "data-s": i, "aria-disabled": short ? "true" : null, style: { color: "inherit", width: "150px", alignItems: "center" }, onclick: () => { const r = short ? { message: "Not enough gold.", card: undefined } : data.gamble(i); say = r.message; won = r.card; render(); el.querySelector<HTMLElement>(`[data-s="${i}"]`)?.focus(); } }, icon(ICON[i], "lg"), h("div", null, n), gold(price)))),
      short ? h("div.state.bad", null, `A piece costs ${price.toLocaleString("en-US")} at your level.`) : "", say ? h("div.state", null, say) : "", won ? compareCard(won) : "");
  }
  render();
  return { title: "Gambler", el, wide: true, hints: [{ key: "A", label: "Roll" }, { key: "B", label: "Back" }] };
}

/** Kingdom Bank: two tabs. Treasury: gold from your pocket to the treasury and the jewel the Kingdom's level earned. Gear: the Armory's pieces and the Kingdom's, a press moves one across. */
export function bank(data: BankData): Screen {
  const el = h("div.col");
  let say = "", tab = 0;
  /** The piece whose card shows, and the tile a message belongs to (the message goes when the focus moves on). */
  let shown = "", sayId = "";
  const draw = () => { render(); el.querySelector<HTMLElement>(".tab.on")?.focus(); };
  function treasury() {
    const r = data.reward();
    const give = (n: number) => h("button.btn.grow", { "data-f": true, "aria-disabled": data.purse() >= n ? null : "true", onclick: () => { say = data.give(n) || `${n.toLocaleString("en-US")} gold went to the treasury.`; render(); } }, `Give ${n.toLocaleString("en-US")}`);
    return [h("div.row", null, h("div.panel.grow", { style: { textAlign: "center" } }, h("div.muted.small", null, "In your pocket"), h("div.big", null, data.purse().toLocaleString("en-US"))),
      h("div.panel.grow", { style: { textAlign: "center" } }, h("div.muted.small", null, `Treasury \u00b7 Kingdom level ${data.level()}`), h("div.big", null, data.treasury().toLocaleString("en-US")))),
      h("div.row", null, give(100), give(1000), give(10000)),
      data.purse() < 100 ? h("div.muted.small", { style: { textAlign: "center" } }, "You need 100 gold to give. Dungeons and chests pay it.") : "",
      r.level ? h("div.card", null, h("div.name", null, `Kingdom level ${r.level}: a jewel waits for you`), h("div.row", null, ...r.kinds.map((k) => h("button.btn", { "data-f": true, onclick: () => { say = data.claim(k.kind) || `A ${k.name} for level ${r.level}.`; render(); } }, k.name)))) : h("div.muted.small", null, `Renown ${data.renown().toLocaleString("en-US")}. Gifts grow the Kingdom; nothing here is power.`),
      say ? h("div.state", null, say) : ""];
  }
  function gear() {
    if (data.online()) return [h("div.card", { "data-online": true }, h("div.name", null, "Kingdom Bank"), h("div.muted", null, "The shared bank's gear is not in this client yet."))];
    const g = data.gear(), card = h("div.bk-card.col");
    const show = (p: BankPiece) => { shown = p.id; if (sayId && sayId !== p.id) { say = ""; sayId = ""; } card.replaceChildren(compareCard(p.card), ...(say ? [h("div.state", null, say)] : [])); };
    const grid = (list: BankPiece[], mine: boolean, empty: string) => list.length ? h("div.tiles", { "data-grid": mine ? "armory" : "bank" }, ...list.map((p) => {
      const tap = tapToPreview(() => shown === p.id);
      return h("button.tile.r-" + p.rarity, { "data-f": true, "data-piece": p.id, title: `${mine ? "Put in the Kingdom Bank" : "Take to the Armory"}: ${p.name}`, style: { color: "inherit" }, onfocus: () => show(p), onpointerdown: tap.down,
        onclick: tap.act(() => {
          const why = mine ? data.put(p) : data.take(p);
          if (why) { say = why; sayId = p.id; show(p); return; }
          say = `${p.name} ${mine ? "was put in the Kingdom Bank" : "went to the Armory"}.`; sayId = "";
          render();
          // The focus stays in the grid it was pressed in, on the next piece.
          const tiles = Array.from(el.querySelectorAll<HTMLElement>(`[data-grid="${mine ? "armory" : "bank"}"] .tile`));
          const at = list.indexOf(p);
          (tiles[Math.min(at, tiles.length - 1)] ?? el.querySelector<HTMLElement>(".tile") ?? el.querySelector<HTMLElement>(".tab.on"))?.focus();
        }) }, ...tileFace(p.icon, { tier: p.tier, attrs: p.attrs, level: p.level, cut: p.cut }));
    })) : h("div.muted.small", null, empty);
    const full = g.bank.length >= g.capacity;
    const out = h("div.bk-grids", null,
      h("div.col", null, sec("Your Armory"), h("div.muted.small", { "data-count": "armory" }, `${g.armory.length} piece${g.armory.length === 1 ? "" : "s"}`), grid(g.armory, true, "The Armory holds nothing to put in.")),
      h("div.col", null, sec(`Kingdom Bank: ${g.bank.length} of ${g.capacity} pieces`), full ? h("div.muted.small", null, "The Kingdom Bank is full.") : h("div.muted.small", null, "Pieces the whole Kingdom keeps; press one to take it back."), grid(g.bank, false, "Nothing is in the Kingdom Bank yet.")),
      card);
    const first = g.armory[0] ?? g.bank[0];
    if (shown && [...g.armory, ...g.bank].some((p) => p.id === shown)) show([...g.armory, ...g.bank].find((p) => p.id === shown)!); else if (first) show(first); else card.replaceChildren(h("div.card", null, h("div.name", null, "Gear"), h("div.muted", null, "Put a piece in the Kingdom Bank to keep it for the Kingdom.")));
    return [out];
  }
  function render() { el.replaceChildren(tabs(["Treasury", "Gear"], tab, (i) => { tab = i; say = ""; sayId = ""; shown = ""; draw(); }), ...(tab === 0 ? treasury() : gear())); }
  render();
  return { title: "Kingdom Bank", el, wide: true, hints: [{ key: "LB", label: "Tab" }, { key: "A", label: "Give / move" }, { key: "B", label: "Back" }], onTab: (d) => { tab = (tab + d + 2) % 2; say = ""; sayId = ""; shown = ""; draw(); } };
}

/** The character page (character_page.gd): Overview (gear worn, then a card per stat group) and Skills (what the slots hold). */
export function info(data: InfoData): Screen {
  let tab = 0;
  const el = h("div.col");
  const scr: Screen = { title: `Info · ${data.name}`, wide: true, focus: ".card", hints: [{ key: "LB", label: "Tab" }, { key: "B", label: "Back" }], el,
    onTab: (d) => { tab = (tab + d + 2) % 2; render(); el.querySelector<HTMLElement>(".tab.on")?.focus(); } };
  function render() {
    const head = tabs(["Overview", "Skills"], tab, (i) => { tab = i; render(); });
    if (tab === 1) {
      el.replaceChildren(head, data.skills.length ? h("div.row", { style: { flexWrap: "wrap", alignItems: "flex-start" } }, ...data.skills.map((gr) => h("div.card", { style: { width: "380px" } }, h("div.name", null, gr.title),
        ...gr.list.map((sk) => h("div.row", { "data-f": true, tabindex: 0, style: { alignItems: "flex-start", gap: "10px", marginTop: "6px" } }, (sk.pic ? skillTile(sk.pic, true, sk.name) : icon(sk.icon, "lg")), h("div.col.grow", null, h("b", null, sk.name), h("span.small.muted", null, sk.facts), h("span.small", null, sk.text))))))) : h("div.muted", null, "This fighter has no Skills."));
    } else {
      el.replaceChildren(head, h("div.row", { style: { flexWrap: "wrap", alignItems: "flex-start" } },
        h("div.card", { "data-f": true, tabindex: 0, style: { width: "260px", textAlign: "left" } }, h("div.name", null, "Gear"),
          ...data.gear.map((x) => h("div.row", { style: { alignItems: "center", gap: "8px", marginTop: "4px" } }, x.icon ? icon(x.icon) : h("span.muted.small", null, "–"), h("div.col.grow", null, h("b", null, x.name), h("span.small.muted", null, x.slot + (x.sub ? " · " + x.sub : "")))))),
        ...data.groups.map((gr) => h("button.card", { "data-f": true, style: { width: "260px", textAlign: "left", color: "inherit" } }, h("div.name", null, gr.title), ...gr.rows.map((r) => h("div.row", null, h("span.muted.small.grow", null, r.label), h("b", null, r.value)))))));
    }
  }
  render();
  return scr;
}

/** Four boss portraits with a lit or cold brazier; the name shows on hover and focus (and in the title). */
function bossRow(l: ReturnType<WorldDeskData["lands"]>[number]): HTMLElement {
  const line = h("div.small.muted", { style: { minHeight: "1.4em" } }, `${l.yards.filter((y) => y.beaten).length} of ${l.yards.length} field bosses fallen`);
  const base = line.textContent!;
  const tiles = l.yards.map((y) => h("span.wd-boss" + (y.beaten ? "" : ".cold"), { title: `${y.name}${y.beaten ? " (fallen)" : " (stands)"}`, onmouseenter: () => { line.textContent = `${y.name}${y.beaten ? ", fallen" : ", stands"}`; }, onmouseleave: () => { line.textContent = base; } },
    icon(y.portrait, "pt"), Object.assign(icon(y.beaten ? "menu/brazier_lit" : "menu/brazier_cold", "br"), {})));
  return h("div", { style: { marginTop: "6px" } }, h("div.wd-land", null, ...tiles), line);
}

/** The world desk: a picture card per land (emblem, levels, field bosses, the god's state); an open land is a door to the Open World. */
export function worldDesk(data: WorldDeskData, go: (href: string) => void = (href) => { location.href = href; }): Screen {
  const land = (l: ReturnType<WorldDeskData["lands"]>[number]) => h("button.card", { "data-f": true, "data-land": l.id, "aria-disabled": l.open ? null : "true", title: l.open ? `Go to ${l.name}` : `Opens at ${l.levels.replace("Levels ", "level ").split(" to")[0]}`,
    style: { width: "250px", textAlign: "left", color: "inherit", opacity: l.open ? 1 : 0.55 }, onclick: () => { if (l.open) go(l.href); } },
    h("div.head", null, icon(l.emblem, "lg"), h("div", null, h("div.name", null, l.name), h("div.sub", null, l.open ? l.levels : "Locked: " + l.levels))),
    bossRow(l),
    h("div.small", { style: { marginTop: "6px" } }, l.god ? `God: ${l.god} · ${l.godState === "beaten" ? "beaten" : l.godState === "open" ? "waits behind the gate" : "sealed"}` : "No god here"));
  return { title: "World desk", wide: true, focus: ".card:not([aria-disabled])", hints: [{ key: "A", label: "Go" }, { key: "B", label: "Back" }], el: h("div.row", { style: { flexWrap: "wrap", alignItems: "flex-start" } }, ...data.lands().map(land)) };
}
