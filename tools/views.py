import sys, math, minilisp as M
D = sys.argv[1]
TOL = 0.05
issues = []
stats = {}

def load(f):
    I = M.new(); I.run(open(f'{D}/{f}.lsp', encoding='utf-8').read()); return I

def draw(I, fn, *args):
    I.ents = []
    try:
        I.call(I.g[fn.lower()], list(args))
    except Exception as e:
        return None, f'{type(e).__name__}: {e}'
    return list(I.ents), None

def bb(ents, outline_only=True):
    # outline: exclude centre lines (color 1) and hatch (8)
    es = [e for e in ents if not (outline_only and e.get(62) in (1, 8))]
    return M.bbox(es)

def h(b): return b[3] - b[1]
def w(b): return b[2] - b[0]

def chk(mod, item, cond, msg):
    stats.setdefault(mod, [0, 0]); stats[mod][0] += 1
    if not cond:
        stats[mod][1] += 1; issues.append((mod, item, msg))

def S(*a): return [x for x in a]

# ---------------- SPBolt ----------------
I = load('SPBolt')
tabs = {'HB': '*blt-hexbolt*', 'HN': '*blt-hexnut*', 'WB': '*blt-wrench*', 'FW': '*blt-fwasher*', 'SW': '*blt-swasher*'}
for st, tv in tabs.items():
    for row in I.g[tv]:
        name, dims = row[0], row[1:]
        L = 40.0
        views = {}
        for vt in ('F', 'S2', 'T2'):
            if st in ('WB', 'FW', 'SW') and vt == 'S2': continue
            ents, err = draw(I, 'BLT:DrawByType', st, vt, dims, L, None)
            chk('SPBolt', f'{st} {name} {vt}', err is None, f'작도 오류 {err}')
            if ents: views[vt] = bb(ents)
        if 'F' in views and 'T2' in views:
            chk('SPBolt', f'{st} {name}', abs(h(views['F']) - h(views['T2'])) < TOL,
                f'정면 높이 {h(views["F"]):.2f} ≠ 끝면도 높이 {h(views["T2"]):.2f}')
        if 'S2' in views and 'T2' in views:
            chk('SPBolt', f'{st} {name}', abs(h(views['S2']) - w(views['T2'])) < TOL,
                f'측면 높이 {h(views["S2"]):.2f} ≠ 끝면도 폭 {w(views["T2"]):.2f}')

# ---------------- SPProfile ----------------
I = load('SPProfile')
for st, tv in {'HB': '*stl-hbeam*', 'IB': '*stl-ibeam*', 'CH': '*stl-channel*', 'AN': '*stl-angle*', 'SQ': '*stl-sqtube*'}.items():
    for dims in I.g[tv]:
        L = 500.0
        v = {}
        for vt in ('F', 'S2', 'T2'):
            ents, err = draw(I, 'STL:DrawByType', st, vt, dims, L)
            chk('SPProfile', f'{st} {dims} {vt}', err is None, f'작도 오류 {err}')
            if ents: v[vt] = bb(ents)
        nm = f'{st} {"x".join(str(x) for x in dims)}'
        chk('SPProfile', nm, abs(h(v['F']) - h(v['S2'])) < TOL, f'정면 높이 {h(v["F"]):.1f} ≠ 단면 높이 {h(v["S2"]):.1f}')
        chk('SPProfile', nm, abs(h(v['T2']) - w(v['S2'])) < TOL, f'평면 폭 {h(v["T2"]):.1f} ≠ 단면 폭 {w(v["S2"]):.1f}')

# ---------------- SPPipe ----------------
I = load('SPPipe')
def pipe_rows(tv): return I.g[tv]
for pt, tv in [('EL90L', '*pipe-elbow-90lr*'), ('EL90S', '*pipe-elbow-90sr*'), ('EL45L', '*pipe-elbow-45lr*'), ('EL45S', '*pipe-elbow-45sr*')]:
    for row in pipe_rows(tv):
        name, dims = row[0], row[1:]
        f, e1 = draw(I, 'PIPE:DrawByType', pt, 'F', dims, 0.0)
        s, e2 = draw(I, 'PIPE:DrawByType', pt, 'S2', dims, 0.0)
        t, e3 = draw(I, 'PIPE:DrawByType', pt, 'T2', dims, 0.0)
        chk('SPPipe', f'{pt} {name}', not (e1 or e2 or e3), f'작도 오류 {e1 or e2 or e3}')
        bf, bs, bt = M.bbox(f), M.bbox(s), M.bbox(t)
        # side (plan) outline: compute y-extent from polyline incl. bulge arc
        ang = math.pi / 4 if '45' in pt else math.pi / 2
        OD = dims[0]; C = dims[2]; Rc = C / math.tan(ang / 2)
        plan_top = (Rc + OD / 2) * math.sin(ang) if ang < math.pi / 2 else Rc + OD / 2
        front_top = bf[3]
        chk('SPPipe', f'{pt} {name}', abs(front_top - plan_top) < TOL, f'정면 최고점 {front_top:.2f} ≠ 측면(굽은 형상) 최고점 {plan_top:.2f}')
        chk('SPPipe', f'{pt} {name}', abs(w(bf) - OD) < TOL and abs(w(bt) - OD) < TOL, f'정면 폭 {w(bf):.2f}/단면 폭 {w(bt):.2f} ≠ OD {OD}')
for row in pipe_rows('*pipe-tee-equal*'):
    name, dims = row[0], row[1:]
    f, _ = draw(I, 'PIPE:DrawByType', 'TE', 'F', dims, 0.0)
    s, _ = draw(I, 'PIPE:DrawByType', 'TE', 'S2', dims, 0.0)
    bf, bs = bb(f), bb(s)
    chk('SPPipe', f'TE {name}', abs(w(bf) - w(bs)) < TOL, f'정면 길이 {w(bf):.1f} ≠ 측면 길이 {w(bs):.1f}')
    chk('SPPipe', f'TE {name}', abs(bs[3] - dims[2]) < TOL, f'분기 높이 {bs[3]:.1f} ≠ C {dims[2]}')
