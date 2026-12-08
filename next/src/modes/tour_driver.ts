// Runs the Kingdom tour inside the courtyard: asks the TourFlow where the character stands, pushes the cards on the menu stack (the game
// waits while one is open) and says the instruction lines. KingdomMode holds one and calls it from three places.
import type { Shell } from "../client/shell";
import { TourFlow, tourCard, type TourEnv, type TourEvent } from "./tour_flow";

export class TourDriver {
  readonly flow: TourFlow;
  /** What the mode needs: the lines to say (a toast), the "{use}" word of the device in the player's hands. */
  constructor(private shell: Shell, private env: TourEnv, private say: (line: string) => void, private use: () => string) { this.flow = new TourFlow(env); }

  private push(card: ReturnType<typeof tourCard>): void { this.shell.input.enabled = false; this.shell.menu.push(card); }
  private close(): void { this.shell.menu.closeAll(); this.shell.input.enabled = true; }
  private deliver(ev: TourEvent | null): void {
    if (!ev) return;
    const T = this.env.text;
    if (ev.kind === "first_steps_done") this.say(ev.line);
    else if (ev.kind === "finish") this.push(tourCard("Kingdom tour  ·  done", T.FINISH_TITLE, T.FINISH + ev.note, T.FINISH_GO, () => this.close()));
    else {
      const last = ev.index >= ev.total;
      this.push(tourCard(`Kingdom tour  ·  ${ev.index} of ${ev.total}`, ev.stop.title, ev.stop.intro.replace(/\{use\}/g, this.use()), last ? "Finish" : "Continue", () => {
        this.close();
        const after = this.flow.continueStop();
        if (after) this.deliver(after);
        else this.say(this.flow.instruction().replace(/\{use\}/g, this.use()));
      }));
    }
  }

  /** The first courtyard after the first fight: the first steps are offered once (a line and the guide arrow, no card). */
  offer(): void { this.flow.offerFirstSteps(); }

  /** Called every courtyard tick with the stop under the feet. */
  tick(here: string | null, inPen: boolean): void { this.deliver(this.flow.tick(here, inPen, !!this.shell.menu.top)); }

  /** The Helper's "Kingdom tour" button: the welcome card on a first tour, else the walk to the first stop not finished. */
  startFromHelper(): void {
    const T = this.env.text, r = this.flow.start();
    this.close();
    if (r === "welcome") {
      this.push(tourCard("Kingdom tour", T.WELCOME_TITLE, T.WELCOME, T.WELCOME_GO, () => { this.close(); this.flow.begin(); this.say(this.flow.instruction().replace(/\{use\}/g, this.use())); },
        T.WELCOME_SKIP, () => { this.close(); this.flow.stop(); this.say(T.SKIPPED); }));
    } else if (r === "walk") this.say(this.flow.instruction().replace(/\{use\}/g, this.use()));
  }
}
