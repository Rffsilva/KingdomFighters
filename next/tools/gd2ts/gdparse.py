"""A parser for the GDScript the sim is written in (a typed, restricted dialect): lexer + recursive descent.

Produces plain `N` nodes (kind + fields). Used by gd2ts.py, which turns scripts/sim/*.gd into TypeScript.
"""
import re

KEYWORDS = {
    'if', 'elif', 'else', 'for', 'while', 'match', 'break', 'continue', 'pass', 'return', 'class', 'class_name',
    'extends', 'is', 'in', 'as', 'self', 'signal', 'func', 'static', 'const', 'enum', 'var', 'await', 'and', 'or',
    'not', 'true', 'false', 'null', 'super', 'preload', 'void', 'assert',
}


class N:
    def __init__(self, kind, **kw):
        self.kind = kind
        self.__dict__.update(kw)

    def __repr__(self):
        return 'N(%s)' % ', '.join('%s=%r' % kv for kv in self.__dict__.items())


class ParseError(Exception):
    pass


OPS3 = ['**=', '<<=', '>>=']
OPS2 = ['->', ':=', '==', '!=', '<=', '>=', '&&', '||', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<', '>>', '**']
OPS1 = set('+-*/%<>=!&|^~()[]{},.:;@')

NUM_RE = re.compile(r'0[xX][0-9a-fA-F_]+|0[bB][01_]+|(?:\d[\d_]*\.?[\d_]*|\.\d[\d_]*)(?:[eE][+-]?\d+)?')
NAME_RE = re.compile(r'[A-Za-z_][A-Za-z_0-9]*')


class Tok:
    __slots__ = ('k', 'v', 'line', 'extra')

    def __init__(self, k, v, line, extra=None):
        self.k, self.v, self.line, self.extra = k, v, line, extra

    def __repr__(self):
        return '%s:%r' % (self.k, self.v)


def tokenize(src, fname='?'):
    toks = []
    i, n, line = 0, len(src), 1
    indents = [0]
    depth = 0
    lam = []  # block lambdas open: {depth, ilen}
    pending = []  # depths of lambda headers waiting for their ':'
    at_start = True

    def base():
        return lam[-1]['depth'] if lam else 0

    def emit(k, v=None, extra=None):
        toks.append(Tok(k, v, line, extra))

    while i < n:
        if at_start:
            # measure indentation of this physical line
            j = i
            col = 0
            while j < n and src[j] in ' \t':
                col += 1
                j += 1
            if j >= n:
                i = j
                break
            if src[j] == '\n' or src[j] == '#' or (src[j] == '\r'):
                # blank or comment-only line
                while j < n and src[j] != '\n':
                    j += 1
                i = j + 1
                line += 1
                continue
            if col > indents[-1]:
                indents.append(col)
                emit('INDENT')
            else:
                while col < indents[-1]:
                    indents.pop()
                    emit('DEDENT')
                if col != indents[-1]:
                    raise ParseError('%s:%d inconsistent indent' % (fname, line))
            i = j
            at_start = False
        c = src[i]
        if c == '\n':
            line += 1
            i += 1
            if depth == base():
                if toks and toks[-1].k not in ('NEWLINE', 'INDENT', 'DEDENT'):
                    emit('NEWLINE')
                at_start = True
            continue
        if c in ' \t\r':
            i += 1
            continue
        if c == '\\' and i + 1 < n and src[i + 1] == '\n':
            i += 2
            line += 1
            continue
        if c == '#':
            while i < n and src[i] != '\n':
                i += 1
            continue
        # strings
        if c in '"\'' or (c in '&^' and i + 1 < n and src[i + 1] in '"\''):
            kind = 'str'
            if c in '&^':
                kind = 'name' if c == '&' else 'path'
                i += 1
                c = src[i]
            if src.startswith(c * 3, i):
                end = src.index(c * 3, i + 3)
                s = src[i + 3:end]
                line += s.count('\n')
                i = end + 3
                emit('STR', s, kind)
                continue
            j = i + 1
            buf = []
            while src[j] != c:
                if src[j] == '\\':
                    e = src[j + 1]
                    buf.append({'n': '\n', 't': '\t', '\\': '\\', '"': '"', "'": "'", 'r': '\r'}.get(e, '\\' + e))
                    j += 2
                else:
                    buf.append(src[j])
                    j += 1
            i = j + 1
            emit('STR', ''.join(buf), kind)
            continue
        m = NUM_RE.match(src, i) if (c.isdigit() or (c == '.' and i + 1 < n and src[i + 1].isdigit())) else None
        if m:
            t = m.group(0)
            i = m.end()
            tt = t.replace('_', '')
            if tt.lower().startswith('0x'):
                emit('NUM', int(tt, 16), 'int')
            elif tt.lower().startswith('0b'):
                emit('NUM', int(tt, 2), 'int')
            elif '.' in tt or 'e' in tt.lower():
                emit('NUM', float(tt), 'float')
            else:
                emit('NUM', int(tt), 'int')
            continue
        m = NAME_RE.match(src, i)
        if m:
            w = m.group(0)
            i = m.end()
            if w == 'func':
                # a lambda is `func (`; a named function has a name
                k = i
                while k < n and src[k] in ' \t':
                    k += 1
                if k < n and src[k] == '(':
                    pending.append(depth)
            emit('NAME', w)
            continue
        three = src[i:i + 3]
        two = src[i:i + 2]
        if three in OPS3:
            emit('OP', three)
            i += 3
            continue
        if two in OPS2:
            emit('OP', two)
            i += 2
            continue
        if c in OPS1:
            if c in '([{':
                depth += 1
            elif c in ')]}':
                depth -= 1
                if lam and depth < lam[-1]['depth']:
                    if toks and toks[-1].k != 'NEWLINE':
                        emit('NEWLINE')
                    while len(indents) > lam[-1]['ilen']:
                        indents.pop()
                        emit('DEDENT')
                    lam.pop()
            if c == ':' and pending and pending[-1] == depth:
                pending.pop()
                # a block lambda: the rest of the line is blank
                k = i + 1
                while k < n and src[k] in ' \t\r':
                    k += 1
                if k < n and (src[k] == '\n' or src[k] == '#'):
                    lam.append({'depth': depth, 'ilen': len(indents)})
            emit('OP', c)
            i += 1
            continue
        raise ParseError('%s:%d unexpected %r' % (fname, line, c))
    if toks and toks[-1].k not in ('NEWLINE', 'DEDENT'):
        emit('NEWLINE')
    while len(indents) > 1:
        indents.pop()
        emit('DEDENT')
    emit('EOF')
    return toks


BIN_PREC = {
    'or': 1, '||': 1, 'and': 2, '&&': 2,
    'in': 4, 'not in': 4,
    '==': 5, '!=': 5, '<': 5, '>': 5, '<=': 5, '>=': 5,
    '|': 6, '^': 7, '&': 8, '<<': 9, '>>': 9, '+': 10, '-': 10, '*': 11, '/': 11, '%': 11,
}
ASSIGN_OPS = {'=', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>=', '**='}


class Parser:
    def __init__(self, toks, fname='?'):
        self.t = toks
        self.p = 0
        self.fname = fname

    # -- helpers
    @property
    def cur(self):
        return self.t[self.p]

    def err(self, msg):
        raise ParseError('%s:%d: %s (at %r)' % (self.fname, self.cur.line, msg, self.cur))

    def at(self, k, v=None):
        c = self.cur
        return c.k == k and (v is None or c.v == v)

    def at_op(self, v):
        return self.cur.k == 'OP' and self.cur.v == v

    def at_kw(self, v):
        return self.cur.k == 'NAME' and self.cur.v == v

    def eat(self, k, v=None):
        if self.at(k, v):
            t = self.cur
            self.p += 1
            return t
        self.err('expected %s %s' % (k, v))

    def accept(self, k, v=None):
        if self.at(k, v):
            t = self.cur
            self.p += 1
            return t
        return None

    def skip_newlines(self):
        while self.cur.k == 'NEWLINE':
            self.p += 1

    # -- types
    def parse_type(self):
        t = self.eat('NAME').v
        while self.at_op('.'):
            self.p += 1
            t += '.' + self.eat('NAME').v
        if self.at_op('['):
            self.p += 1
            inner = [self.parse_type()]
            while self.accept('OP', ','):
                inner.append(self.parse_type())
            self.eat('OP', ']')
            t += '[' + ','.join(inner) + ']'
        return t

    # -- file
    def parse_file(self):
        cls = N('class', name=None, extends=None, members=[], file=self.fname)
        annotations = []
        self.skip_newlines()
        while not self.at('EOF'):
            self.skip_newlines()
            if self.at('EOF'):
                break
            if self.at_op('@'):
                annotations.append(self.parse_annotation())
                if self.cur.k == 'NEWLINE':
                    continue
            self.parse_member(cls, annotations)
            annotations = []
        return cls

    def parse_annotation(self):
        self.eat('OP', '@')
        name = self.eat('NAME').v
        args = []
        if self.at_op('('):
            self.p += 1
            while not self.at_op(')'):
                args.append(self.parse_expr())
                if not self.accept('OP', ','):
                    break
            self.eat('OP', ')')
        return (name, args)

    def parse_member(self, cls, annotations):
        c = self.cur
        if c.k == 'NAME':
            if c.v == 'class_name':
                self.p += 1
                cls.name = self.eat('NAME').v
                if self.at_kw('extends'):
                    self.p += 1
                    cls.extends = self.parse_type()
                self.accept('NEWLINE')
                return
            if c.v == 'extends':
                self.p += 1
                if self.cur.k == 'STR':
                    cls.extends = self.cur.v
                    self.p += 1
                else:
                    cls.extends = self.parse_type()
                self.accept('NEWLINE')
                return
            if c.v == 'enum':
                cls.members.append(self.parse_enum())
                return
            if c.v == 'const':
                cls.members.append(self.parse_var(const=True, static=False, ann=annotations))
                return
            if c.v == 'var':
                cls.members.append(self.parse_var(const=False, static=False, ann=annotations))
                return
            if c.v == 'static':
                self.p += 1
                if self.at_kw('func'):
                    cls.members.append(self.parse_func(static=True))
                else:
                    cls.members.append(self.parse_var(const=False, static=True, ann=annotations))
                return
            if c.v == 'func':
                cls.members.append(self.parse_func(static=False))
                return
            if c.v == 'signal':
                self.p += 1
                name = self.eat('NAME').v
                while self.cur.k != 'NEWLINE':
                    self.p += 1
                self.accept('NEWLINE')
                cls.members.append(N('var', name=name, type=None, infer=False, const=False, static=False, ann=annotations,
                                     line=self.t[self.p - 1].line, getter=None, setter=None,
                                     init=N('call', fn=N('attr', obj=N('name', id='Signal'), name='new'), args=[])))
                return
            if c.v == 'class':
                self.err('inner classes unsupported')
        self.err('unexpected member')

    def parse_enum(self):
        self.eat('NAME', 'enum')
        name = None
        if self.cur.k == 'NAME':
            name = self.eat('NAME').v
        self.eat('OP', '{')
        vals = []
        while not self.at_op('}'):
            self.skip_newlines()
            if self.at_op('}'):
                break
            vn = self.eat('NAME').v
            ve = None
            if self.accept('OP', '='):
                ve = self.parse_expr()
            vals.append((vn, ve))
            if not self.accept('OP', ','):
                break
        self.skip_newlines()
        self.eat('OP', '}')
        self.accept('NEWLINE')
        return N('enum', name=name, values=vals)

    def parse_var(self, const, static, ann):
        self.p += 1  # var / const
        name = self.eat('NAME').v
        typ = None
        infer = False
        init = None
        if self.accept('OP', ':='):
            infer = True
            init = self.parse_expr()
        else:
            if self.accept('OP', ':'):
                if self.cur.k == 'NAME':
                    typ = self.parse_type()
            if self.accept('OP', '='):
                init = self.parse_expr()
        getter = setter = None
        if self.at_op(':'):
            self.p += 1
            self.eat('NEWLINE')
            self.eat('INDENT')
            while not self.at('DEDENT'):
                self.skip_newlines()
                w = self.eat('NAME').v
                if w == 'get':
                    self.eat('OP', ':')
                    getter = self.parse_block()
                else:
                    self.eat('OP', '(')
                    pn = self.eat('NAME').v
                    self.eat('OP', ')')
                    self.eat('OP', ':')
                    setter = (pn, self.parse_block())
            self.eat('DEDENT')
            return N('var', name=name, type=typ, infer=infer, init=init, const=const, static=static, ann=ann,
                     line=self.t[self.p - 1].line, getter=getter, setter=setter)
        self.accept('NEWLINE')
        return N('var', name=name, type=typ, infer=infer, init=init, const=const, static=static, ann=ann,
                 line=self.t[self.p - 1].line, getter=None, setter=None)

    def parse_params(self):
        self.eat('OP', '(')
        params = []
        while not self.at_op(')'):
            pn = self.eat('NAME').v
            pt = None
            pd = None
            if self.accept('OP', ':'):
                pt = self.parse_type()
            if self.accept('OP', '='):
                pd = self.parse_expr()
            elif self.accept('OP', ':='):
                pd = self.parse_expr()
            params.append((pn, pt, pd))
            if not self.accept('OP', ','):
                break
        self.eat('OP', ')')
        return params

    def parse_func(self, static):
        line = self.cur.line
        self.eat('NAME', 'func')
        name = self.eat('NAME').v
        params = self.parse_params()
        ret = None
        if self.accept('OP', '->'):
            ret = self.parse_type()
        self.eat('OP', ':')
        body = self.parse_block()
        return N('func', name=name, params=params, ret=ret, body=body, static=static, line=line)

    # -- statements
    def parse_block(self):
        if self.cur.k == 'NEWLINE':
            self.p += 1
            self.eat('INDENT')
            body = []
            while not self.at('DEDENT') and not self.at('EOF'):
                self.skip_newlines()
                if self.at('DEDENT'):
                    break
                body.append(self.parse_stmt())
            self.accept('DEDENT')
            return body
        # inline body: `if x: return`
        st = self.parse_simple_stmt()
        self.accept('NEWLINE')
        return [st]

    def parse_stmt(self):
        c = self.cur
        if c.k == 'OP' and c.v == '@':
            self.parse_annotation()
            self.skip_newlines()
            return self.parse_stmt()
        if c.k == 'NAME':
            v = c.v
            if v == 'if':
                return self.parse_if()
            if v == 'for':
                return self.parse_for()
            if v == 'while':
                self.p += 1
                cond = self.parse_expr()
                self.eat('OP', ':')
                return N('while', cond=cond, body=self.parse_block(), line=c.line)
            if v == 'match':
                return self.parse_match()
        st = self.parse_simple_stmt()
        while self.accept('OP', ';'):
            pass
        self.accept('NEWLINE')
        return st

    def parse_simple_stmt(self):
        c = self.cur
        line = c.line
        if c.k == 'NAME':
            v = c.v
            if v in ('var', 'const'):
                n = self.parse_var(const=(v == 'const'), static=False, ann=[])
                n.kind = 'local'
                self.p -= 0
                # parse_var already consumed NEWLINE; give it back for uniformity
                self.p -= 1 if self.t[self.p - 1].k == 'NEWLINE' else 0
                return n
            if v == 'return':
                self.p += 1
                e = None
                if self.cur.k != 'NEWLINE' and not self.at_op(')'):
                    e = self.parse_expr()
                return N('return', e=e, line=line)
            if v == 'break':
                self.p += 1
                return N('break', line=line)
            if v == 'continue':
                self.p += 1
                return N('continue', line=line)
            if v == 'pass':
                self.p += 1
                return N('pass', line=line)
            if v == 'assert':
                self.p += 1
                self.eat('OP', '(')
                depth = 1
                while depth:
                    if self.at_op('('):
                        depth += 1
                    elif self.at_op(')'):
                        depth -= 1
                    self.p += 1
                return N('pass', line=line)
        e = self.parse_expr()
        if self.cur.k == 'OP' and self.cur.v in ASSIGN_OPS:
            op = self.cur.v
            self.p += 1
            val = self.parse_expr()
            return N('assign', target=e, op=op, value=val, line=line)
        return N('expr', e=e, line=line)

    def parse_if(self):
        line = self.cur.line
        self.p += 1
        cond = self.parse_expr()
        self.eat('OP', ':')
        body = self.parse_block()
        branches = [(cond, body)]
        orelse = None
        while True:
            self.skip_newlines_if_before('elif', 'else')
            if self.at_kw('elif'):
                self.p += 1
                c2 = self.parse_expr()
                self.eat('OP', ':')
                branches.append((c2, self.parse_block()))
            elif self.at_kw('else'):
                self.p += 1
                self.eat('OP', ':')
                orelse = self.parse_block()
                break
            else:
                break
        return N('if', branches=branches, orelse=orelse, line=line)

    def skip_newlines_if_before(self, *kws):
        q = self.p
        while self.t[q].k == 'NEWLINE':
            q += 1
        if self.t[q].k == 'NAME' and self.t[q].v in kws:
            self.p = q

    def parse_for(self):
        line = self.cur.line
        self.p += 1
        var = self.eat('NAME').v
        typ = None
        if self.accept('OP', ':'):
            typ = self.parse_type()
        self.eat('NAME', 'in')
        it = self.parse_expr()
        self.eat('OP', ':')
        return N('for', var=var, type=typ, iter=it, body=self.parse_block(), line=line)

    def parse_match(self):
        line = self.cur.line
        self.p += 1
        subj = self.parse_expr()
        self.eat('OP', ':')
        self.eat('NEWLINE')
        self.eat('INDENT')
        branches = []
        while not self.at('DEDENT') and not self.at('EOF'):
            self.skip_newlines()
            if self.at('DEDENT'):
                break
            pats = [self.parse_pattern()]
            while self.accept('OP', ','):
                pats.append(self.parse_pattern())
            guard = None
            if self.at_kw('when'):
                self.p += 1
                guard = self.parse_expr()
            self.eat('OP', ':')
            branches.append((pats, guard, self.parse_block()))
        self.accept('DEDENT')
        return N('match', subject=subj, branches=branches, line=line)

    def parse_pattern(self):
        if self.at_kw('var'):
            self.p += 1
            return N('pbind', name=self.eat('NAME').v)
        if self.at_kw('_'):
            self.p += 1
            return N('pwild')
        if self.at_op('['):
            self.p += 1
            items = []
            while not self.at_op(']'):
                items.append(self.parse_pattern())
                if not self.accept('OP', ','):
                    break
            self.eat('OP', ']')
            return N('parray', items=items)
        return N('pexpr', e=self.parse_expr())

    # -- expressions
    def parse_expr(self):
        e = self.parse_binary(1)
        if self.at_kw('if'):
            self.p += 1
            c = self.parse_binary(1)
            self.eat('NAME', 'else')
            r = self.parse_expr()
            return N('ternary', cond=c, a=e, b=r)
        return e

    def parse_binary(self, minp):
        left = self.parse_unary_level(minp)
        while True:
            c = self.cur
            op = None
            if c.k == 'OP' and c.v in BIN_PREC:
                op = c.v
            elif c.k == 'NAME' and c.v in ('and', 'or', 'in'):
                op = c.v
            elif c.k == 'NAME' and c.v == 'not' and self.t[self.p + 1].k == 'NAME' and self.t[self.p + 1].v == 'in':
                op = 'not in'
            if op is None:
                break
            prec = BIN_PREC[op]
            if prec < minp:
                break
            self.p += 2 if op == 'not in' else 1
            right = self.parse_binary(prec + 1)
            if op == '&&':
                op = 'and'
            elif op == '||':
                op = 'or'
            left = N('bin', op=op, l=left, r=right)
        return left

    def parse_unary_level(self, minp):
        c = self.cur
        if c.k == 'NAME' and c.v == 'not' and not (self.t[self.p + 1].k == 'NAME' and self.t[self.p + 1].v == 'in'):
            self.p += 1
            return N('unary', op='not', e=self.parse_binary(4))
        if c.k == 'OP' and c.v == '!':
            self.p += 1
            return N('unary', op='not', e=self.parse_binary(4))
        return self.parse_unary()

    def parse_unary(self):
        c = self.cur
        if c.k == 'OP' and c.v in ('-', '+', '~'):
            self.p += 1
            e = self.parse_unary()
            return N('unary', op=c.v, e=e)
        return self.parse_pow()

    def parse_pow(self):
        base = self.parse_isas()
        if self.at_op('**'):
            self.p += 1
            return N('bin', op='**', l=base, r=self.parse_unary())
        return base

    def parse_isas(self):
        e = self.parse_postfix()
        while True:
            if self.at_kw('is'):
                self.p += 1
                neg = False
                if self.at_kw('not'):
                    self.p += 1
                    neg = True
                t = self.parse_type()
                e = N('is', e=e, type=t, neg=neg)
            elif self.at_kw('as'):
                self.p += 1
                t = self.parse_type()
                e = N('as', e=e, type=t)
            else:
                break
        return e

    def parse_postfix(self):
        e = self.parse_primary()
        while True:
            if self.at_op('.'):
                self.p += 1
                name = self.eat('NAME').v
                e = N('attr', obj=e, name=name)
            elif self.at_op('('):
                self.p += 1
                args = self.parse_args(')')
                e = N('call', fn=e, args=args)
            elif self.at_op('['):
                self.p += 1
                idx = self.parse_expr()
                self.eat('OP', ']')
                e = N('index', obj=e, idx=idx)
            else:
                break
        return e

    def parse_args(self, close):
        args = []
        while not self.at_op(close):
            args.append(self.parse_expr())
            if not self.accept('OP', ','):
                break
        self.eat('OP', close)
        return args

    def parse_primary(self):
        c = self.cur
        if c.k == 'NUM':
            self.p += 1
            return N('num', v=c.v, isfloat=(c.extra == 'float'))
        if c.k == 'STR':
            self.p += 1
            return N('str', v=c.v, sub=c.extra)
        if c.k == 'OP':
            if c.v == '(':
                self.p += 1
                e = self.parse_expr()
                self.eat('OP', ')')
                return N('paren', e=e)
            if c.v == '[':
                self.p += 1
                items = self.parse_args(']')
                return N('array', items=items)
            if c.v == '{':
                self.p += 1
                pairs = []
                while not self.at_op('}'):
                    k = self.parse_expr()
                    if self.accept('OP', ':'):
                        v = self.parse_expr()
                    else:
                        self.eat('OP', '=')  # lua style {a = 1}
                        v = self.parse_expr()
                        k = N('str', v=k.name, sub='str') if k.kind == 'name' else k
                    pairs.append((k, v))
                    if not self.accept('OP', ','):
                        break
                self.eat('OP', '}')
                return N('dict', pairs=pairs)
            if c.v == '.':
                self.err('leading dot')
        if c.k == 'NAME':
            v = c.v
            if v == 'func':
                return self.parse_lambda()
            if v == 'preload':
                self.p += 1
                self.eat('OP', '(')
                path = self.eat('STR').v
                self.eat('OP', ')')
                return N('preload', path=path)
            if v in ('true', 'false'):
                self.p += 1
                return N('bool', v=(v == 'true'))
            if v == 'null':
                self.p += 1
                return N('null')
            if v == 'self':
                self.p += 1
                return N('self')
            if v == 'super':
                self.p += 1
                return N('super')
            if v == 'await':
                self.err('await unsupported')
            self.p += 1
            return N('name', id=v)
        self.err('unexpected token in expression')

    def parse_lambda(self):
        self.eat('NAME', 'func')
        params = self.parse_params()
        ret = None
        if self.accept('OP', '->'):
            ret = self.parse_type()
        self.eat('OP', ':')
        if self.cur.k == 'NEWLINE':
            body = self.parse_block()
        else:
            if self.at_kw('return'):
                body = [self.parse_simple_stmt()]
            else:
                e = self.parse_expr()
                body = [N('return', e=e, line=self.cur.line)]
        return N('lambda', params=params, ret=ret, body=body)


def parse_file(path):
    with open(path, encoding='utf-8') as f:
        src = f.read()
    toks = tokenize(src, path)
    return Parser(toks, path).parse_file()


if __name__ == '__main__':
    import sys, glob
    bad = 0
    for p in sorted(glob.glob(sys.argv[1] + '/*.gd')):
        try:
            parse_file(p)
        except Exception as ex:  # noqa
            bad += 1
            print('FAIL', ex)
    print('failures:', bad)
