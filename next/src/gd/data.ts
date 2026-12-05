// The data loader: builds the sim's Resource objects from the JSON that tools/export_data.gd writes
// (next/data/<path under res://>.json). `installData(root, classes)` makes `res("res://data/x.tres")` work.
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as G from './runtime';

// Field names the generator renames because they are reserved in TypeScript (see RESERVED in gd2ts.py).
const RESERVED = new Set([
  'function', 'default', 'new', 'delete', 'let', 'class', 'of', 'export', 'import', 'yield', 'switch', 'case', 'this',
  'typeof', 'void', 'with', 'enum', 'package', 'interface', 'static', 'catch', 'try', 'throw', 'finally', 'do',
  'debugger', 'instanceof', 'super', 'extends', 'implements', 'private', 'public', 'protected', 'arguments', 'eval',
  'await', 'async', 'undefined', 'NaN', 'Infinity', 'constructor', 'var', 'const',
]);
const field = (n: string): string => (RESERVED.has(n) ? n + '_' : n);

/** `read` (optional) returns the parsed JSON of a file by its path under res:// (the browser fetches a bundle of them ahead of time); the default reads `root` with fs. */
export function installData(root: string, classes: Record<string, any>, read?: (rel: string) => any): void {
  G.setClasses(classes);
  const built = new Map<string, any>();

  const readJson = (p: string): any => {
    const rel = p.replace(/^res:\/\//, '');
    if (read) return read(rel);
    const file = path.join(root, rel + '.json');
    return JSON.parse(fs.readFileSync(file, 'utf8'));
  };

  const convert = (v: any): any => {
    if (v === null || typeof v !== 'object') return v;
    if (Array.isArray(v)) return v.map(convert);
    if ('$ref' in v) return G.res(v.$ref);
    if ('$v2i' in v) return new G.V2i(v.$v2i[0], v.$v2i[1]);
    if ('$v3i' in v) return new G.V3i(v.$v3i[0], v.$v3i[1], v.$v3i[2]);
    if ('$r2i' in v) return new G.R2i(new G.V2i(v.$r2i[0], v.$r2i[1]), new G.V2i(v.$r2i[2], v.$r2i[3]));
    if ('$v2' in v) return new G.V2f(v.$v2[0], v.$v2[1]);
    if ('$color' in v) return G.Color.html(v.$color);
    if ('$class' in v) return build(v);
    const d = new G.GDDict();
    for (const k of Object.keys(v)) d.set(k, convert(v[k]));
    return d;
  };

  const build = (j: any): any => {
    const Cls = classes[j.$class];
    if (!Cls) throw new Error('no class ' + j.$class + ' for ' + j.$path);
    const inst = new Cls();
    if (j.$path) {
      inst.resource_path = j.$path;
      built.set(j.$path, inst);
    }
    for (const k of Object.keys(j)) {
      if (k.startsWith('$')) continue;
      inst[field(k)] = convert(j[k]);
    }
    return inst;
  };

  // a script used as a resource (res://scripts/sim/morwen_fight.gd): the class generated from it
  const scriptClass = (p: string): any => {
    const stem = p.replace(/^.*\//, '').replace(/\.gd$/, '');
    const name = stem.split('_').map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join('');
    const Cls = classes[name];
    if (!Cls) throw new Error('no class ' + name + ' for script ' + p);
    return Cls;
  };
  G.setResolver((p: string) => {
    if (p.endsWith('.gd')) return scriptClass(p);
    if (built.has(p)) return built.get(p);
    return build(readJson(p));
  });
}
