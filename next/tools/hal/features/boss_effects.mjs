// Boss floor and sky effects (client/boss_look.ts, view/boss_fx.ts): a boss on the floor draws what its unit's rules ask (the hunter's ring, the
// helpers' anvil, egg and crystal). The page keeps counters (`renderer.boss.made`) that Hal reads.
export default [
  {
    id: "boss.effects", area: "classes", title: "A boss floor shows its effect ops: the Warchief's hunter ring, the forge anvil, the egg and the crystal",
    covers: { pages: ["play.html"], systems: ["boss_look", "boss_fx"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("play.html?class=barbarian_war_hammer&foes=0&level=20&view=300&race=orc&boss=orc_warchief,dragon_egg,frost_crystal,forge_anvil", { in: ctx });
      await p.waitForFunction(() => !!window.__play, null, { timeout: 120000 });
      await p.waitForTimeout(4000);
      const v = await p.evaluate(() => ({ ...window.__play.renderer.boss.made, total: window.__play.sim().fighters.length }));
      t.ok(v.helpers >= 3, "the egg, the crystal and the anvil are drawn as helpers", JSON.stringify(v));
      t.ok(v.hunts >= 1, "the Warchief's hunt ring is drawn on its prey", JSON.stringify(v));
      await t.shot(p, "boss");
      t.summary = `helpers ${v.helpers}, hunts ${v.hunts}`;
    },
  },
];
