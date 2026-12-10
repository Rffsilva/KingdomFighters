// The shared castle (docs/design/shared-castle.md): what the courtyard shows of the Kingdom's state, so every member sees what the
// others did. Pure and view side: reads a KingdomState (the device's, or the Online Kingdom's as `realm_get` answers it) and returns
// signs (a stockpile, a rack, a banner, a trophy, the deeds board), the members at work, and the board's lines. Nothing here writes.
import * as G from "../gd/runtime";
import { isSpotParked } from "./parked";

export interface Sign {
  id: string;
  /** Which drawing (client/sign_art.ts). */
  kind: "sacks" | "logs" | "stone" | "fish" | "kits" | "steel" | "feast" | "crates" | "order" | "banner" | "standard" | "trophy" | "board" | "muster";
  /** Feet, courtyard px. */
  x: number; y: number;
  /** How much of it there is, 1 to 4 (a sign at 0 is not made). */
  step: number;
  /** Name on the hint line, and what it says. */
  title: string; line: string;
  /** Words drawn on the art: a trophy's boss and the member who brought it, a standard's level. */
  label?: string; by?: string;
  /** A banner's cloth (a land's color). */
  tint?: number;
  /** A trophy's shape. */
  shape?: "skull" | "horns" | "mark" | "depth";
}

export interface Worker { member: string; name: string; yard: string; x: number; y: number; shift: boolean }
export interface BoardLine { text: string; at: number; who: string }
export interface WeekRow { name: string; renown: number; goods: number; built: number; feasts: number; gold: number; kits: number; steel: number }
export interface CastleSigns { signs: Sign[]; workers: Worker[]; board: BoardLine[]; week: WeekRow[]; key: string }

/** Where each sign stands (courtyard px, feet). Beside its yard, off the spots' own ground. */
export const SIGN_AT = {
  food: [-760, -545], timber: [-470, -335], stone: [-860, -205], fish: [-405, -470], kits: [-455, -150], steel: [-1075, -105],
  feast: [-822, -392], crates: [1015, 262], order: [-815, -172], board: [112, 372], muster: [-395, 372],
  standards: [[-215, -455], [215, -455]],
  banners: [[-150, 470], [150, 470], [-150, 610], [150, 610], [-150, 750], [150, 750]],
  trophies: [[-150, -30], [150, -30], [-235, 60], [235, 60], [-262, 170], [262, 170]],
} as const;

/** The six lands' banner cloth, in RealmConfig.lands order (the lands' own colors: scrap green, barrow bone, warcamp red, moss teal, ember orange, cinder violet). */
export const LAND_TINTS = [0x6f8f3a, 0xb9b39a, 0xa63a32, 0x3f8f86, 0xd0742c, 0x7a54a8];

/** A sign shows a recent worker for this long, and a member counts as "at work" for this long after the last stroke (seconds). */
export const RECENT_SECONDS = 3 * 24 * 3600, AT_WORK_SECONDS = 180;
/** Fish on the rack by how fresh the last catch is (seconds): 4, 3, 2, 1 fish rows. */
const FISH_FRESH = [3600, 6 * 3600, 24 * 3600, RECENT_SECONDS];
const ARMY_STEPS = [1, 11, 31, 61];
const TROPHY_KINDS = new Set(["boss", "god", "deep"]);

let _castle: any, _kingdom: any, _trade: any, _realm: any;
const castle = () => (_castle ??= G.res("res://data/kingdom/castle_config.tres"));
const kingdom = () => (_kingdom ??= G.res("res://data/kingdom/kingdom_config.tres"));
const trade = () => (_trade ??= G.res("res://data/kingdom/trade_config.tres"));
const realmCfg = () => (_realm ??= G.res("res://data/kingdom/realm_config.tres"));

const low = (s: string): string => (s ? s[0].toLowerCase() + s.slice(1) : s);
const cap = (s: string): string => (s ? s[0].toUpperCase() + s.slice(1) : s);

