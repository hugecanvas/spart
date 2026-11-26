import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# usage: render_chain.py <old src dir> <new src dir> <out.png>
# No.40 and No.140 : side view (L 4 pitches) and section, old module next to new module
old_dir, new_dir, out = sys.argv[1], sys.argv[2], sys.argv[3]


def load(d):
    I = M.new(); I.run(open(f'{d}/SPChain.lsp', encoding='utf-8').read()); return I


def g(I, vt, dims, L): I.ents = []; I.call(I.g['chn:drawbytype'], [vt, dims, L]); return list(I.ents)


fig, axs = plt.subplots(2, 4, figsize=(14, 6.4), gridspec_kw={'width_ratios': [3.2, 1.2, 3.2, 1.6]})
for r, (lab, d) in enumerate([('v1', old_dir), ('v1.1', new_dir)]):
    I = load(d)
    for c, no in enumerate(('40', '140')):
        row = next(x for x in I.g['*chn-chain*'] if x[0] == no); dims = row[1:]; p = dims[0]
        plot(axs[r][2 * c], g(I, 'T2', dims, 4 * p), f'{lab} No.{no} side (4 pitches)')
        plot(axs[r][2 * c + 1], g(I, 'S2', dims, 0.0), f'{lab} No.{no} section')
for c in range(4):   # same limits in both rows of a column
    xs = [axs[r][c].get_xlim() for r in (0, 1)]; ys = [axs[r][c].get_ylim() for r in (0, 1)]
    for r in (0, 1):
        axs[r][c].set_xlim(min(x[0] for x in xs), max(x[1] for x in xs)); axs[r][c].set_ylim(min(y[0] for y in ys), max(y[1] for y in ys))
fig.text(0.01, 0.01, 'top: v1 (section = roller circle + pin, same direction as the side view)   bottom: v1.1 (section across the chain at a pin)   '
         'black = outline, grey = hatching, red = centre line, yellow = hidden', fontsize=8)
fig.tight_layout(rect=(0, 0.03, 1, 1)); fig.savefig(out, dpi=100); print('saved', out)
