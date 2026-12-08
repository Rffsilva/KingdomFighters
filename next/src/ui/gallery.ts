// Dev page for the menus: /menus.html#armory | skillBook | skillTree | castle | trainer | weaponMaster | blacksmith | bank | info | creator | hub | landing
// Feeds them from a real saved character (the data bundle: `npm run data && node tools/bundle_data.mjs`); ?class=barbarian picks the class.
import { MenuStack, screensFor, setArtBase } from "./index";
import { installBundle } from "./views/game";
import { demoGame } from "./views/demo";
import { skillBookData } from "./views/skills";
import { skillTree } from "./screens/skills";
import { partyRoom } from "./screens/lobby";

setArtBase("/art/");
const stack = new MenuStack();
(window as any).__stack = stack;
const name = location.hash.slice(1) || "landing";
const q = new URLSearchParams(location.search);
installBundle().then(() => {
  const game = demoGame(q.get("class") ?? "cleric");
  (window as any).__game = game;
  const s = screensFor(game, stack);
  const make: Record<string, () => any> = {
    ...s,
    skillTree: () => { const d = skillBookData(game); return skillTree(d.equipped()[0], d); },
    party: () => partyRoom("Greywater"),
    tree: () => s.castle("Tree"),
  };
  stack.push((make[name] ?? make.landing)());
  stack.onEmpty = () => setTimeout(() => stack.push(make[name]?.() ?? make.landing()), 400);
  document.body.dataset.ready = "1";
}).catch((e) => { document.body.textContent = "Menus need the data bundle: " + e; });
