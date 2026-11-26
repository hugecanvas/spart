# Minimal AutoLISP subset interpreter: runs SPart drawing functions and captures entmake output.
import math, re

class Sym(str):
    pass

class Pair:
    def __init__(s, a, b): s.a, s.b = a, b
    def __repr__(s): return f"({s.a!r} . {s.b!r})"

NIL = None
def truthy(x): return not (x is None or (isinstance(x, list) and len(x) == 0))
def lst(x): return [] if x is None else x

def tokenize(src):
    toks = []; i = 0; n = len(src)
    while i < n:
        c = src[i]
        if c in ' \t\r\n': i += 1; continue
        if c == ';':
            if src.startswith(';|', i):
                j = src.find('|;', i + 2); i = j + 2; continue
            j = src.find('\n', i); i = n if j < 0 else j; continue
        if c == '"':
            j = i + 1; out = []
            while src[j] != '"':
                if src[j] == '\\':
                    j += 1; e = src[j]
                    out.append({'n': '\n', 't': '\t', '\\': '\\', '"': '"', 'r': '\r', 'e': '\x1b'}.get(e, e))
                else: out.append(src[j])
                j += 1
            toks.append(('S', ''.join(out))); i = j + 1; continue
        if c in "()'": toks.append((c, c)); i += 1; continue
        j = i
        while j < n and src[j] not in ' \t\r\n()";\'': j += 1
        toks.append(('A', src[i:j])); i = j
    return toks

def atom(t):
    try:
        if re.fullmatch(r'[+-]?\d+', t): return int(t)
        return float(t)
    except ValueError:
        return Sym(t.lower())

def read_all(src):
    toks = tokenize(src); pos = 0
    def rd():
        nonlocal pos
        k, v = toks[pos]; pos += 1
        if k == "'": return [Sym('quote'), rd()]
        if k == '(':
            items = []
            while toks[pos][0] != ')':
                if toks[pos] == ('A', '.'):
                    pos += 1; tail = rd(); pos += 1
                    if len(items) == 1: return Pair(items[0], tail)
                    raise ValueError('dotted list')
                items.append(rd())
            pos += 1
            return items
        if k == 'S': return v
        return atom(v)
    out = []
    while pos < len(toks): out.append(rd())
    return out

class Fn:
    def __init__(s, name, params, locs, body): s.name, s.params, s.locs, s.body = name, params, locs, body

class LispError(Exception): pass

