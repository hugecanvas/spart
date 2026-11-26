import sys, math, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Arc, Circle, Ellipse
D, out = sys.argv[1], sys.argv[2]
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
            a = math.hypot(*e[11][:2]); ax.add_patch(Ellipse(e[10][:2], 2 * a, 2 * a * e[40], angle=math.degrees(math.atan2(e[11][1], e[11][0])), fill=False, color=c, lw=lw))
        elif t == 'LWPOLYLINE':
            v = e['verts']; b = e['bulges']; n = len(v); pts = []
            segs = n if e.get(70) == 1 else n - 1
            for i in range(segs):
                pts += bulge_pts(v[i], v[(i + 1) % n], b[i])
            ax.plot([p[0] for p in pts], [p[1] for p in pts], color=c, lw=lw)
    ax.set_aspect('equal'); ax.autoscale(); ax.set_title(title, fontsize=8); ax.tick_params(labelsize=6); ax.grid(alpha=0.2)

def load(f):
    I = M.new(); I.run(open(f'{D}/{f}.lsp', encoding='utf-8').read()); return I

def g(I, fn, *a):
    I.ents = []; I.call(I.g[fn.lower()], list(a)); return list(I.ents)

cases = []
I = load('SPBearing'); r = [x for x in I.g['*brg-ucp*'] if x[0] == 'UCP205'][0][1:]
cases += [('UCP205 Front', g(I, 'BRG:DrawByType', 'UCP', 'F', r)), ('UCP205 Side', g(I, 'BRG:DrawByType', 'UCP', 'S2', r)), ('UCP205 Top', g(I, 'BRG:DrawByType', 'UCP', 'T2', r))]
r = [x for x in I.g['*brg-ucfl*'] if x[0] == 'UCFL205'][0][1:]
cases += [('UCFL205 Front', g(I, 'BRG:DrawByType', 'UCFL', 'F', r)), ('UCFL205 Side', g(I, 'BRG:DrawByType', 'UCFL', 'S2', r)), ('UCFL205 Top', g(I, 'BRG:DrawByType', 'UCFL', 'T2', r))]
r = [x for x in I.g['*brg-ucf*'] if x[0] == 'UCF205'][0][1:]
cases += [('UCF205 Front (J=70)', g(I, 'BRG:DrawByType', 'UCF', 'F', r)), ('UCF205 Side', g(I, 'BRG:DrawByType', 'UCF', 'S2', r))]
I = load('SPTap')
cases += [('TAP M10 blind Section', g(I, 'TAP:DrawByType', 'S2', [10, 1.5, 8.5], 30.0, True, 15.0, True, True)), ('TAP M10 Top', g(I, 'TAP:DrawByType', 'T2', [10, 1.5, 8.5], 30.0, True, 15.0, True, False))]
I = load('SPPipe'); r = [x for x in I.g['*pipe-elbow-90lr*'] if x[0] == '50A'][0][1:]
cases += [('EL180L 50A Front', g(I, 'PIPE:DrawByType', 'EL180L', 'F', r, 0.0)), ('EL180L 50A Side', g(I, 'PIPE:DrawByType', 'EL180L', 'S2', r, 0.0)),
          ('EL45L 50A Front', g(I, 'PIPE:DrawByType', 'EL45L', 'F', [x for x in I.g['*pipe-elbow-45lr*'] if x[0] == '50A'][0][1:], 0.0)),
          ('EL45L 50A Side', g(I, 'PIPE:DrawByType', 'EL45L', 'S2', [x for x in I.g['*pipe-elbow-45lr*'] if x[0] == '50A'][0][1:], 0.0))]
I = load('SPBolt'); r = [x for x in I.g['*blt-hexbolt*'] if x[0] == 'M12'][0][1:]
cases += [('HB M12x50 Front', g(I, 'BLT:DrawByType', 'HB', 'F', r, 50.0, None)), ('HB M12 Side', g(I, 'BLT:DrawByType', 'HB', 'S2', r, 50.0, None)), ('HB M12 Top', g(I, 'BLT:DrawByType', 'HB', 'T2', r, 50.0, None))]
I = load('SPGear'); cases += [('Gear m2 z20 Front', g(I, 'GER:DrawByType', 'F', [2, 20, 20, 15])), ('Gear m2 z20 Side', g(I, 'GER:DrawByType', 'S2', [2, 20, 20, 15]))]
I = load('SPChain'); r = I.g['*chn-chain*'][2][1:]
cases += [('Chain #40 Side', g(I, 'CHN:DrawByType', 'F', r, 60.0)), ('Chain #40 Section', g(I, 'CHN:DrawByType', 'S2', r, 60.0))]
I = load('SPProfile')
cases += [('Angle 75x75x9 Section', g(I, 'STL:DrawByType', 'AN', 'S2', [75, 75, 9], 200.0)), ('Angle Front', g(I, 'STL:DrawByType', 'AN', 'F', [75, 75, 9], 200.0)), ('Angle Top', g(I, 'STL:DrawByType', 'AN', 'T2', [75, 75, 9], 200.0))]

cols = 4; rows = (len(cases) + cols - 1) // cols
fig, axs = plt.subplots(rows, cols, figsize=(16, 3.6 * rows))
for ax, (t, e) in zip(axs.flat, cases): plot(ax, e, t)
for ax in list(axs.flat)[len(cases):]: ax.axis('off')
fig.tight_layout(); fig.savefig(out, dpi=80)
print('saved', out)
