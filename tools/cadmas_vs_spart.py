import sys, re, html, io, os
# Cross-check SPart module tables against the CADMAS standard-parts help tables.
# usage: cadmas_vs_spart.py <extracted chm dir> <spart src dir> <spart tools dir> <out report>
CH, SRC, TOOLS, OUTP = sys.argv[1:5]
sys.path.insert(0, TOOLS)
import minilisp as M
out = io.open(OUTP, 'w', encoding='utf-8')
def say(s=''): out.write(s + '\n')


def page(rel):
    b = open(os.path.join(CH, rel), 'rb').read()
    try: return b.decode('utf-8')
    except UnicodeDecodeError: return b.decode('cp949', errors='replace')


def grid(tb):
    """table html -> list of rows (row/colspans expanded)"""
    rows = re.findall(r'<tr.*?(?=<tr|</table>)', tb, re.S | re.I)
    pending = {}; res = []
    for r in rows:
        cells = []
        for m in re.finditer(r'<t[dh]([^>]*)>(.*?)(?=<t[dh][\s>]|</tr>|$)', r, re.S | re.I):
            a, body = m.group(1), m.group(2)
            txt = re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', body)).replace('\xa0', ' ')).strip()
            cs = re.search(r'colspan\s*=\s*"?(\d+)', a, re.I); rs = re.search(r'rowspan\s*=\s*"?(\d+)', a, re.I)
            cells.append((txt, int(cs.group(1)) if cs else 1, int(rs.group(1)) if rs else 1))
        row = {}; col = 0; ci = 0
        while ci < len(cells) or any(c >= col for c in pending):
            if col in pending:
                rem, txt = pending[col]; row[col] = txt
                if rem <= 1: del pending[col]
                else: pending[col] = (rem - 1, txt)
                col += 1; continue
            if ci >= len(cells): col += 1; continue
            txt, cs, rs = cells[ci]; ci += 1
            for k in range(cs):
                row[col + k] = txt
                if rs > 1: pending[col + k] = (rs - 1, txt)
            col += cs
        res.append([row.get(i, '') for i in range(max(row) + 1)] if row else [])
    return res


def tables(rel): return [grid(tb) for tb in re.findall(r'<table.*?</table>', page(rel), re.S | re.I)]


def num(s):
    s = s.replace(',', '').strip()
    m = re.fullmatch(r'-?\d+(?:\.\d+)?', s)
    return float(m.group(0)) if m else None


def load(mod):
    I = M.new(); I.run(open(os.path.join(SRC, mod + '.lsp'), encoding='utf-8').read()); return I


summary = []


def compare(label, ours, theirs, fields, tol=1e-6, note=''):
    """ours/theirs: {key: tuple}. fields: names. returns counts and writes differences"""
    same = diff = 0; only_ours = []; lines = []
    for k, v in ours.items():
        if k not in theirs: only_ours.append(k); continue
        t = theirs[k]; bad = []
        for f, a, b in zip(fields, v, t):
            if a is None or b is None: continue
            if abs(a - b) > tol: bad.append(f'{f} {a:g} / CADMAS {b:g}')
        if bad: diff += 1; lines.append(f'    {k}: ' + ', '.join(bad))
        else: same += 1
    say(f'## {label}  - 같음 {same}, 다름 {diff}, CADMAS 에 없음 {len(only_ours)}' + (f'  ({note})' if note else ''))
    for l in lines: say(l)
    if only_ours: say(f'    CADMAS 에 없는 SPart 항목: {only_ours}')
    summary.append((label, same, diff, len(only_ours)))


# ---------------- SPPipe ----------------
P = load('SPPipe')
sgp = {}
for r in tables('L21000/PIP-SGP.htm')[2]:
    if r and re.fullmatch(r'\d+', r[0]) and num(r[2]) is not None: sgp[r[0] + 'A'] = (num(r[2]), num(r[3]))
compare('SPPipe 관 OD·두께 (*PIPE-DATA*) vs SGP KS D 3507-85', {r[0]: (r[1], r[2]) for r in P.g['*pipe-data*']}, sgp, ['OD', 't'])
elb = {}
for r in tables('L21000/ELB.htm')[3]:
    if r and re.fullmatch(r'\d+', r[0]): elb[r[0] + 'A'] = [num(x) for x in r[2:]]   # D, 45H, 90F L, 90F S, 180P L, 180P S, K L, K S, cap E
