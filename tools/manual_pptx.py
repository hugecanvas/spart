# SPart_사용매뉴얼.pptx v1.1 (moai spart-0ftk.5uv): edits the 2026-10-06 deck in place, slide by slide.
#   python tools/manual_pptx.py <original pptx> <figures dir (tools/preview/figures.py)> <out pptx> <pptx skill dir>
# - text: exact replacements, each must match the number of times given (default once) or the script stops
# - figures: the six result pictures whose modules changed are replaced by figures drawn from the current code
# - a new slide "도면형태 미리보기" (copy of the reducer slide) goes after "공통 사용 흐름"; page numbers follow
import sys, os, re, shutil, subprocess, zipfile, tempfile

ORIG, FIGS, OUT, SKILL = sys.argv[1:5]
EMU = 914400

work = tempfile.mkdtemp(prefix='spart-pptx-')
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


def clone_below(f, names, dy_in, texts, after):
    """copy shapes `names` (in order), move them down dy_in inches, give them new ids and texts, insert after `after`"""
    x = rd(f)
    nid = max(int(i) for i in re.findall(r'<p:cNvPr id="(\d+)"', x)) + 1
    new = []
    for name, text in zip(names, texts):
        s = shape_named(x, name).group(0)
        s = re.sub(r'<p:cNvPr id="\d+" name="[^"]*"', f'<p:cNvPr id="{nid}" name="{name} copy"', s, count=1)
        s = re.sub(r'(<a:off x="\d+" y=")(\d+)(")', lambda m: f'{m.group(1)}{int(m.group(2)) + round(dy_in * EMU)}{m.group(3)}', s, count=1)
        if text is not None:
            s = re.sub(r'(<a:t[^>]*>)[^<]*(</a:t>)', lambda m: m.group(1) + text + m.group(2), s, count=1)
        new.append(s); nid += 1
    a = shape_named(x, after)
    x = x[:a.end()] + ''.join(new) + x[a.end():]
    wr(f, x)


# ---- 1. new slide : copy of the reducer slide (slide17.xml = 15th in the deck) after slide6.xml
r = subprocess.run([sys.executable, os.path.join(SKILL, 'scripts', 'add_slide.py'), U, 'slide17.xml', '--after', 'slide6.xml'],
                   capture_output=True, text=True, encoding='utf-8', errors='replace')
print(r.stdout.strip(), r.stderr.strip())
NEW = re.search(r'(slide\d+\.xml) from', r.stdout).group(1)

# ---- 2. text
rep('slide1.xml', [('설치부터 8개 명령 사용법까지 — 화면 재현 포함 · 2026-10-06 기준 최신판',
                    '설치부터 8개 명령 사용법까지 — 화면 재현 포함 · v1.1 · 2026-11-15 기준 최신판')])
x = rd('slide1.xml'); t14 = shape_named(x, 'Text 14')
wr('slide1.xml', x[:t14.start()] + re.sub(r'<a:ext cx="\d+"', f'<a:ext cx="{9 * EMU}"', t14.group(0), count=1) + x[t14.end():])

rep('slide4.xml', [
    ('SPart-Installer.zip 하나로 관리자 권한 없이 전체 등록', 'SPart_Setup.exe 하나로 (또는 zip 의 install.bat) 관리자 권한 없이 전체 등록'),
    ('>압축 해제<', '>GstarCAD 닫기<'),
    ('아무 폴더에나 SPart-Installer.zip 압축을 풉니다.', '열려 있으면 설치가 닫힐 때까지 기다립니다.'),
    ('install.bat 더블클릭', 'SPart_Setup.exe 더블클릭'),
    ('검은 창이 뜨고 [OK] 메시지가 순서대로 표시됩니다.', '또는 zip 을 풀고 install.bat. 검은 창에 [OK] 가 차례로 뜹니다.'),
    ('>GstarCAD 재시작<', '>GstarCAD 시작<'),
    ('설치 폴더가 지원 파일 검색 경로에 자동 등록됩니다.', '설치 폴더(D:\\설계자료\\LISP)가 지원 경로에 등록됩니다.'),
    ('== Copying LISP files to ...\\SPart\\LISP ==', '== Copying LISP files to D:\\설계자료\\LISP =='),
    ('[OK] SPBolt.lsp', '[OK] ... (19개 파일)'),
    ('[OK] SPTap.lsp', '[OK] SPPreview.lsp'),
    ('Commands: SPPIPE / SPPROFILE / SPBOLT / SPTAP', 'Commands: SPPIPE / SPPROFILE / ... / SPCHAIN / SPART'),
])

