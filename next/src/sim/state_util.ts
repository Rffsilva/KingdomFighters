// Hand-written (not generated): the port of scripts/sim/state_util.gd. Copies the fields of a sim object to a
// dictionary and back, so the sim can save and restore its whole state. Resources are shared, never copied; arrays and
// dictionaries are copied one level deep.
import * as G from '../gd/runtime';

export class StateUtil extends G.GDObject {
  /** The stored fields of a sim object (GDScript script variables): its own properties. */
  static names_of(obj: any): string[] {
    return Object.keys(obj);
  }
  static read(obj: any): any {
    const out = new G.GDDict();
    for (const name of Object.keys(obj)) {
      const v = obj[name];
      out.set(name, Array.isArray(v) ? v.slice() : v instanceof G.GDDict ? v.$duplicate() : v);
    }
    return out;
  }
  static write(obj: any, state: any): void {
    for (const [key, v] of state.entries()) {
      obj[key] = Array.isArray(v) ? v.slice() : v instanceof G.GDDict ? v.$duplicate() : v;
    }
  }
}
