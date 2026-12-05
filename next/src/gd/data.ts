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

export function installData(root: string, classes: Record<string, any>, scripts: Record<string, any> = {}): void {
  const built = new Map<string, any>();

  const readJson = (p: string): any => {
    const rel = p.replace(/^res:\/\//, '');
    const file = path.join(root, rel + '.json');
    return JSON.parse(fs.readFileSync(file, 'utf8'));
  };

  const convert = (v: any): any => {
    if (v === null || typeof v !== 'object') return v;
    if (Array.isArray(v)) return v.map(convert);
    if ('$ref' in v) return G.res(v.$ref);
    if ('$v2i' in v) return new G.V2i(v.$v2i[0], v.$v2i[1]);
    if ('$r2i' in v) return new G.R2i(new G.V2i(v.$r2i[0], v.$r2i[1]), new G.V2i(v.$r2i[2], v.$r2i[3]));
    if ('$v2' in v) return new G.V2f(v.$v2[0], v.$v2[1]);
    if ('$color' in v) return new G.Color();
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

  G.setResolver((p: string) => {
    if (built.has(p)) return built.get(p);
    // a data file can point at a script (a region's fight): res://scripts/sim/<stem>.gd is the transpiled class itself
    if (p.endsWith('.gd')) {
      const cls = scripts[path.basename(p, '.gd')];
      if (!cls) throw new Error('no script class for ' + p);
      return cls;
    }
    return build(readJson(p));
  });
}