rep('slide5.xml', [
    ('SP*.lsp / SP*.dcl / gcaddoc.lsp 를 한 폴더에 복사', 'SP*.lsp / SP*.dcl 19개(SPPreview.lsp 포함)를 한 폴더에 복사'),
    ('>GstarCAD 재시작<', '>AP 시작 세트에 9개 lsp 추가 → GstarCAD 재시작<'),
    ('SPPipe.lsp vX.X 로드 완료', 'SPPipe.lsp v3.3 로드 완료'),
    ('SPProfile.lsp vX.X 로드 완료', 'SPProfile.lsp v1.5 로드 완료'),
    ('SPBolt.lsp vX 로드 완료', 'SPBolt.lsp v1.2 로드 완료'),
    ('SPTap.lsp vX.X 로드 완료', 'SPTap.lsp v1.3 로드 완료'),
])
clone_below('slide5.xml', ['Shape 25', 'Text 26', 'Text 27'], 0.70,
            [None, '(findfile "SPPreview.lsp")', 'nil → 미리보기 칸이 검게만 보임'], after='Text 27')

rep('slide6.xml', [
    ('8개 명령 모두 동일한 5단계 — 도면형태는 항상 마지막에 선택', '8개 명령 모두 동일한 5단계 — 도면형태는 마지막에 고르고 미리보기로 확인'),
    ('<a:t>선택</a:t>', '<a:t>선택 + 미리보기</a:t>'),
    ('중심선은 적색, 은선은 노랑으로 8개 모듈 공통입니다.', '중심선 적색 · 은선 노랑 · 가는 실선 녹색 · 해칭 회색 — 8개 모듈 공통입니다.'),
])
clone_below('slide6.xml', ['Shape 25', 'Text 26'], 0.44,
            [None, '도면형태 창의 Preview 칸에 OK 때 만들어질 블록이 미리 그려집니다 (다음 장).'], after='Text 26')

# the new slide
rep(NEW, [
    ('>SPPIPE<', '>공통<'),
    ('배관류 — 신규 품목 (v2.9)', '도면형태 미리보기 (v1.1 신규)'),
    ('SPPIPE → PIPE Fitting → 1-2-11 Reducer(Concentric) → 대구경 100A → 소구경 50A → Side/Front/Section',
     '마지막 View Type 창에서 뷰 · 나사 · 길이를 바꾸면 OK 때 만들어질 블록이 바로 그려집니다 (8개 명령, 대화상자 10개)'),
    ('descr="fig_pipe_new.png"', 'descr="fig_preview.png"'),
])
x = rd(NEW)
cap = shape_named(x, 'TextBox 30'); body = shape_named(x, 'TextBox 31')
cap_new = set_texts(cap.group(0), ['※ 재현 화면 — SPBolt.dcl 항목과 시험 하네스가 기록한 실제 미리보기 그림 (육각볼트 M10, L60, 부분나사)'])
paras = ['미리보기는 이름 없는 임시 블록에 그렸다가 바로 지우므로 도면에는 아무것도 남지 않습니다. 색은 도면 색 그대로, 크기는 뷰마다 칸에 맞춰 키웁니다.',
         '볼트·관이음 창의 안내 줄은 뷰 이름과 실제 모양이 다를 때 설명합니다 (예: 평와셔 Front = 두께 방향 옆모습, 레듀서 Section = 작은 끝).',
         '그림이 빔: 길이 0 이하·문자 → "Length L must be greater than 0." / 20 m 초과 → "No preview: over 20 m". 미리보기만 끄려면 SPPreview.lsp 를 지우고 도면 다시 열기.']