compare('SPPipe 45도 롱 엘보 H', {r[0]: (r[3],) for r in P.g['*pipe-elbow-45lr*']}, {k: (v[1],) for k, v in elb.items()}, ['H'])
compare('SPPipe 90도 롱 엘보 F', {r[0]: (r[3],) for r in P.g['*pipe-elbow-90lr*']}, {k: (v[2],) for k, v in elb.items()}, ['F'])
compare('SPPipe 90도 쇼트 엘보 F', {r[0]: (r[3],) for r in P.g['*pipe-elbow-90sr*']}, {k: (v[3],) for k, v in elb.items() if v[3] is not None}, ['F'])
compare('SPPipe 180도 롱 엘보 P = 2R', {r[0]: (2 * r[3],) for r in P.g['*pipe-elbow-90lr*']}, {k: (v[4],) for k, v in elb.items() if v[4] is not None}, ['P'], tol=0.11,
        note='CADMAS 180도 P 는 0.1 반올림이 다른 곳이 있어 0.1 허용')
compare('SPPipe 캡 E', {r[0]: (r[3],) for r in P.g['*pipe-cap*']}, {k: (v[8],) for k, v in elb.items() if v[8] is not None}, ['E'])
tee = {}
for r in tables('L21000/TEE.htm')[3]:
    if r and re.fullmatch(r'\d+', r[0]): tee[r[0] + 'A'] = (num(r[4]),)
compare('SPPipe 동경 티 C', {r[0]: (r[3],) for r in P.g['*pipe-tee-equal*']}, tee, ['C'])
od2nom = {r[1]: r[0] for r in P.g['*pipe-data*']}
red = {}; typo = []
for r in tables('L21000/RED.htm')[3]:
    m = re.fullmatch(r'(\d+)\s*×\s*(\d+)', r[0]) if r else None
    if m:
        key = f'{m.group(1)}Ax{m.group(2)}A'
        byod = f'{od2nom.get(num(r[2]), "?")}x{od2nom.get(num(r[3]), "?")}'
        if '?' not in byod and byod != key: typo.append(f'{r[0]} (외경 {r[2]} x {r[3]} = {byod})'); key = byod
        red[key] = (num(r[4]),)
if typo: say(f'## CADMAS 레듀서 표의 호칭 오타 (외경으로 바로잡아 대조): {typo}')
ours = {f'{r[0]}x{s}': (r[1],) for r in P.g['*pipe-reducer*'] for s in r[2:]}
compare('SPPipe 레듀서 H (조합 포함)', ours, red, ['H'], note=f'CADMAS 300A 이하 조합 {sum(1 for k in red if int(k.split("A")[0]) <= 300)}개')
rt = {}
for r in tables('L21000/TEE-1.htm')[3]:
    m = re.fullmatch(r'(\d+)\s*×\s*(\d+)\s*×\s*(\d+)', r[0]) if r else None
    if m: rt[f'{m.group(1)}Ax{m.group(3)}A'] = (num(r[4]), num(r[5]))
teq = {r[0]: r[3] for r in P.g['*pipe-tee-equal*']}
ours = {f'{r[0]}x{b[0]}': (teq[r[0]], b[1]) for r in P.g['*pipe-tee-reducing*'] for b in r[1:]}
compare('SPPipe 축소티 C·M (조합 포함)', ours, rt, ['C', 'M'], note=f'CADMAS 300A 이하 조합 {sum(1 for k in rt if int(k.split("A")[0]) <= 300)}개')

# ---- v3.5 스케줄 두께 (*PIPE-SCHEDULE*, 열 = *PIPE-SCH-COLS*, 0 = 없음) ----
cols = [c.a for c in P.g['*pipe-sch-cols*']]
sch_ours = {f'{r[0]} {c}': (v,) for r in P.g['*pipe-schedule*'] for c, v in zip(cols, r[1:]) if v}
def sch_table(rel, ti, colmap):
    """{'15A SCH40': (t,)} from a CADMAS table; colmap = {schedule: column of t}"""
    d = {}; od = {}
    for r in tables(rel)[ti]:
        if r and re.fullmatch(r'\d+', r[0]) and int(r[0]) <= 300:
            od[r[0] + 'A'] = num(r[2])
            for s, ci in colmap.items():
                if ci < len(r) and num(r[ci]) is not None: d[f'{r[0]}A {s}'] = (num(r[ci]),)
    return d, od
