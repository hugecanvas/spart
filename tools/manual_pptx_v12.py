# SPart_사용매뉴얼.pptx v1.2 (moai spart-3wpt): edits the v1.1 deck (2026-11-17) in place for SPPipe v3.5.
#   python tools/manual_pptx_v12.py <v1.1 pptx> <schedule figure png> <out pptx> <pptx skill dir>
#   the figure : python tools/preview/figures.py --schedule src <png>   (drawn from SPPipe.lsp itself)
# - text: exact replacements, each must match the number of times given (default once) or the script stops
# - a new slide "배관류 — 스케줄 선택 (v3.5 신규)" (copy of the pipe KS/JIS slide) goes right after that slide
# - page numbers follow the deck order again (the new slide is 17, the slides after it move up by one)
import sys, os, re, shutil, subprocess, zipfile, tempfile

ORIG, FIG, OUT, SKILL = sys.argv[1:5]

work = tempfile.mkdtemp(prefix='spart-pptx12-')
U = os.path.join(work, 'unpacked')
zipfile.ZipFile(ORIG).extractall(U)
S = lambda f: os.path.join(U, 'ppt', 'slides', f)


def rd(f): return open(S(f), encoding='utf-8').read()
def wr(f, x): open(S(f), 'w', encoding='utf-8', newline='').write(x)


def rep(f, pairs):
    x = rd(f)
    for p in pairs:
        old, new, n = (p + (1,))[:3]
        c = x.count(old)
        if c != n:
            sys.exit(f'{f}: {old[:60]!r} found {c} times, expected {n}')
        x = x.replace(old, new)
    wr(f, x)


def shapes(x):
    return list(re.finditer(r'<p:(sp|pic)>.*?</p:\1>', x, re.S))


def shape_named(x, name):
    m = [s for s in shapes(x) if re.search(r'name="%s"' % re.escape(name), s.group(0))]
    if len(m) != 1: sys.exit(f'shape {name!r}: {len(m)} found')
    return m[0]


def set_texts(shape_xml, texts):
    """replace the <a:t> runs of one shape, one text per run, in order (the count must match)"""
    runs = re.findall(r'<a:t[^>]*>[^<]*</a:t>', shape_xml)
    if len(runs) != len(texts): sys.exit(f'{len(runs)} text runs, {len(texts)} texts given')
    it = iter(texts)
    return re.sub(r'(<a:t[^>]*>)[^<]*(</a:t>)', lambda m: m.group(1) + next(it) + m.group(2), shape_xml)


def esc(t): return t.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


# ---- 1. new slide : copy of the pipe KS/JIS slide (slide17.xml = 16th in the v1.1 deck), right after it
r = subprocess.run([sys.executable, os.path.join(SKILL, 'scripts', 'add_slide.py'), U, 'slide17.xml', '--after', 'slide17.xml'],
                   capture_output=True, text=True, encoding='utf-8', errors='replace')
print(r.stdout.strip(), r.stderr.strip())
NEW = re.search(r'(slide\d+\.xml) from', r.stdout).group(1)

# ---- 2. text
rep('slide1.xml', [('설치부터 8개 명령 사용법까지 — 화면 재현 포함 · v1.1 · 2026-11-17 기준 최신판',
                    '설치부터 8개 명령 사용법까지 — 화면 재현 포함 · v1.2 · 2026-12-11 기준 최신판')])
rep('slide5.xml', [('SPPipe.lsp v3.4 로드 완료 - 명령어: SPPIPE', 'SPPipe.lsp v3.5 로드 완료 - 명령어: SPPIPE')])
rep('slide6.xml', [('표준 목록은 더블클릭으로 바로 선택됩니다.',
                    '표준 목록은 더블클릭으로 바로 선택됩니다. SPPIPE 는 관경 다음에 스케줄(관 두께)도 고릅니다 (v1.2).')])
rep('slide7.xml', [('SPPIPE → PIPE Fitting → 45° Elbow Long → Standard 100A → Side/Front 순서로 삽입',
                    'SPPIPE → PIPE Fitting → 45° Elbow Long → Standard 100A → 스케줄 SPP → Side/Front 순서로 삽입')])
rep('slide17.xml', [('→ 대구경 100A → 소구경 50A → Side/Front/Section', '→ 대구경 100A → 소구경 50A → 스케줄 SPP → Side/Front/Section')])