body_new = set_texts(body.group(0), paras)
pic = shape_named(x, 'Picture 29')
h = 3795488; w = round(h * 1508 / 570); x0 = 640080 + (10881360 - w) // 2
pic_new = re.sub(r'<a:off x="\d+" y="(\d+)"/><a:ext cx="\d+" cy="\d+"/>', lambda m: f'<a:off x="{x0}" y="{m.group(1)}"/><a:ext cx="{w}" cy="{h}"/>', pic.group(0))
for old, new in sorted([(cap, cap_new), (body, body_new), (pic, pic_new)], key=lambda t: -t[0].start()):
    x = x[:old.start()] + new + x[old.end():]
wr(NEW, x)
rels = os.path.join(U, 'ppt', 'slides', '_rels', NEW + '.rels')
rx = open(rels, encoding='utf-8').read()
assert rx.count('../media/image1.png') == 1
open(rels, 'w', encoding='utf-8').write(rx.replace('../media/image1.png', '../media/image-pv.png'))

rep('slide10.xml', [('※ 재현 화면 — 드릴깊이 = 유효깊이+3P+0.3×드릴지름 자동 계산 결과',
                     '※ 재현 화면 — SPTap.lsp v1.3 실제 작도: 드릴깊이 = 유효깊이 + 3P + 0.3×드릴지름, 118° 원뿔 (ISO 6410)')])
rep('slide11.xml', [('※ 재현 화면 — KS B 0002 간략도법(da=d+2m, df=d-2.5m) 실제 계산값',
                     '※ 재현 화면 — KS B 0002 / ISO 2203 간략도법(da=d+2m, df=d-2.5m), 측면도 피치선 (v1.2)')])
rep('slide12.xml', [('※ 재현 화면 — 피치원 D=p/sin(180/N) 실제 계산값, 이끝/이뿌리원은 근사식',
                     '※ 재현 화면 — D=p/sin(180°/N), Da=p(0.6+cot(180°/N)) (ISO 606 범위), Df=D−dr (v1.2)')])
rep('slide14.xml', [('※ 재현 화면 — 피치 간격 롤러 반복 패턴, SPPipe 길이 패턴과 같은 방식',
                     '※ 재현 화면 — Side = 피치 간격 롤러 반복 / Section = 핀 위치 폭 단면, 롤러·링크판 해칭 (v1.2)')])

rep('slide17.xml', [('배관류 — 신규 품목 (v2.9)', '배관류 — 관이음 KS/JIS (v3.3)')])
x = rd('slide17.xml')
cap = shape_named(x, 'TextBox 30'); body = shape_named(x, 'TextBox 31')
cap_new = set_texts(cap.group(0), ['※ 재현 화면 — SPPipe.lsp v3.3 실제 작도 (레듀서 100A H 101.6, 캡 100A E 63.5 = KS B 1541 / JIS B 2311 표값)'])
body_new = set_texts(body.group(0), ['관이음: 180° 엘보(리턴벤드) 롱·숏 · 캡 · 레듀서 동심·편심(FOB). 레듀서·축소티는 그 규격의 KS/JIS 조합만 목록에 나옴 (175A·225A 는 직접입력).',
           '뷰: 레듀서 Front=대구경측 / Side=테이퍼 외형(길이 H) / Section=소구경측. 캡 Side=직관부+2:1 반타원 돔(길이 E), Section 비활성.',
           'v3.0~3.2: 캡 E·동등 티 C·축소티 M·레듀서 H 를 KS/JIS 표값으로, 180° 엘보 정면도 외곽선, 관 두께 250A 6.4·300A 7.0 (KS D 3507).'])