# KS B 1541 / JIS B 2311 reference values (user decision 2026-11-14: pipe fittings follow KS/JIS, not ASME B16.9)
#   90L/90S: user's KS/JIS catalogue (README v2.5); TEE/CAP: JIS inch values (15A-25A matched to a JIS maker table)
SZ = ['15A', '20A', '25A', '32A', '40A', '50A', '65A', '80A', '90A', '100A', '125A', '150A', '200A', '250A', '300A']
JIS = {
    '*pipe-elbow-90lr*': dict(zip(SZ, [38.1, 38.1, 38.1, 47.6, 57.2, 76.2, 95.3, 114.3, 133.4, 152.4, 190.5, 228.6, 304.8, 381.0, 457.2])),
    '*pipe-elbow-90sr*': dict(zip(SZ[2:], [25.4, 31.8, 38.1, 50.8, 63.5, 76.2, 88.9, 101.6, 127.0, 152.4, 203.2, 254.0, 304.8])),
    '*pipe-tee-equal*': dict(zip(SZ, [25.4, 28.6, 38.1, 47.6, 57.2, 63.5, 76.2, 85.7, 95.3, 104.8, 123.8, 142.9, 177.8, 215.9, 254.0])),
    '*pipe-cap*': dict(zip(SZ, [25.4, 25.4, 38.1, 38.1, 38.1, 38.1, 38.1, 50.8, 63.5, 63.5, 76.2, 88.9, 101.6, 127.0, 152.4])),
}
for tv, ref in JIS.items():
    got = {r[0]: r[3] for r in pipe_rows(tv)}
    chk('SPPipe', f'{tv} 표', set(got) == set(ref), f'규격 목록 {sorted(got)} ≠ KS/JIS {sorted(ref)}')
    for nm, v in ref.items():
        chk('SPPipe', f'{tv} {nm}', nm in got and abs(got[nm] - v) < 1e-9, f'{got.get(nm)} ≠ KS/JIS {v}')
# 45 deg long elbow: JIS H = F(long) x tan(22.5 deg) rounded to 0.1 mm (ASME B16.9 B differs at 3 in and below)
f90 = {r[0]: r[3] for r in pipe_rows('*pipe-elbow-90lr*')}
for row in pipe_rows('*pipe-elbow-45lr*'):
    want = math.floor(f90[row[0]] * math.tan(math.pi / 8) * 10 + 0.5) / 10
    chk('SPPipe', f'EL45L {row[0]} H', abs(row[3] - want) < 1e-9, f'H {row[3]} ≠ F x tan22.5 = {want}')
# EL180: front width vs side, outline tangents top and bottom, bore hidden lines top and bottom
for pt, tv in [('EL180L', '*pipe-elbow-90lr*'), ('EL180S', '*pipe-elbow-90sr*')]:
    for row in pipe_rows(tv):
        name, dims = row[0], row[1:]
        f, _ = draw(I, 'PIPE:DrawByType', pt, 'F', dims, 0.0)
        s, _ = draw(I, 'PIPE:DrawByType', pt, 'S2', dims, 0.0)
        bf, bs = bb(f), bb(s)
        ro = dims[0] / 2; ri = ro - dims[1]; cx = 2 * dims[2]
        chk('SPPipe', f'{pt} {name}', abs(w(bf) - w(bs)) < TOL, f'정면 폭 {w(bf):.1f} ≠ 측면 폭 {w(bs):.1f}')
        lines = [e for e in f if e.get(0) == 'LINE' and e.get(62) is None and abs(e[10][1] - e[11][1]) < 1e-9]
        for y in (ro, -ro):
            ok = any(abs(e[10][1] - y) < 1e-6 and abs(abs(e[11][0] - e[10][0]) - cx) < 1e-6 for e in lines)
            chk('SPPipe', f'{pt} {name}', ok, f'정면도 벤드 외곽선 y={y:+.2f} (원 중심 사이 {cx}) 없음')
        hid = [e for e in f if e.get(0) == 'LINE' and e.get(62) == 2]
        for y in (ri, -ri):
            ok = any(abs(e[10][1] - y) < 1e-6 and abs(e[11][1] - y) < 1e-6 for e in hid)
            chk('SPPipe', f'{pt} {name}', ok, f'정면도 내경 은선 y={y:+.2f} 없음')
for row in pipe_rows('*pipe-cap*'):
    name, dims = row[0], row[1:]
    s, _ = draw(I, 'PIPE:DrawByType', 'CAP', 'S2', dims, 0.0)
    t, _ = draw(I, 'PIPE:DrawByType', 'CAP', 'T2', dims, 0.0)
    OD, th, E = dims; ro = OD / 2; dd = min(OD / 4, E)
    chk('SPPipe', f'CAP {name}', abs(h(bb(s)) - h(bb(t))) < TOL, f'측면 높이 ≠ 단면 지름')
    chk('SPPipe', f'CAP {name}', abs(w(bb(s)) - E) < TOL, f'측면 길이 {w(bb(s)):.1f} ≠ E {E}')
    face = [e for e in s if e.get(0) == 'LINE' and e.get(62) is None and abs(e[10][0]) < 1e-9 and abs(e[11][0]) < 1e-9
            and abs(abs(e[10][1] - e[11][1]) - OD) < 1e-6]
    chk('SPPipe', f'CAP {name}', len(face) == 1, f'용접단면 선 {len(face)}개')
    dome = [e for e in s if e.get(0) == 'ELLIPSE' and e.get(62) is None]
    chk('SPPipe', f'CAP {name}', len(dome) == 1 and abs(dome[0][10][0] - (E - dd)) < 1e-6 and abs(dome[0][40] - dd / ro) < 1e-9,
        f'바깥 돔(2:1 반타원) 위치/비율 이상 {[(d[10], d[40]) for d in dome]}')
    inner = [e for e in s if e.get(0) == 'ELLIPSE' and e.get(62) == 2]
    chk('SPPipe', f'CAP {name}', len(inner) >= 2, f'돔 안쪽 은선 조각 {len(inner)}개')
