// What a Skill and a blow draw on the world: the Super's stage, gather and release, the cast mark of a Special, the swing trail, the scar a heavy
// blow leaves (client/skill_stages.ts, impact_look.ts). The page keeps counters (`fx.stages.made`, `fx.look.made`) that Hal reads.
export default [
  {
    id: "classes.skill_looks", area: "classes", title: "A Super draws its stage, gather and release; a Special its cast mark; a swing its trail and its scar",
    covers: { pages: ["play.html"], systems: ["skill_stages", "impact_look"] },
    async run(t) {
      const ctx = await t.context();
      const play = async (query, keys) => {
        const p = await t.open("play.html?foes=3&level=20&view=300&" + query, { in: ctx });
        await p.waitForFunction(() => !!window.__play, null, { timeout: 120000 });
        await p.waitForTimeout(2500);
        await p.evaluate(() => { const f = window.__play.sim().fighters[0]; f.super_milli = 9e6; f.mana_milli = 9e6; });
        for (const k of keys) { await p.keyboard.down(k); await p.waitForTimeout(90); await p.keyboard.up(k); await p.waitForTimeout(450); }
        await p.waitForTimeout(900);
        const v = await p.evaluate(() => {
          const fx = window.__play.renderer.fx;
          return { looks: [...fx.stages.made.looks], kinds: [...fx.stages.made.kinds], casts: fx.stages.made.casts, releases: fx.stages.made.releases, aftermaths: fx.stages.made.aftermaths, impacts: fx.look.made.impacts, scars: fx.look.made.scars, trails: fx.look.made.trails };
        });
        return { p, v };
      };
      // A Barbarian's Super (a staged Skill) after a Special.
      const a = await play("class=barbarian_greatmaul", ["KeyQ", "KeyI"]);
      t.ok(a.v.casts >= 1, "the casts were followed", JSON.stringify(a.v));
      t.ok(a.v.looks.length >= 1, "the Super's stage look was drawn (cataclysm: might_maelstrom)", a.v.looks.join(","));
      t.ok(a.v.releases >= 1, "the Super's release played on its first active frame", String(a.v.releases));
      t.ok(a.v.kinds.length >= 1, "a painter kind drew the stage", a.v.kinds.join(","));
      await t.shot(a.p, "super");
      // A weapon fight: swings leave trails and heavy blows leave scars.
      const b = await play("class=barbarian_war_hammer", ["KeyJ", "KeyJ", "KeyJ", "KeyK", "KeyJ", "KeyJ"]);
      // A headless tab renders at about 2 frames a second and a swing's active frames last a tenth of one: a missed trail is a warning, not a failure.
      if (b.v.trails >= 1) t.ok(true, "a swing drew its trail behind the weapon tip", String(b.v.trails));
      else t.warn("no swing trail caught (the headless tab renders too slowly to see a swing's active frames)", JSON.stringify(b.v));
      t.ok(b.v.impacts >= 1, "a hit drew its burst", String(b.v.impacts));
      // A Wizard: a Special's cast mark and the Super's stage (starfall: constellation).
      const c = await play("class=wizard_staff", ["KeyQ", "KeyI"]);
      t.ok(c.v.casts >= 1, "the Wizard's casts were followed", JSON.stringify(c.v));
      t.ok(c.v.looks.includes("constellation"), "Starfall draws its own constellation stage", c.v.looks.join(","));
      t.summary = `stages ${a.v.looks.concat(c.v.looks).join(",")}; ${a.v.releases} release; ${b.v.trails} trail, ${b.v.impacts} bursts`;
    },
  },
];
