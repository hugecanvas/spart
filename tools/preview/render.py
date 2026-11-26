# Independent reference renderer for the View Type preview harness.
# Draws the entities of the block the command would build (as minilisp records them) into the same image-tile
# frame SPPreview.lsp uses (same margin, same "fit and centre" rule, y down, rounded pixels), so the preview the
# LISP drew and the real block can be compared pixel by pixel. Written apart from SPPreview.lsp on purpose: other
# arc step (1 deg), own bulge and ellipse maths. A shared mistake is unlikely to give the same pixels twice.
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

MARGIN = 6
STEP = math.radians(1.0)
ACI = {0: (0, 0, 0), 1: (255, 0, 0), 2: (255, 255, 0), 3: (0, 255, 0), 4: (0, 255, 255), 5: (0, 0, 255),
       6: (255, 0, 255), 7: (255, 255, 255), 8: (128, 128, 128), 9: (192, 192, 192)}


def colour(e):
    c = e.get(62)
    return 7 if c in (None, 0, 256) else c


def arc_pts(c, r, a1, a2):
    while a2 < a1: a2 += 2 * math.pi
    n = max(1, math.ceil((a2 - a1) / STEP))
    return [(c[0] + r * math.cos(a1 + (a2 - a1) * i / n), c[1] + r * math.sin(a1 + (a2 - a1) * i / n)) for i in range(n + 1)]


def bulge_pts(p1, p2, b):
    """arc p1 -> p2, included angle 4 atan(b) (+ counter-clockwise). centre = chord midpoint + r cos(|th|/2) along
    the normal on the left of the chord (counter-clockwise) or the right (clockwise)"""
    th = 4 * math.atan(b)
    dx, dy = p2[0] - p1[0], p2[1] - p1[1]
    ch = math.hypot(dx, dy)
    if ch == 0 or b == 0: return [p2]
    r = ch / (2 * math.sin(abs(th) / 2))
    sgn = 1 if b > 0 else -1
    nx, ny = -dy / ch * sgn, dx / ch * sgn
    d = r * math.cos(abs(th) / 2)
    c = ((p1[0] + p2[0]) / 2 + nx * d, (p1[1] + p2[1]) / 2 + ny * d)
    a1 = math.atan2(p1[1] - c[1], p1[0] - c[0])
    n = max(1, math.ceil(abs(th) / STEP))
    return [(c[0] + r * math.cos(a1 + th * i / n), c[1] + r * math.sin(a1 + th * i / n)) for i in range(1, n + 1)]


def ellipse_pts(e):
    c, mj, k = e[10], e[11], e[40]
    p1, p2 = e.get(41, 0.0), e.get(42, 2 * math.pi)
    if p2 <= p1: p2 += 2 * math.pi
    mn = (-k * mj[1], k * mj[0])
    n = max(1, math.ceil((p2 - p1) / STEP))
    out = []
    for i in range(n + 1):
        p = p1 + (p2 - p1) * i / n
        out.append((c[0] + mj[0] * math.cos(p) + mn[0] * math.sin(p), c[1] + mj[1] * math.cos(p) + mn[1] * math.sin(p)))
    return out


def polylines(ents):
    """[(colour, [(x, y), ...]), ...] in drawing units"""
    out = []
    for e in ents:
        t = e.get(0)
        if t == 'LINE': out.append((colour(e), [tuple(e[10][:2]), tuple(e[11][:2])]))
        elif t == 'CIRCLE': out.append((colour(e), arc_pts(e[10], e[40], 0.0, 2 * math.pi)))
        elif t == 'ARC': out.append((colour(e), arc_pts(e[10], e[40], e[50], e[51])))
        elif t == 'ELLIPSE': out.append((colour(e), ellipse_pts(e)))
        elif t == 'LWPOLYLINE':
            vs = [tuple(v[:2]) for v in e['verts']]; bs = e['bulges']; closed = int(e.get(70, 0)) & 1
            pts = [vs[0]] if vs else []
            for i in range(len(vs) if closed else len(vs) - 1):
                p1, p2 = vs[i], vs[(i + 1) % len(vs)]
                pts += bulge_pts(p1, p2, bs[i]) if bs[i] else [p2]
            out.append((colour(e), pts))
    return out


def fit(polys, w, h, m=MARGIN):
    """pixel segments (x1, y1, x2, y2, colour) - the frame rule of SPV:Paint"""
    pts = [p for _, ps in polys for p in ps]
    if not pts: return []
    minx = min(p[0] for p in pts); maxx = max(p[0] for p in pts)
    miny = min(p[1] for p in pts); maxy = max(p[1] for p in pts)
    bw, bh, aw, ah = maxx - minx, maxy - miny, w - 2 * m, h - 2 * m
    if bw > 1e-9 and bh > 1e-9: s = min(aw / bw, ah / bh)
    elif bw > 1e-9: s = aw / bw
    elif bh > 1e-9: s = ah / bh
    else: s = 1.0
    ox = (w - s * bw) / 2 - s * minx
    oy = (h + s * bh) / 2 + s * miny
    segs = []
    for c, ps in polys:
        prev = None
        for x, y in ps:
            q = (math.floor(ox + s * x + 0.5), math.floor(oy - s * y + 0.5))
            if prev and prev != q: segs.append((prev[0], prev[1], q[0], q[1], c))
            prev = q
    return segs


def reference(ents, w, h): return fit(polylines(ents), w, h)


def mask(segs, w, h, only=None):
    im = Image.new('L', (w, h), 0); d = ImageDraw.Draw(im)
    for x1, y1, x2, y2, c in segs:
        if only is None or c == only: d.line([(x1, y1), (x2, y2)], fill=255, width=1)
    return im


def lit(im): return im.histogram()[255]


def cover(a, b):
    """share of a's lit pixels that are within 1 px of a lit pixel of b"""
    na = lit(a)
    if na == 0: return 1.0 if lit(b) == 0 else 0.0
    return lit(ImageChops.multiply(a, b.filter(ImageFilter.MaxFilter(3)))) / na


def compare(pv, ref, w, h):
    """A = preview covered by the block, B = block covered by the preview, per colour as well (colours with
    at least 30 lit pixels on either side)"""
    a, b = mask(pv, w, h), mask(ref, w, h)
    out = dict(A=cover(a, b), B=cover(b, a), px_pv=lit(a), px_ref=lit(b), colours={})
    for c in sorted({s[4] for s in pv} | {s[4] for s in ref}):
        ca, cb = mask(pv, w, h, c), mask(ref, w, h, c)
        if max(lit(ca), lit(cb)) >= 30:
            out['colours'][c] = (round(cover(ca, cb), 4), round(cover(cb, ca), 4))
    out['colour_min'] = min([min(v) for v in out['colours'].values()] or [1.0])
    return out


def picture(segs, w, h):
    im = Image.new('RGB', (w, h), (0, 0, 0)); d = ImageDraw.Draw(im)
    for x1, y1, x2, y2, c in segs: d.line([(x1, y1), (x2, y2)], fill=ACI.get(c, (200, 200, 200)), width=1)
    return im