# direct-input cap: automatic E = E of the nearest table size (ASME pipe ODs map to the same nominal size)
for od, want in [(21.3, 25.4), (26.7, 25.4), (33.4, 38.1), (60.3, 38.1), (73.0, 38.1), (88.9, 50.8), (114.3, 63.5),
                 (141.3, 76.2), (168.3, 88.9), (219.1, 101.6), (273.1, 127.0), (323.8, 152.4), (406.4, 152.4 * 406.4 / 318.5)]:
    fn = I.g.get('pipe:approxcape')
    got = I.call(fn, [od]) if fn else 0.5 * od + 5   # v2.9 and earlier: E = 0.5*OD+5
    chk('SPPipe', f'CAP auto E OD {od}', abs(got - want) < 1e-6, f'{got:.2f} ≠ {want:.2f}')

# Reducer (concentric/eccentric) and reducing tee - KS B 1541 / JIS B 2311 sizes and lengths, as tabulated in the
# Awaji catalogue pages "レジューサの形状・寸法" / "径違いTの形状・寸法" (MISUMI book AWM1_04 / AWM1_03 p2).
# Every value is the ASME B16.9 inch dimension converted to 0.1 mm. v3.0 and earlier: H = 0.75*(OD1+OD2),
# M = max(0.9*C, OD/2+1), any smaller size allowed.
RED_H = {'20A': 38.1, '25A': 50.8, '32A': 50.8, '40A': 63.5, '50A': 76.2, '65A': 88.9, '80A': 88.9, '90A': 101.6,
         '100A': 101.6, '125A': 127.0, '150A': 139.7, '200A': 152.4, '250A': 177.8, '300A': 203.2}
RED_SMALL = {'20A': ['15A'], '25A': ['20A', '15A'], '32A': ['25A', '20A', '15A'], '40A': ['32A', '25A', '20A', '15A'],
             '50A': ['40A', '32A', '25A', '20A'], '65A': ['50A', '40A', '32A', '25A'], '80A': ['65A', '50A', '40A', '32A'],
             '90A': ['80A', '65A', '50A', '40A', '32A'], '100A': ['90A', '80A', '65A', '50A', '40A'],
             '125A': ['100A', '90A', '80A', '65A', '50A'], '150A': ['125A', '100A', '90A', '80A', '65A'],
             '200A': ['150A', '125A', '100A', '90A'], '250A': ['200A', '150A', '125A', '100A'], '300A': ['250A', '200A', '150A', '125A']}
RT_M = {'20A': {'15A': 28.6}, '25A': {'20A': 38.1, '15A': 38.1}, '32A': {'25A': 47.6, '20A': 47.6, '15A': 47.6},
        '40A': {'32A': 57.2, '25A': 57.2, '20A': 57.2, '15A': 57.2}, '50A': {'40A': 60.3, '32A': 57.2, '25A': 50.8, '20A': 44.5},
        '65A': {'50A': 69.9, '40A': 66.7, '32A': 63.5, '25A': 57.2}, '80A': {'65A': 82.6, '50A': 76.2, '40A': 73.0, '32A': 69.9},
        '90A': {'80A': 92.1, '65A': 88.9, '50A': 82.6, '40A': 79.4},
        '100A': {'90A': 101.6, '80A': 98.4, '65A': 95.3, '50A': 88.9, '40A': 85.7},
        '125A': {'100A': 117.5, '90A': 114.3, '80A': 111.1, '65A': 108.0, '50A': 104.8},
        '150A': {'125A': 136.5, '100A': 130.2, '90A': 127.0, '80A': 123.8, '65A': 120.7},
        '200A': {'150A': 168.3, '125A': 161.9, '100A': 155.6, '90A': 152.4},
        '250A': {'200A': 203.2, '150A': 193.7, '125A': 190.5, '100A': 184.2},
        '300A': {'250A': 241.3, '200A': 228.6, '150A': 219.1, '125A': 215.9}}
# the reference itself: each length is an inch value (1/8 in steps) rounded half-up to 0.1 mm
for v in list(RED_H.values()) + [m for d in RT_M.values() for m in d.values()]:
    k = round(v / 25.4 * 8)
    chk('SPPipe', f'ref {v}', abs(math.floor(k * 25.4 / 8 * 10 + 0.5 + 1e-9) / 10 - v) < 1e-9, f'{v} is not k/8 in')
pdata = {r[0]: r for r in pipe_rows('*pipe-data*')}
teq = {r[0]: r for r in pipe_rows('*pipe-tee-equal*')}
red_tbl = I.g.get('*pipe-reducer*'); rt_tbl = I.g.get('*pipe-tee-reducing*')
chk('SPPipe', '*pipe-reducer* 표', red_tbl is not None, '레듀서 KS/JIS 표 없음 (H 근사식)')
chk('SPPipe', '*pipe-tee-reducing* 표', rt_tbl is not None, '축소티 KS/JIS 표 없음 (M 근사식)')
if red_tbl is not None:
    got = {r[0]: (r[1], list(r[2:])) for r in red_tbl}
    chk('SPPipe', '*pipe-reducer* 표', list(got) == list(RED_H), f'대구경 목록 {list(got)}')
    for nm in RED_H:
        g = got.get(nm, (None, None))
        chk('SPPipe', f'RED {nm}', g[0] is not None and abs(g[0] - RED_H[nm]) < 1e-9 and g[1] == RED_SMALL[nm],
            f'H {g[0]} 소구경 {g[1]} ≠ KS/JIS H {RED_H[nm]} {RED_SMALL[nm]}')
