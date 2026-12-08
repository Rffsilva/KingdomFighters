import "./theme.css";
import { h } from "./dom";
import { MenuStack, Screen } from "./stack";
import { armory } from "./screens/armory";
import { skillBook } from "./screens/skills";
import { castle, type CastleTab } from "./screens/kingdom";
import { kingdoms } from "./screens/lobby";
import { settings } from "./screens/settings";
import { trainer, weaponMaster, blacksmith, gambler, bank, info } from "./screens/npcs";
import { creator } from "./screens/creator";
import type { Game } from "./views/game";
import { armoryData } from "./views/armory";
import { skillBookData } from "./views/skills";
import { castleData } from "./views/castle";
import { throneData, treeData, estateData, rollData } from "./views/keep";
import { loadRoster } from "../client/local_save";
import { trainerData, weaponMasterData, blacksmithData, bankData, infoData, gamblerData } from "./views/npcs";
import { SettingsStore } from "./views/settings";
import type { Input } from "../client/input";
import { creatorData } from "./views/creator";

export { MenuStack } from "./stack";
export { setBase, setArtBase } from "./dom";
export * as kit from "./kit";
export { Game } from "./views/game";
export { SettingsStore } from "./views/settings";

/** Every menu, fed from one live Game (the saved character, the Armory and the Kingdom). */
export function screensFor(game: Game, stack: MenuStack, settingsStore: SettingsStore = new SettingsStore(), input?: Input) {
  const door = (label: string, to: () => Screen) => h("button.btn", { "data-f": true, onclick: () => stack.push(to()) }, label);
  const s = {
    armory: () => armory(armoryData(game)),
    skillBook: () => skillBook(stack, skillBookData(game)),
    castle: (tab: CastleTab = "Buildings") => {
      // The family's characters: the saved ones, with the one in play taken from the live game.
      const family = () => loadRoster().slots.map((c: any) => (c && String(c.name) === String(game.sheet.name) ? game.sheet : c)).concat(game.sheet).filter((c: any, i: number, a: any[]) => c && a.findIndex((x) => x && String(x.name) === String(c.name)) === i);
      return castle(castleData(game), { throne: throneData(game), tree: treeData(game, family), estate: estateData(game), roll: rollData(game, family) }, tab);
    },
    trainer: () => trainer(trainerData(game)),
    weaponMaster: () => weaponMaster(weaponMasterData(game)),
    blacksmith: () => blacksmith(blacksmithData(game)),
    gambler: () => gambler(gamblerData(game)),
    bank: () => bank(bankData(game)),
    info: () => info(infoData(game)),
    creator: () => creator(creatorData(game), () => stack.back()),
    kingdoms: () => kingdoms(stack),
    settings: () => settings(settingsStore, input),
    /** Stand-in for the courtyard's NPC stops until the world scene exists: opens each NPC menu. */
    hub: (): Screen => ({ get title() { return `Courtyard · ${game.sheet.name}`; }, el: h("div.landing", null, door("Armory", s.armory), door("Skill book", s.skillBook), door("Castle", s.castle), door("Trainer", s.trainer), door("Weapon Master", s.weaponMaster), door("Blacksmith", s.blacksmith), door("Gambler", s.gambler), door("Bank", s.bank), door("New family", s.creator)) }),
    /** The landing menu: four doors. */
    landing: (): Screen => ({ title: "Kingdom Fighters", el: h("div.landing", null, door("Kingdom", s.hub), door("Online", s.kingdoms), door("Settings", s.settings), door("Info", s.info)), hints: [{ key: "A", label: "Choose" }] }),
  };
  return s;
}