/** "just now", "5 min ago", "3 h ago", "2 days ago". */
export function ago(seconds: number): string {
  // A missing or future time (NaN, a clock set back) reads as "just now", never "NaN days ago".
  if (!(seconds >= 90)) return "just now";
  // Rounded up a unit at the edge: 3570 s is "1 h ago", not "60 min ago".
  const m = Math.round(seconds / 60), hours = Math.round(seconds / 3600);
  if (m < 60) return `${m} min ago`;
  if (hours < 48) return `${hours} h ago`;
  return `${Math.round(seconds / 86400)} days ago`;
}

const fill = (have: number, room: number): number => (have <= 0 ? 0 : Math.min(4, 1 + Math.floor((3 * have) / Math.max(room, 1))));

/** A deed as a sentence. */
export function deedText(d: { who: string; kind: string; what: string; times?: number }): string {
  const again = (d.times ?? 1) > 1 ? ` (${d.times} times now)` : "";
  switch (d.kind) {
    case "boss": return `${d.who} beat ${d.what}${again}`;
    case "god": return `${d.who} felled the god ${d.what}${again}`;
    case "deep": return `${d.who} cleared ${d.what} of the Deep${again}`;
    case "land": return `${d.who} took ${cap(d.what)}`;
    case "siege": return `${d.who} broke a siege (${d.what})${again}`;
  }
  return `${d.who}: ${d.what}`;
}