if rt_tbl is not None:
    got = {r[0]: [(b[0], b[1]) for b in r[1:]] for r in rt_tbl}
    chk('SPPipe', '*pipe-tee-reducing* 표', list(got) == list(RT_M), f'본관 목록 {list(got)}')
    for nm, br in RT_M.items():
        chk('SPPipe', f'RT {nm}', got.get(nm) is not None and [b for b, _ in got[nm]] == list(br)
            and all(abs(m - br[b]) < 1e-9 for b, m in got[nm]), f'{got.get(nm)} ≠ KS/JIS {br}')
# dialog lists: step 1 = sizes in the table (with H / C shown), step 2 = that size's KS/JIS partners in table order
fl = I.g.get('pipe:reducerlargerows')
if fl:
    rows = I.call(fl, [])
    chk('SPPipe', 'RED 목록 1단계', [r[0] for r in rows] == list(RED_H) and all(abs(r[3] - RED_H[r[0]]) < 1e-9 and r[1:3] == pdata[r[0]][1:3] for r in rows),
        f'{rows}')
    for nm in RED_H:
        rows = I.call(I.g['pipe:reducersmallrows'], [nm])
        chk('SPPipe', f'RED 목록 2단계 {nm}', [r[0] for r in rows] == RED_SMALL[nm] and all(r == pdata[r[0]] for r in rows), f'{rows}')
    rows = I.call(I.g['pipe:teerunrows'], [])
    chk('SPPipe', 'RT 목록 1단계', [r[0] for r in rows] == list(RT_M) and all(r == teq[r[0]] for r in rows), f'{rows}')
    for nm, br in RT_M.items():
        rows = I.call(I.g['pipe:teebranchrows'], [nm])
        chk('SPPipe', f'RT 목록 2단계 {nm}', [r[0] for r in rows] == list(br) and all(abs(r[3] - br[r[0]]) < 1e-9 and r[1:3] == teq[r[0]][1:3] for r in rows),
            f'{rows}')
else:
    chk('SPPipe', 'RED/RT 목록', False, '목록 함수 없음 (v3.0: 레듀서는 모든 작은 호칭, 축소티도 모든 작은 호칭)')
# drawings: every KS/JIS combination, both reducer types, cross-checked between views
for big, smalls in RED_SMALL.items():
    for sm in smalls:
        o1, t1 = pdata[big][1:3]; o2, t2 = pdata[sm][1:3]; H = RED_H[big]
        dims = [o1, t1, o2, t2, H]
        for pt in ('RED', 'ERED'):
            nm = f'{pt} {big}x{sm}'
            f, e1 = draw(I, 'PIPE:DrawByType', pt, 'F', dims, 0.0)
            s, e2 = draw(I, 'PIPE:DrawByType', pt, 'S2', dims, 0.0)
            t, e3 = draw(I, 'PIPE:DrawByType', pt, 'T2', dims, 0.0)
            if e1 or e2 or e3: chk('SPPipe', nm, False, f'작도 오류 {e1 or e2 or e3}'); continue
            pl = [e for e in s if e.get(0) == 'LWPOLYLINE']
            chk('SPPipe', nm, len(pl) == 1, f'측면 외형 폴리선 {len(pl)}개')
            if not pl: continue
            v = pl[0]['verts']
            left = sorted(p[1] for p in v if abs(p[0]) < 1e-9); right = sorted(p[1] for p in v if abs(p[0] - H) < 1e-9)
            chk('SPPipe', nm, abs(w(bb(s)) - H) < 1e-9, f'측면 길이 {w(bb(s)):.2f} ≠ H {H}')
            chk('SPPipe', nm, len(left) == 2 and abs(left[1] - left[0] - w(bb(f))) < 1e-6 and abs(w(bb(f)) - o1) < 1e-6,
                f'대구경 끝 높이 {left} / 정면도 지름 {w(bb(f)):.2f} ≠ OD1 {o1}')
            chk('SPPipe', nm, len(right) == 2 and abs(right[1] - right[0] - w(bb(t))) < 1e-6 and abs(w(bb(t)) - o2) < 1e-6,
                f'소구경 끝 높이 {right} / 단면도 지름 {w(bb(t)):.2f} ≠ OD2 {o2}')
            if pt == 'ERED':
                chk('SPPipe', nm, len(right) == 2 and abs(right[0] - left[0]) < 1e-9, f'편심 바닥선이 평행하지 않음 {left} {right}')
            hid = [e for e in s if e.get(0) == 'LINE' and e.get(62) == 2]
            chk('SPPipe', nm, len(hid) >= 2, f'내경 은선 {len(hid)}조각')
for run, br in RT_M.items():
    for b, M_ in br.items():
        o, t_, C = teq[run][1:4]; ob = teq[b][1]
        dims = [o, t_, C, ob, M_]; nm = f'RT {run}x{b}'
        f, e1 = draw(I, 'PIPE:DrawByType', 'RT', 'F', dims, 0.0)
        s, e2 = draw(I, 'PIPE:DrawByType', 'RT', 'S2', dims, 0.0)
        if e1 or e2: chk('SPPipe', nm, False, f'작도 오류 {e1 or e2}'); continue
        bf, bs = bb(f), bb(s)
        chk('SPPipe', nm, abs(w(bf) - 2 * C) < 1e-6 and abs(w(bs) - 2 * C) < 1e-6, f'정면 {w(bf):.1f} / 측면 {w(bs):.1f} ≠ 2C {2 * C}')
        chk('SPPipe', nm, abs(bs[3] - M_) < 1e-9, f'분기 끝 {bs[3]:.2f} ≠ M {M_}')
        chk('SPPipe', nm, o / 2 < M_ <= C, f'M {M_} 이 본관 바깥면 {o / 2} ~ C {C} 밖')
        circ = [e for e in f if e.get(0) == 'CIRCLE']
        chk('SPPipe', nm, len(circ) == 1 and abs(2 * circ[0][40] - ob) < 1e-9, f'정면도 분기 원 {[2 * c[40] for c in circ]} ≠ 분기 OD {ob}')