class Interp:
    def __init__(s):
        s.g = {'pi': math.pi, 't': True, 'nil': None}
        s.ents = []; s.capture = None
        s.sysvars = {'clayer': '0', 'cmdecho': 1, 'dimzin': 0, 'lunits': 2}
        s.blocks = set()
        # block table : entmake BLOCK ... ENDBLK collects the entities in between (also still appended to s.ents)
        s.blockdefs = {}; s.open_block = None; s.anon_n = 0
        s.files = {}            # findfile answers : {'SPPreview.lsp': path}
        # AutoLISP is dynamically scoped : a called function (or a lambda, or a DCL action string run while
        # start_dialog is active) sees the locals of every function still running. One stack of frames, innermost last.
        s.dyn = []

    def lookup(s, env, k):
        for e in reversed(env):
            if k in e: return e[k]
        return s.g.get(k)

    def setv(s, env, k, v):
        for e in reversed(env):
            if k in e: e[k] = v; return
        s.g[k] = v

    def call(s, f, args):
        if isinstance(f, Sym):
            f = s.g.get(f)
            if f is None: raise LispError('no function definition')
        if callable(f): return f(*args)
        if isinstance(f, Fn):
            fr = {p: (args[i] if i < len(args) else None) for i, p in enumerate(f.params)}
            for l in f.locs: fr[l] = None
            s.dyn.append(fr); r = None
            try:
                for b in f.body: r = s.ev(b, s.dyn)
            finally:
                s.dyn.pop()
            return r
        if isinstance(f, list) and f and f[0] == 'lambda':
            return s.call(s.mklambda(f), args)
        raise LispError(f'not a function: {f!r}')

    def mklambda(s, x):
        params, locs = s.parse_params(x[1])
        return Fn('lambda', params, locs, x[2:])

    @staticmethod
    def parse_params(pl):
        pl = lst(pl); params = []; locs = []; cur = params
        for p in pl:
            if p == '/': cur = locs; continue
            cur.append(p)
        return params, locs

    def ev(s, x, env):
        if isinstance(x, Sym): return s.lookup(env, x)
        if not isinstance(x, list): return x
        if not x: return None
        h = x[0]
        if h == 'quote': return x[1]
        if h == 'setq':
            r = None
            for i in range(1, len(x), 2):
                r = s.ev(x[i + 1], env); s.setv(env, x[i], r)
            return r
        if h == 'defun':
            params, locs = s.parse_params(x[2]); f = Fn(x[1], params, locs, x[3:]); s.g[x[1]] = f; return x[1]
        if h == 'lambda': return s.mklambda(x)
        if h == 'function': return s.ev(x[1], env)
        if h == 'if':
            if truthy(s.ev(x[1], env)): return s.ev(x[2], env)
            return s.ev(x[3], env) if len(x) > 3 else None
        if h == 'cond':
            for cl in x[1:]:
                v = s.ev(cl[0], env)
                if truthy(v):
                    for b in cl[1:]: v = s.ev(b, env)
                    return v
            return None
        if h == 'progn':
            r = None
            for b in x[1:]: r = s.ev(b, env)
            return r
        if h == 'and':
            for b in x[1:]:
                if not truthy(s.ev(b, env)): return None
            return True
        if h == 'or':
            for b in x[1:]:
                if truthy(s.ev(b, env)): return True
            return None
        if h == 'while':
            r = None; guard = 0
            while truthy(s.ev(x[1], env)):
                for b in x[2:]: r = s.ev(b, env)
                guard += 1
                if guard > 200000: raise LispError('infinite while')
            return r
        if h == 'repeat':
            r = None
            for _ in range(int(s.ev(x[1], env))):
                for b in x[2:]: r = s.ev(b, env)
            return r
        if h == 'foreach':
            r = None; fr = {x[1]: None}; items = lst(s.ev(x[2], env))
            env.append(fr)
            try:
                for it in items:
                    fr[x[1]] = it
                    for b in x[3:]: r = s.ev(b, env)
            finally:
                env.pop()
            return r
        f = s.ev(h, env) if isinstance(h, Sym) else (s.mklambda(h) if isinstance(h, list) and h and h[0] == 'lambda' else None)
        if f is None: raise LispError(f'no function definition: {h}')
        args = [s.ev(a, env) for a in x[1:]]
        return s.call(f, args)

    def run(s, src):
        for form in read_all(src): s.ev(form, s.dyn)