# the new slide
rep(NEW, [
    ('배관류 — 관이음 KS/JIS (v3.3)', '배관류 — 스케줄 선택 (v3.5 신규)'),
    ('SPPIPE → PIPE Fitting → 1-2-11 Reducer(Concentric) → 대구경 100A → 소구경 50A → Side/Front/Section',
     'SPPIPE → PIPE → Standard Size List → 관경 100A → 스케줄 SCH40 → Section/Front/Top 순서로 삽입'),
    ('descr="fig_pipe_new.png"', 'descr="fig_pipe_schedule.png"'),
])
x = rd(NEW)
cap = shape_named(x, 'TextBox 30'); body = shape_named(x, 'TextBox 31')
cap_new = set_texts(cap.group(0), [esc('※ 재현 화면 — SPPipe.dcl 스케줄 창(pipe_schlist) 항목과 SPPipe.lsp v3.5 가 만드는 실제 목록·작도 (100A 관 Section, 블록 PIPE-100A-SCH40-S)')])
paras = ['관경을 고르면 그 관경에 있는 스케줄만 나옴: SPP(KS D 3507, 이전 두께) · SCH20~80(KS D 3562) · SCH100~160(KS D 3564) · SCH5S~20S(KS D 3576). 175A·225A 는 SPP 만.',
         '레듀서·축소티: 두 호칭을 고른 뒤 둘 다에 있는 스케줄만, 두께도 둘 다 표시(SCH40  t 6 / 3.9). 관이음 치수(F·H·C·E·M)는 그대로, 두께 t 만 바뀜.',
         '블록 이름: SPP = 이전 이름 그대로(PIPE-100A-S), 스케줄은 호칭 뒤에(PIPE-100A-SCH40-S). 같은 도면에서는 마지막에 고른 스케줄이 먼저 선택됨.']
body_new = set_texts(body.group(0), [esc(p) for p in paras])
for old, new in sorted([(cap, cap_new), (body, body_new)], key=lambda t: -t[0].start()):
    x = x[:old.start()] + new + x[old.end():]
wr(NEW, x)
rels = os.path.join(U, 'ppt', 'slides', '_rels', NEW + '.rels')
rx = open(rels, encoding='utf-8').read()
if rx.count('../media/image1.png') != 1: sys.exit(f'{NEW}.rels: picture target not found once')
open(rels, 'w', encoding='utf-8', newline='').write(rx.replace('../media/image1.png', '../media/image-sch.png'))
shutil.copyfile(FIG, os.path.join(U, 'ppt', 'media', 'image-sch.png'))

rep('slide20.xml', [
    ('모듈 버전 · 최근 변경 (2026-11-17 기준 · v1.1)', '모듈 버전 · 최근 변경 (2026-12-11 기준 · v1.2)'),
    ('SPPIPE  v3.4', 'SPPIPE  v3.5'),
    ('관이음 KS/JIS 표값(캡·티·축소티·레듀서), 180° 엘보 정면도, 관 두께 KS D 3507',
     '관경 → 스케줄 선택 (SPP · SCH20~160 · SCH5S~20S), 축소티 분기관 두께'),
])

# ---- 3. page numbers in deck order (footer text box at x 11.03 in)
pres = open(os.path.join(U, 'ppt', 'presentation.xml'), encoding='utf-8').read()
prels = open(os.path.join(U, 'ppt', '_rels', 'presentation.xml.rels'), encoding='utf-8').read()
rid = {}
for m in re.finditer(r'<Relationship [^>]*>', prels):
    a = dict(re.findall(r'(\w+)="([^"]*)"', m.group(0)))
    if a.get('Target', '').startswith('slides/'): rid[a['Id']] = a['Target'][7:]
order = [rid[r] for r in re.findall(r'<p:sldId [^>]*r:id="(rId\d+)"', pres)]
for i, f in enumerate(order, 1):
    if i == 1: continue
    x = rd(f)
    foot = [s for s in shapes(x) if re.search(r'<a:off x="1008\d{4}" y="647\d{4}"/>', s.group(0))
            and re.search(r'<a:t>\d\d</a:t>', s.group(0))]
    if len(foot) != 1: sys.exit(f'{f} (#{i}): {len(foot)} page number boxes')
    s = foot[0]
    x = x[:s.start()] + re.sub(r'<a:t>\d\d</a:t>', f'<a:t>{i:02d}</a:t>', s.group(0)) + x[s.end():]
    wr(f, x)
print('deck order:', ' '.join(order))

# ---- 4. zip ([Content_Types].xml first)
if os.path.exists(OUT): os.remove(OUT)
with zipfile.ZipFile(OUT, 'w', zipfile.ZIP_DEFLATED) as z:
    names = []
    for root, _, files in os.walk(U):
        for fn in files:
            p = os.path.join(root, fn); names.append(os.path.relpath(p, U).replace(os.sep, '/'))
    for n in sorted(names, key=lambda n: (n != '[Content_Types].xml', n)):
        z.write(os.path.join(U, n), n)
shutil.rmtree(work)
print('wrote', OUT, len(order), 'slides')
