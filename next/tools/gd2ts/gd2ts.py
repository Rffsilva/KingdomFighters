#!/usr/bin/env python3
"""gd2ts: turns the sim's GDScript (scripts/sim/*.gd) into TypeScript (next/src/sim/*.ts).

    python3 next/tools/gd2ts/gd2ts.py [--src scripts/sim] [--out next/src/sim] [--only a.gd,b.gd]

Deterministic and re-runnable: the .gd files stay the source of truth while the Godot game ships; the .ts files are
generated (never edit them by hand: change this tool, or add a hand-written file to HAND in this script).
Semantics kept: int division truncates, bit ops are 64-bit exact, Vector2i is an immutable value (V2i), Dictionary is
insertion-ordered (GDict), Array methods keep GDScript names (shims in next/src/gd/runtime.ts), `%` on a String formats.
"""
import argparse
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from gdparse import N, parse_file  # noqa: E402

# Scripts written by hand in next/src/sim/ (not generated).
HAND = {'state_util'}

# Functions left out of the port: file and engine IO of the Godot client (the web client has its own storage).
SKIP_FUNCS = {
    'account_store': {'load_saved', 'save', '_saved_dict'},
    # mixed logic and widget builders: only the logic is ported
    'cut_view': {'chip', 'fill'},
    'stat_marks': {'chip', 'row', 'fill', 'icon_rect', 'named', 'icon', 'bbcode'},
    'party_role': {'icon'},
    'world_link': {'release_listeners'},  # Godot signal introspection; the TS link drops its listeners by building a new one
    'state_codec': {'pack', 'unpack'},  # Godot var_to_bytes + zstd: the TS side packs with its own wire format
    'kingdom_tour': {'should_offer', 'mark_offered', 'read_done', 'mark_done'},  # the tour's progress file on the device
    'context': {'live'},  # QuestBook.Context: reads the device's tutorial and tour progress
}

RESERVED = {
    'function', 'default', 'new', 'delete', 'let', 'class', 'of', 'export', 'import', 'yield', 'switch', 'case', 'this',
    'typeof', 'void', 'with', 'enum', 'package', 'interface', 'static', 'catch', 'try', 'throw', 'finally', 'do',
    'debugger', 'instanceof', 'super', 'extends', 'implements', 'private', 'public', 'protected', 'arguments', 'eval',
    'await', 'async', 'undefined', 'NaN', 'Infinity', 'constructor', 'var', 'const',
}
STATIC_CLASH = {'name', 'length', 'prototype', 'caller', 'arguments', 'apply', 'call', 'bind'}

# Builtin methods (on Array, Dictionary, String, Vector2i, Rect2i, Callable, Object): called as recv.$name(...)
# unless the receiver is statically one of the sim's own classes. Implemented in runtime.ts.
BUILTIN_METHODS = {
    'size', 'is_empty', 'has', 'has_all', 'find', 'rfind', 'count', 'front', 'back', 'pop_back', 'pop_front', 'pop_at',
    'append', 'append_array', 'push_back', 'push_front', 'insert', 'erase', 'remove_at', 'clear', 'resize', 'fill',
    'duplicate', 'slice', 'filter', 'map', 'any', 'all', 'reduce', 'sort', 'sort_custom', 'reverse', 'max', 'min',
    'keys', 'values', 'get', 'set', 'merge', 'get_or_add', 'find_key', 'hash', 'bsearch', 'find_custom',
    'length', 'begins_with', 'ends_with', 'split', 'substr', 'to_int', 'to_lower', 'to_upper', 'contains', 'join',
    'replace', 'strip_edges', 'left', 'right', 'is_valid_int', 'to_float', 'repeat', 'trim_prefix', 'trim_suffix',
    'capitalize', 'lstrip', 'rstrip', 'pad_zeros', 'format', 'c_unescape', 'unicode_at', 'is_empty', 'split_floats',
    'distance_to', 'distance_squared_to', 'abs', 'sign', 'length_squared', 'dot', 'aspect', 'clamp', 'maxi', 'mini',
    'has_point', 'grow', 'intersects', 'get_center', 'expand', 'merge_rect', 'intersection', 'encloses', 'grow_individual',
    'call', 'is_valid', 'callv', 'bind', 'get_instance_id', 'get_script', 'get_property_list', 'is_class', 'to_string',
    'is_null', 'to_lower', 'to_upper', 'json_stringify', 'duplicate_deep', 'slice_', 'erase_', 'sorted', 'is_read_only',
    'make_read_only', 'is_typed', 'parse', 'get_data', 'get_error_message', 'get_error_line', 'bsearch_custom', 'shuffle', 'pick_random', 'max_', 'assign', 'to_utf8_buffer', 'get_string_from_utf8',
    'randi', 'randi_range', 'randf', 'connect', 'emit', 'disconnect', 'is_connected', 'compress', 'decompress', 'put_u8', 'put_8', 'put_u16', 'put_16', 'put_u32', 'put_32', 'get_u8', 'get_8', 'get_u16', 'get_16', 'get_u32', 'get_32', 'put_data', 'put_utf8_string', 'get_utf8_string', 'get_available_bytes', 'seek', 'get_position', 'decode_u8', 'encode_u8', 'to_array', 'compare', 'nocasecmp_to', 'is_subsequence_of', 'sha256_text', 'md5_text',
}

BUILTIN_TYPES = {'int', 'float', 'bool', 'String', 'StringName', 'Variant', 'void', 'Array', 'Dictionary', 'Vector2i',
                 'Vector2', 'Vector3i', 'Rect2i', 'Callable', 'Object', 'Resource', 'RefCounted', 'PackedInt32Array',
                 'PackedByteArray', 'PackedStringArray', 'PackedInt64Array', 'PackedFloat32Array', 'PackedVector2Array', 'Node', 'Color'}

INT, FLOAT, BOOL, STR, V2I, R2I, ARR, DICT = 'int', 'float', 'bool', 'String', 'Vector2i', 'Rect2i', 'Array', 'Dictionary'


def norm_type(t):
    if t is None:
        return None
    t = t.strip()
    if t in ('StringName', 'NodePath'):
        return STR
    if t in ('PackedInt32Array', 'PackedByteArray', 'PackedInt64Array'):
        return 'Array[int]'
    if t == 'PackedStringArray':
        return 'Array[String]'
    if t == 'PackedFloat32Array':
        return 'Array[float]'
    if t.startswith('Dictionary['):
        return DICT
    if t.startswith('Array['):
        inner = norm_type(t[6:-1])
        return 'Array[%s]' % inner
    if t in ('Variant', 'void'):
        return None
    return t


def is_arr(t):
    return isinstance(t, str) and (t == ARR or t.startswith('Array['))


def elem_of(t):
    if isinstance(t, str) and t.startswith('Array['):
        return t[6:-1]
    return None


def ident(name):
    return name + '_' if name in RESERVED else name


class ClassInfo:
    def __init__(self, node):
        self.node = node
        self.name = node.name
        self.extends = node.extends
        self.vars = {}      # name -> (type, static, const, node)
        self.funcs = {}     # name -> node
        self.enums = {}     # enum name -> {value: int}
        self.enum_vals = {}  # value name -> int (anonymous enums and every named one's members, per class)
        self.anon_enum_names = set()


def split_inner_classes(path):
    """A game script with inner classes (`class Quest:` at column 0) becomes the outer script and one script per inner class
    (written to a temp folder, `class_name` added, the body dedented): the generator knows no nested classes. The outer's
    constants are copied into each inner class when they are plain `const` lines, so the inner code still finds them."""
    import tempfile
    lines = open(path, encoding='utf-8').read().split('\n')
    out_main, blocks, i = [], [], 0
    consts, k = [], 0
    while k < len(lines):
        if lines[k].startswith('const '):
            chunk = [lines[k]]
            depth = sum(lines[k].count(c) for c in '[{(') - sum(lines[k].count(c) for c in ']})')
            while depth > 0 and k + 1 < len(lines):
                k += 1
                chunk.append(lines[k])
                depth += sum(lines[k].count(c) for c in '[{(') - sum(lines[k].count(c) for c in ']})')
            consts.extend(chunk)
        k += 1
    while i < len(lines):
        m = re.match(r'^class (\w+)(?: extends (\w+))?:\s*$', lines[i])
        if not m:
            out_main.append(lines[i])
            i += 1
            continue
        name, ext = m.group(1), m.group(2)
        body = []
        i += 1
        while i < len(lines) and (lines[i].startswith('\t') or lines[i].strip() == ''):
            body.append(lines[i][1:] if lines[i].startswith('\t') else lines[i])
            i += 1
        blocks.append((name, ext, body))
    if not blocks:
        return [(path, True)]
    tmp = tempfile.mkdtemp(prefix='gd2ts_inner_')
    res = []
    main = os.path.join(tmp, os.path.basename(path))
    open(main, 'w', encoding='utf-8').write('\n'.join(out_main))
    res.append((main, True))
    for name, ext, body in blocks:
        text = ['class_name %s' % name]
        if ext:
            text.append('extends %s' % ext)
        own = [l for l in body if l.startswith('extends ')]
        body = [l for l in body if not l.startswith('extends ')]
        if not ext:
            text.append(own[0] if own else 'extends RefCounted')
        text.extend(consts)
        text.extend(body)
        stem = re.sub(r'(?<!^)(?=[A-Z])', '_', name).lower()
        fp = os.path.join(tmp, stem + '.gd')
        open(fp, 'w', encoding='utf-8').write('\n'.join(text))
        res.append((fp, True))
    return res