def install_builtins(I):
    g = I.g
    def num(*a): return a
    def arith(op):
        def f(*a):
            if not a: return 0
            r = a[0]
            for b in a[1:]: r = op(r, b)
            return r
        return f
    def div(*a):
        r = a[0]
        if len(a) == 1: return r
        for b in a[1:]:
            if b == 0: raise LispError('divide by zero')
            r = r // b if isinstance(r, int) and isinstance(b, int) and not isinstance(r, bool) else r / b
            if isinstance(r, int) and isinstance(b, int): pass
        return r
    def idiv(a, b):
        if isinstance(a, int) and isinstance(b, int):
            q = abs(a) // abs(b); return q if (a >= 0) == (b >= 0) else -q
        if b == 0: raise LispError('divide by zero')
        return a / b
    def divf(*a):
        r = a[0]
        if len(a) == 1: return r
        for b in a[1:]: r = idiv(r, b)
        return r
    def minus(*a):
        if len(a) == 1: return -a[0]
        r = a[0]
        for b in a[1:]: r = r - b
        return r
    g.update({
        '+': arith(lambda p, q: p + q), '*': arith(lambda p, q: p * q), '-': minus, '/': divf,
        '1+': lambda a: a + 1, '1-': lambda a: a - 1,
        '=': lambda *a: True if all(a[0] == b for b in a[1:]) else None,
        '/=': lambda a, b: True if a != b else None,
        '<': lambda *a: True if all(a[i] < a[i + 1] for i in range(len(a) - 1)) else None,
        '>': lambda *a: True if all(a[i] > a[i + 1] for i in range(len(a) - 1)) else None,
        '<=': lambda *a: True if all(a[i] <= a[i + 1] for i in range(len(a) - 1)) else None,
        '>=': lambda *a: True if all(a[i] >= a[i + 1] for i in range(len(a) - 1)) else None,
        'abs': abs, 'sin': math.sin, 'cos': math.cos, 'sqrt': lambda a: math.sqrt(a) if a >= 0 else (_ for _ in ()).throw(LispError('sqrt of negative')),
        'atan': lambda a, b=None: math.atan(a) if b is None else math.atan2(a, b),
        'exp': math.exp, 'log': math.log, 'expt': lambda a, b: a ** b,
        'max': lambda *a: max(a) if not all(isinstance(v, int) for v in a) else max(a),
        'min': lambda *a: min(a),
        'float': float, 'fix': lambda a: int(a), 'rem': lambda a, b: math.fmod(a, b) if isinstance(a, float) or isinstance(b, float) else int(math.fmod(a, b)),
        'itoa': lambda a: str(a), 'atoi': lambda a: int(re.match(r'\s*[+-]?\d*', a).group() or 0) if re.match(r'\s*[+-]?\d', a) else 0,
        'atof': lambda a: float(re.match(r'\s*[+-]?(\d+\.?\d*|\.\d+)?([eE][+-]?\d+)?', a).group() or 0) if re.match(r'\s*[+-]?(\d|\.\d)', a) else 0.0,
        'rtos': lambda v, m=2, p=4: f"{v:.{p}f}",
        'strcat': lambda *a: ''.join(a), 'strlen': lambda *a: sum(len(x) for x in a),
        'substr': lambda st, st1, ln=None: st[st1 - 1:] if ln is None else st[st1 - 1:st1 - 1 + ln],
        'strcase': lambda st, lo=None: st.lower() if truthy(lo) else st.upper(),
        'vl-string-search': lambda pat, st, start=0: (lambda r: None if r < 0 else r)(st.find(pat, start)),
        'wcmatch': lambda st, pat: True if any(re.fullmatch(re.escape(p).replace('\\*', '.*').replace('\\?', '.'), st) for p in pat.split(',')) else None,
        'list': lambda *a: list(a) if a else None,
        'car': lambda a: None if not truthy(a) else (a.a if isinstance(a, Pair) else a[0]),
        'cdr': lambda a: None if not truthy(a) else (a.b if isinstance(a, Pair) else (a[1:] or None)),
        'cadr': lambda a: a[1] if a and len(a) > 1 else None,
        'caddr': lambda a: a[2] if a and len(a) > 2 else None,
        'cddr': lambda a: (a[2:] or None) if a else None,
        'caar': lambda a: a[0][0], 'cdar': lambda a: a[0].b if isinstance(a[0], Pair) else (a[0][1:] or None),
        'last': lambda a: a[-1], 'length': lambda a: len(lst(a)),
        'nth': lambda i, a: a[i] if a and 0 <= i < len(a) else None,
        'reverse': lambda a: list(reversed(lst(a))) or None,
        'append': lambda *a: [y for x in a for y in lst(x)] or None,
        'cons': lambda a, b: ([a] + b) if isinstance(b, list) else ([a] if b is None else Pair(a, b)),
        'assoc': lambda k, a: next((p for p in lst(a) if (p.a if isinstance(p, Pair) else p[0]) == k), None),
        'member': lambda x, a: (lambda l: next((l[i:] for i in range(len(l)) if l[i] == x), None))(lst(a)),
        'not': lambda a: None if truthy(a) else True, 'null': lambda a: None if truthy(a) else True,
        'numberp': lambda a: True if isinstance(a, (int, float)) and not isinstance(a, bool) else None,
        'listp': lambda a: True if a is None or isinstance(a, list) else None,
        'zerop': lambda a: True if a == 0 else None, 'minusp': lambda a: True if a < 0 else None,
        'equal': lambda a, b, fz=None: True if (abs(a - b) <= (fz or 0) if isinstance(a, (int, float)) and isinstance(b, (int, float)) else a == b) else None,
        'eq': lambda a, b: True if a == b else None,
        'polar': lambda p, a, d: [p[0] + d * math.cos(a), p[1] + d * math.sin(a)] + ([p[2]] if len(p) > 2 else []),
        'angle': lambda p, q: math.atan2(q[1] - p[1], q[0] - p[0]) % (2 * math.pi),
        'distance': lambda p, q: math.hypot(q[0] - p[0], q[1] - p[1]),
        'princ': lambda *a: (a[0] if a else None), 'prompt': lambda *a: None, 'print': lambda *a: None,
        'vl-load-com': lambda: None, 'getvar': lambda k: I.sysvars.get(k.lower()), 'setvar': lambda k, v: v,
        'tblsearch': lambda t, n: None, 'findfile': lambda f: None,
        'vla-regen': lambda *a: None, 'vla-get-activedocument': lambda *a: None, 'vlax-get-acad-object': lambda: None,
        'vl-catch-all-apply': lambda f, a: I.call(f, lst(a)),
        'vl-some': lambda f, *ls: next((True for t in zip(*[lst(l) for l in ls]) if truthy(I.call(f, list(t)))), None),
        'vl-every': lambda f, *ls: True if all(truthy(I.call(f, list(t))) for t in zip(*[lst(l) for l in ls])) else None,
        'apply': lambda f, a: I.call(f, lst(a)),
        'type': lambda a: Sym('real' if isinstance(a, float) else 'int' if isinstance(a, int) else 'str' if isinstance(a, str) else 'list'),
        'trans': lambda p, a, b: p,
        'read': lambda st: read_all(st)[0],
    })
    def mapcar(f, *ls):
        ls = [lst(l) for l in ls]
        return [I.call(f, list(t)) for t in zip(*ls)] or None
    g['mapcar'] = mapcar
    def entmake(d):
        d = lst(d)
        ent = {}
        verts = []; bulges = []
        for p in d:
            if isinstance(p, Pair): k, v = p.a, p.b
            else: k, v = p[0], p[1:]
            if k == 10 and isinstance(ent.get(0), str) and ent[0] == 'LWPOLYLINE': verts.append(v); bulges.append(0.0)
            elif k == 42 and ent.get(0) == 'LWPOLYLINE' and verts: bulges[-1] = v
            else: ent[k] = v
        if verts: ent['verts'] = verts; ent['bulges'] = bulges
        typ = ent.get(0)
        # entities made inside an open block definition belong to that block only (SPPreview's temporary *U
        # blocks are drawn again and again during one dialog run; keeping them in I.ents too made a run's memory
        # grow with every redraw - 2026-11-14, a fault-injection run was stopped for low memory)
        if I.open_block is None or typ in ('BLOCK', 'ENDBLK'): I.ents.append(ent)
        if typ == 'BLOCK':
            if I.open_block is not None: raise LispError('entmake BLOCK while another block definition is open')
            name = ent.get(2, '')
            if name.upper().startswith('*U') and (ent.get(70, 0) & 1):
                I.anon_n += 1; name = f'*U{I.anon_n}'
            I.open_block = [name, []]
            return d
        if typ == 'ENDBLK':
            if I.open_block is None: return None
            name, ents = I.open_block; I.open_block = None
            I.blockdefs[name] = ents; I.blocks.add(name)
            return name            # AutoLISP: entmake ENDBLK returns the block name
        if I.open_block is not None: I.open_block[1].append(ent)
        return d
    g['entmake'] = entmake

    # ---- block table read-back (SPPreview.lsp reads its temporary *U block) ----
    def tblobjname(tbl, name):
        return ('blkhdr', name) if tbl.upper() == 'BLOCK' and name in I.blockdefs else None
    def entnext(e=None):
        if not isinstance(e, tuple): return None
        name = e[1]; ents = I.blockdefs.get(name, [])
        i = 0 if e[0] == 'blkhdr' else e[2] + 1
        return ('blkent', name, i) if i < len(ents) else None
    def entget(e):
        ent = I.blockdefs[e[1]][e[2]]
        out = [Pair(0, ent[0])]
        for k, v in ent.items():
            if k in (0, 'verts', 'bulges'): continue
            out.append([k] + list(v) if isinstance(v, list) else Pair(k, v))
        for v, b in zip(ent.get('verts', []), ent.get('bulges', [])):
            out.append([10] + list(v)); out.append(Pair(42, b))
        return out
    def vla_delete(obj):
        if isinstance(obj, tuple) and obj[0] == 'blkobj':
            if obj[1] not in I.blockdefs: raise LispError(f'no block {obj[1]}')
            del I.blockdefs[obj[1]]; I.blocks.discard(obj[1])
        return None

    class CatchErr:
        def __init__(s, msg): s.msg = msg
        def __repr__(s): return f'#<error {s.msg}>'
    def catch_apply(f, a=None):
        try:
            return I.call(f, lst(a))
        except Exception as ex:            # AutoLISP returns an error object instead of stopping
            return CatchErr(f'{type(ex).__name__}: {ex}')
    def load(path, *a):
        I.run(open(path, encoding='utf-8').read()); return None
    g.update({
        'tblobjname': tblobjname, 'entnext': entnext, 'entget': entget,
        'vla-get-blocks': lambda doc: ('blocks',), 'vla-item': lambda coll, name: ('blkobj', name), 'vla-delete': vla_delete,
        'vl-catch-all-apply': catch_apply,
        'vl-catch-all-error-p': lambda x: True if isinstance(x, CatchErr) else None,
        'vl-catch-all-error-message': lambda x: x.msg,
        'logand': lambda *a: __import__('functools').reduce(lambda p, q: p & q, a) if a else -1,
        'logior': lambda *a: __import__('functools').reduce(lambda p, q: p | q, a) if a else 0,
        'findfile': lambda f: I.files.get(f), 'load': load,
    })
    return I

