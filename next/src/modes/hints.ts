// The Hints switch (Settings, Play) for code that has no Shell at hand (a Mode run on its own page): read from the saved settings. Default on.
import { SETTINGS_KEY } from "../ui/views/settings";
export function hintsOn(): boolean {
  try { const v = JSON.parse(globalThis.localStorage?.getItem(SETTINGS_KEY) ?? "null"); return typeof v?.hints === "boolean" ? v.hints : true; } catch { return true; }
}
