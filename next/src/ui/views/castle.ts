import { sfx } from "../../client/sfx";
import { buildSound } from "../../modes/mode_sounds";
// Castle view-model: the Kingdom's stock, its buildings and the order queue, from KingdomState (the account's Kingdom).
// Every member builds: an order costs goods and gold now and runs on a timer (KingdomState.order_castle).
import type { Game } from "./game";
import { CastleConfig } from "../../sim/castle_config";

export interface BuildingView { id: string; icon: string; name: string; level: number; /** The level the next order builds (queued levels count). */ target: number; max: number; cost: { gold: number; timber: number; stone: number }; secs: number; note: string; problem: string }
export interface QueueView { name: string; left: number; total: number; who: string; index: number }
export interface CastleData {
  stock(): { gold: number; food: number; timber: number; stone: number };
  buildings(): BuildingView[];
  queue(): QueueView[];
  /** Orders the next level of a building; "" or why not. */
  order(id: string): string;
  /** Calls an order off (the Kingdom's admins; a lone player is one); "" or why not. */
  cancel(index: number): string;
  level(): number;
  /** The Steward's one line and button (castle_table.gd `_steward_row`): the first order that can be placed now, else what to save for, else "in order". */
  steward(): { kind: "order" | "save" | "none"; id: string; line: string; button: string };
}
const NOTES: Record<string, string> = {
  keep: "Opens plots and crews, and each Keep level needs a Kingdom level",
  farm: "Makes Food every hour", lumber_camp: "Makes Timber every hour", quarry: "Makes Stone every hour",
  storehouse: "Holds more goods", barracks: "More troops in a siege, cheaper hiring", walls: "Raids hurt less", watchtower: "Archers on the walls in a siege",
};

export function castleData(g: Game): CastleData {
  const k = () => g.kingdom;
  const cfg = g.castleConfig, kc = g.kingdomConfig;
  const settle = () => k().settle(g.clock(), cfg);
  return {
    stock() { settle(); return { gold: k().treasury, food: k().goods_of("food"), timber: k().goods_of("timber"), stone: k().goods_of("stone") }; },
    level: () => k().level(kc),
    steward() {
      const list = this.buildings();
      const time = (secs: number) => (secs === 0 ? "at once" : secs < 60 ? "under a minute" : secs >= 3600 ? `${Math.floor(secs / 3600)} h ${Math.floor((secs % 3600) / 60)} m` : `${Math.floor(secs / 60)} m`);
      const ready = list.find((b) => b.problem === "");
      if (ready) return { kind: "order", id: ready.id, line: `${ready.name} ${ready.level + 1}, ${time(ready.secs)}.`, button: "Order" };
      const wait = list.find((b) => b.problem.startsWith("Short") || b.problem === "The queue is full.");
      if (wait) return { kind: "save", id: wait.id, line: `${wait.name} ${wait.level + 1}: ${wait.problem}`, button: "" };
      return { kind: "none", id: "", line: "The castle is in order.", button: "" };
    },
    buildings() {
      settle();
      return CastleConfig.BUILDINGS.map((id: string) => {
        const lvl = k().building_level(id);
        const next = lvl + k().queued_levels("castle", id, -1) + 1;
        const c = k().order_cost("castle", id, next, cfg);
        const queued = k().queued_levels("castle", id, -1);
        return {
          id, icon: `castle/${id}`, name: cfg.name_of(id), level: lvl, target: Math.min(next, CastleConfig.MAX_LEVEL), max: CastleConfig.MAX_LEVEL,
          cost: { gold: c.get("gold"), timber: c.get("timber"), stone: c.get("stone") }, secs: k().order_seconds(k().order_base("castle", next, cfg), cfg),
          note: NOTES[id] ?? "", problem: next > CastleConfig.MAX_LEVEL ? "It is at its highest level." : k().order_problem(id, cfg, kc) + (queued ? "" : ""),
        };
      });
    },
    queue() {
      settle();
      const now = g.clock();
      return k().orders.map((o: any, index: number) => ({
        name: `${k().order_name(String(o.get("kind")), String(o.get("id")), cfg)} ${o.get("level") - 1} → ${o.get("level")}`,
        left: k().order_left(o, now, cfg), total: Math.max(1, k().order_seconds(o.get("base"), cfg)), who: String(o.get("who") ?? ""), index,
      }));
    },
    order(id) {
      const why = k().order_castle(g.who, id, g.clock(), kc, cfg);
      if (why === "") { g.sheet?.bump_quest?.("orders_placed"); g.save(); sfx(buildSound(id)); } else sfx("ui_error", 0.6);
      return why;
    },
    cancel(index) {
      const why = k().order_cancel(index, g.clock(), cfg);
      if (why === "") { g.save(); sfx("castle_goods"); } else sfx("ui_error", 0.6);
      return why;
    },
  };
}