stpg, stpg_od = sch_table('L21000/PIP-S.htm', 2, {'SCH10': 3, 'SCH20': 5, 'SCH30': 7, 'SCH40': 9, 'SCH60': 11, 'SCH80': 13})
stpt, _ = sch_table('L21000/PIP-STPT.htm', 4, {'SCH80': 3, 'SCH100': 5, 'SCH120': 7, 'SCH140': 9, 'SCH160': 11})
sts, _ = sch_table('L21000/ELB-2.htm', 1, {'SCH5S': 4, 'SCH10S': 6, 'SCH20S': 8, 'SCH40': 10, 'SCH80': 12, 'SCH120': 14, 'SCH160': 16})
elb1, _ = sch_table('L21000/ELB-1.htm', 1, {'SCH40': 4, 'SCH80': 6, 'SCH120': 8, 'SCH160': 10})
theirs = dict(stpg); theirs.update({k: v for k, v in stpt.items() if not k.endswith(' SCH80')})
theirs.update({k: v for k, v in sts.items() if k.split()[1] in ('SCH5S', 'SCH10S', 'SCH20S')})
compare('SPPipe 스케줄 두께 (*PIPE-SCHEDULE*) vs CADMAS STPG(KS D 3562)·STPT(SCH100~160)·STS 관이음(5S~20S)', sch_ours, theirs, ['t'])
# 반대 방향 : CADMAS 300A 이하에 있는데 SPart 표에 빠진 칸
lost = sorted(k for k in theirs if k not in sch_ours and int(k.split('A')[0]) in {int(r[0][:-1]) for r in P.g['*pipe-schedule*']})
say(f'## SPPipe 스케줄 - CADMAS 에 있는데 SPart 표에 없는 칸 {len(lost)}' + (f' : {lost}' if lost else ''))
summary.append(('SPPipe 스케줄 - CADMAS 에만 있는 칸', 0, len(lost), 0))
# 외경 : 스케줄 관(STPG) 외경 = SPart *PIPE-DATA* 외경 (스케줄이 바꾸는 것은 두께뿐)
compare('SPPipe 스케줄 관 외경 vs STPG 외경', {r[0]: (r[1],) for r in P.g['*pipe-data*'] if r[0] in stpg_od}, {k: (v,) for k, v in stpg_od.items()}, ['OD'])
# 설계 근거 확인 : STPG·STPT 의 SCH80 이 같은지, STS SCH40~160 = 탄소강 값인지, 관이음 두께 = 관 두께인지
compare('CADMAS STPG SCH80 = STPT SCH80', {k: v for k, v in stpg.items() if k.endswith(' SCH80')}, stpt, ['t'])
compare('CADMAS STS 관이음 SCH40~160 = SPart 스케줄 (탄소강) 두께', {k: v for k, v in sch_ours.items() if k.split()[1] in ('SCH40', 'SCH80', 'SCH120', 'SCH160')},
        {k: v for k, v in sts.items() if k.split()[1] in ('SCH40', 'SCH80', 'SCH120', 'SCH160')}, ['t'], note='CADMAS 에 없음 = STS 관이음 표가 비운 칸')
compare('CADMAS 탄소강 관이음(JIS B 2312) 두께 = SPart 스케줄 관 두께', {k: v for k, v in sch_ours.items() if k.split()[1] in ('SCH40', 'SCH80', 'SCH120', 'SCH160')},
        elb1, ['t'], note='CADMAS 에 없음 = 관이음 표가 비운 칸')

# ---------------- chain / sprocket ----------------
csp = {}
for r in tables('L18000/CSP.htm')[2]:
    if r and re.fullmatch(r'\d+', r[0]) and len(r) >= 12: csp[r[0]] = (num(r[9]), num(r[10]), num(r[11]), num(r[5]))
S = load('SPSprocket')
compare('SPSprocket 체인 p·롤러지름 vs KS 스프로킷 표의 통용 체인(롤러 외경 최대)', {r[0]: (r[1], r[2]) for r in S.g['*spk-chain*']}, {k: v[:2] for k, v in csp.items()}, ['p', 'dr'])
C = load('SPChain')
compare('SPChain p·롤러지름·내폭 vs 통용 체인(롤러 외경 최대, 롤러링크 내폭 최소)', {r[0]: (r[1], r[2], r[5]) for r in C.g['*chn-chain*']}, {k: v[:3] for k, v in csp.items()},
        ['p', 'dr', 'b1'], note='SPChain = 쓰바키 공칭값, CADMAS = KS 한계값(최대·최소)')

# ---------------- bearings ----------------
B = load('SPBearing')
for tv, pg in (('*brg-6000*', 'B6000-0'), ('*brg-6200*', 'B6000-2'), ('*brg-6300*', 'B6000-3')):
    th = {}
    for t in tables(f'L08000/{pg}.htm'):
        for r in t:
            if r and re.fullmatch(r'6\d{3}|6\d/\d+', r[0]) and len(r) > 3 and num(r[1]) is not None: th[r[0]] = (num(r[1]), num(r[2]), num(r[3]))
    compare(f'SPBearing {tv} d·D·B vs {pg}', {r[0]: tuple(r[1:4]) for r in B.g[tv]}, th, ['d', 'D', 'B'])