# direct input: the automatic value is that of the nearest table size (ASME pipe ODs map to the same nominal size);
# beyond 300A by more than half a step the last size is scaled with OD
s406 = 406.4 / 318.5
fn = I.g.get('pipe:approxreducerhl')
for od, want in [(21.3, 38.1), (26.7, 38.1), (33.4, 50.8), (42.2, 50.8), (48.3, 63.5), (60.3, 76.2), (73.0, 88.9), (88.9, 88.9),
                 (101.6, 101.6), (114.3, 101.6), (141.3, 127.0), (168.3, 139.7), (219.1, 152.4), (273.1, 177.8), (323.8, 203.2),
                 (406.4, 203.2 * s406)] + [(pdata[k][1], v) for k, v in RED_H.items()]:
    got = I.call(fn, [od] + [od * 0.75] * (len(fn.params) - 1))   # v3.0: (OD1 OD2) -> 0.75*(OD1+OD2)
    chk('SPPipe', f'RED auto H OD {od}', abs(got - want) < 1e-6, f'{got:.2f} ≠ {want:.2f}')
fn = I.g.get('pipe:approxteec')
for od, want in [(21.3, 25.4), (26.7, 28.6), (33.4, 38.1), (42.2, 47.6), (48.3, 57.2), (60.3, 63.5), (73.0, 76.2), (88.9, 85.7),
                 (101.6, 95.3), (114.3, 104.8), (141.3, 123.8), (168.3, 142.9), (219.1, 177.8), (273.1, 215.9), (323.8, 254.0),
                 (406.4, 254.0 * s406)]:
    got = I.call(fn, [od]) if fn else 0.757 * od + 8.9   # v3.0: C = 0.757*OD+8.9
    chk('SPPipe', f'TE auto C OD {od}', abs(got - want) < 1e-6, f'{got:.2f} ≠ {want:.2f}')
fn = I.g.get('pipe:approxteecm')
cases = [((60.3, 48.3), (63.5, 60.3)), ((114.3, 60.3), (104.8, 88.9)), ((60.3, 60.3), (63.5, 63.5)), ((21.3, 15.0), (25.4, 25.4)),
         ((323.8, 141.3), (254.0, 215.9)), ((406.4, 273.1), (254.0 * s406, 228.6 * s406))]
cases += [((teq[r][1], teq[b][1]), (teq[r][3], m)) for r, br in RT_M.items() for b, m in br.items()]
for (od, ob), (wc, wm) in cases:
    if fn: gc, gm = I.call(fn, [od, ob])
    else: gc = 0.757 * od + 8.9; gm = max(0.9 * gc, od / 2 + 1)   # v3.0
    chk('SPPipe', f'RT auto OD {od}x{ob}', abs(gc - wc) < 1e-6 and abs(gm - wm) < 1e-6, f'C {gc:.2f} M {gm:.2f} ≠ C {wc:.2f} M {wm:.2f}')
if fn:   # any custom run/branch: branch end outside the run pipe and not past C
    for k in range(0, 60):
        od = 12.0 + k * 7.3
        for f_ in (0.2, 0.45, 0.7, 0.95, 1.0):
            gc, gm = I.call(fn, [od, od * f_])
            chk('SPPipe', f'RT auto sweep {od:.1f}', od / 2 < gm <= gc + 1e-9, f'OD {od:.1f}x{od * f_:.1f}: C {gc:.2f} M {gm:.2f}')

# ---------------- SPTap ----------------
I = load('SPTap')
for st, tv in {'MC': '*tap-mc*', 'MF': '*tap-mf*', 'G': '*tap-g*', 'RC': '*tap-rc*'}.items():
    for row in I.g[tv]:
        name = row[0]
        dims = [row[1], row[2], row[3]] if st in ('MC', 'MF') else [row[2], 25.4 / row[1], row[3]]
        Dmaj, pch, Ddr = dims
        gauge = row[4] if st == 'RC' else None
        eng = I.call(I.g['tap:autoengage'], [Dmaj, gauge]) if 'tap:autoengage' in I.g else 1.5 * Dmaj
        s, err = draw(I, 'TAP:DrawByType', 'S2', dims, 3 * Dmaj, True, eng, True, False)
        chk('SPTap', f'{st} {name}', err is None, f'작도 오류 {err}')
        t, _ = draw(I, 'TAP:DrawByType', 'T2', dims, 3 * Dmaj, True, eng, True, False)
        bs, bt = bb(s), bb(t)
        chk('SPTap', f'{st} {name}', abs(h(bs) - h(bt)) < TOL, f'단면 높이 {h(bs):.2f} ≠ 끝면 지름 {h(bt):.2f}')
        # drill point angle
        dEnd = eng + 3 * pch + 0.3 * Ddr
        cone = [e for e in s if e.get(0) == 'LINE' and abs(e[11][0] - dEnd) < 1e-6 and abs(e[11][1]) < 1e-6]
        if cone:
            e = cone[0]; dx = e[11][0] - e[10][0]; dy = abs(e[10][1])
            inc = 2 * math.degrees(math.atan2(dy, dx))
            chk('SPTap', f'{st} {name}', abs(inc - 118) < 8, f'드릴 끝 원뿔각 {inc:.0f}° (118~120° 이어야 함)')
        wall = [e for e in s if e.get(0) == 'LINE' and e.get(62) is None and abs(e[10][1] - Ddr / 2) < 1e-6 and abs(e[11][1] - Ddr / 2) < 1e-6]
        if wall and cone:
            chk('SPTap', f'{st} {name}', max(e[11][0] for e in wall) <= cone[0][10][0] + 1e-6,
                f'드릴 벽선이 x={max(e[11][0] for e in wall):.1f} 까지 그려져 원뿔 시작점 x={cone[0][10][0]:.1f} 를 지나침(선 겹침)')
        if st == 'RC':
            chk('SPTap', f'{st} {name}', abs(eng - row[4]) < 1.0, f'자동 나사깊이 {eng:.1f} ≠ ISO 7 기준길이 {row[4]} (표의 5번째 값이 쓰이지 않음)')
        lim = [e for e in s if e.get(0) == 'LINE' and e.get(62) is None and abs(e[10][0] - eng) < 1e-6 and abs(e[11][0] - eng) < 1e-6
               and abs(abs(e[10][1] - e[11][1]) - Dmaj) < 1e-6]
        chk('SPTap', f'{st} {name}', bool(lim), '완전나사부 끝 굵은 선(바깥지름 폭) 없음 - ISO 6410')
        hat = [e for e in s if e.get(62) == 8]
        if hat:
            ymin = min(min(abs(e[10][1]), abs(e[11][1])) for e in hat)
            chk('SPTap', f'{st} {name}', abs(ymin - Ddr / 2) < 1e-6, f'해칭이 골지름 굵은 선({Ddr/2:.2f})이 아니라 {ymin:.2f} 에서 시작 - ISO 6410')
        circ = [e for e in t if e.get(0) == 'CIRCLE' and abs(e[40] - Dmaj / 2) < 1e-6]
        chk('SPTap', f'{st} {name}', not circ, '끝면도에 바깥지름 굵은 완전원(모따기 원)이 3/4 가는 원과 겹침 - ISO 6410 위반')

