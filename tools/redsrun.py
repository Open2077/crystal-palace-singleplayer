"""Runs the mod's own redscript outside the game: the files are parsed and turned into Python, the game's own things are stood in for
by the check that uses this (reds = Reds(files); reds.env['CPTables'] ...). Whole numbers divide as whole numbers, arrays and structs
are copied as the game copies them, `out` parameters come back. F32 = True rounds every sum as the game's 32-bit floats do."""
import re, struct, math, random, sys
TOK = re.compile(r'''\s+|//[^\n]*|/\*.*?\*/|(?P<num>\d+\.\d+|\d+(?:ul|u|l)?)|(?P<id>[A-Za-z_]\w*)|(?P<op>\.\.|->|&&|\|\||==|!=|<=|>=|\+=|-=|\*=|/=|[-+*/%<>=!?:;,.(){}\[\]@&|^~])''', re.S)
class T:
    __slots__ = ('k', 'v', 'ln')
    def __init__(s, k, v, ln): s.k, s.v, s.ln = k, v, ln
def lex(src):
    out, i, ln = [], 0, 1
    while i < len(src):
        c = src[i]
        if c == '"' or (c in 'nrtsl' and src[i + 1:i + 2] == '"' and not (i and (src[i - 1].isalnum() or src[i - 1] == '_'))):
            kind = '' if c == '"' else c; j = i + (1 if c == '"' else 2); parts, buf = [], ''
            while src[j] != '"':
                if src[j] == '\\':
                    if kind == 's' and src[j + 1] == '(':
                        d, k = 1, j + 2
                        while d:
                            if src[k] == '"':
                                # a string inside: skip it (with its own insides)
                                k = skip(src, k, src[k - 1] == 's'); continue
                            if src[k] == '(': d += 1
                            if src[k] == ')': d -= 1
                            k += 1
                        parts.append(buf); buf = ''; parts.append(('e', src[j + 2:k - 1])); j = k; continue
                    buf += {'n': '\n', 'r': '\r', 't': '\t', '"': '"', '\\': '\\', "'": "'"}.get(src[j + 1], src[j + 1]); j += 2; continue
                buf += src[j]; j += 1
            parts.append(buf); out.append(T('str', (kind, parts), ln)); ln += src.count('\n', i, j); i = j + 1; continue
        m = TOK.match(src, i)
        if not m: raise SyntaxError('line %d: %r' % (ln, src[i:i + 20]))
        if m.lastgroup: out.append(T(m.lastgroup, m.group(), ln))
        ln += m.group().count('\n'); i = m.end()
    out.append(T('end', '', ln)); return out
def skip(src, k, inter):
    k += 1
    while src[k] != '"':
        if src[k] == '\\':
            if inter and src[k + 1] == '(':
                d, k = 1, k + 2
                while d:
                    if src[k] == '"': k = skip(src, k, src[k - 1] == 's'); continue
                    if src[k] == '(': d += 1
                    if src[k] == ')': d -= 1
                    k += 1
                continue
            k += 2; continue
        k += 1
    return k + 1
