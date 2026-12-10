// The Kingdom tour (scripts/game/kingdom_tour.gd, courtyard.gd, tour_card.gd, tour_hint.gd; data/tutorial/kingdom_tour.tres), fitted to the
// new client: a new family starts in the Crypt's first floor, and the first time the courtyard opens after it the FIRST STEPS are offered
// (the Helper, the Armory, the Trainer, the Gatekeeper: one short line each with the guide arrow, no card, no pause). The Helper's
// "Kingdom tour" button starts the full tour: a welcome card, then a card at each stop (name, what it is for, Continue), then "Where to
// start". Stops still closed to the character (stop_reveal.ts) and parked systems are passed over. Pure logic with its stores injected; the
// DOM cards are built by `tourCard`.
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";
import { closedReason, closedIds } from "./stop_reveal";

export interface Stop { id: string; spot: string; title: string; intro: string; instruction: string; hint: string; first_step: number }
export interface TourText { WELCOME_TITLE: string; WELCOME: string; WELCOME_GO: string; WELCOME_SKIP: string; FINISH_TITLE: string; FINISH: string; FINISH_GO: string; FIRST_STEPS: string; FIRST_STEPS_LAST: string; SKIPPED: string }

/** What the tour needs of the world: which stops are done, the character, which spots are parked. */
export interface TourEnv {
  stops: Stop[];
  text: TourText;
  done(): Set<string>;
  markDone(id: string): void;
  sheet(): { level: number; quests_done: Iterable<unknown> } | null;
  parked(spot: string): boolean;
  offered(): boolean;
  markOffered(): void;
  /** The welcome card was answered once (the old game read "nothing finished"; here the Helper marks a stop as visited the moment he is used). */
  welcomed(): boolean;
  markWelcomed(): void;
}

export type TourEvent =
  | { kind: "card"; index: number; total: number; stop: Stop }
  | { kind: "finish"; note: string }
  | { kind: "first_steps_done"; line: string };

/** The tour's state: first steps (a short walk, no pause) and the full tour (cards). */
export class TourFlow {
  firstOn = false;
  firstList: Stop[] = [];
  firstIndex = 0;
  active = false;
  index = 0;
  constructor(private env: TourEnv) {}

  private closed = (spot: string): boolean => spot !== "pen" && (this.env.parked(spot) || closedReason(spot, this.env.sheet()) !== "");
  private usable = (): Stop[] => this.env.stops.filter((s) => !this.closed(s.spot));

  /** The first-run offer: the first steps, once per device, until taken (courtyard.gd `_offer_tour`). Returns whether it began. */
  offerFirstSteps(): boolean {
    if (this.env.offered() || this.env.done().size > 0) return false;
    this.env.markOffered();
    return this.startFirstSteps();
  }
  startFirstSteps(): boolean {
    this.firstList = this.env.stops.filter((s) => s.first_step > 0 && !this.closed(s.spot)).sort((a, b) => a.first_step - b.first_step);
    this.firstIndex = 0;
    this.firstOn = this.firstList.length > 0;
    return this.firstOn;
  }
  skipFirstSteps(): string { if (!this.firstOn) return ""; this.firstOn = false; return "Skipped. The Helper's Kingdom tour shows you round whenever you like."; }

  /** The full tour from the first stop not finished (the Helper's button): "welcome" when nothing is finished yet, else it is walking. */
  start(): "welcome" | "walk" | "none" {
    const list = this.usable();
    if (!list.length) return "none";
    const done = this.env.done();
    const next = list.findIndex((s) => !done.has(s.id));
    this.index = next >= 0 ? this.env.stops.indexOf(list[next]) : this.env.stops.indexOf(list[0]);
    this.firstOn = false;
    if (!this.env.welcomed()) { this.active = false; return "welcome"; }
    this.active = true;
    return "walk";
  }
  /** The welcome card's "Show me around". */
  begin(): void { this.env.markWelcomed(); this.active = true; }
  stop(): void { this.env.markWelcomed(); this.active = false; }