for old, new in sorted([(cap, cap_new), (body, body_new)], key=lambda t: -t[0].start()):
    x = x[:old.start()] + new + x[old.end():]
wr('slide17.xml', x)

rep('slide19.xml', [('BEARING류 — 유닛베어링 (v3.3)', 'BEARING류 — 유닛베어링 (v3.6)')])
x = rd('slide19.xml')
cap = shape_named(x, 'TextBox 30'); body = shape_named(x, 'TextBox 31')
cap_new = set_texts(cap.group(0), ['※ 재현 화면 — SPBearing.lsp v3.6 실제 작도 (UCP205 L140·A38·J105·H1 16·H36.5·H2 70·N13×N1 19, UCF205 L95·J70·N12)'])
body_new = set_texts(body.group(0), ['UCP·UCF·UCFL 18종(bore 12~90mm) 사용자 카탈로그 실측값 — v3.5 에서 CADMAS·FYH·Schaeffler 와 대조해 21칸 수정. 세 형식 모두 Front/Side/Top 3뷰.',
           'UCP 볼트 구멍은 장공(N1×N), UCF 는 정사각 배치 4구멍(간격 J), UCFL 은 오벌 플랜지(Side = 짧은축 H / Top = 긴축 L).',
           'A1·H1·H2·N1 은 제조사마다 1~2mm 다름 (이 표 = CADMAS·Schaeffler 계열) — 구매품 도면은 그 제조사 값과 대조.'])
for old, new in sorted([(cap, cap_new), (body, body_new)], key=lambda t: -t[0].start()):
    x = x[:old.start()] + new + x[old.end():]
wr('slide19.xml', x)

rep('slide20.xml', [
    ('모듈 버전 · 최근 변경 (2026-10-06 기준)', '모듈 버전 · 최근 변경 (2026-11-15 기준 · v1.1)'),
    ('SPPIPE  v2.9', 'SPPIPE  v3.3'),
    ('180° 엘보·캡·레듀서(동심/편심) 추가, 축소티 오류·측면도 수정', '관이음 KS/JIS 표값(캡·티·축소티·레듀서), 180° 엘보 정면도, 관 두께 KS D 3507'),
    ('SPPROFILE  v1.4', 'SPPROFILE  v1.5'),
    ('각형강관(STKR) 112종 추가', 'View Type 미리보기 (작도 변경 없음)'),
    ('SPBOLT  v1<', 'SPBOLT  v1.2<'),
    ('SPTAP  v1.1', 'SPTAP  v1.3'),
    ('SPGEAR / SPSPROCKET  v1<', 'SPGEAR v1.2 / SPSPROCKET v1.2<'),
    ('SPBEARING  v3.3', 'SPBEARING  v3.6'),
    ('UCP/UCF/UCFL 실측 카탈로그 반영, 3뷰, UCP 볼트 장공', '유닛 투상 수정(v3.4), 유닛 표 21칸 수정(v3.5, CADMAS 대조)'),
    ('SPCHAIN  v1 / SPART  v1', 'SPCHAIN v1.2 / SPART v1.1'),
    ('공통(전 모듈)', '공통 · SPPreview v1'),
    ('치수 표기 `40`→`4`, `1,6`(쉼표) 문제 수정 → 목록·블록 이름 정상화', 'View Type 미리보기, 블록 이름 = 작도 값 전부 (기존 블록 보호)'),
])
x = rd('slide20.xml')
t0 = shape_named(x, 'Text 0')          # the longer title needs the full content width (8 in -> 12.1 in)
x = x[:t0.start()] + re.sub(r'<a:ext cx="\d+"', f'<a:ext cx="{round(12.1 * EMU)}"', t0.group(0), count=1) + x[t0.end():]
it = iter(['스프링와셔 M3~M5 바깥지름 수정, 미리보기 안내 줄',
           '막힘구멍 118° 원뿔 · ISO 6410 표기, Rc 깊이 = ISO 7 기준길이',
           '측면도 피치선, 이뿌리선 가는 실선, 스프로킷 이끝원 ISO 606',
           '체인 단면도 = 폭 단면 · 쓰바키 표값 / SPART 재실행 오류 수정'])