MODS = {'public', 'private', 'protected', 'final', 'static', 'native', 'cb', 'abstract', 'persistent', 'const', 'opt', 'out', 'importonly', 'quest', 'exec'}
class P:
    def __init__(s, toks, name): s.t, s.i, s.name = toks, 0, name
    @property
    def c(s): return s.t[s.i]
    def eat(s, v):
        if s.c.v != v or s.c.k == 'str': raise SyntaxError('%s:%d: %r wanted, %r found' % (s.name, s.c.ln, v, s.c.v))
        s.i += 1
    def has(s, v):
        if s.c.k != 'str' and s.c.v == v: s.i += 1; return True
        return False
    def id(s):
        if s.c.k != 'id': raise SyntaxError('%s:%d: a name wanted, %r found' % (s.name, s.c.ln, s.c.v))
        s.i += 1; return s.t[s.i - 1].v
    def type(s):
        n = s.id()
        while s.has('.'): n = s.id()
        if s.has('<'):
            a = [s.type()]
            while s.has(','): a.append(s.type())
            s.eat('>'); return (n, a)
        return (n, [])
    def file(s):
        out = []
        while s.c.k != 'end':
            if s.c.v in ('module', 'import'):
                while s.c.v in ('module', 'import'):
                    s.i += 1; s.id()
                    while s.has('.'):
                        if not s.has('*'): s.id()
                continue
            d = s.decl()
            if d: out.append(d)
        return out
    def ann(s):
        a = []
        while s.has('@'):
            n = s.id(); s.eat('('); d = 1; st = s.i
            while d:
                if s.c.v == '(' and s.c.k != 'str': d += 1
                if s.c.v == ')' and s.c.k != 'str': d -= 1
                s.i += 1
            a.append((n, ''.join(str(x.v) if x.k != 'str' else ''.join(map(str, x.v[1])) for x in s.t[st:s.i - 1])))
        return a
    def decl(s):
        a = s.ann(); m = set()
        while s.c.v in MODS: m.add(s.c.v); s.i += 1
        k = s.id()
        if k in ('class', 'struct'):
            n = s.id(); base = s.type()[0] if s.has('extends') else None
            s.eat('{'); mem = []
            while not s.has('}'): mem.append(s.decl())
            return (k, n, base, mem, a)
        if k == 'enum':
            n = s.id(); s.eat('{')
            while not s.has('}'): s.i += 1
            return ('enum', n)
        if k == 'let':
            n = s.id(); s.eat(':'); t = s.type(); e = s.expr() if s.has('=') else None; s.eat(';'); return ('field', n, t, e, m)
        if k == 'func':
            n = s.id(); s.eat('('); args = []
            while not s.has(')'):
                q = set()
                while s.c.v in MODS: q.add(s.c.v); s.i += 1
                an = s.id(); s.eat(':'); args.append((an, s.type(), q)); s.has(',')
            r = s.type() if s.has('->') else ('Void', [])
            if s.has('='): e = s.expr(); s.has(';'); return ('func', n, args, r, [('return', e, s.c.ln)], m, a)
            if s.has(';'): return ('func', n, args, r, None, m, a)
            if s.c.v != '{': return ('func', n, args, r, None, m, a)
            return ('func', n, args, r, s.block(), m, a)
        raise SyntaxError('%s:%d: %r' % (s.name, s.c.ln, k))
    def block(s):
        s.eat('{'); out = []
        while not s.has('}'): out.append(s.stmt())
        return out
    def stmt(s):
        ln = s.c.ln
        if s.c.k == 'id':
            v = s.c.v
            if v == 'let':
                s.i += 1; n = s.id(); t = s.type() if s.has(':') else None; e = s.expr() if s.has('=') else None; s.eat(';'); return ('let', n, t, e, ln)
            if v == 'if':
                s.i += 1; c = s.expr(); a = s.block(); b = []
                if s.has('else'): b = [s.stmt()] if s.c.v == 'if' else s.block()
                s.has(';'); return ('if', c, a, b, ln)
            if v == 'while': s.i += 1; c = s.expr(); b = s.block(); s.has(';'); return ('while', c, b, ln)
            if v == 'return': s.i += 1; e = None if s.c.v == ';' and s.c.k != 'str' else s.expr(); s.eat(';'); return ('return', e, ln)
            if v == 'break': s.i += 1; s.eat(';'); return ('break', ln)
            if v == 'switch':
                s.i += 1; e = s.expr(); s.eat('{'); cs = []
                while not s.has('}'):
                    if s.has('default'): lab = None
                    else: s.eat('case'); lab = s.expr()
                    s.eat(':'); b = []
                    while s.c.v not in ('case', 'default', '}') or s.c.k == 'str': b.append(s.stmt())
                    cs.append((lab, b))
                s.has(';'); return ('switch', e, cs, ln)
        e = s.expr()
        if s.c.k != 'str' and s.c.v in ('=', '+=', '-=', '*=', '/='):
            o = s.c.v; s.i += 1; r = s.expr(); s.eat(';'); return ('set', e, o, r, ln)
        s.eat(';'); return ('do', e, ln)
    def expr(s):
        c = s.bin(0)
        if s.c.k != 'str' and s.c.v == '?': s.i += 1; a = s.expr(); s.eat(':'); b = s.expr(); return ('cond', c, a, b)
        return c
    LV = [('||',), ('&&',), ('==', '!='), ('<', '>', '<=', '>='), ('+', '-'), ('*', '/', '%')]
    def bin(s, l):
        if l == len(s.LV): return s.un()
        a = s.bin(l + 1)
        while s.c.k == 'op' and s.c.v in s.LV[l]: o = s.c.v; s.i += 1; a = ('bin', o, a, s.bin(l + 1))
        return a
    def un(s):
        if s.c.k == 'op' and s.c.v in ('!', '-'): o = s.c.v; s.i += 1; return ('un', o, s.un())
        return s.post(s.prim())
    def args(s):
        a = []
        while not s.has(')'): a.append(s.expr()); s.has(',')
        return a
    def post(s, e):
        while True:
            if s.c.k == 'str': return e
            if s.has('.'): e = ('dot', e, s.id())
            elif s.has('('): e = ('call', e, s.args())
            elif s.has('['): i = s.expr(); s.eat(']'); e = ('idx', e, i)
            elif s.c.v == 'as' and s.c.k == 'id': s.i += 1; s.type()
            else: return e
    def prim(s):
        t = s.c; s.i += 1
        if t.k == 'num': return ('num', t.v)
        if t.k == 'str':
            k, p = t.v
            if k == 's': return ('fmt', [x if isinstance(x, str) else P(lex(x[1]), s.name).expr() for x in p])
            return ('str', ''.join(p))
        if t.v == '(': e = s.expr(); s.eat(')'); return e
        if t.v == '[':
            a = []
            while not s.has(']'): a.append(s.expr()); s.has(',')
            return ('arr', a)
        if t.k == 'id':
            if t.v == 'new': n = s.type(); s.eat('('); return ('new', n[0], s.args())
            if t.v in ('true', 'false'): return ('lit', t.v == 'true')
            if t.v == 'null': return ('lit', None)
            if t.v == 'Cast' and s.c.v == '<': s.i += 1; ty = s.type(); s.eat('>'); s.eat('('); return ('cast', ty[0], s.args()[0])
            return ('name', t.v)
        raise SyntaxError('%s:%d: %r' % (s.name, t.ln, t.v))
