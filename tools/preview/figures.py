# Figures for SPart_사용매뉴얼.pptx, drawn from the modules' own drawing functions (moai spart-0ftk.5uv).
#   python figures.py <src dir (UTF-8 lsp)> <results.pkl of a harness run> <out dir>
#   python figures.py --schedule <src dir> <out png>      (v1.2 : SPPIPE schedule slide figure only)
# Each module figure runs XXX:DrawByType with the arguments the command would pass (same interpreter the preview
# harness uses), turns the block's entities into polylines (render.polylines) and draws them on the deck's dark
# background - outlines thick, coloured lines (centre red, hidden yellow, thin green, hatch grey) thin. Views of
# one figure share one scale, like a drawing sheet. The preview figure shows the SPBOLT View Type dialog with the
# preview vectors the harness recorded for "HB M10 L60 PT (real partial)".
import sys, os, pickle, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE)); sys.path.insert(0, HERE)
import minilisp as M
import render as R
from PIL import Image, ImageDraw, ImageFont

BG = (28, 33, 43)
INK = {7: (232, 234, 238), 1: (232, 74, 74), 2: (240, 200, 40), 3: (70, 200, 130), 8: (140, 146, 156)}
LABEL = (200, 206, 216)
TITLE = (240, 242, 245)
FONT = 'C:/Windows/Fonts/malgun.ttf'
SS = 2                                  # supersampling, the figure is drawn twice as large and scaled down


def font(px): return ImageFont.truetype(FONT, px * SS)


def entities(src, module, args):
    I = M.new()
    I.run(open(os.path.join(src, module + '.lsp'), encoding='utf-8').read())
    I.ents = []
    I.call(I.g[{'SPTap': 'tap:drawbytype', 'SPGear': 'ger:drawbytype', 'SPSprocket': 'spk:drawbytype',
                'SPChain': 'chn:drawbytype', 'SPPipe': 'pipe:drawbytype', 'SPBearing': 'brg:drawbytype',
                'SPBolt': 'blt:drawbytype'}[module]], args)
    return R.polylines(list(I.ents))