n = x.count('(변경 없음) — 숫자 표기 버그만 수정')
if n != 4: sys.exit(f'slide20: {n} "변경 없음" rows, expected 4')
x = re.sub(re.escape('(변경 없음) — 숫자 표기 버그만 수정'), lambda m: next(it), x)
wr('slide20.xml', x)

rep('slide15.xml', [
    ('목록/블록 이름이 4x4x1,6 처럼 잘려서 나옴', 'View Type 미리보기 칸이 검게만 보임'),
    ('구버전 숫자 표기 버그 — 최신 SP*.lsp(2026-10-05 이후)로 교체', 'SPPreview.lsp 가 설치 폴더에 없음 — 다시 설치하거나 같은 폴더에 복사 후 도면 다시 열기'),
    ('SPart-Installer.zip의 install.bat으로 재설치', 'SPart_Setup.exe (또는 zip 의 install.bat)로 다시 설치'),
])
rep('slide16.xml', [
    ('배관·형강·볼트·TAP 모듈 상세 (규격 데이터 출처, 도면형태, 색상)', '배관·형강·볼트·TAP 모듈 상세 (규격 출처, 도면형태, 색상, 변경 이력)'),
    ('설치 스크립트 구조, exe 빌드 방법, 새 모듈 추가 방법', '설치·제거 스크립트, SPart_Setup.exe 만들기, 새 모듈 추가 방법'),
    ('다음 단계: 최신 SP*.lsp 로 교체 → 새 PC에서 install.bat 실행 → 8개 명령 테스트 → 결과 공유',
     '다음 단계: SPart_Setup.exe 로 설치 → SPART 로 8개 명령과 미리보기 확인 → 결과 공유'),
])

# ---- 3. figures
media = os.path.join(U, 'ppt', 'media')
for name in ('image-10-1.png', 'image-11-1.png', 'image-12-1.png', 'image-14-1.png', 'image1.png', 'image3.png', 'image-pv.png'):
    if name != 'image-pv.png' and not os.path.exists(os.path.join(media, name)): sys.exit(f'{name} not in the deck')
    shutil.copyfile(os.path.join(FIGS, name), os.path.join(media, name))

# ---- 4. page numbers in deck order (footer text box at x 11.03 in)
pres = open(os.path.join(U, 'ppt', 'presentation.xml'), encoding='utf-8').read()
prels = open(os.path.join(U, 'ppt', '_rels', 'presentation.xml.rels'), encoding='utf-8').read()
rid = {}
for m in re.finditer(r'<Relationship [^>]*>', prels):
    a = dict(re.findall(r'(\w+)="([^"]*)"', m.group(0)))
    if a.get('Target', '').startswith('slides/'): rid[a['Id']] = a['Target'][7:]
order = [rid[r] for r in re.findall(r'<p:sldId [^>]*r:id="(rId\d+)"', pres)]
for i, f in enumerate(order, 1):
    x = rd(f)
    foot = [s for s in shapes(x) if re.search(r'<a:off x="1008\d{4}" y="647\d{4}"/>', s.group(0))
            and re.search(r'<a:t>\d\d</a:t>', s.group(0))]
    if i == 1: continue
    if len(foot) != 1: sys.exit(f'{f} (#{i}): {len(foot)} page number boxes')
    s = foot[0]
    x = x[:s.start()] + re.sub(r'<a:t>\d\d</a:t>', f'<a:t>{i:02d}</a:t>', s.group(0)) + x[s.end():]
    wr(f, x)
print('deck order:', ' '.join(order))

# ---- 5. zip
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