  /** The stop the guide arrow points to and the line beside it, or null. */
  target(): { spot: string; text: string } | null {
    this.skipDoneFirst();
    if (this.firstOn) { const s = this.firstList[this.firstIndex]; return { spot: s.spot, text: `${this.env.text.FIRST_STEPS} ${this.firstIndex + 1} of ${this.firstList.length}: ${s.title}. ${s.hint}` }; }
    if (this.active) { const s = this.env.stops[this.index]; return { spot: s.spot, text: `Kingdom tour: ${s.title}` }; }
    return null;
  }
  /** A first step the character already did (a stop visited out of order, say the Armory before the Helper) is not asked for again. */
  private skipDoneFirst(): void {
    if (!this.firstOn) return;
    const done = this.env.done();
    while (this.firstIndex < this.firstList.length && done.has(this.firstList[this.firstIndex].id)) this.firstIndex++;
    if (this.firstIndex >= this.firstList.length) this.firstOn = false;
  }
  /** The tour's instruction line for the stop being walked to (said when the walk starts or the next stop is asked for). */
  instruction(): string { return this.active ? `Kingdom tour: ${this.env.stops[this.index].instruction}` : ""; }

  /** Whether the character stands where the stop says. */
  private reached = (s: Stop, here: string | null, inPen: boolean): boolean => (s.spot === "pen" ? inPen : here === s.spot);

  /** One look at where the character stands: the first steps advance on arrival; the tour asks for the stop's card on arrival. */
  tick(here: string | null, inPen: boolean, menuUp: boolean): TourEvent | null {
    if (menuUp) return null;
    if (this.firstOn) {
      this.skipDoneFirst();
      if (!this.firstOn) return null;
      if (inPen) return null;
      const s = this.firstList[this.firstIndex];
      if (!this.reached(s, here, inPen)) return null;
      this.env.markDone(s.id);
      this.firstIndex++;
      if (this.firstIndex >= this.firstList.length) { this.firstOn = false; return s.spot === "gatekeeper" ? { kind: "first_steps_done", line: this.env.text.FIRST_STEPS_LAST } : null; }
      return null;
    }
    if (!this.active) return null;
    this.skipClosed();
    if (this.index >= this.env.stops.length) return null;
    const s = this.env.stops[this.index];
    if (!this.reached(s, here, inPen)) return null;
    return { kind: "card", index: this.usableNumber(s), total: this.usable().length, stop: s };
  }
  private usableNumber(s: Stop): number { return Math.max(0, this.usable().indexOf(s)) + 1; }
  private skipClosed(): void { while (this.index < this.env.stops.length && this.closed(this.env.stops[this.index].spot)) this.index++; }

  /** Continue on a stop's card: the stop is finished and the next one asked for; after the last one the finish card. */
  continueStop(): TourEvent | null {
    const s = this.env.stops[this.index];
    if (s) this.env.markDone(s.id);
    this.index++;
    this.skipClosed();
    if (this.index >= this.env.stops.length) {
      this.active = false;
      return { kind: "finish", note: closedIds(this.env.sheet()).length ? "\n\nSome places still show a CLOSED board. They open by themselves as you play: walk up to one and it tells you what it waits for." : "" };
    }
    return null;
  }
}

/** The card a tour stop shows (tour_card.gd): a kicker, the name, what it is for and one button. The game waits while it is open. */
export function tourCard(kicker: string, title: string, text: string, go: string, onGo: () => void, skip = "", onSkip: () => void = () => {}): Screen {
  const opened = performance.now();
  // A press in the card's first moments does not count, so a button still held from walking does not skip it (GUARD_MSEC).
  const guarded = (fn: () => void) => () => { if (performance.now() - opened >= 350) fn(); };
  const el = h("div.col", { "data-tour-card": title },
    h("div.muted", { style: { fontSize: "15px" } }, kicker),
    ...text.split("\n").map((l) => (l ? h("div", { style: { fontSize: "16px", lineHeight: "1.4" } }, l) : h("div", { style: { height: "6px" } }))),
    h("button.btn", { "data-f": true, "data-tour-go": true, onclick: guarded(onGo) }, go),
    skip ? h("button.btn", { "data-f": true, "data-tour-skip": true, onclick: guarded(onSkip) }, skip) : null);
  return { title, el, modal: true, hints: [{ key: "A", label: "Continue" }] };
}
