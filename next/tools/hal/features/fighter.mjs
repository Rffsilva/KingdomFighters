// The gear a fighter wears and holds: gloves over the arms, the shield in the off hand, a tome held in both hands, the glow and
// sparks of gear at its glow level, wraps over a monk's hand (client/gear_look.ts, client/character.ts).
export default [
  {
    id: "classes.gear_on_fighter", area: "classes", title: "A fighter shows its gloves, shield, tome, wraps and glowing gear",
    covers: { pages: ["play.html"], systems: ["gear_look"] },
    async run(t) {
      const ctx = await t.context();
      const look = async (query) => {
        const p = await t.open("play.html?foes=0&view=200&" + query, { in: ctx });
        await p.waitForFunction(() => !!window.__play, null, { timeout: 120000 });
        await p.evaluate((f) => { window.__play.sim().fighters[0].facing = 1; }, 0);
        await p.waitForTimeout(3500); // the art arrives and the figure is drawn
        const v = await p.evaluate(async () => {
          const { lookOf } = await import("/src/client/look.ts");
          const l = lookOf(window.__play.sim(), 0);
          return { gear: l.gear, glow: l.glow, glowK: l.glowK, weapon: l.weapon, slots: l.parts.map((x) => x.slot), levels: l.parts.map((x) => x.level ?? 0) };
        });
        return { p, v };
      };
      // A Barbarian: hammer and shield, gloves, gear at +10 (shine, glow, sparks).
      const a = await look("class=barbarian_war_hammer&gearlevel=10");
      t.ok(a.v.gear?.shield?.pattern?.startsWith("weapons/"), "the hammer's shield is held in the off hand", JSON.stringify(a.v.gear));
      t.ok(a.v.gear?.gloves?.folder?.startsWith("armor/"), "the worn gloves are drawn over the arms", JSON.stringify(a.v.gear));
      t.ok(a.v.glow && a.v.glowK === 1 && a.v.gear?.sparks !== undefined, "gear at +10 glows and throws sparks", JSON.stringify([a.v.glow, a.v.glowK, a.v.gear?.sparks]));
      t.ok(a.v.levels.some((l) => l >= 3), "worn pieces carry their level for the shine sweep", a.v.levels.join(","));
      await t.shot(a.p, "barbarian");
      // A Scholar: a tome in both hands; a Monk: wraps over the hand.
      const b = await look("class=scholar_codex_of_ages");
      t.ok(b.v.weapon?.book?.both, "the codex is held upright in both hands", JSON.stringify(b.v.weapon));
      const c = await look("class=monk_dawnfist_wraps");
      t.ok(c.v.gear?.wrap?.folder?.startsWith("weapons/") && c.v.gear?.gloves, "the monk's wraps and gloves are drawn over the hands", JSON.stringify(c.v.gear));
      t.summary = "shield, gloves, glow and sparks on a Barbarian, the codex in two hands, wraps on a Monk";
    },
  },
];