F32 = False
def f32(x): return struct.unpack('f', struct.pack('f', x))[0] if F32 and isinstance(x, float) else x
class Struct:
    def _copy(s):
        n = object.__new__(type(s))
        for k, v in s.__dict__.items(): n.__dict__[k] = cp(v)
        return n
def cp(v):
    if isinstance(v, list): return [cp(x) if isinstance(x, (list, Struct)) else x for x in v]
    if isinstance(v, Struct): return v._copy()
    return v
def add(a, b):
    if isinstance(a, bool) or isinstance(b, bool): raise TypeError('a truth is not a number')
    if type(a) is not type(b): raise TypeError('%r + %r' % (a, b))
    return f32(a + b)
def sub(a, b):
    if type(a) is not type(b): raise TypeError('%r - %r' % (a, b))
    return f32(a - b)
def mul(a, b): return f32(a * b)
def div(a, b):
    if isinstance(a, int) and isinstance(b, int): q = abs(a) // abs(b); return q if (a < 0) == (b < 0) else -q
    return f32(a / b)
def mod(a, b): r = math.fmod(a, b); return int(r) if isinstance(a, int) else f32(r)
class Names:
    def __init__(s, n): s._n = n
    def __getattr__(s, k):
        if k.startswith('__'): raise AttributeError(k)
        return s._n + '.' + k
class Any:
    """whatever the check does not stand in for: every question gets the same shrug"""
    def __init__(s, n='?'): s.__dict__['_n'] = n
    def __getattr__(s, k):
        if k.startswith('__'): raise AttributeError(k)
        return Any(s._n + '.' + k)
    def __setattr__(s, k, v): s.__dict__[k] = v
    def __call__(s, *a): return Any(s._n + '()')
    def __bool__(s): return False
    def __repr__(s): return '<' + s._n + '>'