# ---------------- SPGear ----------------
I = load('SPGear')
for row in I.g['*ger-module*']:
    m = row[1]
    for z in (12, 20, 40):
        dims = [m, z, 10 * m, 0.0]
        f, _ = draw(I, 'GER:DrawByType', 'F', dims)
        s, _ = draw(I, 'GER:DrawByType', 'S2', dims)
        chk('SPGear', f'm{m} z{z}', abs(h(bb(f)) - h(bb(s))) < TOL, '정면/측면 높이 불일치')
        pitch_side = [e for e in s if e.get(62) == 1 and e.get(0) == 'LINE' and abs(abs(e[10][1]) - m * z / 2) < 1e-6]
        chk('SPGear', f'm{m} z{z}', any(e[10][1] > 0 for e in pitch_side) and any(e[10][1] < 0 for e in pitch_side),
            '측면도에 피치선(가는 1점쇄선, 위·아래) 없음 - ISO 2203')
        df = m * z - 2.5 * m
        chk('SPGear', f'm{m} z{z}', abs(h(bb(f)) - (m * z + 2 * m)) < 1e-6, '이끝원 ≠ m(z+2)')
        root_s = [e for e in s if e.get(0) == 'LINE' and abs(e[10][1] - e[11][1]) < 1e-9 and abs(abs(e[10][1]) - df / 2) < 1e-6]
        chk('SPGear', f'm{m} z{z}', len(root_s) == 2 and all(e.get(62) == 3 for e in root_s), '측면도 이뿌리선이 가는 실선(녹색)이 아님 - ISO 2203')
        root_f = [e for e in f if e.get(0) == 'CIRCLE' and abs(e[40] - df / 2) < 1e-6]
        chk('SPGear', f'm{m} z{z}', len(root_f) == 1 and root_f[0].get(62) == 3, '정면도 이뿌리원이 가는 실선(녹색)이 아님 - ISO 2203')

# ---------------- SPSprocket ----------------
I = load('SPSprocket')
spk_cases = [('No' + r[0], r[1], r[2]) for r in I.g['*spk-chain*']]
# custom input: ISO 08B rollers (d1/p 0.67, big) and a small roller, to reach both ISO limits
spk_cases += [('P12.7-R8.51', 12.7, 8.51), ('P12.7-R5', 12.7, 5.0)]
for nm, p, dr in spk_cases:
    for N in (9, 15, 20, 30, 45, 100):
        dims = [p, dr, N, 10.0, 0.0]
        f, _ = draw(I, 'SPK:DrawByType', 'F', dims)
        s, _ = draw(I, 'SPK:DrawByType', 'S2', dims)
        item = f'{nm} N{N}'
        chk('SPSprocket', item, abs(h(bb(f)) - h(bb(s))) < TOL, '정면/측면 높이 불일치')
        d = p / math.sin(math.pi / N)
        da_max = d + 1.25 * p - dr; da_min = d + p * (1 - 1.6 / N) - dr
        da = h(bb(f))
        chk('SPSprocket', item, da_min - 1e-6 <= da <= da_max + 1e-6,
            f'이끝원 {da:.2f} 가 ISO 606 범위 {da_min:.2f}~{da_max:.2f} 밖')
        if nm.startswith('No'):   # table chains: the catalogue outside diameter itself
            do = p * (0.6 + 1 / math.tan(math.pi / N))
            chk('SPSprocket', item, abs(da - do) < 1e-6, f'이끝원 {da:.3f} ≠ p(0.6+cot(180/N)) {do:.3f}')
        df = d - dr
        pitch = [e for e in s if e.get(0) == 'LINE' and e.get(62) == 1 and abs(e[10][1] - e[11][1]) < 1e-9 and abs(abs(e[10][1]) - d / 2) < 1e-6]
        chk('SPSprocket', item, {round(e[10][1] > 0) for e in pitch} == {0, 1},
            '측면도에 피치선(1점쇄선, 위·아래) 없음')
        root_s = [e for e in s if e.get(0) == 'LINE' and abs(e[10][1] - e[11][1]) < 1e-9 and abs(abs(e[10][1]) - df / 2) < 1e-6]
        chk('SPSprocket', item, len(root_s) == 2 and all(e.get(62) == 3 for e in root_s), '측면도 이뿌리선이 가는 실선(녹색)이 아님')
        root_f = [e for e in f if e.get(0) == 'CIRCLE' and abs(e[40] - df / 2) < 1e-6]
        chk('SPSprocket', item, len(root_f) == 1 and root_f[0].get(62) == 3, '정면도 이뿌리원이 가는 실선(녹색)이 아님')