for tv, pg, fl in (('*brg-ucp*', 'UCP-2', 'd L A J H1 H N N1 H2 B S'), ('*brg-ucf*', 'UCF-2', 'd L A J A1 A2 N A3 B S'),
                   ('*brg-ucfl*', 'UCFL-2', 'd H L A J A1 A2 N A6 B S')):
    th = {}
    for t in tables(f'L10000/{pg}.htm'):
        for r in t:
            if r and re.fullmatch(r'UC[A-Z]*\d{3}', r[0]): th[r[0]] = tuple(num(x) for x in r[1:1 + len(fl.split())])
    ours = {r[0]: tuple(r[1:]) for r in B.g[tv]}
    if tv == '*brg-ucfl*':   # SPart H = short side, L = long side; CADMAS H = long, L = short -> swap to compare values
        ours = {k: (v[0], v[2], v[1]) + v[3:] for k, v in ours.items()}
    compare(f'SPBearing {tv} vs {pg}', ours, th, fl.split())

# ---------------- bolts, nuts, washers ----------------
Bt = load('SPBolt')
hb = {}
for r in tables('L02000/HHB-N.htm')[3]:
    for i in (0, 1):   # the first rows carry a row-spanning "육각볼트 상" label in column 0
        m = re.fullmatch(r'\(?(M\d+(?:\.\d+)?)(?:[x*][\d.]+)?\)?', r[i].replace(' ', '')) if len(r) > i + 4 else None
        if m and num(r[i + 3]) is not None and m.group(1) not in hb: hb[m.group(1)] = (num(r[i + 4]), num(r[i + 3])); break
for t in []:
    for r in t:
        for i, c in enumerate(r[:3]):
            m = re.fullmatch(r'(M\d+(?:\.\d+)?)(?:x[\d.]+)?', c.replace(' ', ''))
            if False:
                # d | (fine) | d1 | H(head height) | B(across flats)
                hb[m.group(1)] = (num(r[i + 4]), num(r[i + 3]))
                break
compare('SPBolt 육각볼트 s·k vs KS B 1002-86 (B·H)', {r[0]: (r[3], r[4]) for r in Bt.g['*blt-hexbolt*']}, hb, ['s', 'k'], note='SPart 는 ISO 4014 값, CADMAS 는 1986 판 KS(JIS) 값')
hn = {}
for r in tables('L04000/HHN-1.htm')[3]:
    for i in (0, 1):
        m = re.fullmatch(r'\(?(M\d+(?:\.\d+)?)(?:x[\d.]+)?\)?', r[i].replace(' ', '')) if len(r) > i + 3 else None
        if m and num(r[i + 2]) is not None and m.group(1) not in hn: hn[m.group(1)] = (num(r[i + 3]), num(r[i + 2])); break
for t in []:
    for r in t:
        for i, c in enumerate(r[:2]):
            m = re.fullmatch(r'(M\d+(?:\.\d+)?)', c.replace(' ', ''))
            if m and len(r) > i + 3 and num(r[i + 2]) is not None and m.group(1) not in hn:
                hn[m.group(1)] = (num(r[i + 3]), num(r[i + 2])); break
compare('SPBolt 육각너트 s·m vs KS B 1012-86 1종 (B·H)', {r[0]: (r[3], r[4]) for r in Bt.g['*blt-hexnut*']}, hn, ['s', 'm'], note='SPart 는 ISO 4032 값')
hs = {}
for t in tables('L02000/HSB-NMM.htm'):
    for r in t:
        m = re.fullmatch(r'\(?(M\d+(?:\.\d+)?)\)?', r[0].replace(' ', '')) if r else None
        if m and len(r) > 18 and num(r[3]) is not None:
            # P b dk(max, max, min) da ds(max,min) e f k(max,min) r s(nom, min, max, max) t v dw w
            hs[m.group(1)] = (num(r[3]), num(r[11]), num(r[14]), num(r[18]))
compare('SPBolt 렌치볼트 dk·k·s·t vs KS B 1003-90', {r[0]: (r[3], r[4], r[5], r[6]) for r in Bt.g['*blt-wrench*']}, hs, ['dk', 'k', 's', 't'])
fw = {}
for t in tables('L05000/P_W-N.htm'):
    for r in t:
        m = re.fullmatch(r'\(?(\d+(?:\.\d+)?)\)?', r[0]) if r else None
        if m and len(r) > 6 and num(r[1]) is not None and num(r[3]) is not None: fw['M' + m.group(1)] = (num(r[1]), num(r[3]), num(r[6]))