class Gen:
    def __init__(g, outs, structs, classes, steps): g.outs, g.structs, g.classes, g.steps, g.n = outs, structs, classes, steps, 0
    def dflt(g, t):
        n, a = t
        if n == 'array': return '[]'
        if n in ('Int32', 'Uint32', 'Uint64', 'Int64', 'Uint8', 'Int8'): return '0'
        if n in ('Float', 'Double'): return '0.0'
        if n == 'Bool': return 'False'
        if n in ('String', 'CName'): return '"None"' if n == 'CName' else '""'
        if n in g.structs: return '%s()' % n
        if n in ('ref', 'wref'): return 'None'
        return 'dflt(%r)' % n
    def lv(g, e): return e[0] in ('name', 'dot', 'idx')
    def val(g, e): c = g.e(e); return 'cp(%s)' % c if g.lv(e) else c
    def e(g, e):
        k = e[0]
        if k == 'num':
            v = e[1].rstrip('ul'); return v
        if k == 'str': return repr(e[1])
        if k == 'lit': return repr(e[1])
        if k == 'fmt': return '(' + '+'.join(repr(x) if isinstance(x, str) else 'txt(%s)' % g.e(x) for x in e[1]) + ')'
        if k == 'name': return {'this': 'this', 'None': 'None_'}.get(e[1], g.nm(e[1]))
        if k == 'dot': return '%s.%s' % (g.e(e[1]), g.nm(e[2]))
        if k == 'idx': return '%s[ix(%s)]' % (g.e(e[1]), g.e(e[2]))
        if k == 'arr': return '[' + ', '.join(g.val(x) for x in e[1]) + ']'
        if k == 'new': return '%s(%s)' % (e[1], ', '.join(g.val(x) for x in e[2])) if e[1] in g.classes or e[1] in g.structs else 'new_(%r)' % e[1]
        if k == 'cast': return {'Float': 'f32(float(%s))', 'Double': 'float(%s)', 'Int32': 'int(%s)', 'Int64': 'int(%s)'}.get(e[1], '(%s)') % g.e(e[2])
        if k == 'un': return '(not %s)' % g.e(e[2]) if e[1] == '!' else '(-%s)' % g.e(e[2])
        if k == 'cond': return '(%s if %s else %s)' % (g.val(e[2]), g.e(e[1]), g.val(e[3]))
        if k == 'bin':
            a, b, o = g.e(e[2]), g.e(e[3]), e[1]
            if o == '&&': return '(%s and %s)' % (a, b)
            if o == '||': return '(%s or %s)' % (a, b)
            if o in ('+', '-', '*', '/', '%'): return '%s(%s, %s)' % ({'+': 'add', '-': 'sub', '*': 'mul', '/': 'div', '%': 'mod'}[o], a, b)
            return '(%s %s %s)' % (a, o, b)
        if k == 'call':
            f = e[1]; n = f[1] if f[0] == 'name' else f[2]; a = e[2]
            if f[0] == 'name' and n in ('ArrayPush', 'ArrayErase', 'ArrayInsert', 'ArrayRemove', 'ArrayClear', 'ArrayResize'):
                return '%s(%s)' % (n, ', '.join([g.e(a[0])] + [g.val(x) for x in a[1:]]))
            c = '%s(%s)' % (g.e(f), ', '.join(g.e(x) for x in a))
            if n in g.outs and any(i < len(a) for i in g.outs[n]):
                g.n += 1; t = '_t%d' % g.n
                sets = ', '.join('%s := %s[%d]' % (g.e(a[i]), t, j + 1) for j, i in enumerate(g.outs[n]) if a[i][0] == 'name')
                return '[%s := %s, %s, %s[0]][-1]' % (t, c, ', '.join('(%s)' % x for x in sets.split(', ')), t)
            return c
        raise ValueError(k)
    KW = {'from', 'in', 'is', 'and', 'or', 'not', 'pass', 'def', 'del', 'lambda', 'with', 'global', 'as', 'raise', 'try', 'None', 'True', 'False', 'except', 'yield', 'class', 'for', 'import', 'assert', 'round', 'min', 'max', 'txt', 'ix', 'cp', 'add', 'sub', 'mul', 'div', 'mod', 'float', 'int', 'dflt'}
    def nm(g, n): return n + '_' if n in g.KW else n
    def ret(g, e): return 'return %s' % (('(%s%s)' % (e or 'None', ''.join(', ' + o for o in g.fo))) if g.fo else (e or ''))
    def b(g, body, ind, sw=None):
        o = []; sp = '    ' * ind
        for s in body:
            k = s[0]
            if k == 'let': o.append('%s%s = %s' % (sp, g.nm(s[1]), g.val(s[3]) if s[3] else g.dflt(s[2])))
            elif k == 'set':
                a = g.e(s[1]); r = g.val(s[3])
                if s[2] != '=': r = '%s(%s, %s)' % ({'+=': 'add', '-=': 'sub', '*=': 'mul', '/=': 'div'}[s[2]], a, r)
                o.append('%s%s = %s' % (sp, a, r))
            elif k == 'do': o.append(sp + g.e(s[1]))
            elif k == 'if':
                o.append('%sif %s:' % (sp, g.e(s[1]))); o += g.b(s[2], ind + 1) or [sp + '    pass']
                if s[3]: o.append(sp + 'else:'); o += g.b(s[3], ind + 1)
            elif k == 'while': o.append('%swhile %s:' % (sp, g.e(s[1]))); o.append(sp + '    tick_()'); o += g.b(s[2], ind + 1)
            elif k == 'return': o.append(sp + g.ret(g.val(s[1]) if s[1] else None))
            elif k == 'break': o.append(sp + 'break')
            elif k == 'switch':
                g.n += 1; v = '_s%d' % g.n
                o.append('%s%s = %s' % (sp, v, g.e(s[1]))); o.append(sp + 'while True:'); lab = []; first = True
                for l, bd in s[2]:
                    lab.append(l)
                    if bd:
                        c = 'True' if None in lab else ' or '.join('%s == %s' % (v, g.e(x)) for x in lab)
                        o.append('%s    if %s:' % (sp, c)); o += g.b(bd, ind + 2)
                        if bd[-1][0] not in ('break', 'return'): o.append(sp + '        break')
                        lab = []
                o.append(sp + '    break')
        return o
    def cls(g, d):
        k, n, base, mem, an = d
        fields = [m for m in mem if m[0] == 'field']; o = []
        o.append('class %s(%s):' % (n, base if base in g.classes else ('Struct' if k == 'struct' else 'object')))
        o.append('    def __init__(this, *a):')
        if base in g.classes: o.append('        super().__init__()')
        for f in fields: o.append('        this.%s = %s' % (g.nm(f[1]), g.dflt(f[2]) if not f[3] else g.e(f[3])))
        o.append('        if a: this.__dict__.update(zip(%r, a))' % [g.nm(f[1]) for f in fields])
        for m in mem:
            if m[0] == 'func' and m[4] is not None:
                g.fo = [g.nm(a[0]) for a in m[2] if 'out' in a[2]]; st = 'static' in m[5]
                if st: o.append('    @staticmethod')
                o.append('    def %s(%s):' % (g.nm(m[1]), ', '.join(([] if st else ['this']) + [g.nm(a[0]) + ('=' + g.dflt(a[1]) if 'opt' in a[2] else '') for a in m[2]])))
                for a in m[2]:
                    if 'out' in a[2]: o.append('        %s = %s' % (g.nm(a[0]), g.dflt(a[1])))
                bd = g.b(m[4], 2); o += bd or ['        pass']
                if g.fo: o.append('        ' + g.ret(None))
        return o
