// The Node server with the game's own rules (Kingdom, realm ops, exact vault cleaning): `npm run build:game` bundles it
// as dist/server.game.cjs. Needs the exported game data (`npm run data` in next/): data=DIR is the save folder,
// gamedata=DIR the exported data (default ../data next to the bundle's source).
import { resolve } from "node:path";
import * as fs from "node:fs";
import { installData } from "../../src/gd/data";
import { CLASSES } from "../../src/sim/_registry";
import { GAME_CLASSES } from "../../src/game/_registry";
import { installGameExternals } from "../../src/game/externals";
import { createGameVaultCodec } from "../../src/game/vaultCodec";
import { GameRealm } from "./game/gameRealm.js";
import { start, type Hooks } from "./main.js";

const args = Object.fromEntries(process.argv.slice(2).map((a) => { const i = a.indexOf("="); return i < 0 ? [a, "1"] : [a.slice(0, i), a.slice(i + 1)]; }));
const dataRoot = resolve(args.gamedata ?? "../data");

const hooks: Hooks = {
  attach(state) {
    installData(dataRoot, { ...CLASSES, ...GAME_CLASSES });
    installGameExternals((p) => {
      const file = resolve(dataRoot, "..", "..", p.replace(/^res:\/\//, ""));
      return fs.existsSync(file) ? fs.readFileSync(file, "utf8") : null;
    });
    state.codec = createGameVaultCodec();
    state.realmEngine = new GameRealm(
      state.store, dataRoot,
      (id) => String(state.accounts.accounts.get(id)?.name ?? ""),
      () => state.now(), (code, id) => state.kingdoms.roleOf(code, id),
      (id) => state.vault(id), (id, change) => state.grant(id, change),
    );
  },
};
start(hooks).catch((e) => {
  console.error(e);
  process.exit(1);
});
