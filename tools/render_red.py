import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# usage: render_red.py <old src dir> <new src dir> <out.png>
# Reducers and reducing tees as each version builds them from the dialog: old = v3.0 formulas
# (H = 0.75*(OD1+OD2), M = max(0.9*C, OD/2+1)), new = KS/JIS tables. Same scale per column.
old_dir, new_dir, out = sys.argv[1], sys.argv[2], sys.argv[3]


def load(d):
    I = M.new(); I.run(open(f'{d}/SPPipe.lsp', encoding='utf-8').read()); return I


def row(I, tv, nm): return next(r for r in I.g[tv] if r[0] == nm)


def red_dims(I, big, sm):
    a, b = row(I, '*pipe-data*', big), row(I, '*pipe-data*', sm)
    if I.g.get('*pipe-reducer*'): H = row(I, '*pipe-reducer*', big)[1]
    else: H = I.call(I.g['pipe:approxreducerhl'], [a[1], b[1]])
    return [a[1], a[2], b[1], b[2], H]


def rt_dims(I, run, br):
    a, b = row(I, '*pipe-tee-equal*', run), row(I, '*pipe-tee-equal*', br)
    if I.g.get('*pipe-tee-reducing*'): Mv = dict((x[0], x[1]) for x in row(I, '*pipe-tee-reducing*', run)[1:])[br]
    else: Mv = I.call(I.g['pipe:approxm'], [a[3], a[1]])
    return [a[1], a[2], a[3], b[1], Mv]


def g(I, pt, dims): I.ents = []; I.call(I.g['pipe:drawbytype'], [pt, 'S2', dims, 0.0]); return list(I.ents)


cols = [('RED', '100A', '50A', 'H'), ('ERED', '300A', '250A', 'H'), ('RT', '50A', '20A', 'M'), ('RT', '300A', '125A', 'M')]
fig, axs = plt.subplots(2, 4, figsize=(14, 7.6), gridspec_kw={'width_ratios': [1.6, 2.6, 1.1, 1.8]})
for r, (lab, d) in enumerate([('v3.0', old_dir), ('v3.1', new_dir)]):
    I = load(d)
    for c, (pt, a, b, key) in enumerate(cols):
        dims = red_dims(I, a, b) if pt != 'RT' else rt_dims(I, a, b)
        val = dims[4]
        plot(axs[r][c], g(I, pt, dims), f'{lab} {pt} {a}x{b} side  {key} {val:.1f}')
for c in range(4):   # same limits in both rows of a column
    xs = [axs[r][c].get_xlim() for r in (0, 1)]; ys = [axs[r][c].get_ylim() for r in (0, 1)]
    for r in (0, 1):
        axs[r][c].set_xlim(min(x[0] for x in xs), max(x[1] for x in xs)); axs[r][c].set_ylim(min(y[0] for y in ys), max(y[1] for y in ys))
fig.text(0.01, 0.01, 'top: v3.0 formulas (H = 0.75*(OD1+OD2), M = max(0.9C, OD/2+1))   bottom: v3.1 KS/JIS tables   '
         'black = outline, yellow = hidden, red = centre line', fontsize=8)
fig.tight_layout(rect=(0, 0.03, 1, 1)); fig.savefig(out, dpi=90); print('saved', out)