class Gen:
    def __init__(self, src_dir, extra=()):
        self.classes = {}
        self.stats = {'unknown_attr': 0, 'dyn_ops': 0, 'dyn_truthy': 0, 'dyn_index': 0}
        self.unknown_log = []
        paths = [(p, False) for p in sorted(glob.glob(os.path.join(src_dir, '*.gd')))] + [(p, True) for p in extra]
        self.skipped = []
        expanded = []
        for p, is_extra in paths:
            if is_extra:
                expanded.extend(split_inner_classes(p))
            else:
                expanded.append((p, False))
        paths = expanded
        for p, is_extra in paths:
            try:
                node = parse_file(p)
            except Exception as ex:  # noqa: a game-side file the parser cannot read is reported and left out
                if not is_extra:
                    raise
                self.skipped.append('%s: %s' % (os.path.basename(p), ex))
                continue
            node.stem = os.path.splitext(os.path.basename(p))[0]
            if node.name is None:
                node.name = ''.join(w.capitalize() for w in node.stem.split('_'))
            ci = ClassInfo(node)
            ci.stem = node.stem
            ci.extra = is_extra  # game-side class: written to --extra-out, imports sim classes from ../sim
            self.classes[node.name] = ci
        self.stem_of = {n: c.stem for n, c in self.classes.items()}
        for ci in self.classes.values():
            self.index_class(ci)
        # all method names defined by any sim class (for `$alias` generation and unknown-receiver calls)
        self.all_methods = set()
        self.all_members = set()
        for ci in self.classes.values():
            for fn in ci.funcs:
                self.all_methods.add(fn)
            for vn in ci.vars:
                self.all_members.add(vn)

    # ------------------------------------------------------------------ indexing
    def index_class(self, ci):
        for m in ci.node.members:
            if m.kind == 'var':
                ci.vars[m.name] = [self.var_type(m, ci), m.static, m.const, m]
            elif m.kind == 'func':
                ci.funcs[m.name] = m
            elif m.kind == 'enum':
                vals = {}
                nxt = 0
                for vn, ve in m.values:
                    if ve is not None:
                        v = self.const_int(ve, ci, vals)
                        if v is not None:
                            nxt = v
                    vals[vn] = nxt
                    nxt += 1
                if m.name:
                    ci.enums[m.name] = vals
                else:
                    for vn, v in vals.items():
                        ci.vars[vn] = [INT, True, True, N('var', name=vn, init=None, type=INT, const=True, static=True,
                                                          infer=False, ann=[], line=0, getter=None, setter=None)]
                        ci.anon_enum_names.add(vn)
                        ci.enum_vals[vn] = v

    def const_int(self, e, ci, local):
        if e.kind == 'num' and not e.isfloat:
            return e.v
        if e.kind == 'name' and e.id in local:
            return local[e.id]
        if e.kind == 'unary' and e.op == '-':
            v = self.const_int(e.e, ci, local)
            return -v if v is not None else None
        return None

    def var_type(self, m, ci):
        if m.type:
            return self.resolve_type(norm_type(m.type), ci)
        return None  # inferred later by infer_member_types

    def resolve_type(self, t, ci):
        """A declared type name -> our type strings; enums become int."""
        if t is None:
            return None
        if t.startswith('Array['):
            return 'Array[%s]' % (self.resolve_type(t[6:-1], ci) or 'Variant')
        if '.' in t:
            head, tail = t.split('.', 1)
            if head in self.classes and tail in self.classes[head].enums:
                return INT
            return t
        if ci is not None:
            c = ci
            while c is not None:
                if t in c.enums:
                    return INT
                c = self.classes.get(c.extends)
        return t

    # ------------------------------------------------------------------ member lookup through the extends chain
    def find_member(self, cname, name):
        c = self.classes.get(cname)
        while c is not None:
            if name in c.vars:
                return c, 'var', c.vars[name]
            if name in c.funcs:
                return c, 'func', c.funcs[name]
            if name in c.enums:
                return c, 'enum', c.enums[name]
            c = self.classes.get(c.extends)
        return None

    def find_enum_of_value(self, cname, vname):
        pass

    # ------------------------------------------------------------------ the main entry
    def gen_all(self, out_dir, only=None):
        os.makedirs(out_dir, exist_ok=True)
        # first pass: infer member types declared with := (iterate to a fixpoint, roughly)
        for _ in range(3):
            for ci in self.classes.values():
                for name, rec in ci.vars.items():
                    if rec[0] is None and rec[3].init is not None:
                        t = self.infer_member(ci, rec[3])
                        if t:
                            rec[0] = t
        written = []
        for name, ci in self.classes.items():
            if ci.stem in HAND:
                continue
            if only and ci.stem + '.gd' not in only:
                continue
            text = ClassEmitter(self, ci).emit()
            path = os.path.join(out_dir, ci.stem + '.ts')
            with open(path, 'w', encoding='utf-8') as f:
                f.write(text)
            written.append(path)
        return written

    def infer_member(self, ci, var):
        em = ClassEmitter(self, ci)
        em.static_ctx = True
        em.scopes = [{}]
        try:
            return em.type_of(var.init)
        except Exception:
            return None


# ----------------------------------------------------------------------------------------------------------------------

BUILTIN_RET = {
    # name -> type returned by the global function
    'absi': INT, 'mini': INT, 'maxi': INT, 'clampi': INT, 'signi': INT, 'floori': INT, 'ceili': INT, 'roundi': INT,
    'int': INT, 'len': INT, 'posmod': INT, 'wrapi': INT, 'snappedi': INT, 'randi': INT, 'str': STR, 'bool': BOOL,
    'float': FLOAT, 'sqrt': FLOAT, 'absf': FLOAT, 'pow': FLOAT, 'is_instance_valid': BOOL, 'typeof': INT,
    'hash': INT, 'sign': None, 'floor': FLOAT, 'ceil': FLOAT, 'round': FLOAT, 'range': 'Array[int]',
    'Vector2i': V2I, 'Vector2': 'Vector2', 'Rect2i': R2I, 'PackedInt32Array': 'Array[int]', 'PackedByteArray': 'Array[int]',
    'PackedStringArray': 'Array[String]', 'Array': ARR, 'Dictionary': DICT, 'floorf': FLOAT, 'ceilf': FLOAT,
    'roundf': FLOAT, 'clampf': FLOAT, 'lerpf': FLOAT, 'minf': FLOAT, 'maxf': FLOAT, 'randf': FLOAT, 'sqrt_': FLOAT,
    'max': None, 'min': None, 'abs': None, 'clamp': None, 'lerp': None, 'is_equal_approx': BOOL, 'fmod': FLOAT,
    'is_zero_approx': BOOL, 'sin': FLOAT, 'cos': FLOAT, 'atan2': FLOAT, 'deg_to_rad': FLOAT, 'rad_to_deg': FLOAT,
}

ARRAY_RET = {'size': INT, 'is_empty': BOOL, 'has': BOOL, 'find': INT, 'rfind': INT, 'count': INT, 'any': BOOL,
             'all': BOOL, 'hash': INT, 'bsearch': INT, 'find_custom': INT, 'erase': None, 'has_all': BOOL}
DICT_RET = {'size': INT, 'has': BOOL, 'is_empty': BOOL, 'keys': ARR, 'values': ARR, 'erase': BOOL, 'has_all': BOOL,
            'hash': INT, 'duplicate': DICT}
