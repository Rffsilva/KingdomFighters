// The menu sounds' rate limits, a port of SoundPlayer.ui_allowed (scripts/game/sound_player.gd): one sound a press, a calm ui_move.
// Pure (the clock and the frame come in), so the test can drive it; the GameAudio asks it for every `ui_*` sound it is told to play.

/** A `ui_move` never follows another within this many milliseconds (a held direction or a rebuilt menu never rattles). */
export const MOVE_GAP_MSEC = 70;
/** A slider's tick has its own, shorter gap. */
export const SLIDER_GAP_MSEC = 50;
/** No `ui_move` in the frame of a press or this many frames after it: the press wins, the focus a rebuilt menu grabs is not a step. */
export const PRESS_QUIET_FRAMES = 6;
/** The sounds that are a press. */
export const PRESS_SOUNDS = ["ui_select", "ui_back", "ui_open", "ui_close", "ui_tab"];
/** A `ui_back` is dropped when a window closed this many frames before it (one sound for one press). */
export const CLOSE_QUIET_FRAMES = 1;
/** A control does not blip for a focus in the frames right after it appeared (a menu opening on its first button). */
export const NEW_NODE_FRAMES = 4;

export class UiGate {
  private windowFrame = -1000;
  private lastMove = -100000;
  private lastSlider = -100000;
  private pressFrame = -100000;
  private closeFrame = -100000;

  /** A window opened in this frame: the button that did it stays silent (`selectAllowed`). */
  markWindow(frame: number): void { this.windowFrame = frame; }
  /** A window closed: the `ui_back` of the same press is dropped. */
  markClosed(frame: number): void { this.closeFrame = frame; this.windowFrame = frame; }
  /** A button's press, asked at the end of its frame so that a button that opens or closes a window makes the window's sound alone. */
  selectAllowed(frame: number): boolean { return frame !== this.windowFrame; }

  /** Whether a menu sound may start now (`now` in ms, `frame` the process frame), noting it when it does. Any other sound is always allowed. */
  allowed(sound: string, now: number, frame: number): boolean {
    if (sound === "ui_move") {
      if (now - this.lastMove < MOVE_GAP_MSEC || frame - this.pressFrame <= PRESS_QUIET_FRAMES) return false;
      this.lastMove = now;
    } else if (sound === "ui_slider") {
      if (now - this.lastSlider < SLIDER_GAP_MSEC) return false;
      this.lastSlider = now;
    } else if (PRESS_SOUNDS.includes(sound)) {
      if (sound === "ui_back" && frame - this.closeFrame <= CLOSE_QUIET_FRAMES) return false;
      this.pressFrame = frame;
    }
    return true;
  }
}

let frames = 0, ticking = false;
/** The page's frame counter (Engine.get_process_frames): counts animation frames once asked for the first time. */
export function frameCount(): number {
  if (!ticking && typeof requestAnimationFrame === "function") {
    ticking = true;
    const tick = () => { frames++; requestAnimationFrame(tick); };
    requestAnimationFrame(tick);
  }
  return frames;
}