def bbox(polys):
    xs = [p[0] for _, pts in polys for p in pts]; ys = [p[1] for _, pts in polys for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def figure(path, size, title, panels, src, gap=70, label_px=22, title_px=34):
    """panels: [(module, args, label)] drawn left to right at one scale"""
    W, H = size
    im = Image.new('RGB', (W * SS, H * SS), BG)
    d = ImageDraw.Draw(im)
    top = 0
    if title:
        f = font(title_px)
        tw = d.textlength(title, font=f)
        d.text(((W * SS - tw) / 2, 14 * SS), title, font=f, fill=TITLE)
        top = title_px + 30
    geo = [entities(src, m, a) for m, a, _ in panels]
    boxes = [bbox(g) for g in geo]
    margin = 40
    avail_w = W - 2 * margin - gap * (len(panels) - 1)
    avail_h = H - top - margin - (label_px + 22)
    s = min(avail_w / sum(b[2] - b[0] for b in boxes), avail_h / max(b[3] - b[1] for b in boxes))
    widths = [(b[2] - b[0]) * s for b in boxes]
    x = margin + (avail_w - sum(widths)) / 2
    mid_y = top + label_px + 22 + avail_h / 2
    fl = font(label_px)
    for (m, a, label), g, b, w in zip(panels, geo, boxes, widths):
        h = (b[3] - b[1]) * s
        ox, oy = x - b[0] * s, mid_y + h / 2 + b[1] * s       # drawing y up -> image y down
        for col, pts in g:
            xy = [((ox + px * s) * SS, (oy - py * s) * SS) for px, py in pts]
            thick = 3 if col == 7 else 2
            if len(xy) > 1:
                d.line(xy, fill=INK.get(col, INK[7]), width=thick * SS, joint='curve')
        tw = d.textlength(label, font=fl)
        d.text(((x + w / 2) * SS - tw / 2, (mid_y - h / 2 - label_px - 16) * SS), label, font=fl, fill=LABEL)
        x += w + gap
    im.resize((W, H), Image.LANCZOS).save(path)
    print('wrote', os.path.basename(path), size)


# ---------------------------------------------------------------- preview slide: dialog + three tiles
TILE = (322, 192)
ACI = {7: (255, 255, 255), 1: (255, 0, 0), 2: (255, 255, 0), 3: (0, 255, 0), 8: (128, 128, 128)}
DLG_BG, DLG_EDGE, DLG_TEXT, DLG_HEAD = (240, 240, 240), (160, 160, 160), (20, 20, 20), (255, 255, 255)


def tile_image(pv, scale):
    im = Image.new('RGB', (TILE[0] * scale, TILE[1] * scale), (0, 0, 0))
    d = ImageDraw.Draw(im)
    for x1, y1, x2, y2, c in pv:
        d.line([(x1 * scale + scale / 2, y1 * scale + scale / 2), (x2 * scale + scale / 2, y2 * scale + scale / 2)],
               fill=ACI.get(c, ACI[7]), width=max(1, scale - 1))
    return im


def group_label(d, x, y, text, f, colour=DLG_TEXT):
    """boxed_column label: the text interrupts the frame line, like the DCL group box"""
    w = d.textlength(text, font=f)
    d.rectangle([x - 2, y - 2, x + w + 2, y + 18 * SS], fill=DLG_BG)
    d.text((x, y), text, font=f, fill=colour)


def radio(d, x, y, on, text, f, k):
    r = 7 * k
    d.ellipse([x, y - r, x + 2 * r, y + r], outline=(90, 90, 90), width=k, fill=(255, 255, 255))
    if on: d.ellipse([x + 4 * k, y - 3 * k, x + 2 * r - 4 * k, y + 3 * k], fill=(30, 30, 30))
    d.text((x + 2 * r + 8 * k, y - 11 * k), text, font=f, fill=DLG_TEXT)


def preview_figure(path, size, recs):
    """recs: {'F': (pv, note), 'S2': ..., 'T2': ...} of one bolt case"""
    W, H = size
    k = SS
    im = Image.new('RGB', (W * k, H * k), BG)
    d = ImageDraw.Draw(im)
    f, fb, fs = font(15), font(16), font(14)
    # dialog (left), sized from the DCL: 46 x 16 image tile = 322 x 192 px in GstarCAD
    dx, dy, dw = 30 * k, 18 * k, 470 * k
    dh = (H - 34) * k
    d.rectangle([dx, dy, dx + dw, dy + dh], fill=DLG_BG, outline=DLG_EDGE, width=k)
    d.rectangle([dx, dy, dx + dw, dy + 32 * k], fill=DLG_HEAD, outline=DLG_EDGE, width=k)
    d.text((dx + 12 * k, dy + 6 * k), 'SPBOLT - Final Step : View Type', font=fb, fill=DLG_TEXT)
    y = dy + 40 * k
    d.text((dx + 14 * k, y), 'HEX BOLT  M10', font=f, fill=DLG_TEXT)
    y += 30 * k
    d.rectangle([dx + 12 * k, y, dx + dw - 12 * k, y + 84 * k], outline=DLG_EDGE, width=k)
    group_label(d, dx + 20 * k, y - 10 * k, ' View Type ', fs)
    for i, (key, text) in enumerate([('F', 'Front - 3 flats visible (height = across corners)'),
                                     ('S2', 'Side  - 2 flats visible (height = across flats)'),
                                     ('T2', 'Top   - head / axial end view')]):
        radio(d, dx + 24 * k, y + (18 + 24 * i) * k, key == 'F', text, f, k)
    y += 96 * k
    d.rectangle([dx + 12 * k, y, dx + dw - 12 * k, y + 38 * k], outline=DLG_EDGE, width=k)
    group_label(d, dx + 20 * k, y - 10 * k, ' Thread (bolt only) ', fs)
    radio(d, dx + 24 * k, y + 20 * k, True, 'Partial Thread', f, k)
    radio(d, dx + 210 * k, y + 20 * k, False, 'Full Thread', f, k)
    y += 50 * k
    d.text((dx + 14 * k, y + 3 * k), 'Length L under head (mm)', font=f, fill=DLG_TEXT)
    d.rectangle([dx + 230 * k, y, dx + 330 * k, y + 26 * k], fill=(255, 255, 255), outline=(120, 120, 120), width=k)
    d.text((dx + 238 * k, y + 3 * k), '60', font=f, fill=DLG_TEXT)
    y += 40 * k
    box_h = TILE[1] + 44
    d.rectangle([dx + 12 * k, y, dx + dw - 12 * k, y + box_h * k], outline=(0, 120, 215), width=2 * k)
    group_label(d, dx + 20 * k, y - 10 * k, ' Preview (selected view) ', fs, (0, 90, 180))
    tx = dx + (dw - TILE[0] * k) // 2
    im.paste(tile_image(recs['F'][0], k), (tx, y + 12 * k))
    d.text((tx, y + (TILE[1] + 16) * k), recs['F'][1], font=fs, fill=DLG_TEXT)
    y += (box_h + 12) * k
    for i, t in enumerate(('OK', 'Cancel')):
        bx = dx + dw - (190 - 92 * i) * k
        d.rectangle([bx, y, bx + 84 * k, y + 28 * k], fill=(225, 225, 225), outline=(120, 120, 120), width=k)
        tw = d.textlength(t, font=f)
        d.text((bx + 42 * k - tw / 2, y + 4 * k), t, font=f, fill=DLG_TEXT)
    # three tiles (right): what the preview shows for each view button
    fl = font(17)
    sc = 1.0
    tw_, th_ = int(TILE[0] * sc), int(TILE[1] * sc)
    right = W - (dx + dw) // k                                # free width right of the dialog, centre the 2 x 2 block
    rx = dx + dw + max(40, (right - (2 * tw_ + 40)) // 2) * k
    cols = [(rx, 40), (rx + (tw_ + 40) * k, 40), (rx, 40 + th_ + 92)]
    for (key, label), (cx, cy) in zip([('F', 'Front'), ('S2', 'Side'), ('T2', 'Top')], cols):
        pv, note = recs[key]
        t = tile_image(pv, k).resize((tw_ * k, th_ * k), Image.LANCZOS)
        im.paste(t, (cx, cy * k))
        d.rectangle([cx, cy * k, cx + tw_ * k, cy * k + th_ * k], outline=(90, 98, 112), width=k)
        d.text((cx, (cy - 26) * k), f'{label} 버튼을 누르면', font=fl, fill=LABEL)
        d.text((cx, (cy + th_ + 6) * k), note, font=font(13), fill=LABEL)
    # legend for the free slot (bottom right)
    lx, ly = rx + (tw_ + 40) * k, (40 + th_ + 92) * k
    lines = [('OK 를 누르면 만들어질 블록과 같은 그림', TITLE),
             ('부분/전체나사 · 길이를 바꿔도 바로 다시 그림', LABEL),
             ('길이 0 · 문자 → 빈 그림 + 오류 문구, OK 막힘', LABEL),
             ('20 m 초과 → 그림 생략, 블록은 입력대로', LABEL),
             ('도면에는 아무것도 남지 않음 (임시 블록 삭제)', LABEL)]
    for i, (t, c) in enumerate(lines):
        d.text((lx, ly + (8 + 30 * i) * k), ('• ' if i else '') + t, font=font(16), fill=c)
    im.resize((W, H), Image.LANCZOS).save(path)
    print('wrote', os.path.basename(path), size)


# ---------------------------------------------------------------- schedule slide (v1.2): dialog + three pipe sections
def schedule_figure(path, size, src, size_name='100A', pick='SCH40', sections=('SPP', 'SCH40', 'SCH160')):
    """left: the SPPIPE schedule list (pipe_schlist) as the module fills it for one size, `pick` selected;
    right: the pipe Section block of that size for three schedules, drawn by PIPE:DrawByType at one scale"""
    I = M.new()
    I.run(open(os.path.join(src, 'SPPipe.lsp'), encoding='utf-8').read())
    rows = I.call(I.g['pipe:schrows'], [[size_name]])
    labels = [I.call(I.g['pipe:schlabel'], [r]) for r in rows]
    od = next(r for r in I.g['*pipe-data*'] if r[0] == size_name)[1]
    num = lambda v: I.call(I.g['pipe:num->str'], [v])
    title = f'{I.call(I.g["pipe:typeinfo"], ["P"])[4]}  2/2 : SCHEDULE  ({size_name}, OD {num(od)})'
    W, H = size
    k = SS
    im = Image.new('RGB', (W * k, H * k), BG)
    d = ImageDraw.Draw(im)
    f, fb, fs = font(15), font(16), font(14)
    # dialog (left), like the DCL : title text, list_box with its label, OK / Cancel
    row_h = 24
    dx, dy, dw = 30 * k, 18 * k, 520 * k
    dh = (32 + 40 + 26 + row_h * len(labels) + 16 + 50) * k
    dy = ((H * k) - dh) // 2
    d.rectangle([dx, dy, dx + dw, dy + dh], fill=DLG_BG, outline=DLG_EDGE, width=k)
    d.rectangle([dx, dy, dx + dw, dy + 32 * k], fill=DLG_HEAD, outline=DLG_EDGE, width=k)
    d.text((dx + 12 * k, dy + 6 * k), 'SPPIPE - Select Schedule (Wall Thickness)', font=fb, fill=DLG_TEXT)
    y = dy + 42 * k
    d.text((dx + 14 * k, y), title, font=f, fill=DLG_TEXT)
    y += 32 * k
    d.text((dx + 14 * k, y), 'Available Schedules  (t = wall thickness, mm)', font=fs, fill=DLG_TEXT)
    y += 22 * k
    lx0, lx1 = dx + 14 * k, dx + dw - 14 * k
    d.rectangle([lx0, y, lx1, y + (row_h * len(labels) + 8) * k], fill=(255, 255, 255), outline=(120, 120, 120), width=k)
    for i, (r, t) in enumerate(zip(rows, labels)):
        ry = y + (4 + row_h * i) * k
        on = r[0] == pick
        if on: d.rectangle([lx0 + 2 * k, ry, lx1 - 2 * k, ry + row_h * k], fill=(0, 120, 215))
        d.text((lx0 + 8 * k, ry + 2 * k), t, font=f, fill=(255, 255, 255) if on else DLG_TEXT)
    y += (row_h * len(labels) + 8 + 14) * k
    for i, t in enumerate(('OK', 'Cancel')):
        bx = dx + dw - (190 - 92 * i) * k
        d.rectangle([bx, y, bx + 84 * k, y + 28 * k], fill=(225, 225, 225), outline=(120, 120, 120), width=k)
        tw = d.textlength(t, font=f)
        d.text((bx + 42 * k - tw / 2, y + 4 * k), t, font=f, fill=DLG_TEXT)
    # three sections (right) at one scale, the labels give schedule and t from the same rows the list shows
    th = {r[0]: r[1][0] for r in rows}
    geo = [entities(src, 'SPPipe', ['P', 'S2', [od, th[s]], None]) for s in sections]
    boxes = [bbox(g) for g in geo]
    x0 = (dx + dw) / k + 60
    gap, top, label_px = 50, 92, 20
    avail_w = W - x0 - 30 - gap * (len(sections) - 1)
    avail_h = H - top - 70
    s = min(avail_w / sum(b[2] - b[0] for b in boxes), avail_h / max(b[3] - b[1] for b in boxes))
    widths = [(b[2] - b[0]) * s for b in boxes]
    head = f'{size_name} 관 Section — OD {num(od)} 같고 두께 t 만 다름'
    fh = font(22)
    d.text((x0 * k + (W - x0 - 30) * k / 2 - d.textlength(head, font=fh) / 2, 34 * k), head, font=fh, fill=TITLE)
    x = x0 + (avail_w - sum(widths)) / 2
    mid_y = top + avail_h / 2
    fl = font(label_px)
    for sch, g, b, w in zip(sections, geo, boxes, widths):
        h = (b[3] - b[1]) * s
        ox, oy = x - b[0] * s, mid_y + h / 2 + b[1] * s
        for col, pts in g:
            xy = [((ox + px * s) * k, (oy - py * s) * k) for px, py in pts]
            if len(xy) > 1:
                d.line(xy, fill=INK.get(col, INK[7]), width=(3 if col == 7 else 2) * k, joint='curve')
        label = f'{sch}   t {num(th[sch])}'
        d.text(((x + w / 2) * k - d.textlength(label, font=fl) / 2, (mid_y + h / 2 + 16) * k), label, font=fl,
               fill=TITLE if sch == pick else LABEL)
        x += w + gap
    im.resize((W, H), Image.LANCZOS).save(path)
    print('wrote', os.path.basename(path), size, '| list:', ' / '.join(labels))


def main():
    if sys.argv[1] == '--schedule':
        # python figures.py --schedule <src dir> <out png>   (SPart v1.2 deck, schedule slide only)
        schedule_figure(sys.argv[3], (1508, 526), sys.argv[2])
        return
    src, pkl, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    tap = [10, 1.5, 8.5]
    figure(os.path.join(out, 'image-10-1.png'), (1435, 743), 'SPTAP — M10 Tap, Blind Hole (v1.3)',
           [('SPTap', ['S2', tap, 30.0, True, 15.0, True, None], 'Section (M10 막힘, 유효깊이 15, 118° 드릴 끝)'),
            ('SPTap', ['T2', tap, 30.0, True, 15.0, True, None], 'Top (입구)')], src, gap=150)
    gear = [2.0, 20, 20.0, 10.0]
    figure(os.path.join(out, 'image-11-1.png'), (1154, 778), 'SPGEAR — Spur Gear m2 z20 (v1.2)',
           [('SPGear', ['F', gear], 'Front (축 방향)'), ('SPGear', ['S2', gear], 'Side (폭 방향, 피치선)')], src, gap=160)
    spk = [15.875, 10.16, 20, 10.0, 0.0]
    figure(os.path.join(out, 'image-12-1.png'), (1034, 778), 'SPSPROCKET — No.50 N20 (v1.2)',
           [('SPSprocket', ['F', spk], 'Front (축 방향)'), ('SPSprocket', ['S2', spk], 'Side (폭 방향)')], src, gap=150)
    chn = [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6]
    figure(os.path.join(out, 'image-14-1.png'), (1459, 778), 'SPCHAIN — No.50 (p15.875, v1.2)',
           [('SPChain', ['T2', chn, 80.0], 'Side (반복 패턴, L=80)'),
            ('SPChain', ['S2', chn, 80.0], 'Section (핀 위치 폭 단면)')], src, gap=150)
    figure(os.path.join(out, 'image1.png'), (1508, 526), None,
           [('SPPipe', ['RED', 'S2', [114.3, 4.5, 60.5, 3.65, 101.6], None], 'RED 100Ax50A  Side (H 101.6)'),
            ('SPPipe', ['ERED', 'S2', [114.3, 4.5, 60.5, 3.65, 101.6], None], 'ERED 100Ax50A  Side (FOB)'),
            ('SPPipe', ['CAP', 'S2', [114.3, 4.5, 63.5], None], 'CAP 100A  Side (E 63.5)')], src, gap=110)
    ucp = [25, 140, 38, 105, 16, 36.5, 13, 19, 70, 34.1, 14.3]
    ucf = [25, 95, 27.0, 70, 14, 16, 12, 35.7, 34.1, 14.3]
    figure(os.path.join(out, 'image3.png'), (1508, 526), None,
           [('SPBearing', ['UCP', 'F', ucp], 'UCP205  Front'),
            ('SPBearing', ['UCP', 'T2', ucp], 'UCP205  Top (slot bolt holes)'),
            ('SPBearing', ['UCF', 'F', ucf], 'UCF205  Front (4-bolt, J 70)')], src, gap=90)
    d = pickle.load(open(pkl, 'rb'))
    recs = {r['view']: (r['pv'], r['note']) for r in d['results']
            if r['module'] == 'SPBolt' and r['case'] == 'HB M10 L60 PT (real partial)'}
    preview_figure(os.path.join(out, 'image-pv.png'), (1508, 570), recs)


if __name__ == '__main__':
    main()