STR_RET = {'length': INT, 'begins_with': BOOL, 'ends_with': BOOL, 'split': 'Array[String]', 'substr': STR, 'to_int': INT,
           'to_lower': STR, 'to_upper': STR, 'find': INT, 'contains': BOOL, 'join': STR, 'replace': STR,
           'strip_edges': STR, 'left': STR, 'right': STR, 'is_valid_int': BOOL, 'repeat': STR, 'capitalize': STR,
           'is_empty': BOOL, 'trim_prefix': STR, 'trim_suffix': STR, 'to_float': FLOAT, 'format': STR, 'hash': INT,
           'pad_zeros': STR, 'lstrip': STR, 'rstrip': STR, 'unicode_at': INT, 'sha256_text': STR, 'md5_text': STR}
V2I_RET = {'length_squared': INT, 'distance_squared_to': INT, 'dot': INT, 'abs': V2I, 'sign': V2I, 'clamp': V2I,
           'distance_to': FLOAT, 'length': FLOAT, 'aspect': FLOAT, 'maxi': V2I, 'mini': V2I}
R2I_RET = {'has_point': BOOL, 'intersects': BOOL, 'grow': R2I, 'get_center': V2I, 'expand': R2I, 'merge': R2I,
           'intersection': R2I, 'encloses': BOOL, 'grow_individual': R2I, 'abs': R2I, 'has_area': BOOL, 'get_area': INT}
DICT_ATTR_OK = True