/** Everything the courtyard shows of `state` at unix second `now`; `me` is this player's member key (not drawn as a worker). */
export function castleSigns(state: any, layout: any, now: number, me = ""): CastleSigns {
  const d: any = G.toPlain(state.to_dict());
  const ledger: any[] = d.ledger ?? [], deeds: any[] = d.deeds ?? [], work: Record<string, any> = d.work ?? {};
  const signs: Sign[] = [];
  const t = trade();

  /** The newest ledger work line at a yard ("<name>" or "<name> gold"). */
  const lastAt = (yard: string): { who: string; at: number } | null => {
    const name = String(t.name_of(yard));
    for (let i = ledger.length - 1; i >= 0; i--) {
      const l = ledger[i];
      if (l.kind === "work" && (l.what === name || l.what === `${name} gold`)) return { who: String(l.who), at: Number(l.at) };
    }
    return null;
  };
  const worked = (yard: string): string => {
    const l = lastAt(yard);
    return l && now - l.at < RECENT_SECONDS ? ` ${l.who} worked here ${ago(now - l.at)}.` : "";
  };
  const put = (kind: Sign["kind"], id: string, at: readonly [number, number] | readonly number[], step: number, title: string, line: string, more: Partial<Sign> = {}) => {
    if (step > 0) signs.push({ id, kind, x: at[0], y: at[1], step: Math.min(step, 4), title, line, ...more });
  };

  // Field hands: the stores beside the yards fill with what the Kingdom holds.
  for (const [good, kind, yard, title] of [["food", "sacks", "work_farm", "Grain store"], ["timber", "logs", "work_lumber", "Timber stack"], ["stone", "stone", "work_quarry", "Cut stone"]] as const) {
    const room = Number(state.storage_of(good, castle())), have = Math.min(Number(state.goods_of(good)), room); // a store never shows more than it holds ("50,000 of 600")
    put(kind, `pile_${good}`, SIGN_AT[good], fill(have, room), title, `${have.toLocaleString("en-US")} of ${room.toLocaleString("en-US")} ${good}.${worked(yard)}`);
  }
  // The Angler: fish on the rack while the catch is fresh.
  const fish = isSpotParked("work_pond") ? null : lastAt("work_pond");
  if (fish) {
    // A catch older than the last window (3 days) is gone from the rack: findIndex says -1 then, which must not read as a full rack.
    const age = now - fish.at, fresh = FISH_FRESH.findIndex((s) => age < s);
    if (fresh >= 0) put("fish", "fish", SIGN_AT.fish, 4 - fresh, "Drying rack", `${fish.who} fished the pond ${ago(age)}.`);
  }
  // The Armourer and the Smith: what waits on the racks.
  const kits = Number(d.siege_kits ?? 0), steel = Number(d.tempered ?? 0);
  // A parked trade's rack, a parked Marshal's muster and a parked map table's banners are not shown: nothing in the castle leads to them.
  if (!isSpotParked("work_bench")) put("kits", "kits", SIGN_AT.kits, fill(kits, Number(t.siege_kit_cap)), "Siege kits", `${kits} of ${t.siege_kit_cap} kits wait for the next siege.${worked("work_bench")}`);
  if (!isSpotParked("work_forge")) put("steel", "steel", SIGN_AT.steel, fill(steel, Number(t.tempered_cap)), "Tempered steel", `${steel} of ${t.tempered_cap} bars wait for a free Recut.${worked("work_forge")}`);
  // The Cook: a feast laid on the long table.
  const feasts: any[] = d.feasts ?? [];
  if (feasts.length) {
    const servings = feasts.reduce((n, f) => n + Number(f.servings ?? 0), 0), f0 = feasts[0];
    put("feast", "feast", SIGN_AT.feast, Math.min(4, feasts.length + 1), "A feast is laid", `${String(t.dish_name(String(f0.dish ?? "")))}${f0.cook ? ` cooked by ${f0.cook}` : ""}, ${servings} ${servings === 1 ? "serving" : "servings"}. Eat at the long table.`);
  }
  // The Merchant: crates at the stall, by the market towns held and the trading done.
  const towns = Number(state.market_towns()), sold = lastAt("work_stall");
  const trading = sold && now - sold.at < RECENT_SECONDS;
  if (!isSpotParked("work_stall")) put("crates", "crates", SIGN_AT.crates, towns + (trading ? 1 : 0), "Trade goods", `${towns} market ${towns === 1 ? "town trades" : "towns trade"} with the Kingdom.${worked("work_stall")}`);
  // The Builder and the crew: an order under way.
  const orders: any[] = (d.orders ?? []).filter((o: any) => Number(o.end ?? 0) > 0);
  if (orders.length) {
    const o = orders[0], left = Math.max(0, Number(o.end) - now);
    const name = String(state.order_name(String(o.kind), String(o.id), castle()));
    put("order", "order", SIGN_AT.order, orders.length, "The crew's order", `${name} to level ${o.level}, ${left <= 0 ? "done" : left < 90 ? "done in a moment" : `done in ${ago(left).replace(" ago", "")}`}.${worked("work_build")}`);
  }
  // Fighters: the army mustered by the barracks.
  const army = Number(state.army_total());
  if (!isSpotParked("marshal")) put("muster", "muster", SIGN_AT.muster, ARMY_STEPS.filter((n) => army >= n).length, "The muster", `${army} soldiers stand ready for the Marshal.`);
  // The realm: a banner on the gate road for every land the Kingdom holds ground in, taller the more it holds.
  const held: number[] = (d.map?.held ?? []).map(Number), lands: string[] = [...realmCfg().lands].map(String);
  if (!isSpotParked("map")) lands.forEach((land, i) => {
    const n = held.filter((id) => String(realmCfg().land_of(id)) === land).length;
    const took = [...deeds].reverse().find((x) => x.kind === "land" && String(x.what).startsWith(land.replace(/_/g, " ")));
    put("banner", `banner_${land}`, SIGN_AT.banners[i % SIGN_AT.banners.length], fill(n, 6), `Banner of ${cap(land.replace(/_/g, " "))}`,
      `The Kingdom holds ${n} of 6 territories there.${took ? ` ${took.who} took the last one ${ago(now - Number(took.at))}.` : ""}`, { tint: LAND_TINTS[i % LAND_TINTS.length] });
  });
  // The Kingdom's own standards by the keep's steps: its level.
  const level = Number(state.level(kingdom()));
  SIGN_AT.standards.forEach((at, i) => put("standard", `standard_${i}`, at, 1 + Math.min(3, Math.floor(level / 10)), "The Kingdom's standard", `Kingdom level ${level}. Everything a member does adds Renown.`, { label: String(level) }));
  // Trophies round the square: the newest bosses, gods and Depths, with the name of who brought them.
  const trophies = deeds.filter((x) => TROPHY_KINDS.has(String(x.kind))).slice(-SIGN_AT.trophies.length).reverse();
  trophies.forEach((x, i) => put("trophy", `trophy_${i}`, SIGN_AT.trophies[i], 1, cap(String(x.what)), `${deedText(x)}, ${ago(now - Number(x.at))}.`,
    { label: cap(String(x.what)), by: String(x.who), shape: x.kind === "god" ? "mark" : x.kind === "deep" ? "depth" : /horn|maw|bull|beast|toad|wyrm|drake/i.test(String(x.what)) ? "horns" : "skull" }));

  // The board: deeds and the ledger's work, gifts and orders, newest first.
  const board: BoardLine[] = [];
  for (const x of deeds) board.push({ text: deedText(x), at: Number(x.at), who: String(x.who) });
  for (const l of ledger) {
    const who = String(l.who), what = String(l.what), amount = Number(l.amount);
    if (l.kind === "work") board.push({ text: what.endsWith(" gold") ? `${who} traded ${amount.toLocaleString("en-US")} gold at ${low(what.slice(0, -5))}` : `${who} worked at ${low(what)}`, at: Number(l.at), who });
    else if (l.kind === "gift") board.push({ text: `${who} gave ${amount.toLocaleString("en-US")} gold to the treasury`, at: Number(l.at), who });
    else if (l.kind === "order" && who) board.push({ text: `${who} ordered ${what}`, at: Number(l.at), who });
  }
  board.sort((a, b) => b.at - a.at);
  const week: WeekRow[] = [...state.tally(Math.floor(now / Number(t.week_seconds)))].map((r: any) => G.toPlain(r) as WeekRow)
    .sort((a, b) => b.renown - a.renown);
  const news = board[0];
  signs.push({ id: "board", kind: "board", x: SIGN_AT.board[0], y: SIGN_AT.board[1], step: Math.min(4, 1 + Math.ceil(Math.min(board.length, 9) / 3)), title: "Deeds board",
    line: news ? `${news.text}, ${ago(now - news.at)}. Press interact to read it all.` : "Nothing yet. Work a yard, win a fight, and it is written here." });

  // Members at work: on a timed shift, or seen at a yard moments ago (not this player: that figure is the player's own).
  const workers: Worker[] = [];
  const perYard: Record<string, number> = {};
  for (const member of Object.keys(work).sort()) {
    if (member === me) continue;
    const rec = work[member] ?? {}, shift = rec.shift ?? {}, session = rec.session ?? {};
    let yard = "", onShift = false;
    if (shift.yard && now < Number(shift.ends ?? 0)) { yard = String(shift.yard); onShift = true; }
    else if (session.yard && now - Number(session.last ?? 0) <= AT_WORK_SECONDS) yard = String(session.yard);
    if (yard && isSpotParked(yard)) continue;
    const r = yard && yard !== "hearth" ? layout[yard] : yard === "hearth" ? layout.hearth : null;
    if (!r?.position) continue;
    const k = perYard[yard] = (perYard[yard] ?? 0) + 1;
    workers.push({ member, name: String(rec.week?.name || "A friend"), yard, shift: onShift, x: r.position.x - 6 + k * 28, y: r.position.y + r.size.y + 22 + (k % 2) * 12 });
  }
  const key = JSON.stringify([signs.map((s) => [s.id, s.step, s.label, s.by]), workers.map((w) => [w.member, w.yard])]);
  return { signs, workers, board, week, key };
}

/** The sign whose foot is nearest `feet` within `reach` px, or null. */
export function signNear(signs: Sign[], feet: { x: number; y: number }, reach = 70): Sign | null {
  let best: Sign | null = null, bd = reach * reach;
  for (const s of signs) {
    const dx = s.x - feet.x, dy = s.y - feet.y, dd = dx * dx + dy * dy;
    if (dd <= bd) { bd = dd; best = s; }
  }
  return best;
}
