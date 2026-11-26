import sys, math, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Arc, Circle, Ellipse
COL = {None: 'black', 1: 'red', 2: '#c8a000', 3: 'green', 8: 'gray'}

def bulge_pts(p, q, b, n=16):
    if abs(b) < 1e-12: return [p, q]
    th = 4 * math.atan(b); c = math.dist(p, q); r = c / (2 * math.sin(th / 2))
    mx, my = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
    d = r * math.cos(th / 2); ang = math.atan2(q[1] - p[1], q[0] - p[0])
    cx, cy = mx - d * math.sin(ang) * (1 if b > 0 else 1), my + d * math.cos(ang)
    a1 = math.atan2(p[1] - cy, p[0] - cx)
    return [(cx + abs(r) * math.cos(a1 + th * i / n), cy + abs(r) * math.sin(a1 + th * i / n)) for i in range(n + 1)]

def plot(ax, ents, title):
    for e in ents:
        t = e.get(0); c = COL.get(e.get(62), 'blue'); lw = 0.6 if e.get(62) else 1.0
        if t == 'LINE': ax.plot([e[10][0], e[11][0]], [e[10][1], e[11][1]], color=c, lw=lw)
        elif t == 'CIRCLE': ax.add_patch(Circle(e[10][:2], e[40], fill=False, color=c, lw=lw))
        elif t == 'ARC': ax.add_patch(Arc(e[10][:2], 2 * e[40], 2 * e[40], theta1=math.degrees(e[50]), theta2=math.degrees(e[51]), color=c, lw=lw))
        elif t == 'ELLIPSE':
            # partial ellipses (41/42 parameters) are sampled; minor = ratio * major rotated +90 deg
            cx, cy = e[10][:2]; mj = e[11]; k = e[40]
            p1 = e.get(41, 0.0); p2 = e.get(42, 2 * math.pi)
            if p2 <= p1: p2 += 2 * math.pi
            mn = (-mj[1] * k, mj[0] * k)
            ps = [p1 + (p2 - p1) * i / 96 for i in range(97)]
            ax.plot([cx + mj[0] * math.cos(p) + mn[0] * math.sin(p) for p in ps],
                    [cy + mj[1] * math.cos(p) + mn[1] * math.sin(p) for p in ps], color=c, lw=lw)
        elif t == 'LWPOLYLINE':
            v = e['verts']; b = e['bulges']; n = len(v); pts = []
            segs = n if e.get(70) == 1 else n - 1
            for i in range(segs):
                pts += bulge_pts(v[i], v[(i + 1) % n], b[i])
            ax.plot([p[0] for p in pts], [p[1] for p in pts], color=c, lw=lw)
    ax.set_aspect('equal'); ax.autoscale(); ax.set_title(title, fontsize=8); ax.tick_params(labelsize=6); ax.grid(alpha=0.2)

