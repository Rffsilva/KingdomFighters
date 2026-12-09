// Tap Y strikes, hold Y blocks (2026-12-09, Bundle S4, Proposed; docs/design/combat.md "Block"): a shield weapon's guard goes up while the
// Unique button is held, a tap is the weapon's Unique. Hal holds Y in the Play page (`__step(n, ["unique"])` holds it for all n ticks)
// against foes that really attack, then taps it, and checks what the sim shows: the hits are blocked and the Stamina bar drops and does
// not refill while the guard is up; a tap plays the War Hammer's Unique.
import { open, step, sig, HELPERS } from "./signature_uniques.mjs";

const actionId = (p) => p.evaluate(() => String(window.__play.sim().fighters[0].action?.id ?? ""));

export default [
  {
    id: "classes.shield_block", area: "classes",
    title: "Shield Block: hold Y to guard (hits blocked, Stamina drops and does not refill), tap Y to strike with the Unique",
    covers: { pages: ["play.html"], systems: ["block", "shield_weapons", "stamina"] },
    async run(t) {
      const ctx = await t.context();

      // A tap: Y down for one tick is the War Hammer's Unique (Earthshaker), not a Block.
      {
        const p = await open(t, ctx, "barbarian_war_hammer");
        await step(p, 1, ["unique"]);
        await step(p, 2, []);
        const tapped = await actionId(p);
        t.ok(tapped === "war_hammer_unique", "a tap of Y plays the Unique", tapped);
        await p.close();
      }

      // Held: the guard stays up, walks nowhere by itself, and the Stamina bar does not refill while it is up.
      {
        const p = await open(t, ctx, "barbarian_war_hammer");
        await sig(p, "foe", 1, -250, 0);
        await p.evaluate(() => { const f = window.__play.sim().fighters[0]; f.stamina_milli = 50000; });
        await step(p, 40, ["unique"]);
        const guard = await actionId(p);
        const held = await sig(p, "stamina");
        await step(p, 60, ["unique"]);
        const later = await sig(p, "stamina");
        t.ok(guard === "shield_guard", "holding Y raises the guard", guard);
        t.ok(later <= held && later === 50, "the Stamina bar does not refill while the guard is up", `${held} then ${later}`);
        await t.shot(p, "shield_guard");
        await step(p, 1, []);
        await step(p, 120, []);
        const refilled = await sig(p, "stamina");
        t.ok(refilled > 50, "it refills once Y is let go", String(refilled));
        await p.close();
      }

      // Hits that come while Y is held are blocked, and each takes Stamina (the real foes attack: they are not moved away).
      {
        const p = await p0(t, ctx);
        const before = await sig(p, "stamina");
        const hurt0 = await sig(p, "health", 0);
        await step(p, 400, ["unique"]);
        const after = await sig(p, "stamina");
        const blocked = await p.evaluate(() => window.__play.sim().fighters[0].block_log.length);
        t.ok(blocked > 0 && after < before, "a held guard blocks the foes' hits and each takes Stamina", `${blocked} blocked, Stamina ${before} then ${after}`);
        t.ok((await sig(p, "health", 0)) >= hurt0 - 1000 * 40, "and it is not hurt much while the Stamina lasts", `${hurt0} then ${await sig(p, "health", 0)}`);
        await t.shot(p, "shield_blocked");
        await p.close();
      }
      t.summary = "a tap played the Unique; a hold raised the guard, kept the bar from refilling and blocked hits for Stamina";
    },
  },
];

// The Play page with the foes left where they stand (they attack the player).
async function p0(t, ctx) {
  const p = await t.open("play.html?foes=2&class=barbarian_war_hammer&hold=1&level=30&race=troll", { in: ctx });
  await p.waitForFunction(() => !!window.__play && !!window.__step, null, { timeout: 120000 });
  await p.evaluate(HELPERS);
  return p;
}