class ClassEmitter:
    def __init__(self, gen, ci):
        self.g = gen
        self.ci = ci
        self.imports = set()
        self.static_ctx = False
        self.scopes = [{}]
        self.cur_ret = None
        self.out = []
        self.indent = 0
        self.uses_G = False
        self.tmp_n = 0
        self.cur_func = None

    # ------------------------------------------------------------ utilities
    def tmp(self, base='t'):
        self.tmp_n += 1
        return '$%s%d' % (base, self.tmp_n)

    def w(self, s=''):
        self.out.append('  ' * self.indent + s if s else '')

    def lookup_local(self, name):
        for sc in reversed(self.scopes):
            if name in sc:
                return sc[name]
        return KeyError

    def declare(self, name, typ):
        self.scopes[-1][name] = typ

    def cls_ref(self, cname):
        """Reference to a sim class (adds the import)."""
        if cname != self.ci.name:
            self.imports.add(cname)
        return cname

    # ------------------------------------------------------------ type inference
    def type_of(self, e):
        k = e.kind
        if k == 'num':
            return FLOAT if e.isfloat else INT
        if k == 'str':
            return STR
        if k == 'bool':
            return BOOL
        if k == 'null':
            return 'null'
        if k == 'paren':
            return self.type_of(e.e)
        if k == 'array':
            ts = {self.type_of(i) for i in e.items}
            if len(ts) == 1 and None not in ts and 'null' not in ts:
                return 'Array[%s]' % next(iter(ts))
            return ARR
        if k == 'dict':
            return DICT
        if k == 'lambda':
            return 'Callable'
        if k == 'preload':
            return 'Resource'
        if k == 'self':
            return self.ci.name
        if k == 'name':
            return self.type_of_name(e.id)
        if k == 'attr':
            return self.type_of_attr(e)
        if k == 'call':
            return self.type_of_call(e)
        if k == 'index':
            ot = self.type_of(e.obj)
            if is_arr(ot):
                return elem_of(ot)
            return None
        if k == 'unary':
            if e.op == 'not':
                return BOOL
            t = self.type_of(e.e)
            return t if t in (INT, FLOAT, V2I) else None
        if k == 'bin':
            return self.type_of_bin(e)
        if k == 'ternary':
            a, b = self.type_of(e.a), self.type_of(e.b)
            if a == b:
                return a
            if a == 'null':
                return b
            if b == 'null':
                return a
            if {a, b} == {INT, FLOAT}:
                return FLOAT
            return None
        if k == 'is':
            return BOOL
        if k == 'as':
            return self.g.resolve_type(norm_type(e.type), self.ci)
        return None

    def type_of_name(self, nm):
        t = self.lookup_local(nm)
        if t is not KeyError:
            return t
        r = self.g.find_member(self.ci.name, nm)
        if r:
            c, kind, rec = r
            if kind == 'var':
                return rec[0]
            if kind == 'func':
                return 'Callable'
            if kind == 'enum':
                return ('enum', c.name, nm)
            return None
        if nm in self.g.classes:
            return ('class', nm)
        if nm in ('PI', 'TAU', 'INF'):
            return FLOAT
        return None

    def type_of_attr(self, e):
        name = e.name
        # Class.CONST / Class.Enum.VALUE / Vector2i.ZERO
        if e.obj.kind == 'name' and self.lookup_local(e.obj.id) is KeyError and not self.g.find_member(self.ci.name, e.obj.id):
            cn = e.obj.id
            if cn in self.g.classes:
                r = self.g.find_member(cn, name)
                if r:
                    c, kind, rec = r
                    if kind == 'var':
                        return rec[0]
                    if kind == 'enum':
                        return ('enum', cn, name)
                return None
            if cn == 'Vector2i':
                return V2I
            return None
        ot = self.type_of(e.obj)
        if isinstance(ot, tuple):
            if ot[0] == 'enum':
                return INT
            if ot[0] == 'class':
                r = self.g.find_member(ot[1], name)
                if r and r[1] == 'var':
                    return r[2][0]
                if r and r[1] == 'enum':
                    return ('enum', ot[1], name)
            return None
        if ot == V2I:
            return INT if name in ('x', 'y') else None
        if ot == 'Vector2':
            return FLOAT if name in ('x', 'y') else None
        if ot == R2I:
            if name in ('position', 'size', 'end'):
                return V2I
            return INT if name in ('x', 'y') else None
        if ot in self.g.classes:
            r = self.g.find_member(ot, name)
            if r and r[1] == 'var':
                return r[2][0]
        return None

    def type_of_call(self, e):
        fn = e.fn
        if fn.kind == 'name':
            nm = fn.id
            if self.lookup_local(nm) is KeyError:
                r = self.g.find_member(self.ci.name, nm)
                if r and r[1] == 'func':
                    return self.ret_of(r[2])
                if nm == 'min' or nm == 'max' or nm == 'abs' or nm == 'clamp' or nm == 'sign':
                    ts = {self.type_of(a) for a in e.args}
                    if ts == {INT}:
                        return INT
                    if ts <= {INT, FLOAT} and None not in ts:
                        return FLOAT
                    return None
                if nm in BUILTIN_RET:
                    return BUILTIN_RET[nm]
            return None
        if fn.kind == 'attr':
            name = fn.name
            # Class.new() / Class.static()
            if fn.obj.kind == 'name' and self.lookup_local(fn.obj.id) is KeyError \
                    and not self.g.find_member(self.ci.name, fn.obj.id):
                cn = fn.obj.id
                if cn in self.g.classes:
                    if name == 'new':
                        return cn
                    r = self.g.find_member(cn, name)
                    if r and r[1] == 'func':
                        return self.ret_of(r[2])
                    return None
                if cn == 'Array' or cn == 'Vector2i':
                    return None
            ot = self.type_of(fn.obj)
            if ot in self.g.classes:
                r = self.g.find_member(ot, name)
                if r and r[1] == 'func':
                    return self.ret_of(r[2])
                return None
            if is_arr(ot):
                if name in ARRAY_RET:
                    return ARRAY_RET[name]
                if name in ('front', 'back', 'pop_back', 'pop_front', 'pop_at', 'max', 'min'):
                    return elem_of(ot)
                if name in ('duplicate', 'slice', 'filter'):
                    return ot
                if name == 'map':
                    return ARR
                return None
            if ot == DICT:
                return DICT_RET.get(name)
            if ot == STR:
                return STR_RET.get(name)
            if ot == V2I:
                return V2I_RET.get(name)
            if ot == R2I:
                return R2I_RET.get(name)
            if ot == 'Callable':
                return None
        return None

    def ret_of(self, fnode):
        if fnode.ret:
            return self.g.resolve_type(norm_type(fnode.ret), self.ci)
        return None

    def type_of_bin(self, e):
        op = e.op
        if op in ('==', '!=', '<', '>', '<=', '>=', 'and', 'or', 'in', 'not in'):
            return BOOL
        lt, rt = self.type_of(e.l), self.type_of(e.r)
        if op == '%':
            if lt == STR:
                return STR
            if lt == INT and rt == INT:
                return INT
        if op in ('&', '|', '^', '<<', '>>'):
            return INT
        if op == '+' and lt == STR:
            return STR
        if lt == V2I or rt == V2I:
            return V2I if (lt == V2I and rt in (V2I, INT)) or (rt == V2I and lt == INT) else None
        if lt == R2I and rt == R2I:
            return None
        if lt == INT and rt == INT:
            return INT
        if lt in (INT, FLOAT) and rt in (INT, FLOAT):
            return FLOAT
        return None

    # ------------------------------------------------------------ class emission
    def emit(self):
        ci = self.ci
        node = ci.node
        base = self.base_class()
        name = ci.name
        self.w('export class %s extends %s {' % (name, base))
        self.indent += 1
        has_init = False
        lazy_consts = []
        statics = []
        # enums first
        for m in node.members:
            if m.kind == 'enum':
                self.emit_enum(m)
        # consts and vars
        for m in node.members:
            if m.kind == 'var':
                self.emit_var(m)
        init = None
        for m in node.members:
            if m.kind == 'func':
                if m.name == '_init':
                    init = m
                elif m.name in SKIP_FUNCS.get(ci.stem, ()):
                    continue
                else:
                    self.emit_func(m)
        # constructor (always emitted: runs the field initialisers in order, then _init)
        self.emit_constructor(init)
        # $aliases for builtin-named methods so unknown receivers can be called as recv.$name()
        for m in node.members:
            if m.kind == 'func' and m.name in BUILTIN_METHODS and not m.static and m.name != '_init':
                self.w('$%s(...a: any[]): any { return (this as any).%s(...a); }' % (m.name, ident(m.name)))
        self.indent -= 1
        self.w('}')
        header = ["// GENERATED by next/tools/gd2ts/gd2ts.py from the GDScript %s.gd. Do not edit by hand." % ci.stem,
                  "/* eslint-disable */",
                  "// @ts-nocheck",
                  "import * as G from '../gd/runtime';",
                  "import { V2i, R2i } from '../gd/runtime';"]
        if base not in ('G.GDObject', 'G.Resource'):
            self.imports.add(base)
        for cn in sorted(self.imports):
            if cn != ci.name and cn in self.g.classes:
                other = self.g.classes[cn]
                here_extra = getattr(ci, 'extra', False)
                there_extra = getattr(other, 'extra', False)
                pre = './' if here_extra == there_extra else ('../sim/' if here_extra else '../game/')
                header.append("import { %s } from '%s%s';" % (cn, pre, self.g.stem_of[cn]))
        return '\n'.join(header) + '\n\n' + '\n'.join(self.out) + '\n'

    def base_class(self):
        e = self.ci.extends
        if e is None or e in ('RefCounted', 'Object'):
            return 'G.GDObject'
        if e in ('Resource',):
            return 'G.Resource'
        if e in self.g.classes:
            return e
        return 'G.GDObject'

    def mangle_member(self, name, static):
        if static and name in STATIC_CLASH:
            return name + '_'
        return ident(name)

    def emit_enum(self, m):
        if m.name is None:
            for vn, ve in m.values:
                self.w('static readonly %s = %s;' % (self.mangle_member(vn, True), self.const_val(self.ci.vars[vn][3], vn)))
            return
        vals = self.ci.enums[m.name]
        self.w('static readonly %s = Object.freeze({ %s });' % (
            self.mangle_member(m.name, True), ', '.join('%s: %d' % (k, v) for k, v in vals.items())))

    def const_val(self, node, vn):
        return str(self.ci.enum_vals[vn])

    def is_literal_expr(self, e):
        k = e.kind
        if k in ('num', 'str', 'bool', 'null'):
            return True
        if k == 'paren':
            return self.is_literal_expr(e.e)
        if k == 'unary':
            return self.is_literal_expr(e.e)
        if k == 'array':
            return all(self.is_literal_expr(i) for i in e.items)
        if k == 'dict':
            return all(self.is_literal_expr(a) and self.is_literal_expr(b) for a, b in e.pairs)
        if k == 'call' and e.fn.kind == 'name' and e.fn.id in ('Vector2i', 'Rect2i', 'Vector2'):
            return all(self.is_literal_expr(a) for a in e.args)
        if k == 'bin':
            return self.is_literal_expr(e.l) and self.is_literal_expr(e.r)
        if k == 'name':
            # own const defined earlier
            rec = self.ci.vars.get(e.id)
            return bool(rec and rec[2] and rec[3].init is not None and self.is_literal_expr(rec[3].init) and rec[3].line < getattr(self, '_cur_line', 10 ** 9))
        return False

    def emit_var(self, m):
        name = self.mangle_member(m.name, m.const or m.static)
        if m.name in self.ci.anon_enum_names:
            return
        self.static_ctx = m.const or m.static
        self.scopes = [{}]
        self._cur_line = m.line
        t = self.ci.vars[m.name][0]
        if m.getter is not None or m.setter is not None:
            self.static_ctx = False
            if m.getter is not None:
                self.w('get %s(): any {' % name)
                self.indent += 1
                self.emit_block(m.getter)
                self.indent -= 1
                self.w('}')
            if m.setter is not None:
                pn, body = m.setter
                self.scopes = [{pn: t}]
                self.w('set %s(%s: any) {' % (name, ident(pn)))
                self.indent += 1
                self.emit_block(body)
                self.indent -= 1
                self.w('}')
            return
        init = self.expr(m.init) if m.init is not None else self.default_value(t)
        if m.const or m.static:
            if m.const and m.init is not None and not self.is_literal_expr(m.init):
                # lazy: other classes may not be defined yet when this class is
                self.w('static _c_%s: any = undefined;' % name)
                self.w('static get %s(): any { return %s._c_%s ??= (%s); }' % (name, self.ci.name, name, init))
            elif m.static and not m.const and m.init is not None and not self.is_literal_expr(m.init) and getattr(self.ci, 'extra', False):
                # a static var set from game data: initialised on first use, writable
                self.w('static _c_%s: any = undefined;' % name)
                self.w('static _i_%s = false;' % name)
                self.w('static get %s(): any { if (!%s._i_%s) { %s._c_%s = (%s); %s._i_%s = true; } return %s._c_%s; }' % (
                    name, self.ci.name, name, self.ci.name, name, init, self.ci.name, name, self.ci.name, name))
                self.w('static set %s(v: any) { %s._i_%s = true; %s._c_%s = v; }' % (name, self.ci.name, name, self.ci.name, name))
            else:
                self.w('static %s%s: any = %s;' % ('readonly ' if m.const else '', name, init))
        else:
            self.w('%s: any = %s;' % (name, init))

    def default_value(self, t):
        if t == INT:
            return '0'
        if t == BOOL:
            return 'false'
        if t == FLOAT:
            return '0'
        if t == STR:
            return "''"
        if t == V2I:
            return 'V2i.ZERO'
        if is_arr(t):
            return '[]'
        if t == DICT:
            return 'new G.GDDict()'
        return 'null'

    def emit_constructor(self, init):
        self.scopes = [{}]
        self.static_ctx = False
        self.cur_func = init
        params = []
        body = []
        if init is not None:
            for pn, pt, pd in init.params:
                self.declare(pn, self.g.resolve_type(norm_type(pt), self.ci))
            ps = self.emit_params(init.params)
            self.w('constructor(%s) {' % ps)
            self.indent += 1
            has_super = any(st.kind == 'expr' and st.e.kind == 'call' and st.e.fn.kind == 'super' for st in init.body)
            if not has_super and self.base_class() not in ('G.GDObject', 'G.Resource'):
                self.w('super();')
            elif not has_super:
                self.w('super();')
            self.emit_block(init.body)
            self.indent -= 1
            self.w('}')
        else:
            if self.base_class() not in ('G.GDObject', 'G.Resource') or True:
                pass  # implicit constructor is fine

    def emit_params(self, params):
        out = []
        for pn, pt, pd in params:
            s = ident(pn) + ': any'
            if pd is not None:
                s += ' = ' + self.expr(pd)
            out.append(s)
        return ', '.join(out)

    def emit_func(self, f):
        self.scopes = [{}]
        self.static_ctx = f.static
        self.cur_func = f
        for pn, pt, pd in f.params:
            self.declare(pn, self.g.resolve_type(norm_type(pt), self.ci) or (self.type_of(pd) if pd is not None else None))
        name = self.mangle_member(f.name, f.static)
        self.w('%s%s(%s): any {' % ('static ' if f.static else '', name, self.emit_params(f.params)))
        self.indent += 1
        self.cur_ret = self.ret_of(f)
        self.emit_block(f.body)
        self.indent -= 1
        self.w('}')

    # ------------------------------------------------------------ statements
    def emit_block(self, body):
        self.scopes.append({})
        for st in body:
            self.emit_stmt(st)
        self.scopes.pop()

    def emit_stmt(self, st):
        k = st.kind
        if k == 'pass':
            return
        if k == 'local':
            t = self.g.resolve_type(norm_type(st.type), self.ci) if st.type else None
            if st.init is not None:
                if t is None:
                    t = self.type_of(st.init)
                    if t == 'null':
                        t = None
                self.w('let %s: any = %s;' % (ident(st.name), self.expr(st.init)))
            else:
                self.w('let %s: any = %s;' % (ident(st.name), self.default_value(t)))
            self.declare(st.name, t)
            return
        if k == 'expr':
            self.w(self.expr(st.e) + ';')
            return
        if k == 'return':
            if st.e is None:
                self.w('return;')
            else:
                self.w('return %s;' % self.expr(st.e))
            return
        if k == 'break':
            self.w('break;')
            return
        if k == 'continue':
            self.w('continue;')
            return
        if k == 'assign':
            self.emit_assign(st)
            return
        if k == 'if':
            first = True
            for cond, body in st.branches:
                self.w('%sif (%s) {' % ('' if first else '} else ', self.cond(cond)))
                first = False
                self.indent += 1
                self.emit_block(body)
                self.indent -= 1
            if st.orelse is not None:
                self.w('} else {')
                self.indent += 1
                self.emit_block(st.orelse)
                self.indent -= 1
            self.w('}')
            return
        if k == 'while':
            self.w('while (%s) {' % self.cond(st.cond))
            self.indent += 1
            self.emit_block(st.body)
            self.indent -= 1
            self.w('}')
            return
        if k == 'for':
            self.emit_for(st)
            return
        if k == 'match':
            self.emit_match(st)
            return
        raise Exception('stmt ' + k)

    def emit_for(self, st):
        it = st.iter
        v = ident(st.var)
        # range()
        if it.kind == 'call' and it.fn.kind == 'name' and it.fn.id == 'range' and self.lookup_local('range') is KeyError:
            a = [self.expr(x) for x in it.args]
            if len(a) == 1:
                lo, hi, step = '0', a[0], '1'
            elif len(a) == 2:
                lo, hi, step = a[0], a[1], '1'
            else:
                lo, hi, step = a
            e1, e2 = self.tmp('e'), self.tmp('s')
            if len(a) == 3:
                self.w('for (let %s = %s, %s = %s, %s = %s; %s > 0 ? %s < %s : %s > %s; %s += %s) {' % (
                    v, lo, e1, hi, e2, step, e2, v, e1, v, e1, v, e2))
            else:
                self.w('for (let %s = %s, %s = %s; %s < %s; %s++) {' % (v, lo, e1, hi, v, e1, v))
            self.indent += 1
            nn = len(a) == 1 or (it.args[0].kind == 'num' and it.args[0].v >= 0 and (len(a) == 2 or (it.args[2].kind == 'num' and it.args[2].v > 0)))
            self.scopes.append({st.var: INT, '#nn:' + st.var: nn})
            self.emit_block(st.body)
            self.scopes.pop()
            self.indent -= 1
            self.w('}')
            return
        t = self.type_of(it)
        if t == INT:
            e1 = self.tmp('e')
            self.w('for (let %s = 0, %s = %s; %s < %s; %s++) {' % (v, e1, self.expr(it), v, e1, v))
            et = INT
        elif is_arr(t):
            self.w('for (const %s of %s) {' % (v, self.expr(it)))
            et = elem_of(t)
        elif t == DICT:
            self.w('for (const %s of %s.keys()) {' % (v, self.expr(it)))
            et = None
        else:
            self.w('for (const %s of G.iter(%s)) {' % (v, self.expr(it)))
            et = None
        if st.type:
            et = self.g.resolve_type(norm_type(st.type), self.ci)
        self.indent += 1
        self.scopes.append({st.var: et, '#nn:' + st.var: t == INT})
        self.emit_block(st.body)
        self.scopes.pop()
        self.indent -= 1
        self.w('}')

    def emit_match(self, st):
        subj = self.tmp('m')
        self.w('const %s = %s;' % (subj, self.expr(st.subject)))
        st_t = self.type_of(st.subject)
        first = True
        for pats, guard, body in st.branches:
            conds = []
            binds = []
            wild = False
            for p in pats:
                if p.kind == 'pwild':
                    wild = True
                elif p.kind == 'pbind':
                    wild = True
                    binds.append(p.name)
                elif p.kind == 'pexpr':
                    conds.append(self.match_cmp(subj, st_t, p.e))
                elif p.kind == 'parray':
                    conds.append('G.match_array(%s, %s)' % (subj, len(p.items)))
            cond = 'true' if wild else ' || '.join(conds)
            if guard is not None:
                cond = '(%s) && (%s)' % (cond, self.cond(guard))
            self.w('%sif (%s) {' % ('' if first else '} else ', cond))
            first = False
            self.indent += 1
            self.scopes.append({})
            for b in binds:
                self.w('const %s = %s;' % (ident(b), subj))
                self.declare(b, st_t)
            self.emit_block(body)
            self.scopes.pop()
            self.indent -= 1
        if not first:
            self.w('}')

    def match_cmp(self, subj, st_t, e):
        if e.kind in ('num', 'str', 'bool', 'null') or (e.kind == 'unary' and e.e.kind == 'num'):
            return '%s === %s' % (subj, self.expr(e))
        return 'G.eq(%s, %s)' % (subj, self.expr(e))

    # ------------------------------------------------------------ assignment
    def emit_assign(self, st):
        tgt, op, val = st.target, st.op, st.value
        if op == '=':
            self.w(self.assign_to(tgt, self.expr(val)) + ';')
            return
        bop = op[:-1]
        # compound: read the target, combine, write
        fake = N('bin', op=bop, l=tgt, r=val)
        self.w(self.assign_to(tgt, self.expr(fake)) + ';')

    def assign_to(self, tgt, rhs):
        k = tgt.kind
        if k == 'name':
            return '%s = %s' % (self.name_ref(tgt.id, write=True), rhs)
        if k == 'attr':
            ot = self.type_of(tgt.obj)
            if ot == V2I and tgt.name in ('x', 'y'):
                other = 'y' if tgt.name == 'x' else 'x'
                o = self.expr(tgt.obj)
                nv = ('new V2i(%s, %s.y)' % (rhs, o)) if tgt.name == 'x' else ('new V2i(%s.x, %s)' % (o, rhs))
                return self.assign_to(tgt.obj, nv)
            if ot == DICT:
                return '%s.set(%s, %s)' % (self.expr(tgt.obj), self.q(tgt.name), rhs)
            if ot is None:
                return 'G.setmem(%s, %s, %s)' % (self.expr(tgt.obj), self.q(tgt.name), rhs)
            if ot is None and tgt.name in ('x', 'y') and tgt.name not in self.g.all_members:
                return 'G.setmem(%s, %s, %s)' % (self.expr(tgt.obj), self.q(tgt.name), rhs)
            return '%s = %s' % (self.attr_ref(tgt, write=True), rhs)
        if k == 'index':
            ot = self.type_of(tgt.obj)
            if is_arr(ot):
                if not self.nonneg(tgt.idx):
                    return 'G.setidx(%s, %s, %s)' % (self.expr(tgt.obj), self.expr(tgt.idx), rhs)
                return '%s[%s] = %s' % (self.expr(tgt.obj), self.expr(tgt.idx), rhs)
            if ot == DICT:
                return '%s.set(%s, %s)' % (self.expr(tgt.obj), self.expr(tgt.idx), rhs)
            if ot == V2I:
                raise Exception('assign to vector index')
            self.g.stats['dyn_index'] += 1
            return 'G.setidx(%s, %s, %s)' % (self.expr(tgt.obj), self.expr(tgt.idx), rhs)
        raise Exception('assign target ' + k)

    # ------------------------------------------------------------ expressions
    def q(self, s):
        return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('\n', '\\n').replace('\r', '\\r') + "'"

    def name_ref(self, nm, write=False):
        t = self.lookup_local(nm)
        if t is not KeyError:
            return ident(nm)
        r = self.g.find_member(self.ci.name, nm)
        if r:
            c, kind, rec = r
            if kind == 'var':
                _, is_static, is_const, node = rec
                if nm in c.anon_enum_names or is_static or is_const:
                    return '%s.%s' % (self.cls_ref(c.name), self.mangle_member(nm, True))
                return 'this.%s' % ident(nm)
            if kind == 'func':
                if rec.static:
                    return '%s.%s' % (self.cls_ref(c.name), self.mangle_member(nm, True))
                return 'this.%s' % ident(nm)
            if kind == 'enum':
                return '%s.%s' % (self.cls_ref(c.name), self.mangle_member(nm, True))
        if nm in self.g.classes:
            return self.cls_ref(nm)
        if nm in ('str', 'int', 'float', 'abs'):
            return 'G.' + nm  # a builtin used as a Callable value (map(str))
        if nm == 'PI':
            return 'Math.PI'
        if nm == 'TAU':
            return '(Math.PI * 2)'
        if nm == 'INF':
            return 'Infinity'
        if nm == 'Vector2i':
            return 'V2i'
        if nm == 'Rect2i':
            return 'R2i'
        if nm == 'Vector2':
            return 'G.V2f'
        if nm in ('Array', 'Dictionary', 'Callable', 'Resource', 'RefCounted', 'Object', 'Color', 'ResourceLoader', 'Time', 'OS', 'Engine'):
            return 'G.' + nm
        if nm == 'resource_path':
            return 'this.resource_path'
        if nm[:1].isupper():
            return 'G.ext(%s)' % self.q(nm)
        raise Exception('unresolved name %s in %s' % (nm, self.ci.name))

    def attr_ref(self, e, write=False):
        name = e.name
        # Class.X
        if e.obj.kind == 'name' and self.lookup_local(e.obj.id) is KeyError and not self.g.find_member(self.ci.name, e.obj.id):
            cn = e.obj.id
            if cn in self.g.classes:
                r = self.g.find_member(cn, name)
                if r:
                    c = r[0]
                    return '%s.%s' % (self.cls_ref(c.name), self.mangle_member(name, True))
                raise Exception('no member %s.%s' % (cn, name))
            if cn == 'Vector2i':
                return 'V2i.' + name
            if cn == 'Rect2i':
                return 'R2i.' + name
        ot = self.type_of(e.obj)
        o = self.expr(e.obj)
        if isinstance(ot, tuple) and ot[0] == 'enum':
            return '%s.%s' % (o, name)
        if isinstance(ot, tuple) and ot[0] == 'class':
            r = self.g.find_member(ot[1], name)
            return '%s.%s' % (o, self.mangle_member(name, True))
        if ot == DICT and not write:
            return '%s.get(%s)' % (o, self.q(name))
        if ot is None and not write:
            self.g.stats['unknown_attr'] += 1
            self.g.unknown_log.append((self.ci.name, name))
            return 'G.mem(%s, %s)' % (o, self.q(name))
        if ot in self.g.classes:
            r = self.g.find_member(ot, name)
            if r and r[1] == 'var' and (r[2][1] or r[2][2]):
                return '%s.%s' % (o, self.mangle_member(name, True))
        return '%s.%s' % (o, ident(name))

    def nonneg(self, e):
        k = e.kind
        if k == 'num':
            return not e.isfloat and e.v >= 0
        if k == 'paren':
            return self.nonneg(e.e)
        if k == 'name':
            for sc in reversed(self.scopes):
                if e.id in sc:
                    return bool(sc.get('#nn:' + e.id))
            return False
        if k == 'bin' and e.op in ('+', '*', '/'):
            return self.nonneg(e.l) and self.nonneg(e.r)
        if k == 'bin' and e.op == '%':
            return self.nonneg(e.l)
        if k == 'call' and e.fn.kind == 'name' and e.fn.id in ('maxi', 'max', 'absi', 'abs', 'posmod'):
            return e.fn.id in ('absi', 'abs', 'posmod') or any(self.nonneg(a) for a in e.args)
        if k == 'call' and e.fn.kind == 'attr' and e.fn.name in ('size', 'length', 'count'):
            return True
        if k == 'ternary':
            return self.nonneg(e.a) and self.nonneg(e.b)
        return False

    def cond(self, e):
        """An expression used as a condition: GDScript truthiness."""
        t = self.type_of(e)
        if e.kind == 'bin' and e.op in ('and', 'or'):
            return '(%s %s %s)' % (self.cond(e.l), '&&' if e.op == 'and' else '||', self.cond(e.r))
        if e.kind == 'unary' and e.op == 'not':
            return '!%s' % self.cond(e.e)
        if e.kind == 'paren':
            return '(%s)' % self.cond(e.e)
        s = self.expr(e)
        if t in (BOOL, INT, FLOAT, STR, 'null') or (isinstance(t, str) and t in self.g.classes):
            return s
        self.g.stats['dyn_truthy'] += 1
        return 'G.truthy(%s)' % s

    def expr(self, e):
        k = e.kind
        if k == 'num':
            if e.isfloat:
                return repr(e.v)
            if abs(e.v) > 9007199254740991:
                return '%dn' % e.v  # beyond 2^53 a number literal would round: a BigInt literal, which G.imul and the bit ops take
            return str(e.v)
        if k == 'str':
            return self.q(e.v)
        if k == 'bool':
            return 'true' if e.v else 'false'
        if k == 'null':
            return 'null'
        if k == 'self':
            return 'this'
        if k == 'paren':
            return '(%s)' % self.expr(e.e)
        if k == 'name':
            if self.lookup_local(e.id) is KeyError:
                r = self.g.find_member(self.ci.name, e.id)
                if r and r[1] == 'func' and not r[2].static:
                    return 'this.%s.bind(this)' % ident(e.id)  # a method used as a Callable value
            return self.name_ref(e.id)
        if k == 'attr':
            return self.attr_ref(e)
        if k == 'array':
            return '[%s]' % ', '.join(self.expr(i) for i in e.items)
        if k == 'dict':
            if not e.pairs:
                return 'new G.GDDict()'
            return 'G.dict([%s])' % ', '.join('[%s, %s]' % (self.expr(a), self.expr(b)) for a, b in e.pairs)
        if k == 'ternary':
            return '(%s ? %s : %s)' % (self.cond(e.cond), self.expr(e.a), self.expr(e.b))
        if k == 'unary':
            if e.op == 'not':
                return '!%s' % self.cond(e.e)
            if e.op == '~':
                return 'G.bnot(%s)' % self.expr(e.e)
            t = self.type_of(e.e)
            if t == V2I and e.op == '-':
                return '%s.neg()' % self.expr(e.e)
            return '(%s%s)' % (e.op, self.expr(e.e))
        if k == 'bin':
            return self.emit_bin(e)
        if k == 'index':
            ot = self.type_of(e.obj)
            if is_arr(ot):
                if not self.nonneg(e.idx):
                    return 'G.at(%s, %s)' % (self.expr(e.obj), self.expr(e.idx))
                return '%s[%s]' % (self.expr(e.obj), self.expr(e.idx))
            if ot == DICT:
                return '%s.get(%s)' % (self.expr(e.obj), self.expr(e.idx))
            self.g.stats['dyn_index'] += 1
            return 'G.idx(%s, %s)' % (self.expr(e.obj), self.expr(e.idx))
        if k == 'is':
            tn = self.type_name_for_is(e.type)
            if tn in self.g.classes:
                s = '(%s instanceof %s)' % (self.expr(e.e), self.cls_ref(tn))
            else:
                s = 'G.is_type(%s, %s)' % (self.expr(e.e), self.q(tn))
            return '!' + s if e.neg else s
        if k == 'as':
            return self.expr(e.e)
        if k == 'preload':
            return 'G.res(%s)' % self.q(e.path)
        if k == 'lambda':
            return self.emit_lambda(e)
        if k == 'call':
            return self.emit_call(e)
        if k == 'super':
            return 'super'
        raise Exception('expr ' + k)

    def type_name_for_is(self, t):
        t = norm_type(t) or 'Variant'
        return t

    def emit_lambda(self, e):
        self.scopes.append({})
        for pn, pt, pd in e.params:
            self.declare(pn, self.g.resolve_type(norm_type(pt), self.ci))
        ps = ', '.join(ident(p[0]) + ': any' for p in e.params)
        saved = self.out, self.indent
        self.out = []
        self.indent = 0
        for st in e.body:
            self.emit_stmt(st)
        body = ' '.join(x.strip() for x in self.out)
        self.out, self.indent = saved
        self.scopes.pop()
        return '((%s) => { %s })' % (ps, body)

    # ---- binary operators
    def emit_bin(self, e):
        op = e.op
        if op in ('and', 'or'):
            return '(%s %s %s)' % (self.cond(e.l), '&&' if op == 'and' else '||', self.cond(e.r))
        l, r = e.l, e.r
        lt, rt = self.type_of(l), self.type_of(r)
        if op in ('==', '!='):
            neg = op == '!='
            if lt == 'null' or rt == 'null':
                return '(%s %s %s)' % (self.expr(l), '!=' if neg else '==', self.expr(r))
            simple = (INT, FLOAT, BOOL, STR)
            if (lt in simple and rt in simple) or (isinstance(lt, str) and lt in self.g.classes) or \
                    (isinstance(rt, str) and rt in self.g.classes):
                return '(%s %s %s)' % (self.expr(l), '!==' if neg else '===', self.expr(r))
            s = 'G.eq(%s, %s)' % (self.expr(l), self.expr(r))
            return '!' + s if neg else s
        if op in ('<', '>', '<=', '>='):
            if lt in (INT, FLOAT, STR) or rt in (INT, FLOAT, STR):
                return '(%s %s %s)' % (self.expr(l), op, self.expr(r))
            self.g.stats['dyn_ops'] += 1
            return 'G.cmp(%s, %s, %s)' % (self.q(op), self.expr(l), self.expr(r))
        if op in ('in', 'not in'):
            s = 'G.inop(%s, %s)' % (self.expr(l), self.expr(r))
            return '!' + s if op == 'not in' else s
        if op in ('&', '|', '^', '<<', '>>'):
            fn = {'&': 'band', '|': 'bor', '^': 'bxor', '<<': 'shl', '>>': 'shr'}[op]
            return 'G.%s(%s, %s)' % (fn, self.bigexpr(l), self.bigexpr(r))
        if op == '**':
            return 'G.pow(%s, %s)' % (self.expr(l), self.expr(r))
        # arithmetic
        if op == '%':
            if lt == STR or (l.kind == 'str'):
                return 'G.fmt(%s, %s)' % (self.expr(l), self.expr(r))
            if lt == INT and rt == INT:
                ll = l
                while ll.kind == 'paren':
                    ll = ll.e
                if ll.kind == 'call' or (ll.kind == 'bin' and ll.op in ('&', '|', '^', '<<', '>>', '*')):
                    return 'G.imod(%s, %s)' % (self.expr(l), self.expr(r))  # a hash result may be a BigInt
                return '(%s %% %s)' % (self.expr(l), self.expr(r))
            if lt in (INT, FLOAT) and rt in (INT, FLOAT):
                return '(%s %% %s)' % (self.expr(l), self.expr(r))
            self.g.stats['dyn_ops'] += 1
            return 'G.mod(%s, %s)' % (self.expr(l), self.expr(r))
        lnum, rnum = lt in (INT, FLOAT), rt in (INT, FLOAT)
        if lnum and rnum:
            if op == '/':
                if lt == INT and rt == INT:
                    return 'Math.trunc(%s / %s)' % (self.expr(l), self.expr(r))
                return '(%s / %s)' % (self.expr(l), self.expr(r))
            return '(%s %s %s)' % (self.expr(l), op, self.expr(r))
        if lt == STR and op == '+':
            return '(%s + %s)' % (self.expr(l), self.expr(r))
        if (lt == V2I and rt in (V2I, INT)) or (rt == V2I and lt == INT):
            fn = {'+': 'add', '-': 'sub', '*': 'mul', '/': 'div'}[op]
            if lt == INT:
                return '%s.%s_r(%s)' % (self.expr(r), fn, self.expr(l))
            return '%s.%s(%s)' % (self.expr(l), fn, self.expr(r))
        fn = {'+': 'add', '-': 'sub', '*': 'mul', '/': 'div'}[op]
        self.g.stats['dyn_ops'] += 1
        return 'G.%s(%s, %s)' % (fn, self.expr(l), self.expr(r))

    def bigexpr(self, e):
        """An operand of a bit operation: +, -, * on ints may pass 2^53 here (the RNG), so they use exact helpers."""
        if e.kind == 'paren':
            return self.bigexpr(e.e)
        if e.kind == 'bin' and e.op in ('+', '-', '*') and self.type_of(e) == INT:
            fn = {'+': 'iadd', '-': 'isub', '*': 'imul'}[e.op]
            return 'G.%s(%s, %s)' % (fn, self.bigexpr(e.l), self.bigexpr(e.r))
        return self.expr(e)

    # ---- calls
    def emit_call(self, e):
        fn = e.fn
        args = e.args
        if fn.kind == 'super':
            if self.cur_func is not None and self.cur_func.name != '_init':
                return 'super.%s(%s)' % (self.mangle_member(self.cur_func.name, self.cur_func.static), ', '.join(self.expr(a) for a in args))
            return 'super(%s)' % ', '.join(self.expr(a) for a in args)
        if fn.kind == 'name':
            nm = fn.id
            if self.lookup_local(nm) is not KeyError:
                return '%s(%s)' % (ident(nm), ', '.join(self.expr(a) for a in args))
            r = self.g.find_member(self.ci.name, nm)
            if nm == 'load':
                r = None  # a bare load("...") is always the global one (no sim class calls its own load(state) bare)
            if r and r[1] == 'func' and self.static_ctx and not r[2].static:
                r = None  # a static func cannot call an instance method: the global of that name is meant (load)
            if r:
                c, kind, rec = r
                if kind == 'func':
                    return '%s(%s)' % (self.name_ref(nm), ', '.join(self.expr(a) for a in args))
                # a Callable member called like a function
                return '%s(%s)' % (self.name_ref(nm), ', '.join(self.expr(a) for a in args))
            if nm in self.g.classes:
                raise Exception('class call')
            if nm in BUILTIN_METHODS and nm not in BUILTIN_RET and not self.static_ctx:
                return 'this.$%s(%s)' % (nm, ', '.join(self.expr(a) for a in args))
            return self.builtin_call(nm, args)
        if fn.kind == 'attr':
            name = fn.name
            obj = fn.obj
            # Class.new() and Class.static(...)
            if obj.kind == 'name' and self.lookup_local(obj.id) is KeyError and not self.g.find_member(self.ci.name, obj.id):
                cn = obj.id
                if cn in self.g.classes:
                    if name == 'new':
                        return 'new %s(%s)' % (self.cls_ref(cn), ', '.join(self.expr(a) for a in args))
                    r = self.g.find_member(cn, name)
                    if r is None:
                        raise Exception('no static %s.%s' % (cn, name))
                    return '%s.%s(%s)' % (self.cls_ref(r[0].name), self.mangle_member(name, True),
                                          ', '.join(self.expr(a) for a in args))
                if cn in ('Vector2i', 'Rect2i', 'Vector2', 'Array', 'Dictionary', 'String'):
                    return 'G.%s_%s(%s)' % (cn, name, ', '.join(self.expr(a) for a in args))
                if cn == 'StreamPeerBuffer' and name == 'new':
                    return 'new G.StreamPeerBuffer()'
                if cn == 'Signal' and name == 'new':
                    return 'new G.Signal()'
                if cn in ('JSON',) and name == 'new':
                    return 'new G.JSON()'
                if cn in ('Time', 'OS', 'Engine', 'ResourceLoader', 'JSON'):
                    return 'G.%s.%s(%s)' % (cn, name, ', '.join(self.expr(a) for a in args))
                if cn[:1].isupper():
                    return 'G.ext(%s).%s(%s)' % (self.q(cn), name, ', '.join(self.expr(a) for a in args))
            if obj.kind == 'super':
                return 'super.%s(%s)' % (ident(name), ', '.join(self.expr(a) for a in args))
            ot = self.type_of(obj)
            a = ', '.join(self.expr(x) for x in args)
            o = self.expr(obj)
            if isinstance(ot, str) and ot in self.g.classes:
                r = self.g.find_member(ot, name)
                if r and r[1] == 'func':
                    if r[2].static:
                        return '%s.%s(%s)' % (self.cls_ref(r[0].name), self.mangle_member(name, True), a)
                    return '%s.%s(%s)' % (o, self.mangle_member(name, False), a)
            if name == 'new' and isinstance(ot, tuple):
                return 'new %s(%s)' % (o, a)
            if name == 'new':
                return 'new (%s)(%s)' % (o, a)
            if isinstance(ot, tuple) and ot[0] == 'enum' and name in ('size', 'keys', 'values'):
                return {'size': 'Object.keys(%s).length', 'keys': 'Object.keys(%s)', 'values': 'Object.values(%s)'}[name] % o
            if name == 'get_class':
                return 'G.get_class(%s)' % o
            if name == 'has_method':
                return 'G.has_method(%s, %s)' % (o, a)
            if name in BUILTIN_METHODS:
                if name == 'call':
                    return 'G.call(%s%s)' % (o, (', ' + a) if a else '')
                if name == 'is_valid':
                    return 'G.valid(%s)' % o
                return '%s.$%s(%s)' % (o, name, a)
            if ot is None and name not in self.g.all_methods:
                raise Exception('unknown method %s on %s (%s)' % (name, ot, self.ci.name))
            return '%s.%s(%s)' % (o, ident(name), a)
        # calling an expression result (lambda variable etc.)
        return '%s(%s)' % (self.expr(fn), ', '.join(self.expr(a) for a in args))

    def builtin_call(self, nm, args):
        if nm == 'Callable':
            if not args:
                return 'null'
            if len(args) == 2 and args[0].kind in ('name', 'self') and getattr(args[0], 'id', 'self') == 'self' and args[1].kind == 'str':
                return '((...a: any[]) => this.%s(...a))' % self.mangle_member(args[1].v, False)
            raise Exception('Callable(...) of this shape in %s' % self.ci.name)
        a = [self.expr(x) for x in args]
        j = ', '.join(a)
        if nm in ('absi', 'abs', 'absf'):
            return 'Math.abs(%s)' % j
        if nm in ('mini', 'min', 'minf'):
            return 'Math.min(%s)' % j
        if nm in ('maxi', 'max', 'maxf'):
            return 'Math.max(%s)' % j
        if nm in ('clampi', 'clamp', 'clampf'):
            return 'G.clamp(%s)' % j
        if nm in ('signi', 'sign'):
            return 'Math.sign(%s)' % j
        if nm == 'sqrt':
            return 'Math.sqrt(%s)' % j
        if nm in ('floori', 'floor', 'floorf'):
            return 'Math.floor(%s)' % j
        if nm in ('ceili', 'ceil', 'ceilf'):
            return 'Math.ceil(%s)' % j
        if nm in ('roundi', 'round', 'roundf'):
            return 'G.roundi(%s)' % j
        if nm == 'float':
            return 'Number(%s)' % j
        if nm == 'bool':
            return 'G.truthy(%s)' % j
        if nm == 'Vector2i':
            if not a:
                return 'V2i.ZERO'
            return 'new V2i(%s)' % j
        if nm == 'Vector2':
            return 'new G.V2f(%s)' % j
        if nm == 'Vector3i':
            return 'new G.V3i(%s)' % j
        if nm == 'Rect2i':
            return 'G.rect2i(%s)' % j
        if nm in ('PackedInt32Array', 'PackedByteArray', 'PackedStringArray', 'PackedInt64Array', 'PackedFloat32Array', 'PackedVector2Array', 'Array'):
            return 'G.packed(%s)' % j
        if nm == 'Dictionary_':
            return j
        if nm == 'Dictionary':
            return ('G.dict_cast(%s)' % j) if a else 'new G.GDDict()'
        if nm in ('StringName', 'String', 'NodePath'):
            return 'G.str(%s)' % j
        if nm == 'Color':
            return 'new G.Color(%s)' % j
        if nm in ('push_error', 'push_warning', 'print', 'printerr', 'print_debug', 'printt', 'prints'):
            return 'G.print(%s)' % j
        if nm == 'is_instance_valid':
            return '(%s != null)' % j
        if nm == 'range':
            return 'G.range(%s)' % j
        if nm in ('int', 'str', 'len', 'posmod', 'wrapi', 'snappedi', 'pow', 'lerp', 'lerpf', 'fmod', 'hash', 'typeof',
                  'randi', 'randf', 'is_equal_approx', 'sin', 'cos', 'atan2', 'deg_to_rad', 'rad_to_deg', 'load',
                  'is_zero_approx', 'randi_range', 'snapped', 'smoothstep', 'move_toward', 'remap', 'sqrt', 'inverse_lerp',
                  'is_nan', 'is_inf', 'step_decimals', 'ease', 'log', 'exp', 'tan', 'acos', 'asin', 'atan', 'cubic_interpolate',
                  'wrapf', 'pingpong', 'bytes_to_var', 'var_to_bytes', 'str_to_var', 'var_to_str', 'type_string', 'error_string',
                  'get_stack', 'push_back', 'lerp_angle', 'weakref', 'is_same', 'nearest_po2', 'next_power_of_2'):
            return 'G.%s(%s)' % (nm, j)
        raise Exception('unknown builtin %s in %s' % (nm, self.ci.name))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', default='scripts/sim')
    ap.add_argument('--out', default='next/src/sim')
    ap.add_argument('--only', default='')
    ap.add_argument('--extra', default='', help='comma list of game-side .gd files (scripts/game/x.gd) ported to --extra-out')
    ap.add_argument('--extra-out', default='next/src/game')
    args = ap.parse_args()
    extra = [x for x in args.extra.split(',') if x]
    g = Gen(args.src, extra)
    only = set(x for x in args.only.split(',') if x)
    # errors are per class: report them all
    written = []
    errors = []
    for name, ci in g.classes.items():
        pass
    g_stats_before = dict(g.stats)
    # first pass: infer member types
    for _ in range(3):
        for ci in g.classes.values():
            for vn, rec in ci.vars.items():
                if rec[0] is None and rec[3].init is not None:
                    t = g.infer_member(ci, rec[3])
                    if t and not isinstance(t, tuple):
                        rec[0] = t
    os.makedirs(args.out, exist_ok=True)
    if extra:
        os.makedirs(args.extra_out, exist_ok=True)
    for name, ci in g.classes.items():
        if ci.stem in HAND:
            continue
        if extra and not ci.extra:
            continue  # extra mode only writes the game-side files; the sim's .ts are already generated
        if only and ci.stem + '.gd' not in only:
            continue
        try:
            text = ClassEmitter(g, ci).emit()
        except Exception as ex:  # noqa
            errors.append('%s: %s' % (ci.stem, ex))
            continue
        with open(os.path.join(args.extra_out if getattr(ci, 'extra', False) else args.out, ci.stem + '.ts'), 'w', encoding='utf-8') as f:
            f.write(text)
        written.append(ci.stem)
    if extra:
        reg = ['// GENERATED by gd2ts: the game-side script classes by name, for the data loader (with the sim\'s CLASSES).',
               '// @ts-nocheck']
        names = sorted(n for n, c in g.classes.items() if getattr(c, 'extra', False) and c.stem in written)
        for n in names:
            reg.append("import { %s } from './%s';" % (n, g.stem_of[n]))
        reg.append('export const GAME_CLASSES: Record<string, any> = { %s };' % ', '.join(names))
        with open(os.path.join(args.extra_out, '_registry.ts'), 'w') as f:
            f.write('\n'.join(reg) + '\n')
        for sk in g.skipped:
            print('  SKIPPED (parse)', sk)
        print('wrote %d game files, %d errors' % (len(written), len(errors)))
        for er in errors[:80]:
            print('  ERR', er)
        return
    reg = ['// GENERATED by gd2ts: every script class by name, for the data loader.', '// @ts-nocheck', "import './externals';"]
    for name, ci in sorted(g.classes.items()):
        reg.append("import { %s } from './%s';" % (name, ci.stem))
    reg.append('export const CLASSES: Record<string, any> = { %s };' % ', '.join(sorted(g.classes)))
    with open(os.path.join(args.out, '_registry.ts'), 'w') as f:
        f.write('\n'.join(reg) + '\n')
    print('wrote %d files, %d errors' % (len(written), len(errors)))
    for er in errors[:60]:
        print('  ERR', er)
    print('stats', g.stats)
    if g.unknown_log:
        from collections import Counter
        print('unknown-typed attribute accesses:', Counter(n for c, n in g.unknown_log).most_common(25))


if __name__ == '__main__':
    main()