def new():
    return install_builtins(Interp())

def bbox(ents, include_colors=None):
    xs = []; ys = []
    for e in ents:
        t = e.get(0)
        if include_colors is not None and e.get(62) not in include_colors: continue
        if t == 'LINE': xs += [e[10][0], e[11][0]]; ys += [e[10][1], e[11][1]]
        elif t == 'LWPOLYLINE':
            for v in e['verts']: xs.append(v[0]); ys.append(v[1])
        elif t in ('CIRCLE', 'ARC'):
            c = e[10]; r = e[40]
            if t == 'CIRCLE':
                xs += [c[0] - r, c[0] + r]; ys += [c[1] - r, c[1] + r]
            else:
                a1, a2 = e[50] % (2 * math.pi), e[51] % (2 * math.pi)
                if a2 <= a1: a2 += 2 * math.pi
                pts = [a1, a2] + [k * math.pi / 2 for k in range(0, 9) if a1 < k * math.pi / 2 < a2]
                for a in pts: xs.append(c[0] + r * math.cos(a)); ys.append(c[1] + r * math.sin(a))
        elif t == 'ELLIPSE':
            # point(p) = c + cos(p)*major + sin(p)*minor, minor = ratio * major rotated +90 deg
            c = e[10]; mj = e[11]; k = e[40]
            p1 = e.get(41, 0.0); p2 = e.get(42, 2 * math.pi)
            if p2 <= p1: p2 += 2 * math.pi
            mn = (-mj[1] * k, mj[0] * k)
            cands = [p1, p2]
            for px in (math.atan2(mn[0], mj[0]), math.atan2(mn[1], mj[1])):
                cands += [px + n * math.pi for n in range(-4, 6) if p1 <= px + n * math.pi <= p2]
            for p in cands:
                xs.append(c[0] + mj[0] * math.cos(p) + mn[0] * math.sin(p))
                ys.append(c[1] + mj[1] * math.cos(p) + mn[1] * math.sin(p))
    if not xs: return None
    return (min(xs), min(ys), max(xs), max(ys))