class Reds:
    def __init__(s, files, extra=None, limit=3000000):
        ds = []
        for f in files:
            for d in P(lex(open(f, encoding='utf-8').read()), f.split('/')[-1]).file(): ds.append(d)
        cl = {d[1]: d for d in ds if d[0] in ('class', 'struct')}; structs = {d[1] for d in ds if d[0] == 'struct'} | {'Vector2', 'Vector3', 'Vector4', 'EulerAngles', 'Quaternion', 'HDRColor'}
        outs = {}
        for d in cl.values():
            for m in d[3]:
                if m[0] == 'func' and any('out' in a[2] for a in m[2]): outs[m[1]] = [i for i, a in enumerate(m[2]) if 'out' in a[2]]
        g = Gen(outs, structs, set(cl), 0); s.count = [0, limit]
        code = []; done = set()
        def put(n):
            if n in done: return
            done.add(n); b = cl[n][2]
            if b in cl: put(b)
            code.extend(g.cls(cl[n]))
        for n in cl: put(n)
        g.fo = []
        for d in ds:
            if d[0] == 'func' and d[4] is not None and not any(a[0] == 'addMethod' for a in d[6]):
                g.fo = [g.nm(a[0]) for a in d[2] if 'out' in a[2]]
                code.append('def %s(%s):' % (d[1], ', '.join(g.nm(a[0]) for a in d[2]))); code += g.b(d[4], 1) or ['    pass']
        s.code = '\n'.join(code); s.env = env = {}
        def tick():
            s.count[0] += 1
            if s.count[0] > s.count[1]: raise RuntimeError('it never ends')
        def ix(i):
            if not isinstance(i, int) or i < 0: raise IndexError('index %r' % (i,))
            return i
        def V(names):
            def mk(n):
                c = type(n, (Struct,), {}); c.__init__ = lambda t, *a: t.__dict__.update({k: (a[i] if i < len(a) else 0.0) for i, k in enumerate(names)}); return c
            return mk
        env.update(f32=f32, Struct=Struct, cp=cp, add=add, sub=sub, mul=mul, div=div, mod=mod, tick_=tick, ix=ix, txt=lambda x: ('true' if x else 'false') if isinstance(x, bool) else ('%.6f' % x if isinstance(x, float) else str(x)),
                   new_=lambda n: Any(n), dflt=lambda n: Any(n), Vector2=V(['X', 'Y'])('Vector2'), Vector3=V(['X', 'Y', 'Z'])('Vector3'), Vector4=V(['X', 'Y', 'Z', 'W'])('Vector4'), EulerAngles=V(['Roll', 'Pitch', 'Yaw'])('EulerAngles'),
                   Quaternion=V(['i', 'j', 'k', 'r'])('Quaternion'), HDRColor=V(['Red', 'Green', 'Blue', 'Alpha'])('HDRColor'),
                   ArraySize=len, ArrayPush=lambda a, x: a.append(x), ArrayClear=lambda a: a.clear(), ArrayErase=lambda a, i: a.pop(i), ArrayInsert=lambda a, i, x: a.insert(i, x),
                   ArrayContains=lambda a, x: x in a, IsDefined=lambda x: x is not None, Equals=lambda a, b: a == b, NotEquals=lambda a, b: a != b,
                   SinF=lambda a: f32(math.sin(a)), CosF=lambda a: f32(math.cos(a)), SqrtF=lambda a: f32(math.sqrt(a)), ExpF=lambda a: f32(math.exp(a)), AsinF=lambda a: f32(math.asin(a)), CeilF=lambda a: math.ceil(a), PowF=lambda a, b: f32(math.pow(a, b)), AbsF=abs, MaxF=max, MinF=min, Min=min, Max=max, AtanF=lambda a, b: f32(math.atan2(a, b)),
                   ClampF=lambda v, a, b: max(a, min(b, v)), Clamp=lambda v, a, b: max(a, min(b, v)), FloorF=lambda a: math.floor(a), RoundF=lambda a: int(math.floor(a + 0.5)), RandF=lambda: f32(random.random()), RandRange=lambda a, b: random.randrange(a, b), RandRangeF=lambda a, b: f32(random.uniform(a, b)),
                   IntToString=str, StrUpper=lambda x: x.upper(), StrLen=len, StrLeft=lambda a, n: a[:max(0, n)], StrRight=lambda a, n: a[len(a) - min(n, len(a)):], TanF=lambda a: f32(math.tan(a)), Abs=abs, StringToName=lambda x: x, NameToString=lambda x: x, StrBeginsWith=lambda a, b: a.startswith(b), StrMid=lambda a, i, n=None: a[i:] if n is None else a[i:i + n], StringToInt=lambda x: int(x), StringToFloat=float, EInputKey=Names('IK'))
        def rem(a, x):
            if x in a: a.remove(x); return True
            return False
        def rez(a, n):
            while len(a) > n: a.pop()
            t = env['_fill'](a, n)
        env['ArrayRemove'] = rem
        s.fix(env)
        env.update(extra or {})
        exec(compile(s.code, '<the mod>', 'exec'), env)
    def fix(s, env):
        # ArrayResize must know what it fills with: by the declared kind (looked up in the code's own text)
        env['ArrayResize'] = lambda a, n, d=0: (a.extend(d_ for d_ in [0] * (n - len(a))) if len(a) < n else a.__delitem__(slice(n, None)))