# ---------------- SPBearing ----------------
I = load('SPBearing')
for tv in ('*brg-6000*', '*brg-6200*', '*brg-6300*'):
    for row in I.g[tv]:
        f, _ = draw(I, 'BRG:DrawByType', 'BALL', 'F', row[1:])
        s, _ = draw(I, 'BRG:DrawByType', 'BALL', 'S2', row[1:])
        chk('SPBearing', row[0], abs(h(bb(f)) - h(bb(s))) < TOL, f'정면 지름 ≠ 단면 높이')
        chk('SPBearing', row[0], abs(w(bb(s)) - row[3]) < TOL, '단면 폭 ≠ B')
from unit_chk import unit_checks
unit_checks(I, M, draw, bb, h, w, chk, TOL, custom=True)

# ---------------- SPChain ----------------
I = load('SPChain')
for row in I.g['*chn-chain*']:
    dims = row[1:]
    s, _ = draw(I, 'CHN:DrawByType', 'F', dims, 200.0)
    t, _ = draw(I, 'CHN:DrawByType', 'S2', dims, 200.0)
    chk('SPChain', row[0], abs(h(bb(s)) - h(bb(t))) < TOL, f'측면 높이(링크판 {h(bb(s)):.1f}) ≠ 단면 높이(롤러 {h(bb(t)):.1f}) - 단면도가 측면도와 같은 방향(롤러 원)')
# KS B 1407 (ISO 606 A series = ANSI numbers), single strand, Tsubaki RS table (tsubaki.eu "Standard Roller Chain ANSI G8";
# inner width also on the tt-net.tsubakimoto.co.jp RS list): No: (p, d1 roller/bush, d2 pin, H plate height max, b1 inner
# width, T plate thickness, L1 = chain centre to riveted pin end). The module stores pin length = 2 x L1.
CHN_REF = {'25': (6.35, 3.30, 2.31, 5.84, 3.18, 0.74, 3.80), '35': (9.525, 5.08, 3.59, 9.00, 4.78, 1.25, 5.85),
           '40': (12.70, 7.92, 3.97, 12.00, 7.95, 1.50, 8.25), '50': (15.875, 10.16, 5.09, 15.00, 9.53, 2.00, 10.30),
           '60': (19.05, 11.91, 5.96, 18.10, 12.70, 2.40, 12.85), '80': (25.40, 15.88, 7.94, 24.10, 15.88, 3.20, 16.25),
           '100': (31.75, 19.05, 9.54, 30.10, 19.05, 4.00, 19.75), '120': (38.10, 22.23, 11.11, 36.20, 25.40, 4.80, 24.90),
           '140': (44.45, 25.40, 12.71, 42.20, 25.40, 5.60, 26.90)}
got = {r[0]: r[1:] for r in I.g['*chn-chain*']}
chk('SPChain', '*chn-chain* 표', list(got) == list(CHN_REF), f'호칭 {list(got)}')
for no, ref in CHN_REF.items():
    want = list(ref[:6]) + [2 * ref[6]]
    g_ = got.get(no) or []
    chk('SPChain', f'표 No.{no}', len(g_) == 7 and all(abs(a - b) < 1e-9 for a, b in zip(g_, want)), f'{g_} ≠ 쓰바키 RS (p d1 d2 H b1 T 2xL1) {want}')


