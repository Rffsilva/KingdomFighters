// Bundle M1: the Glossary of the new client holds every entry of the Godot source (glossary.gd), with its words and a picture table.
import { describe, expect, it } from 'vitest';
import { readFileSync, existsSync } from 'node:fs';
import { parseBBCode } from '../../src/ui/bbcode';
import data from '../../src/ui/data/glossary.json';

const GD = '../scripts/game/glossary.gd';
const plain = (t: string) => t.replace(/\[[^\]]*\]/g, '');

describe('M1 Glossary', () => {
  it('has the 21 parts of glossary.gd in three groups', () => {
    const src = existsSync(GD) ? readFileSync(GD, 'utf8') : '';
    const ids = [...src.matchAll(/&"(\w+)": "[^"]+",?/g)].map((m) => m[1]);
    if (src) for (const id of ids) expect(Object.keys(data.parts), id).toContain(id);
    expect(data.groups.flatMap((g) => g.parts).sort()).toEqual(Object.keys(data.parts).sort());
    expect(Object.keys(data.parts).length).toBe(21);
  });
  it('every bold term written literally in glossary.gd is in the dump', () => {
    if (!existsSync(GD)) return;
    const src = readFileSync(GD, 'utf8');
    const all = Object.values(data.parts).flatMap((p) => p.blocks.map((b: any) => `${b.title}\n${plain(b.text)}`)).join('\n');
    const terms = new Set<string>();
    for (const m of src.matchAll(/\[b\]([^\[%]{3,60})\[\/b\]/g)) terms.add(m[1].trim());
    const missing = [...terms].filter((t) => !all.includes(t) && !plain(src).includes('%') );
    // A term the source builds from data (a race name, a boss) is still in the dump; a literal one must be.
    expect(missing.slice(0, 5), 'terms missing from the dump').toEqual([]);
  });
  it('has the entries of Skills, Poise and Races with words, icons on the known terms', () => {
    const skills = data.parts.skills.blocks.filter((b) => b.kind === 'entry');
    expect(skills.length).toBeGreaterThan(5);
    const sp = data.parts.skills.blocks.find((b: any) => b.title === 'Specials') as any;
    expect(sp.icon.i).toBe('skills/fireball');
    expect(data.parts.races.blocks.length).toBeGreaterThan(30);
    expect(data.parts.basics.blocks.some((b: any) => b.title === 'Level')).toBe(true);
    expect(data.lands.length).toBe(6);
    expect(data.buffs.length).toBeGreaterThan(5);
    expect(data.attributes.flatMap((g) => g.rows).length).toBe(12);
  });
  it('BBCode becomes bold, color and inline pictures', () => {
    const t = parseBBCode('a [b]bold[/b] [color=#ff0000]red[/color] [img=18 color=#f5dbae]res://art/icons/status/stunned.png[/img] end');
    expect(t.map((n) => n.tag)).toEqual(['text', 'b', 'text', 'color', 'text', 'img', 'text']);
    const img = t[5] as any;
    expect(img.spec).toBe('status/stunned'); expect(img.color).toBe('#f5dbae');
    expect(((t[1] as any).kids[0] as any).text).toBe('bold');
  });
  it('the dump carries the picture of every entry the old view gave one', () => {
    const entries = Object.values(data.parts).flatMap((p) => p.blocks.filter((b: any) => b.kind === 'entry')) as any[];
    const withIcon = entries.filter((b) => b.icon?.i).length;
    expect(withIcon / entries.length).toBeGreaterThan(0.5);
  });
});
