// Dev page for the menus: /menus.html#armory | skillBook | skillTree | castle | kingdoms | party | settings | landing
import { MenuStack, screens } from "./index";
import { skillTree } from "./screens/skills";
import { partyRoom } from "./screens/lobby";
import { skills } from "./mock";

const stack = new MenuStack();
const w = window as any;
w.__stack = stack;
const name = location.hash.slice(1) || "landing";
const make: Record<string, () => any> = {
  landing: () => screens.landing(stack), hub: () => screens.hub(stack), armory: () => screens.armory(), skillBook: () => screens.skillBook(stack),
  skillTree: () => skillTree(skills[0]), castle: () => screens.castle(), kingdoms: () => screens.kingdoms(stack), party: () => partyRoom("Greywater"), settings: () => screens.settings(), trainer: () => screens.trainer(), weaponMaster: () => screens.weaponMaster(), blacksmith: () => screens.blacksmith(), gambler: () => screens.gambler(), bank: () => screens.bank(), info: () => screens.info(), creator: () => screens.creator(),
};
stack.push((make[name] ?? make.landing)());
stack.onEmpty = () => setTimeout(() => stack.push(make[name]?.() ?? make.landing()), 400);