def chain_section(name, dims):
    """section across the chain at a pin: plates, roller, pin, hatching and centre lines where they belong"""
    p, dr, pin, hp = dims[:4]
    if len(dims) < 7:
        chk('SPChain', name, False, '단면용 치수(내폭 b1, 판두께 T, 핀길이) 없음'); return
    b1, tk, lpin = dims[4:7]
    s, e = draw(I, 'CHN:DrawByType', 'S2', dims, 0.0)
    if e: chk('SPChain', name, False, f'작도 오류 {e}'); return
    side, _ = draw(I, 'CHN:DrawByType', 'T2', dims, 4 * p)
    rr, rp, hh, a1 = dr / 2, pin / 2, hp / 2, b1 / 2; a2 = a1 + tk; a3 = a2 + tk; lp = lpin / 2
    out = [e_ for e_ in s if e_.get(0) == 'LINE' and e_.get(62) is None]
    hat = [e_ for e_ in s if e_.get(0) == 'LINE' and e_.get(62) == 8]
    ctr = [e_ for e_ in s if e_.get(0) == 'LINE' and e_.get(62) == 1]
    def seg(x1, y1, x2, y2):   # an outline segment with these ends (either direction)
        return any((abs(e_[10][0] - x1) < 1e-6 and abs(e_[10][1] - y1) < 1e-6 and abs(e_[11][0] - x2) < 1e-6 and abs(e_[11][1] - y2) < 1e-6) or
                   (abs(e_[10][0] - x2) < 1e-6 and abs(e_[10][1] - y2) < 1e-6 and abs(e_[11][0] - x1) < 1e-6 and abs(e_[11][1] - y1) < 1e-6) for e_ in out)
    b = bb(s)
    chk('SPChain', name, abs(w(b) - lpin) < 1e-6 and abs(h(b) - max(hp, dr)) < 1e-6, f'단면 외형 {w(b):.2f} x {h(b):.2f} ≠ 핀길이 {lpin} x 판높이 {hp}')
    chk('SPChain', name, abs(h(bb(side)) - h(b)) < 1e-6, f'측면 높이 {h(bb(side)):.2f} ≠ 단면 높이 {h(b):.2f}')
    circ = [e_ for e_ in side if e_.get(0) == 'CIRCLE']
    chk('SPChain', name, circ and all(abs(2 * c[40] - dr) < 1e-9 for c in circ), '측면 롤러 지름 ≠ 단면 롤러 높이')
    miss = [f'x={sx * x:+.2f}' for sx in (1, -1) for x in (a1, a2, a3) if not (seg(sx * x, rp, sx * x, hh) and seg(sx * x, -rp, sx * x, -hh))]
    chk('SPChain', name, not miss, f'링크판 옆면(핀 위·아래) 없음 {miss} (내폭 {b1}, 두께 {tk})')
    chk('SPChain', name, all(seg(sx * a1, sy * hh, sx * a3, sy * hh) for sx in (1, -1) for sy in (1, -1)), '링크판 위·아래면 없음')
    chk('SPChain', name, seg(-a1, rr, a1, rr) and seg(-a1, -rr, a1, -rr), f'롤러 바깥면 y=±{rr} 없음')
    chk('SPChain', name, seg(-lp, rp, lp, rp) and seg(-lp, -rp, lp, -rp) and seg(lp, -rp, lp, rp) and seg(-lp, -rp, -lp, rp), '핀 윤곽 없음')
    inband = [e_ for e_ in out if abs(e_[10][0] - e_[11][0]) < 1e-9 and abs(abs(e_[10][0]) - lp) > 1e-9
              and min(e_[10][1], e_[11][1]) < rp - 1e-9 and max(e_[10][1], e_[11][1]) > -rp + 1e-9]
    chk('SPChain', name, not inband, f'핀(해칭 안 함) 안을 지나는 세로선 {len(inband)}개')
    if rr > hh:
        chk('SPChain', name, all(seg(sx * a1, sy * hh, sx * a1, sy * rr) for sx in (1, -1) for sy in (1, -1)), '판보다 큰 롤러의 옆면 없음')
    # hatching: inside roller ring (slope +1), inner plates (slope -1), outer plates (slope +1); never in the pin
    bad = []
    for e_ in hat:
        (x1, y1), (x2, y2) = e_[10][:2], e_[11][:2]
        sl = (y2 - y1) / (x2 - x1) if abs(x2 - x1) > 1e-12 else 0
        xm, ym = (x1 + x2) / 2, (y1 + y2) / 2
        if not (rp - 1e-9 <= abs(y1) and rp - 1e-9 <= abs(y2)): bad.append('핀 안'); continue
        if abs(xm) < a1: ok = abs(sl - 1) < 1e-9 and abs(ym) <= rr + 1e-9 and max(abs(x1), abs(x2)) <= a1 + 1e-9
        elif abs(xm) < a2: ok = abs(sl + 1) < 1e-9 and a1 - 1e-9 <= min(abs(x1), abs(x2)) and max(abs(x1), abs(x2)) <= a2 + 1e-9
        else: ok = abs(sl - 1) < 1e-9 and a2 - 1e-9 <= min(abs(x1), abs(x2)) and max(abs(x1), abs(x2)) <= a3 + 1e-9
        ok = ok and abs(ym) <= max(hh, rr) + 1e-9
        if not ok: bad.append(f'({x1:.2f},{y1:.2f})-({x2:.2f},{y2:.2f})')
    chk('SPChain', name, len(hat) >= 10 and not bad, f'해칭 {len(hat)}개, 위치/방향 이상 {bad[:3]}')
    cb = M.bbox(ctr)
    chk('SPChain', name, cb is not None and abs(cb[0] + lp) < 1e-6 and abs(cb[2] - lp) < 1e-6 and abs(cb[1] + hh) < 1e-6 and abs(cb[3] - hh) < 1e-6,
        f'중심선 범위 {cb} ≠ 핀 축 ±{lp}, 폭 중앙 ±{hh}')


for row in I.g['*chn-chain*']:
    chain_section(f'No.{row[0]} 단면', row[1:])
chain_section('직접입력 No.50 기본값', [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6])
chain_section('직접입력 롤러가 판보다 큼', [50.0, 40.0, 10.0, 30.0, 20.0, 4.0, 40.0])
# block names: standard unchanged, custom section carries the width-direction dimensions, custom side unchanged
fn = I.g['chn:buildblockname']
for args, want in [(['No40', [12.7, 7.92, 3.97, 12.0, 7.95, 1.5, 16.5], 'S2', None], 'CHN-No40-SEC'),
                   (['No40', [12.7, 7.92, 3.97, 12.0, 7.95, 1.5, 16.5], 'T2', 300.0], 'CHN-No40-L300'),
                   (['CUSTOM', [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6], 'T2', 300.0], 'CHN-P15.875-R10.16-D5.09-H15-L300'),
                   (['CUSTOM', [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6], 'S2', None], 'CHN-P15.875-R10.16-D5.09-H15-W9.53-T2-PL20.6-SEC')]:
    try: got_n = I.call(fn, args)
    except Exception as ex: got_n = f'{type(ex).__name__}'
    chk('SPChain', f'블록이름 {want}', got_n == want, f'{got_n} ≠ {want}')

print('모듈별 검사수/불합격:')
for k, (a, b) in stats.items(): print(f'  {k:11s} {a:5d} 검사  {b:4d} 불합격')
print()
from collections import OrderedDict
grp = OrderedDict()
for mod, item, msg in issues:
    key = (mod, msg.split(' ')[0] if False else msg)
    grp.setdefault((mod, msg if not any(c.isdigit() for c in msg) else None), [])
seen = OrderedDict()
for mod, item, msg in issues:
    import re
    sig = (mod, re.sub(r'[-\d.]+', '#', msg))
    seen.setdefault(sig, []).append((item, msg))
for (mod, sig), lst in seen.items():
    print(f'[{mod}] {len(lst)}건: {lst[0][1]}   예) {lst[0][0]}' + (f', {lst[-1][0]}: {lst[-1][1]}' if len(lst) > 1 else ''))