compare('SPBolt 평와셔 vs KS B 1326 보통', {r[0]: tuple(r[1:4]) for r in Bt.g['*blt-fwasher*']}, fw, ['내경', '외경', '두께'], note='SPart 는 ISO 7089 값')
sw = {}
for t in tables('L05000/S_W-2.htm'):
    for r in t:
        m = re.fullmatch(r'\(?(\d+(?:\.\d+)?)\)?', r[0]) if r else None
        if m and len(r) > 4 and num(r[1]) is not None:
            bt = re.fullmatch(r'([\d.]+)\s*x\s*([\d.]+)', r[3])
            sw['M' + m.group(1)] = (num(r[1]), num(r[4]), float(bt.group(2)) if bt else None)
compare('SPBolt 스프링와셔 2호 vs KS B 1324', {r[0]: tuple(r[1:4]) for r in Bt.g['*blt-swasher*']}, sw, ['내경', '외경', '두께'])

# ---------------- taps ----------------
T = load('SPTap')
mt = {}
for t in tables('L06000/MTAP-MM.htm'):
    for r in t:
        if r and num(r[0]) is not None and len(r) > 2 and num(r[1]) is not None: mt.setdefault('M' + r[0].rstrip('0').rstrip('.') if '.' in r[0] else 'M' + r[0], (num(r[1]),))
compare('SPTap 미터 보통나사 탭드릴 vs CADMAS 미터 탭 구멍 지름 d1', {r[0]: (r[3],) for r in T.g['*tap-mc*']}, mt, ['탭드릴'], note='CADMAS 표는 KS B 0201-86 / JES B 0207')
pt = {}
for t in tables('L06000/PTAP.htm'):
    for r in t:
        m = re.fullmatch(r'PT(\d+)?\s*(\d+/\d+)?', r[0].strip()) if r else None
        if m and len(r) > 8 and num(r[1]) is not None:
            nm = '-'.join(x for x in m.groups() if x)
            pt['Rc' + nm] = (num(r[1]), num(r[5]), num(r[8]))
compare('SPTap Rc(PT) 산수·바깥지름·기준길이 vs KS B 0222-87', {r[0]: (r[1], r[2], r[4]) for r in T.g['*tap-rc*']}, pt, ['산수', '바깥지름', '기준길이'])

# ---------------- steel sections ----------------
Pr = load('SPProfile')
def shp(pg, nt):
    d = {}
    for t in tables(f'L23000/{pg}.htm'):
        for r in t:
            for i, c in enumerate(r[:2]):
                m = re.fullmatch(r'(\d+(?:\.\d+)?)\s*[xX×]\s*(\d+(?:\.\d+)?)', c)
                if m and len(r) > i + nt and all(num(r[i + 1 + k]) is not None for k in range(nt)):
                    key = (float(m.group(1)), float(m.group(2))) + tuple(num(r[i + 1 + k]) for k in range(nt))
                    d[key] = True; break
    return d
for tv, pg, nt, fl in (('*stl-hbeam*', 'HBEAM', 2, 'H B t1 t2'), ('*stl-ibeam*', 'IBEAM', 2, 'H B t1 t2'),
                       ('*stl-channel*', 'CBEAM', 2, 'H B t1 t2'), ('*stl-angle*', 'ABEAM', 1, 'A B t'), ('*stl-sqtube*', 'SPIPE', 1, 'A B t')):
    th = shp(pg, nt)
    ours = [tuple(float(x) for x in r) for r in Pr.g[tv]]
    hit = [o for o in ours if o in th]; miss = [o for o in ours if o not in th]
    # near: same H B but other thickness
    near = []
    for o in miss:
        cand = [k for k in th if k[:2] == o[:2]]
        near.append((o, cand[:3]))
    say(f'## SPProfile {tv} ({fl}) vs {pg} - 같은 규격 {len(hit)}, CADMAS 에 없음 {len(miss)} (CADMAS {len(th)}종)')
    for o, c in near: say(f'    {o} -> CADMAS 같은 크기: {c if c else "없음"}')
    summary.append((f'SPProfile {tv}', len(hit), 0, len(miss)))

say('\n# 요약 (항목, 같음, 다름, CADMAS 에 없음)')
for s in summary: say(f'  {s[0]:60s} {s[1]:4d} {s[2]:4d} {s[3]:4d}')
out.close(); print('done')
